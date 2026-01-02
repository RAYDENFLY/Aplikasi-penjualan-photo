import express, { Express, Request, Response } from 'express';
import dotenv from 'dotenv';
import cors from 'cors';
import photosRouter from './routes/photos';
import ordersRouter from './routes/orders';
import authRouter from './routes/auth';
import uploadRouter from './routes/upload';
import { query } from './db';
import path from 'path';

dotenv.config();

const app: Express = express();
const port = process.env.PORT || 3000;

app.use(cors());
app.use(express.json());

// Migration: Ensure 'is_deleted' column exists
(async () => {
    try {
        await query(`
            ALTER TABLE photos 
            ADD COLUMN IF NOT EXISTS is_deleted BOOLEAN DEFAULT FALSE
        `);
        console.log("Migration: 'is_deleted' column checked/added.");
    } catch (err) {
        console.error("Migration Failed:", err);
    }
})();

// Main Routes
app.use('/photos', photosRouter);
app.use('/auth', authRouter);
app.use('/upload', uploadRouter);
app.use('/uploads', express.static(path.join(__dirname, '../uploads')));
// Note: ordersRouter handles both /orders and /users/:id/orders
// Since we defined the paths in the router as '/orders' and '/users/:id/orders', we mount it at root '/'
app.use('/', ordersRouter);

// Simple health check
app.get('/', (req: Request, res: Response) => {
    res.send('Photo Marketplace API is running');
});

// Special endpoint to create a user (helper for testing since no auth)
app.post('/users', async (req: Request, res: Response) => {
    try {
        const { name, role } = req.body;
        if (!name || !role) {
            return res.status(400).json({ error: 'Name and role are required' });
        }
        if (!['BUYER', 'PHOTOGRAPHER'].includes(role)) {
            return res.status(400).json({ error: 'Role must be BUYER or PHOTOGRAPHER' });
        }
        const result = await query('INSERT INTO users (name, role) VALUES ($1, $2) RETURNING *', [name, role]);
        res.status(201).json(result.rows[0]);
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

// For Vercel, we might need to export the app. 
// If running locally, we listen.
if (process.env.NODE_ENV !== 'production' && !process.env.VERCEL) {
    app.listen(port, () => {
        console.log(`[server]: Server is running at http://localhost:${port}`);
    });
}

export default app;
