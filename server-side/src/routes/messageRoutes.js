import express from 'express';
import { deleteMessage, getAllMessages, getMessagesPaginated } from '../controllers/messageController.js';

const router = express.Router();

// GET all messages for a specific chat
router.get('/:chatId', getAllMessages);
router.get('/paginated/:chatId', getMessagesPaginated);
router.delete('/:messageId', deleteMessage);

export default router;