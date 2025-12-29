import express from 'express';
import { deleteMessage, getMessagesPaginated } from '../controllers/messageController.js';

const router = express.Router();

router.get('/paginated/:chatId', getMessagesPaginated);
router.delete('/:messageId', deleteMessage);

export default router;