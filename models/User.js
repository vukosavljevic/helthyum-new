const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const userSettingsSchema = new mongoose.Schema({
    dailyCalorieGoal: {
        type: Number,
        default: 2000
    },
    weeklyWeightGoal: {
        type: Number,
        default: 0
    },
    dietaryPreferences: [{
        type: String
    }],
    dietaryRestrictions: [{
        type: String
    }],
    country: {
        type: String,
        default: 'Croatia'
    },
    countryCode: {
        type: String,
        default: 'HR'
    },
    dailyBudget: {
        type: Number,
        default: 30
    }
});

const premiumHistorySchema = new mongoose.Schema({
    activatedAt: {
        type: Date,
        required: true
    },
    expiresAt: {
        type: Date,
        required: true
    },
    paymentId: {
        type: String,
        required: true
    },
    paymentMethod: {
        type: String,
        required: true
    }
});


const dailyTaskSchema = new mongoose.Schema({
    type: {
        type: String,
        enum: ['login', 'meal', 'workout', 'water', 'calories'],
        required: true
    },
    completed: {
        type: Boolean,
        default: false
    },
    completedAt: {
        type: Date,
        default: null
    },
    xpReward: {
        type: Number,
        default: 20
    },
    date: {
        type: Date,
        default: Date.now
    }
});


const userSchema = new mongoose.Schema({
    username: {
        type: String,
        required: true,
        unique: true
    },
    email: {
        type: String,
        required: true,
        unique: true
    },
    isPremium: {
        type: Boolean,
        default: false
    },
    premiumExpiresAt: {
        type: Date,
        default: null
    },
    premiumHistory: [premiumHistorySchema],
    password: {
        type: String,
        required: true
    },
    imageUrl: {
        type: String,
        default: '' // Replace with your default avatar URL
    },
    age: {
        type: Number,
        default: 30
    },
    height: {
        type: Number,
        default: 170
    },
    weight: {
        type: Number,
        default: 70
    },
    settings: {
        type: userSettingsSchema,
        default: () => ({})
    },
    createdAt: {
        type: Date,
        default: Date.now
    },
    meals: [{
        type: mongoose.Schema.Types.ObjectId,
        ref: 'Meal'
    }],
    lastLogin: {
        type: Date,
        default: null
    },
    currentStreak: {
        type: Number,
        default: 0
    },
    mealsEaten: {
        type: Number,
        default: 0
    },
    longestStreak: {
        type: Number,
        default: 0
    },
    xp: {
        type: Number,
        default: 0
    },
    level: {
        type: Number,
        default: 1
    },
    dailyTasks: [dailyTaskSchema],
    lastTasksReset: {
        type: Date,
        default: Date.now
    }
   /* meals: {
        type: Array,
        default : []
    }*/
});

// Hash password before saving
userSchema.pre('save', async function(next) {
    // First handle password hashing
    if (this.isModified('password')) {
        this.password = await bcrypt.hash(this.password, 10);
    }
    
    // Then ensure XP and level are consistent
    if (this.isModified('xp')) {
        const totalXp = this.xp || 0;
        this.level = Math.floor(totalXp / 500) + 1;
        this.xp = totalXp % 500;
    }
    
    next();
});

// Helper method to calculate level based on XP
userSchema.methods.calculateLevel = function() {
    // Calculate how many complete levels of 500 XP
    const levelsToAdd = Math.floor(this.xp / 500);
    
    if (levelsToAdd > 0) {
        // Add levels and keep remaining XP
        this.level += levelsToAdd;
        this.xp = this.xp % 500;
    }
    
    return this.level;
};

userSchema.methods.initializeDailyTasks = function() {
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    
    // Check if tasks were already initialized today
    if (this.lastTasksReset) {
        const lastReset = new Date(this.lastTasksReset);
        lastReset.setHours(0, 0, 0, 0);
        
        if (lastReset.getTime() === today.getTime()) {
            // Tasks already initialized today
            return this.dailyTasks;
        }
    }
    
    // Reset tasks for a new day
    this.dailyTasks = [
        {
            type: 'login',
            completed: true, // Auto-complete login task
            completedAt: new Date(),
            xpReward: 20,
            date: today
        },
        {
            type: 'meal',
            completed: false,
            xpReward: 50,
            date: today
        },
        {
            type: 'workout',
            completed: false,
            xpReward: 30,
            date: today
        },
        {
            type: 'water',
            completed: false,
            xpReward: 20,
            date: today
        },
        {
            type: 'calories',
            completed: false,
            xpReward: 20,
            date: today
        }
    ];
    
    this.lastTasksReset = today;
    
    return this.dailyTasks;
};

// Helper method to complete a task and award XP
userSchema.methods.completeTask = function(taskType) {
    // Initialize tasks if needed
    this.initializeDailyTasks();
    
    // Find the task
    const task = this.dailyTasks.find(t => t.type === taskType && !t.completed);
    
    if (task) {
        // Mark task as completed
        task.completed = true;
        task.completedAt = new Date();
                
        return {
            taskCompleted: true,
            xpAwarded: task.xpReward,
            newXp: this.xp,
            newLevel: this.level
        };
    }
    
    return {
        taskCompleted: false,
        xpAwarded: 0
    };
};

module.exports = mongoose.model('User', userSchema); 