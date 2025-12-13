import express from 'express';
import { createChat, getChatsByUserId, joinGroup } from '../controllers/chatController.js';

const router = express.Router();

router.post('/', createChat);
router.post('/join_group', joinGroup);
router.get('/:id', getChatsByUserId);


export default router;