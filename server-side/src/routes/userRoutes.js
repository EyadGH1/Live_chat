import express from 'express';
import { createUser, loginUser, searchUserByExactUsername } from '../controllers/userController.js';

const router = express.Router();

router.post('/create', createUser);
router.post('/login', loginUser);
router.get('/search', searchUserByExactUsername);

export default router;