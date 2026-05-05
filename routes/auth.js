const express = require('express');
const router = express.Router();
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const Meal = require('../models/Meal');
const OpenAI = require('openai');

// Initialize OpenAI
const openai = new OpenAI({
    apiKey: process.env.OPENAI_API_KEY,
});

// Register
router.post('/register', async (req, res) => {
    try {
        const {
            username,
            email,
            password,
            country,
            countryCode,
        } = req.body;

        // Check if user already exists
        const existingUser = await User.findOne({ $or: [{ email }, { username }] });
        if (existingUser) {
            return res.status(400).json({ message: 'User already exists' });
        }

        // Create new user
        const user = new User({
            username,
            email,
            password,
            settings: {
                country: country || 'Croatia',
                countryCode: countryCode || 'HR'
            }
        });

        await user.save();

        // Create token
        const token = jwt.sign(
            { userId: user._id },
            process.env.JWT_SECRET,
            { expiresIn: '24h' }
        );

        res.status(201).json({
            token,
            user: {
                id: user._id,
                username: user.username,
                email: user.email,
                settings: {
                    country: user.settings.country,
                    countryCode: user.settings.countryCode
                }
            }
        });
    } catch (error) {
        res.status(500).json({ message: 'Server error' });
    }
});

// Helper function to calculate streak
function calculateStreak(lastLogin, currentStreak) {
    if (!lastLogin) return 1;

    const now = new Date();
    const lastLoginDate = new Date(lastLogin);

    // Reset time to midnight for comparison
    now.setHours(0, 0, 0, 0);
    lastLoginDate.setHours(0, 0, 0, 0);

    // Calculate days difference
    const diffTime = Math.abs(now - lastLoginDate);
    const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));

    if (diffDays === 1) {
        // Consecutive day login
        return currentStreak + 1;
    } else if (diffDays === 0) {
        // Same day login
        return currentStreak;
    } else {
        // Streak broken
        return 1;
    }
}

