import mongoose from 'mongoose';

const ChatSchema = new mongoose.Schema({
  isGroup: { type: Boolean, default: false },

  members: [
    { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true }
  ],

  //only for groups
  name: { type: String },
  joinCode: { type: String },

}, { timestamps: true });

export const Chat = mongoose.model('Chat', ChatSchema);
