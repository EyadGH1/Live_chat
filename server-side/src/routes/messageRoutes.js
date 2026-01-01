import express from 'express';
import multer from 'multer';
import { v2 as cloudinary } from 'cloudinary';
import { getMessagesPaginated, deleteMessage } from '../controllers/messageController.js';

const router = express.Router();

cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET
});

const storage = multer.memoryStorage();
const upload = multer({ storage });

router.get('/paginated/:chatId', getMessagesPaginated);
router.delete('/:messageId', deleteMessage);

router.post('/upload', upload.single('image'), (req, res) => {
  if (!req.file) return res.status(400).json({ error: 'No file uploaded' });

  cloudinary.uploader.upload_stream({ folder: 'chat_uploads' }, (error, result) => {
    if (error) return res.status(500).json({ error: 'Cloudinary upload failed' });

    res.status(200).json({ imageUrl: result.secure_url });
  }).end(req.file.buffer);
});

export default router;