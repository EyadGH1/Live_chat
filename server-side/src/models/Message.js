import mongoose from 'mongoose';

const MessageSchema = new mongoose.Schema({
  chat: {
    type: mongoose.Schema.Types.ObjectId, //will store the chat id
    ref: 'Chat',
    required: true
  },

  sender: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true
  },

  text: { type: String, required: true },

}, { timestamps: true });


export const Message = mongoose.model('Message', MessageSchema);
