import mongoose from 'mongoose';

const ChatSchema = new mongoose.Schema(
  {
    // Distinguishes between 1-on-1 and Groups
    isGroup: { type: Boolean, default: false },

    // The "Source of Truth" for membership
    members: [
      {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'User',
        required: true,
      },
    ],

    // Only used if isGroup is true
    name: { type: String, trim: true },
    joinCode: { type: String, unique: true, sparse: true },
    groupAdmin: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },

    // Reference for the Home Screen preview
    lastMessage: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Message',
    },
    isFavorite: { type: Boolean, default: false },
    isArchived: { type: Boolean, default: false },
  },
  { timestamps: true }
);

// This index makes it fast to check if a chat between two people already exists
ChatSchema.index({ members: 1, isGroup: 1 });

export const Chat = mongoose.model('Chat', ChatSchema);