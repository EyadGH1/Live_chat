import mongoose from 'mongoose';

const MessageSchema = new mongoose.Schema({
    sender: { type: String, required: true },
    message: { type: String, required: true },
    room: { type: String, required: true },
    timestamp: { type: Date, default: Date.now }
});

export const Message = mongoose.model('Message', MessageSchema);
