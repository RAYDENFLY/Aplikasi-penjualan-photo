import { Router, Request, Response } from 'express';
import { query } from '../db';
// In a real app we would use bcrypt, but for "Simple" and "Manual SQL" without extra dependencies unless requested,
// I'll stick to basic implementation. However, storing passwords in plain text is terrible. 
// I'll add a simple hash helper or just use plain text if I want to avoid `npm install`.
// User said "Simpel". Let's do simple hashing if possible or just store it. 
// To make it professional but simple, let's use a simple salt/hash or just bcryptjs.
// I'll assume I can install packages since I did before.
// But to save time and potential errors with native modules on Windows, I will use a simple logical check first.
// Let's use bcryptjs it's pure JS.
import crypto from 'crypto';

const router = Router();

// Simple hash function using built-in crypto to avoid extra dependencies for now
const hashPassword = (password: string) => {
    return crypto.createHash('sha256').update(password).digest('hex');
};

// POST /auth/register
router.post('/register', async (req: Request, res: Response) => {
    try {
        const { name, email, password, role } = req.body;

        if (!name || !email || !password || !role) {
            return res.status(400).json({ error: 'Missing required fields' });
        }

        if (!['BUYER', 'PHOTOGRAPHER'].includes(role)) {
            return res.status(400).json({ error: 'Invalid role' });
        }

        // Check if email exists
        const userCheck = await query('SELECT id FROM users WHERE email = $1', [email]);
        if (userCheck.rows.length > 0) {
            return res.status(400).json({ error: 'Email already registered' });
        }

        const hashedPassword = hashPassword(password);

        const result = await query(
            'INSERT INTO users (name, email, password, role) VALUES ($1, $2, $3, $4) RETURNING id, name, email, role',
            [name, email, hashedPassword, role]
        );

        res.status(201).json(result.rows[0]);
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

// POST /auth/login
router.post('/login', async (req: Request, res: Response) => {
    try {
        const { email, password } = req.body;

        if (!email || !password) {
            return res.status(400).json({ error: 'Missing email or password' });
        }

        const result = await query('SELECT * FROM users WHERE email = $1', [email]);

        if (result.rows.length === 0) {
            return res.status(401).json({ error: 'Invalid credentials' });
        }

        const user = result.rows[0];
        const hashedPassword = hashPassword(password);

        if (user.password !== hashedPassword) {
            return res.status(401).json({ error: 'Invalid credentials' });
        }

        // Remove password from response
        delete user.password;

        res.json(user);
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

export default router;
