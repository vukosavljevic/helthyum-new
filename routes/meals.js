const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const Meal = require('../models/Meal');
const User = require('../models/User');

// Get all meals for the current user
router.get('/', auth, async (req, res) => {
    try {
        const meals = await Meal.find({ user: req.user.userId });
        res.json(meals);
    } catch (error) {
        console.error('Error fetching meals:', error);
        res.status(500).json({ message: 'Server error' });
    }
});

// Get a specific meal by ID
router.get('/:id', auth, async (req, res) => {
    try {
        const meal = await Meal.findOne({ 
            _id: req.params.id,
            user: req.user.userId 
        });
        
        if (!meal) {
            return res.status(404).json({ message: 'Meal not found' });
        }
        
        res.json(meal);
    } catch (error) {
        console.error('Error fetching meal:', error);
        res.status(500).json({ message: 'Server error' });
    }
});

// Toggle meal completion status
router.patch('/:id/complete', auth, async (req, res) => {
    try {
        // Find the meal
        const meal = await Meal.findOne({ 
            _id: req.params.id,
            user: req.user.userId 
        });
        
        if (!meal) {
            return res.status(404).json({ message: 'Meal not found' });
        }
        
        // Toggle completion status
        meal.completed = !meal.completed;
        meal.completedAt = meal.completed ? new Date() : null;
        
        // Save the updated meal
        await meal.save();
        
        // Check if we should award XP
        let xpGained = 0;
        let totalXp = 0;
        let level = 0;
        
        // Only award XP if the meal is being marked as completed
        // AND if the client isn't handling XP (check for noXP query parameter)
        if (meal.completed && !req.query.noXP) {
            // Find the user
            const user = await User.findById(req.user.userId);
            
            // Award XP
            xpGained = 50; // Updated XP gain for completing a meal
            user.xp += xpGained;
            
            // Calculate level
            user.calculateLevel();
            
            // Save the updated user
            await user.save();
            
            // Store the updated values
            totalXp = user.xp;
            level = user.level;
        }
        
        // Return the updated meal with XP info if applicable
        const response = {
            meal,
            success: true
        };
        
        // Only include XP info if XP was awarded
        if (xpGained > 0) {
            response.xpGained = xpGained;
            response.totalXp = totalXp;
            response.level = level;
        }
        
        res.json(response);
    } catch (error) {
        console.error('Error toggling meal completion:', error);
        res.status(500).json({ message: 'Server error' });
    }
});

module.exports = router; 