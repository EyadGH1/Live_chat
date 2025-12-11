import express from 'express';
import { createChat, getChatsByUserId } from '../controllers/chatController.js';

const router = express.Router();

router.post('/', createChat);
router.get('/:id', getChatsByUserId);

export default router;