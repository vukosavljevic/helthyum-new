const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const stripe = require('stripe')(process.env.STRIPE_SECRET_KEY);

// Keep Stripe route for backward compatibility
router.post('/create-payment-intent', auth, async (req, res) => {
    try {
        const { amount, currency, description, payment_type } = req.body;
        
        // Validate input
        if (!amount || !currency) {
            return res.status(400).json({ message: 'Amount and currency are required' });
        }
        
        // Create payment intent
        const paymentIntent = await stripe.paymentIntents.create({
            amount,
            currency,
            description: description || 'Nutrition App Premium Subscription',
            metadata: {
                userId: req.user.userId,
                paymentType: payment_type || 'premium_subscription'
            }
        });
        
        // Return client secret and payment intent ID
        res.json({
            clientSecret: paymentIntent.client_secret,
            id: paymentIntent.id
        });
    } catch (error) {
        console.error('Error creating payment intent:', error);
        res.status(500).json({ message: 'Error processing payment', error: error.message });
    }
});

// Create a payment for Google Pay or Apple Pay
router.post('/create-payment', auth, async (req, res) => {
    try {
        const { amount, currency, description, payment_type } = req.body;
        
        // Validate input
        if (!amount || !currency) {
            return res.status(400).json({ message: 'Amount and currency are required' });
        }
        
        // Return payment details (no need to create intent on server for Google Pay/Apple Pay)
        res.json({
            id: `payment_${Date.now()}`,
            amount,
            currency,
            description: description || 'Nutrition App Premium Subscription',
            status: 'pending',
            created: new Date().toISOString()
        });
    } catch (error) {
        console.error('Error creating payment:', error);
        res.status(500).json({ message: 'Error creating payment', error: error.message });
    }
});

// Process Google Pay payment - keep for backwards compatibility
router.post('/process-google-pay', auth, async (req, res) => {
    try {
        const { amount, currency, description, payment_type, duration, payment_data } = req.body;
        
        // Validate input
        if (!amount || !currency || !payment_data) {
            return res.status(400).json({ message: 'Amount, currency, and payment data are required' });
        }
        
        // In a production environment, you would process the Google Pay token with your payment processor
        // For now, we'll just simulate a successful payment
        
        // Create a payment record
        const paymentRecord = {
            id: `gp_${Date.now()}`,
            userId: req.user.userId,
            amount,
            currency,
            description: description || 'Nutrition App Premium Subscription',
            paymentType: payment_type || 'premium_subscription',
            duration,
            status: 'completed',
            paymentMethod: 'google_pay',
            created: new Date().toISOString()
        };
        
        // In a real implementation, you would save this record to your database
        
        // Return the payment record
        res.json(paymentRecord);
    } catch (error) {
        console.error('Error processing Google Pay payment:', error);
        res.status(500).json({ message: 'Error processing payment', error: error.message });
    }
});

// Process payment (Google Pay or Apple Pay)
router.post('/process-payment', auth, async (req, res) => {
    try {
        const { amount, currency, description, payment_type, payment_method, duration, payment_data } = req.body;
        
        // Validate input
        if (!amount || !currency || !payment_data) {
            return res.status(400).json({ message: 'Amount, currency, and payment data are required' });
        }
        
        // In a production environment, you would process the payment token with your payment processor
        // For now, we'll just simulate a successful payment
        
        // Create a payment record
        const paymentRecord = {
            id: `pay_${Date.now()}`,
            userId: req.user.userId,
            amount,
            currency,
            description: description || 'Nutrition App Premium Subscription',
            paymentType: payment_type || 'premium_subscription',
            paymentMethod: payment_method || 'unknown',
            duration,
            status: 'completed',
            created: new Date().toISOString()
        };
        
        // In a real implementation, you would save this record to your database
        
        // Return the payment record
        res.json(paymentRecord);
    } catch (error) {
        console.error('Error processing payment:', error);
        res.status(500).json({ message: 'Error processing payment', error: error.message });
    }
});

// Get payment intent status (keep for backward compatibility)
router.get('/payment-intent/:id', auth, async (req, res) => {
    try {
        const { id } = req.params;
        
        // Retrieve payment intent
        const paymentIntent = await stripe.paymentIntents.retrieve(id);
        
        // Check if this payment intent belongs to the authenticated user
        if (paymentIntent.metadata.userId !== req.user.userId) {
            return res.status(403).json({ message: 'Unauthorized' });
        }
        
        res.json(paymentIntent);
    } catch (error) {
        console.error('Error retrieving payment intent:', error);
        res.status(500).json({ message: 'Error retrieving payment', error: error.message });
    }
});

module.exports = router; 