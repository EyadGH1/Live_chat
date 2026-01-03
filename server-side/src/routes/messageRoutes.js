import express from 'express';
import multer from 'multer';
import { getMessagesPaginated, deleteMessage, uploadImage } from '../controllers/messageController.js';

const router = express.Router();

const storage = multer.memoryStorage();
const upload = multer({ storage });

router.get('/paginated/:chatId', getMessagesPaginated);
router.delete('/:messageId', deleteMessage);
router.post('/upload', upload.single('image'), uploadImage);

export default router;