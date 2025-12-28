import express from 'express';
import { getContacts, getRequests, respondToRequest, sendContactRequest } from '../controllers/contactController.js';

const router = express.Router();

router.post('/request', sendContactRequest);
router.get('/requests/:userId', getRequests);
router.post('/respond', respondToRequest);
router.get('/get_contacts/:userId', getContacts);

export default router;