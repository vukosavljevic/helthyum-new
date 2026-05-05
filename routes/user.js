const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const upload = require('../middleware/upload');
const User = require('../models/User');
const fs = require('fs');
const path = require('path');

// Get current user profile
router.get('/me', auth, async (req, res) => {
    try {
        const user = await User.findById(req.user.userId)
            .select('-password')
            .populate({
                path: 'meals',
                options: { sort: { createdAt: -1 } }
            });
        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }
        res.json(user);
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

// Upload profile image
router.post('/me/image', auth, upload.single('image'), async (req, res) => {
    try {
        if (!req.file) {
            return res.status(400).json({ message: 'Please upload an image' });
        }

        const user = await User.findById(req.user.userId);
        
        // Delete old image if it exists and isn't the default
        if (user.imageUrl && !user.imageUrl.includes('default-avatar') && fs.existsSync(user.imageUrl)) {
            fs.unlinkSync(user.imageUrl);
        }

        const imageUrl = `${req.protocol}://${req.get('host')}/uploads/${req.file.filename}`;
        
        const updatedUser = await User.findByIdAndUpdate(
            req.user.userId,
            { imageUrl: imageUrl },
            { new: true }
        ).select('-password');

        res.json(updatedUser);
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

// Update user profile
router.patch('/me', auth, async (req, res) => {
    const updates = req.body;
    const allowedUpdates = [
        'username', 'imageUrl', 'age', 'height', 'weight',
        'settings.dailyCalorieGoal', 'settings.weeklyWeightGoal',
        'settings.dietaryPreferences', 'settings.dietaryRestrictions',
        'settings.defaultTown', 'settings.dailyBudget'
    ];

    const filteredUpdates = Object.keys(updates)
        .filter(key => allowedUpdates.includes(key))
        .reduce((obj, key) => {
            obj[key] = updates[key];
            return obj;
        }, {});

    try {
        const user = await User.findByIdAndUpdate(
            req.user.userId,
            { $set: filteredUpdates },
            { new: true, runValidators: true }
        ).select('-password');

        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }

        res.json(user);
    } catch (error) {
        if (error.code === 11000) { // Duplicate key error
            return res.status(400).json({ message: 'Username already taken' });
        }
        res.status(500).json({ message: 'Server error' });
    }
});

// Update user settings
router.patch('/me/settings', auth, async (req, res) => {
    try {
        const { country, countryCode, ...otherSettings } = req.body;
        
        // Validate country code if provided
        if (countryCode && !/^[A-Z]{2}$/.test(countryCode)) {
            return res.status(400).json({ 
                message: 'Invalid country code. Must be 2 uppercase letters.' 
            });
        }

        const user = await User.findByIdAndUpdate(
            req.user.userId,
            { 
                $set: { 
                    settings: {
                        ...otherSettings,
                        country: country || user.settings.country,
                        countryCode: countryCode || user.settings.countryCode
                    } 
                } 
            },
            { new: true, runValidators: true }
        ).select('-password');

        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }

        res.json(user);
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

// Update premium status
router.patch('/me/premium', auth, async (req, res) => {
    try {
        const { isPremium, expiresAt, paymentId, paymentMethod, duration } = req.body;
        
        // Validate inputs
        if (typeof isPremium !== 'boolean') {
            return res.status(400).json({ message: 'isPremium must be a boolean' });
        }
        
        // Calculate expiration date if duration is provided
        let premiumExpiresAt = null;
        if (isPremium) {
            if (expiresAt) {
                premiumExpiresAt = new Date(expiresAt);
                
                // Validate expiration date is in the future
                if (premiumExpiresAt <= new Date()) {
                    return res.status(400).json({ message: 'Expiration date must be in the future' });
                }
            } else if (duration) {
                // Calculate expiration based on duration (in days)
                premiumExpiresAt = new Date();
                premiumExpiresAt.setDate(premiumExpiresAt.getDate() + parseInt(duration));
            } else {
                return res.status(400).json({ message: 'Either expiresAt or duration must be provided' });
            }
        }
        
        // Update user's premium status
        const user = await User.findByIdAndUpdate(
            req.user.userId,
            { 
                isPremium: isPremium,
                premiumExpiresAt: premiumExpiresAt,
                $push: isPremium ? {
                    premiumHistory: {
                        activatedAt: new Date(),
                        expiresAt: premiumExpiresAt,
                        paymentId: paymentId || 'manual',
                        paymentMethod: paymentMethod || 'manual'
                    }
                } : []
            },
            { new: true }
        ).select('-password');

        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }

        // Award XP for becoming premium
        if (isPremium && !user.premiumHistory?.some(h => h.paymentId === paymentId)) {
            user.xp += 50; // Award XP for purchasing premium
            user.calculateLevel();
            await user.save();
        }

        // Calculate days remaining
        const daysRemaining = user.isPremium && user.premiumExpiresAt ? 
            Math.ceil((new Date(user.premiumExpiresAt) - new Date()) / (1000 * 60 * 60 * 24)) : 0;

        res.json({
            ...user.toObject(),
            premiumDaysRemaining: daysRemaining
        });
    } catch (error) {
        console.error('Premium update error:', error);
        res.status(500).json({ message: 'Server error' });
    }
});

// Update user XP
router.patch('/me/xp', auth, async (req, res) => {
    try {
        const user = await User.findById(req.user.userId);
        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }

        // Get XP amount from request body
        const xpAmount = req.body.xp || 0;
        const resetXP = req.body.resetXP || false;
        const noLevelUp = req.body.noLevelUp || false;
        const clientHandled = req.body.clientHandled || false;
        const levelUp = req.body.levelUp || false;

        // If client is handling XP and level calculations
        if (clientHandled) {
            // If client indicates a level up occurred
            if (levelUp) {
                // When levelUp is true, increment the level by 1
                user.level = (user.level || 1) + 1;
                // Reset XP since a level up means XP was reset to 0 + the new xpAmount
                user.xp = xpAmount;
            } else {
                // Add XP (don't reset, client handles that)
                user.xp = (user.xp || 0) + xpAmount;
            }
        } else {
            // Server-side XP handling
            if (resetXP) {
                user.xp = xpAmount;
            } else {
                // Calculate total XP
                const currentXp = user.xp || 0;
                const totalXp = currentXp + xpAmount;
                
                // Calculate new level and remaining XP
                const newLevel = Math.floor(totalXp / 500) + 1;
                const remainingXp = totalXp % 500;
                
                // Always update level and XP to maintain consistency
                user.level = newLevel;
                user.xp = remainingXp;
            }
        }

        // Final validation to ensure XP and level are consistent
        if (!noLevelUp && !clientHandled) {
            const totalXp = user.xp || 0;
            const calculatedLevel = Math.floor(totalXp / 500) + 1;
            if (calculatedLevel > user.level) {
                user.level = calculatedLevel;
                user.xp = totalXp % 500;
            }
        }

        await user.save();
        
        res.json({
            success: true,
            user: {
                id: user._id,
                username: user.username,
                xp: user.xp,
                level: user.level
            }
        });
    } catch (error) {
        console.error('Error updating user XP:', error);
        res.status(500).json({ message: 'Server error' });
    }
});

router.get('/all', auth, async (req, res) => {
    try {
        // You might want to add admin check here
        // For example: if (!req.user.isAdmin) return res.status(403).json({ message: 'Forbidden' });
        
        const users = await User.find()
            .select('-password') // Exclude passwords
            .sort({ createdAt: -1 }); // Sort by newest first
        
        res.json(users);
    } catch (error) {
        console.error('Error fetching users:', error);
        res.status(500).json({ message: 'Server error' });
    }
});

// Update daily tasks
router.patch('/me/dailyTasks', auth, async (req, res) => {
    try {
        const { dailyLoginCompleted, dailyMealCompleted } = req.body;
        
        // Find the user
        const user = await User.findById(req.user.userId);
        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }
        
        // Initialize daily tasks if needed
        user.initializeDailyTasks();
        
        let xpAwarded = 0;
        
        // Handle login task
        if (dailyLoginCompleted === true && !user.dailyTasks.find(t => t.type === 'login' && t.completed)) {
            const loginTask = user.dailyTasks.find(t => t.type === 'login');
            if (loginTask) {
                loginTask.completed = true;
                loginTask.completedAt = new Date();
                xpAwarded += loginTask.xpReward;
                user.xp += loginTask.xpReward;
            }
        }
        
        // Handle meal task
        if (dailyMealCompleted === true && !user.dailyTasks.find(t => t.type === 'meal' && t.completed)) {
            const mealTask = user.dailyTasks.find(t => t.type === 'meal');
            if (mealTask) {
                mealTask.completed = true;
                mealTask.completedAt = new Date();
                xpAwarded += mealTask.xpReward;
                user.xp += mealTask.xpReward;
            }
        }
        
        // Calculate level
        user.calculateLevel();
        
        // Save changes
        await user.save();
        
        // Simplify response for client
        const simplifiedTasks = {
            dailyLoginCompleted: user.dailyTasks.find(t => t.type === 'login')?.completed || false,
            dailyMealCompleted: user.dailyTasks.find(t => t.type === 'meal')?.completed || false,
        };
        
        res.json({
            success: true,
            tasks: simplifiedTasks,
            xpAwarded,
            xp: user.xp,
            level: user.level,
            lastTasksReset: user.lastTasksReset
        });
    } catch (error) {
        console.error('Error updating daily tasks:', error);
        res.status(500).json({ message: 'Server error' });
    }
});

// Handle weekly challenges
router.patch('/me/weeklyChallenge', auth, async (req, res) => {
    try {
        const { checkStreakChallenge } = req.body;
        
        // Find the user
        const user = await User.findById(req.user.userId);
        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }
        
        let xpAwarded = 0;
        let weeklyStreakChallenge = false;
        
        // Check and complete streak challenge if eligible
        if (checkStreakChallenge && user.currentStreak >= 7) {
            xpAwarded = 200; // XP reward for weekly streak challenge
            user.xp += xpAwarded;
            weeklyStreakChallenge = true;
            
            // Calculate level
            user.calculateLevel();
        }
        
        // Save changes
        await user.save();
        
        res.json({
            success: true,
            weeklyStreakChallenge,
            xpAwarded,
            xp: user.xp,
            level: user.level
        });
    } catch (error) {
        console.error('Error updating weekly challenge:', error);
        res.status(500).json({ message: 'Server error' });
    }
});

// Reset user tasks
router.post('/me/resetTasks', auth, async (req, res) => {
    try {
        const { resetWeekly } = req.body;
        
        // Find the user
        const user = await User.findById(req.user.userId);
        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }
        
        // Initialize daily tasks to reset them
        user.lastTasksReset = null; // Force reset regardless of date
        user.initializeDailyTasks();
        
        // Reset weekly challenges if requested
        if (resetWeekly) {
            user.weeklyStreakChallenge = false;
            user.weeklyTasksLastReset = new Date();
        }
        
        await user.save();
        
        // Simplify response for client
        const simplifiedTasks = {
            dailyLoginCompleted: user.dailyTasks.find(t => t.type === 'login')?.completed || false,
            dailyMealCompleted: user.dailyTasks.find(t => t.type === 'meal')?.completed || false,
            weeklyStreakChallenge: user.weeklyStreakChallenge || false
        };
        
        res.json({
            success: true,
            tasks: simplifiedTasks,
            lastTasksReset: user.lastTasksReset,
            weeklyTasksLastReset: user.weeklyTasksLastReset
        });
    } catch (error) {
        console.error('Error resetting tasks:', error);
        res.status(500).json({ message: 'Server error' });
    }
});

// Increment meals eaten counter
router.patch('/me/incrementMealsEaten', auth, async (req, res) => {
    try {
        // Find the user
        const user = await User.findById(req.user.userId);
        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }
        
        // Increment meals eaten counter
        if (!user.mealsEaten) {
            user.mealsEaten = 1;
        } else {
            user.mealsEaten += 1;
        }
        
        await user.save();
        
        res.json({
            success: true,
            mealsEaten: user.mealsEaten
        });
    } catch (error) {
        console.error('Error incrementing meals eaten:', error);
        res.status(500).json({ message: 'Server error' });
    }
});

// Update meals eaten count
router.patch('/me/meals-eaten', auth, async (req, res) => {
    try {
        const user = await User.findById(req.user.userId);
        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }

        // Get increment amount from request body, default to 1
        const increment = req.body.increment || 1;
        
        // Option to reset the counter
        const reset = req.body.reset || false;
        
        if (reset) {
            user.mealsEaten = 0;
        } else {
            // Increment or decrement based on the provided value
            // Ensure mealsEaten doesn't go below 0
            user.mealsEaten = Math.max(0, (user.mealsEaten || 0) + increment);
        }

        await user.save();
        
        res.json({
            success: true,
            mealsEaten: user.mealsEaten
        });
    } catch (error) {
        console.error('Error updating meals eaten count:', error);
        res.status(500).json({ message: 'Server error' });
    }
});

// Get current meals eaten count
router.get('/me/meals-eaten', auth, async (req, res) => {
    try {
        const user = await User.findById(req.user.userId)
            .select('mealsEaten');
        
        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }
        
        res.json({
            mealsEaten: user.mealsEaten
        });
    } catch (error) {
        console.error('Error fetching meals eaten count:', error);
        res.status(500).json({ message: 'Server error' });
    }
});

module.exports = router; 