// Login
router.post('/login', async (req, res) => {
    try {
        const { email, password } = req.body;

        // Find user
        const user = await User.findOne({ email }).populate('meals');
        if (!user) {
            return res.status(400).json({ message: 'There is no user with that email or the password is incorrect.' });
        }

        // Check password
        const isMatch = await bcrypt.compare(password, user.password);
        if (!isMatch) {
            return res.status(400).json({ message: 'There is no user with that email or the password is incorrect.' });
        }

        // Check if it's first login of the day
        const lastLogin = user.lastLogin ? new Date(user.lastLogin) : null;
        const today = new Date();
        const isFirstLoginToday = !lastLogin ||
            lastLogin.getDate() !== today.getDate() ||
            lastLogin.getMonth() !== today.getMonth() ||
            lastLogin.getFullYear() !== today.getFullYear();

        // Generate new meals on every first login of the day
        if (isFirstLoginToday) {
            console.log('First login of the day - generating new meals');

            // Get total calorie goal
            const totalCals = user.settings.dailyCalorieGoal || 2000;
            let mealCounts;

            // For high calorie diets (>2500), ensure we have 4 meals distributed among breakfast, lunch, and dinner
            if (totalCals > 2500) {
                mealCounts = {
                    breakfast: 1,
                    lunch: 2,  // Two lunch meals for high calorie users
                    dinner: 1
                };
                console.log('High calorie diet detected (>2500) - generating 4 meals (1 breakfast, 2 lunch, 1 dinner)');
            } else {
                // For normal calorie diets, use standard distribution
                mealCounts = {
                    breakfast: 1,
                    lunch: 1,
                    dinner: 1
                };
            }

            console.log(`Generating meals with calorie goal: ${totalCals}`);
            console.log(`Meal distribution: Breakfast: ${mealCounts.breakfast}, Lunch: ${mealCounts.lunch}, Dinner: ${mealCounts.dinner}`);

            // Calculate exact calorie distribution to ensure they add up to the total
            const breakfastTotalCals = Math.round(totalCals * 0.25); // 25% for breakfast
            const lunchTotalCals = Math.round(totalCals * 0.35);     // 35% for lunch
            const dinnerTotalCals = totalCals - breakfastTotalCals - lunchTotalCals; // Remainder for dinner to ensure exact total

            console.log(`Calorie distribution: Breakfast: ${breakfastTotalCals}, Lunch: ${lunchTotalCals}, Dinner: ${dinnerTotalCals}, Total: ${breakfastTotalCals + lunchTotalCals + dinnerTotalCals}`);

            // Generate meals using OpenAI
            try {
                const prompt = `
    Generate a personalized meal plan with the following details:
    - Age: ${user.age || 30} years
    - Height: ${user.height || 175} cm
    - Weight: ${user.weight || 70} kg
    - Daily Budget: €${user.settings?.dailyBudget || 30}
    - Dietary Preferences: ${user.settings?.dietaryPreferences?.join(', ') || 'None'}
    - Health Restrictions: ${user.settings?.dietaryRestrictions?.join(', ') || 'None'}
    - Country: ${user.settings?.country || 'Croatia'}
    - Total Daily Calories: ${totalCals} (IMPORTANT: The total calories across all meals MUST add up to exactly ${totalCals})

    IMPORTANT: Since the user is from ${user.settings?.country || 'Croatia'}, please provide all meal names and ingredients in the local language of ${user.settings?.country || 'Croatia'} only, without English translations.

    Please provide:
    ${mealCounts.breakfast} breakfast meal(s) (total of ${breakfastTotalCals} calories for breakfast)
    ${mealCounts.lunch} lunch meal(s) (total of ${lunchTotalCals + Math.floor(dinnerTotalCals * 0.3)} calories for lunch, divided evenly if multiple meals)
    ${mealCounts.dinner} dinner meal(s) (total of ${Math.floor(dinnerTotalCals * 0.7)} calories for dinner - MUST be simple and quick to prepare)

    For each meal, format the response exactly like this:
    Name: [meal name in local language]
    Ingredients:
    [ingredient in local language] - [quantity]
    [ingredient in local language] - [quantity]
    Approximate cost: €[cost]
    Calories: [number]
    Macros: protein: [number]g, carbs: [number]g, fat: [number]g
    Simple instructions: [brief cooking instructions in local language]

    IMPORTANT:
    1. Make sure the calories for each meal type add up correctly:
       - Breakfast meals should total exactly ${breakfastTotalCals} calories
       - Lunch meals should total exactly ${lunchTotalCals + Math.floor(dinnerTotalCals * 0.3)} calories
       - Dinner meals should total exactly ${Math.floor(dinnerTotalCals * 0.7)} calories

    2. If there are 2 lunch meals, make them different from each other and clearly label them as "Lunch 1" and "Lunch 2".

    3. DO NOT use special characters like asterisks (*) or stars in the meal names or ingredients.

    4. Ensure all meal names and ingredients are appropriate for the local cuisine of ${user.settings?.country || 'Croatia'}.

    5. For dinner, focus on meals that:
       - Require 15 minutes or less preparation time
       - Use 5 ingredients or fewer
       - Require minimal cooking equipment
       - Are lighter and easier to digest before bedtime
    `;

                console.log('Sending request to OpenAI...');
                const completion = await openai.chat.completions.create({
                    model: "gpt-4o-mini",
                    messages: [
                        {
                            role: "system",
                            content: "You are a professional nutritionist and meal planner. Provide varied, realistic meals that match the exact calorie and macro targets. For high-calorie diets, ensure appropriate portion sizes and calorie-dense foods."
                        },
                        {
                            role: "user",
                            content: prompt
                        }
                    ],
                    temperature: 0.1,  // Lower temperature for more precise calorie counts
                });

                console.log('OpenAI response received');
                const response = completion.choices[0].message.content;
                const meals = parseMealPlanResponse(response, user._id);

                // Verify the total calories
                const totalGeneratedCals = meals.reduce((sum, meal) => sum + meal.calories, 0);
                console.log(`Total generated calories: ${totalGeneratedCals}, Goal: ${totalCals}`);

            // Delete old meals and save new ones
            await Meal.deleteMany({ user: user._id });
            const savedMeals = await Meal.insertMany(meals);

            // Update user's meals array
            user.meals = savedMeals.map(meal => meal._id);
            await user.save();
            } catch (error) {
                console.log('OpenAI API error:', error);
                // Instead of falling back to dummy meals, return an error
                return res.status(500).json({ message: 'Failed to generate meal plan. Please try again later.' });
            }
        }

        // Calculate streak
        const newStreak = calculateStreak(user.lastLogin, user.currentStreak);

        // Award XP for streak continuation
        let streakXpGained = 0;
        if (newStreak > user.currentStreak) {
            // User continued their streak
            streakXpGained = 20; // Base XP for continuing streak

            // Bonus XP for milestone streaks
            if (newStreak % 7 === 0) { // Weekly milestone
                streakXpGained += 50;
            }
            if (newStreak % 30 === 0) { // Monthly milestone
                streakXpGained += 200;
            }

            user.xp += streakXpGained;
        }

        // Update user's login info
        user.currentStreak = newStreak;
        user.longestStreak = Math.max(user.longestStreak || 0, newStreak);
        user.lastLogin = new Date().toISOString();

        // Check premium status
        if (user.premiumExpiresAt && new Date() > user.premiumExpiresAt) {
            user.isPremium = false;
            user.premiumExpiresAt = null;
        }

        await user.save();

        // Create token
        const token = jwt.sign(
            { userId: user._id },
            process.env.JWT_SECRET,
            { expiresIn: '24h' }
        );

        // Populate meals before sending response
        await user.populate('meals');

        res.json({
            token,
            user: {
                id: user._id,
                username: user.username,
                email: user.email,
                lastLogin: user.lastLogin,
                currentStreak: user.currentStreak,
                longestStreak: user.longestStreak,
                isPremium: user.isPremium,
                premiumExpiresAt: user.premiumExpiresAt,
                settings: user.settings,
                meals: user.meals,
                xp: user.xp,
                level: user.level,
                streakXpGained: streakXpGained > 0 ? streakXpGained : undefined
            }
        });
    } catch (error) {
        console.error('Login error:', error);
        res.status(500).json({ message: 'Server error' });
    }
});
function parseMealPlanResponse(response, userId) {
    console.log('Raw OpenAI response:', response); // Log the raw response for debugging

    const meals = [];

    // Try to identify meal sections more flexibly
    const mealTypes = ['breakfast', 'lunch', 'dinner'];
    let currentMealType = '';

    // First try to split by numbered sections or headers with ### or similar markers
    // This regex looks for section headers with meal types, including "Lunch 1", "Lunch 2" patterns
    const sectionRegex = /(?:###|##|\d+\.)\s*(Breakfast|Lunch(?:\s*\d+)?|Dinner)/gi;
    let match;
    let lastIndex = 0;
    let sections = [];

    // Find all section headers and their positions
    while ((match = sectionRegex.exec(response)) !== null) {
        sections.push({
            type: match[1].trim(),
            startIndex: match.index,
            headerLength: match[0].length
        });
    }

    // Process each section by finding its content
    for (let i = 0; i < sections.length; i++) {
        const section = sections[i];
        const nextSection = sections[i + 1];

        // Determine the end of this section (either the start of the next section or the end of the response)
        const endIndex = nextSection ? nextSection.startIndex : response.length;

        // Extract the section content
        const sectionContent = response.substring(
            section.startIndex + section.headerLength,
            endIndex
        ).trim();

        // Determine meal type
        let mealType = section.type.toLowerCase();
        if (mealType.includes('breakfast')) {
            currentMealType = 'breakfast';
        } else if (mealType.includes('lunch')) {
            currentMealType = 'lunch';
        } else if (mealType.includes('dinner')) {
            currentMealType = 'dinner';
        }

        console.log(`Processing section: ${section.type}, Determined meal type: ${currentMealType}`);

        // Extract meal details
        const nameMatch = sectionContent.match(/Name:\s*([^\n]+)/i);
        const caloriesMatch = sectionContent.match(/Calories:\s*(\d+)/i);
        const macrosMatch = sectionContent.match(/protein:\s*(\d+).*carbs:\s*(\d+).*fat:\s*(\d+)/i);
        const costMatch = sectionContent.match(/cost:\s*[€$]?(\d+\.?\d*)/i);
        const instructionsMatch = sectionContent.match(/instructions:\s*([^\n]+)/i);

        if (nameMatch) {
            // Clean the meal name - remove any asterisks or stars
            let mealName = nameMatch[1].trim();
            mealName = mealName.replace(/\*+/g, '').trim();

            // Extract ingredients - ensure we have at least one ingredient with quantity
            let ingredients = [];
            if (sectionContent.includes('Ingredients:')) {
                const ingredientsSection = sectionContent.split('Ingredients:')[1];
                const endMarkers = ['Approximate cost', 'Cost', 'Calories', 'Macros', 'Instructions'];
                let endPos = ingredientsSection.length;

                for (const marker of endMarkers) {
                    const pos = ingredientsSection.indexOf(marker);
                    if (pos !== -1 && pos < endPos) {
                        endPos = pos;
                    }
                }

                const ingredientsList = ingredientsSection.substring(0, endPos);

                ingredients = ingredientsList.split('\n')
                    .filter(line => line.trim())
                    .map(line => {
                        const parts = line.trim().split(' - ');
                        // Clean ingredient name - remove any asterisks or stars
                        let ingredientName = parts[0]?.trim() || 'Ingredient';
                        ingredientName = ingredientName.replace(/\*+/g, '').trim();

                        return {
                            name: ingredientName,
                            quantity: parts[1]?.trim() || '100g'
                        };
                    });
            }

            // Ensure we have at least one ingredient
            if (ingredients.length === 0) {
                ingredients = [{ name: 'Main ingredient', quantity: '100g' }];
            }

            // Ensure we have valid calories and macros
            const calories = caloriesMatch ? parseInt(caloriesMatch[1]) :
                            (currentMealType === 'breakfast' ? 500 : 700);

            const protein = macrosMatch ? parseFloat(macrosMatch[1]) : Math.round(calories * 0.25 / 4);
            const carbs = macrosMatch ? parseFloat(macrosMatch[2]) : Math.round(calories * 0.5 / 4);
            const fat = macrosMatch ? parseFloat(macrosMatch[3]) : Math.round(calories * 0.25 / 9);

            meals.push({
                name: mealName,
                ingredients: ingredients,
                cost: costMatch ? parseFloat(costMatch[1]) : 5,
                calories: calories,
                macros: {
                    protein: protein,
                    carbs: carbs,
                    fat: fat
                },
                instructions: instructionsMatch ? instructionsMatch[1].trim() : 'Prepare ingredients according to your preference.',
                mealType: currentMealType,
                completed: false,
                user: userId,
                createdAt: new Date()
            });

            console.log(`Added meal: ${mealName}, Type: ${currentMealType}, Calories: ${calories}`);
        }
    }

    // If we couldn't parse any meals, try a different approach
    if (meals.length === 0) {
        console.log('First parsing approach failed, trying alternative method');

        // Try to find each meal type section
        for (const type of mealTypes) {
            // Look for both simple type and numbered types (e.g., "Lunch 1", "Lunch 2")
            const typeRegexes = [
                new RegExp(`${type}[:\\s]`, 'i'),
                new RegExp(`${type}\\s*\\d+[:\\s]`, 'i')
            ];

            for (const typeRegex of typeRegexes) {
                const typeMatch = response.match(typeRegex);

                if (typeMatch) {
                    const startIndex = typeMatch.index;
                    let endIndex = response.length;

                    // Find the next meal type or end of string
                    for (const nextType of mealTypes) {
                        if (nextType === type) continue;
                        const nextMatch = response.slice(startIndex + typeMatch[0].length).match(new RegExp(`${nextType}[:\\s]`, 'i'));
                        if (nextMatch) {
                            endIndex = startIndex + typeMatch[0].length + nextMatch.index;
                            break;
                        }
                    }

                    const section = response.slice(startIndex, endIndex);

                    // Extract meal details
                    const nameMatch = section.match(/Name:\s*([^\n]+)/i) ||
                                    section.match(new RegExp(`${type}[:\\s]\\s*([^\\n]+)`, 'i'));
                    const caloriesMatch = section.match(/Calories:\s*(\d+)/i) ||
                                        section.match(/(\d+)\s*calories/i);

                    if (nameMatch) {
                        const name = nameMatch[1].trim();
                        // Clean the meal name - remove any asterisks or stars
                        const cleanName = name.replace(/\*+/g, '').trim();
                        const calories = caloriesMatch ? parseInt(caloriesMatch[1]) :
                                        (type === 'breakfast' ? 500 : 700);

                        // Calculate macros based on calories
                        const protein = Math.round(calories * 0.25 / 4); // 25% protein
                        const carbs = Math.round(calories * 0.5 / 4);    // 50% carbs
                        const fat = Math.round(calories * 0.25 / 9);     // 25% fat

                        meals.push({
                            name: cleanName,
                            ingredients: [{ name: 'Main ingredient', quantity: '100g' }],
                            cost: type === 'breakfast' ? 5 : type === 'lunch' ? 8 : 10,
                            calories: calories,
                            macros: {
                                protein: protein,
                                carbs: carbs,
                                fat: fat
                            },
                            instructions: 'Prepare according to your preference.',
                            mealType: type,
                            completed: false,
                            user: userId,
                            createdAt: new Date()
                        });

                        console.log(`Added meal (alternative method): ${cleanName}, Type: ${type}, Calories: ${calories}`);
                    }
                }
            }
        }
    }

    // If we still couldn't parse any meals, create default ones
    if (meals.length === 0) {
        console.log('All parsing approaches failed, creating default meals');

        const totalCals = 2000; // Default if we can't determine

        // Breakfast - 25% of total calories
        const breakfastCals = Math.round(totalCals * 0.25);
        meals.push({
            name: 'Oatmeal with Fruits and Nuts',
            ingredients: [
                { name: 'Oats', quantity: '100g' },
                { name: 'Milk', quantity: '200ml' },
                { name: 'Banana', quantity: '1 medium' },
                { name: 'Almonds', quantity: '30g' },
                { name: 'Honey', quantity: '1 tbsp' }
            ],
            cost: 5,
            calories: breakfastCals,
            macros: {
                protein: Math.round(breakfastCals * 0.2 / 4), // 20% protein
                carbs: Math.round(breakfastCals * 0.6 / 4),   // 60% carbs
                fat: Math.round(breakfastCals * 0.2 / 9)      // 20% fat
            },
            instructions: 'Cook oats in milk, top with sliced banana, almonds, and a drizzle of honey.',
            mealType: 'breakfast',
            completed: false,
            user: userId,
            createdAt: new Date()
        });

        // Lunch - 35% of total calories
        const lunchCals = Math.round(totalCals * 0.35);
        meals.push({
            name: 'Grilled Chicken with Rice and Vegetables',
            ingredients: [
                { name: 'Chicken breast', quantity: '200g' },
                { name: 'Brown rice', quantity: '150g' },
                { name: 'Broccoli', quantity: '100g' },
                { name: 'Bell peppers', quantity: '100g' },
                { name: 'Olive oil', quantity: '15ml' }
            ],
            cost: 8,
            calories: lunchCals,
            macros: {
                protein: Math.round(lunchCals * 0.3 / 4),    // 30% protein
                carbs: Math.round(lunchCals * 0.45 / 4),     // 45% carbs
                fat: Math.round(lunchCals * 0.25 / 9)        // 25% fat
            },
            instructions: 'Grill chicken, cook rice, steam vegetables, and drizzle with olive oil.',
            mealType: 'lunch',
            completed: false,
            user: userId,
            createdAt: new Date()
        });

        // Dinner - 40% of total calories
        const dinnerCals = Math.round(totalCals * 0.4);
        meals.push({
            name: 'Baked Salmon with Quinoa and Roasted Vegetables',
            ingredients: [
                { name: 'Salmon fillet', quantity: '200g' },
                { name: 'Quinoa', quantity: '150g' },
                { name: 'Sweet potato', quantity: '200g' },
                { name: 'Asparagus', quantity: '100g' },
                { name: 'Lemon', quantity: '1/2' },
                { name: 'Olive oil', quantity: '15ml' }
            ],
            cost: 12,
            calories: dinnerCals,
            macros: {
                protein: Math.round(dinnerCals * 0.35 / 4),   // 35% protein
                carbs: Math.round(dinnerCals * 0.4 / 4),      // 40% carbs
                fat: Math.round(dinnerCals * 0.25 / 9)        // 25% fat
            },
            instructions: 'Bake salmon with lemon, cook quinoa, and roast sweet potatoes and asparagus with olive oil.',
            mealType: 'dinner',
            completed: false,
            user: userId,
            createdAt: new Date()
        });
    }

    // For high calorie diets (>2500), ensure we have at least 2 lunch meals
    const totalCalories = meals.reduce((sum, meal) => sum + meal.calories, 0);
    if (totalCalories > 2500) {
        const lunchMeals = meals.filter(m => m.mealType === 'lunch');

        // If we only have one lunch meal, duplicate it and adjust calories
        if (lunchMeals.length === 1) {
            console.log('High calorie diet detected but only one lunch meal found. Creating a second lunch meal.');

            const originalLunch = lunchMeals[0];
            const lunchCalories = originalLunch.calories;

            // Create a second lunch with a different name but similar properties
            // Since we're no longer using translations, we can simplify this
            const secondLunchName = `Alternativni ${originalLunch.name}`;

            const secondLunch = {
                ...originalLunch,
                name: secondLunchName,
                ingredients: [...originalLunch.ingredients],
                calories: lunchCalories,
                macros: {
                    protein: originalLunch.macros.protein,
                    carbs: originalLunch.macros.carbs,
                    fat: originalLunch.macros.fat
                }
            };

            // Add the second lunch meal
            meals.push(secondLunch);
            console.log(`Added second lunch meal: ${secondLunchName}, Calories: ${secondLunch.calories}`);
        }
    }

    console.log(`Parsed meals: ${meals.length} total, Breakfast: ${meals.filter(m => m.mealType === 'breakfast').length}, Lunch: ${meals.filter(m => m.mealType === 'lunch').length}, Dinner: ${meals.filter(m => m.mealType === 'dinner').length}`);

    // Verify each meal has all required fields for the Flutter app
    meals.forEach(meal => {
        // Ensure macros are numbers, not strings
        meal.macros.protein = Number(meal.macros.protein);
        meal.macros.carbs = Number(meal.macros.carbs);
        meal.macros.fat = Number(meal.macros.fat);

        // Ensure calories is a number
        meal.calories = Number(meal.calories);

        // Ensure at least one ingredient with quantity
        if (!meal.ingredients || meal.ingredients.length === 0) {
            meal.ingredients = [{ name: 'Main ingredient', quantity: '100g' }];
        }

        // Ensure instructions exist
        if (!meal.instructions) {
            meal.instructions = 'Prepare ingredients according to your preference.';
        }
    });

    return meals;
}


module.exports = router;