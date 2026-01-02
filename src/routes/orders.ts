import { Router, Request, Response } from 'express';
import { query } from '../db';
import { Order } from '../types';

const router = Router();

// POST /orders - Buy photo
router.post('/orders', async (req: Request, res: Response) => {
    try {
        const { user_id, photo_id }: Order = req.body;

        if (!user_id || !photo_id) {
            return res.status(400).json({ error: 'Missing user_id or photo_id' });
        }

        // Verify photo exists and get owner
        const photoCheck = await query('SELECT id, price, photographer_id FROM photos WHERE id = $1', [photo_id]);
        if (photoCheck.rows.length === 0) {
            return res.status(404).json({ error: 'Photo not found' });
        }

        const photo = photoCheck.rows[0];

        // PREVENT SELF-PURCHASE
        if (photo.photographer_id === user_id) {
            return res.status(400).json({ error: 'You cannot buy your own photo' });
        }

        // PREVENT DUPLICATE PURCHASE
        const existingOrder = await query(
            "SELECT id FROM orders WHERE user_id = $1 AND photo_id = $2 AND status = 'PAID'",
            [user_id, photo_id]
        );

        if (existingOrder.rows.length > 0) {
            return res.status(400).json({ error: 'You have already purchased this photo' });
        }

        // Create order
        const result = await query(
            'INSERT INTO orders (user_id, photo_id, status) VALUES ($1, $2, $3) RETURNING *',
            [user_id, photo_id, 'PAID']
        );

        res.status(201).json(result.rows[0]);
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

// GET /users/:id/orders - List user orders (Purchases)
router.get('/users/:id/orders', async (req: Request, res: Response) => {
    try {
        const { id } = req.params;

        const result = await query(
            `SELECT o.id, o.status, o.created_at, p.id as photo_id, p.title, p.preview_url, p.original_url, p.price 
       FROM orders o 
       JOIN photos p ON o.photo_id = p.id 
       WHERE o.user_id = $1 
       ORDER BY o.created_at DESC`,
            [id]
        );

        res.json(result.rows);
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

// GET /users/:id/wallet - Get Total Earnings
router.get('/users/:id/wallet', async (req: Request, res: Response) => {
    try {
        const { id } = req.params;
        // Sum price of all photos sold by this photographer
        const result = await query(
            `SELECT COALESCE(SUM(p.price), 0) as balance 
             FROM orders o 
             JOIN photos p ON o.photo_id = p.id 
             WHERE p.photographer_id = $1 AND o.status = 'PAID'`,
            [id]
        );
        res.json(result.rows[0]);
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

// GET /users/:id/sales - Get Sales History
router.get('/users/:id/sales', async (req: Request, res: Response) => {
    try {
        const { id } = req.params;
        // List orders where the photo belongs to this photographer
        const result = await query(
            `SELECT o.id, o.created_at, p.title, p.price, u.name as buyer_name
             FROM orders o 
             JOIN photos p ON o.photo_id = p.id 
             JOIN users u ON o.user_id = u.id
             WHERE p.photographer_id = $1 AND o.status = 'PAID'
             ORDER BY o.created_at DESC`,
            [id]
        );
        res.json(result.rows);
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

export default router;
