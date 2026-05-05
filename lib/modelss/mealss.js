const { type } = require('@testing-library/user-event/dist/type');
const mongoose = require('mongoose');

const ingredientSchema = new mongoose.Schema({
    name: {
        type: String,
        required: true
    },
    quantity: {
        type: String,
        required: true
    }
});

const macrosSchema = new mongoose.Schema({
    protein: {
        type: Number,
        required: true
    },
    carbs: {
        type: Number,
        required: true
    },
    fat: {
        type: Number,
        required: true
    }
});

const mealSchema = new mongoose.Schema({
    name: {
        type: String,
        required: true
    },

    ingredients: [ingredientSchema],
    cost: {
        type: Number,
        required: true
    },
    calories: {
        type: Number,
        required: true
    },
    macros: macrosSchema,
    instructions: {
        type: String,
        required: true
    },
    mealType: {
        type: String,
        enum: ['breakfast', 'lunch', 'dinner'],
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
    user: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
        required: true
    },
    createdAt: {
        type: Date,
        default: Date.now
    }
});

module.exports = mongoose.model('Meal', mealSchema);