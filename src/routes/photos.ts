import { Router, Request, Response } from 'express';
import { query } from '../db';
import { Photo, User } from '../types';
import multer from 'multer';
import path from 'path';
import fs from 'fs';

const router = Router();

// Configure multer for photo uploads
const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        const uploadDir = 'uploads/';
        if (!fs.existsSync(uploadDir)) {
            fs.mkdirSync(uploadDir);
        }
        cb(null, uploadDir);
    },
    filename: (req, file, cb) => {
        const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
        cb(null, uniqueSuffix + path.extname(file.originalname));
    }
});

const upload = multer({
    storage: storage,
    limits: { fileSize: 5 * 1024 * 1024 }, // 5MB limit
    fileFilter: (req, file, cb) => {
        const filetypes = /jpeg|jpg|png|gif/;
        const mimetype = filetypes.test(file.mimetype);
        const extname = filetypes.test(path.extname(file.originalname).toLowerCase());

        if (mimetype && extname) {
            return cb(null, true);
        }
        cb(new Error('Only images are allowed'));
    }
});

// GET /photos - List all photos
router.get('/', async (req: Request, res: Response) => {
    try {
        const result = await query(
            `SELECT p.*, u.name as photographer_name 
             FROM photos p 
             JOIN users u ON p.photographer_id = u.id 
             WHERE p.is_deleted = FALSE 
             ORDER BY p.created_at DESC`
        );
        res.json(result.rows);
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

// GET /photos/:id - Detail photo (Already done)
// GET /photos/:id - Detail photo
router.get('/:id', async (req: Request, res: Response) => {
    try {
        const { id } = req.params;
        const userId = req.headers['x-user-id']; // Optional: Check ownership if user logged in

        let queryText = `
            SELECT p.*, u.name as photographer_name,
            CASE WHEN o.id IS NOT NULL THEN TRUE ELSE FALSE END as is_owned
            FROM photos p
            JOIN users u ON p.photographer_id = u.id
            LEFT JOIN orders o ON p.id = o.photo_id AND o.user_id = $2 AND o.status = 'PAID'
            WHERE p.id = $1 AND p.is_deleted = FALSE
        `;

        // If no user_id, param $2 needs to be null or handled. 
        // Postgres handles comparison with NULL safely in joins usually, 
        // but let's be explicit.
        const result = await query(queryText, [id, userId || null]);

        if (result.rows.length === 0) {
            return res.status(404).json({ error: 'Photo not found' });
        }

        res.json(result.rows[0]);
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

// POST /photos/upload - Upload photos with files (preview and original)
router.post('/upload', upload.fields([
    { name: 'preview', maxCount: 1 },
    { name: 'original', maxCount: 1 }
]), async (req: Request, res: Response) => {
    try {
        const { title, price, photographer_id } = req.body;
        const files = req.files as { [fieldname: string]: Express.Multer.File[] };

        // Validation
        if (!title || !price || !photographer_id) {
            return res.status(400).json({ 
                error: 'Missing required fields: title, price, photographer_id' 
            });
        }

        if (!files.preview || !files.original) {
            return res.status(400).json({
                error: 'Both preview and original images are required'
            });
        }

        // Check if photographer exists and has PHOTOGRAPHER role
        const userCheck = await query(
            'SELECT id, role FROM users WHERE id = $1',
            [photographer_id]
        );

        if (userCheck.rows.length === 0) {
            return res.status(404).json({ error: 'Photographer not found' });
        }

        if (userCheck.rows[0].role !== 'PHOTOGRAPHER') {
            return res.status(403).json({ error: 'User is not a photographer' });
        }

        // Get file URLs
        const previewUrl = `uploads/${files.preview[0].filename}`;
        const originalUrl = `uploads/${files.original[0].filename}`;

        // Insert photo into database
        const result = await query(
            `INSERT INTO photos (title, price, preview_url, original_url, photographer_id) 
             VALUES ($1, $2, $3, $4, $5) 
             RETURNING *`,
            [title, price, previewUrl, originalUrl, photographer_id]
        );

        res.status(201).json({
            message: 'Photo uploaded successfully',
            photo: result.rows[0]
        });
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

// POST /photos - Create new photo (for URL-based uploads)
router.post('/', async (req: Request, res: Response) => {
    try {
        const { title, price, preview_url, original_url, photographer_id } = req.body;

        // Validation
        if (!title || !price || !preview_url || !original_url || !photographer_id) {
            return res.status(400).json({ 
                error: 'Missing required fields: title, price, preview_url, original_url, photographer_id' 
            });
        }

        // Check if photographer exists and has PHOTOGRAPHER role
        const userCheck = await query(
            'SELECT id, role FROM users WHERE id = $1',
            [photographer_id]
        );

        if (userCheck.rows.length === 0) {
            return res.status(404).json({ error: 'Photographer not found' });
        }

        if (userCheck.rows[0].role !== 'PHOTOGRAPHER') {
            return res.status(403).json({ error: 'User is not a photographer' });
        }

        // Insert photo
        const result = await query(
            `INSERT INTO photos (title, price, preview_url, original_url, photographer_id) 
             VALUES ($1, $2, $3, $4, $5) 
             RETURNING *`,
            [title, price, preview_url, original_url, photographer_id]
        );

        res.status(201).json({
            message: 'Photo uploaded successfully',
            photo: result.rows[0]
        });
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

// GET /photos/user/:userId - List photos by specific photographer
router.get('/user/:userId', async (req: Request, res: Response) => {
    try {
        const { userId } = req.params;
        const result = await query(
            `SELECT p.*, u.name as photographer_name 
             FROM photos p 
             JOIN users u ON p.photographer_id = u.id 
             WHERE p.photographer_id = $1 AND p.is_deleted = FALSE 
             ORDER BY p.created_at DESC`,
            [userId]
        );
        res.json(result.rows);
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

// PUT /photos/:id - Update photo (Title/Price)
router.put('/:id', async (req: Request, res: Response) => {
    try {
        const { id } = req.params;
        const { title, price } = req.body;
        const userId = req.headers['x-user-id'];

        if (!userId) {
            return res.status(401).json({ error: 'Unauthorized' });
        }

        // Check ownership
        const photoCheck = await query('SELECT photographer_id FROM photos WHERE id = $1', [id]);
        if (photoCheck.rows.length === 0) {
            return res.status(404).json({ error: 'Photo not found' });
        }

        if (photoCheck.rows[0].photographer_id !== parseInt(userId as string)) {
            return res.status(403).json({ error: 'You do not have permission to edit this photo' });
        }

        if (!title || !price) {
            return res.status(400).json({ error: 'Missing title or price' });
        }

        const result = await query(
            'UPDATE photos SET title = $1, price = $2 WHERE id = $3 RETURNING *',
            [title, price, id]
        );

        res.json(result.rows[0]);
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

// DELETE /photos/:id - Soft Delete photo
router.delete('/:id', async (req: Request, res: Response) => {
    try {
        const { id } = req.params;
        const userId = req.headers['x-user-id'];

        if (!userId) {
            return res.status(401).json({ error: 'Unauthorized' });
        }

        // Check ownership
        const photoCheck = await query('SELECT photographer_id FROM photos WHERE id = $1', [id]);
        if (photoCheck.rows.length === 0) {
            return res.status(404).json({ error: 'Photo not found' });
        }

        if (photoCheck.rows[0].photographer_id !== parseInt(userId as string)) {
            return res.status(403).json({ error: 'You do not have permission to delete this photo' });
        }

        // SOFT DELETE: Update is_deleted flag instead of removing
        await query('UPDATE photos SET is_deleted = TRUE WHERE id = $1', [id]);
        res.json({ message: 'Photo deleted successfully' });
    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal Server Error' });
    }
});

export default router;
