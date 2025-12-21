import express from 'express';
import { Message } from '../models/Message.js';

const router = express.Router();

// GET all messages for a specific chat
router.get('/:chatId', async (req, res) => {
    try {
        const { chatId } = req.params;
        // Search the 'chat' field in the Message collection
        const messages = await Message.find({ chat: chatId }).sort({ createdAt: -1 });
        res.status(200).json(messages);
    } catch (error) {
        res.status(500).json({ error: "Failed to load messages" });
    }
});

export default router;