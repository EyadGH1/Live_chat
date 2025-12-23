import express from 'express';
import { 
  createChat, 
  getChatsByUserId, 
  joinGroup, 
  searchEverything, 
  getOrCreateDirectChat,
  deleteChat,
  updateChatStatus
} from '../controllers/chatController.js';

const router = express.Router();

router.get('/search', searchEverything); 
router.post('/direct', getOrCreateDirectChat); 
router.post('/', createChat);
router.post('/join_group', joinGroup);
router.get('/:id', getChatsByUserId);
router.delete('/:chatId', deleteChat);
router.patch('/:chatId/status', updateChatStatus);

export default router;