import express from 'express';
import { 
  createChat, 
  getChatsByUserId, 
  joinGroup,
  deleteChat,
  updateChatStatus,
  startChatWithContact
} from '../controllers/chatController.js';

const router = express.Router();

router.post('/', createChat);
router.post('/start_chat', startChatWithContact);
router.post('/join_group', joinGroup);
router.get('/:userId', getChatsByUserId);
router.delete('/:chatId', deleteChat);
router.patch('/:chatId/status', updateChatStatus);

export default router;