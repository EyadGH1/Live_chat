import { Chat } from '../models/Chat.js';
import { Message } from '../models/Message.js';
import { User } from '../models/User.js';
import crypto from 'crypto';

export const createChat = async (req, res) => {
  try {
    const { members, isGroup, name, joinCode } = req.body;

    if (!members || members.length < 2) return res.status(400).json({ error: 'At least 2 members required.' });

    let finalJoinCode = isGroup && !joinCode ? crypto.randomBytes(3).toString('hex') : joinCode;

    const chat = await Chat.create({
      members,
      isGroup: isGroup || false,
      name: isGroup ? name : null,
      joinCode: isGroup ? finalJoinCode : null
    });

    await User.updateMany(
      { _id: { $in: members } },
      { $addToSet: { chats: chat._id } }
    );

    return res.status(201).json(chat);
  } catch (err) {
    res.status(500).json({ error: 'Failed to create chat.' });
  }
};

export const getChatsByUserId = async (req, res) => {
  try {
    const userId = req.params.id;
    const isArchivedQuery = req.query.archived === "true";

    const chats = await Chat.find({ 
      members: userId,
      isArchived: isArchivedQuery ? true : { $ne: true } 
    })
      .populate('members', 'username')
      .populate({
        path: 'lastMessage',
        populate: { path: 'sender', select: 'username' }
      })
      .sort({ isFavorite: -1, updatedAt: -1 });

    if (!chats) return res.status(404).json({ error: "No chats found" });

    const formattedChats = chats.map(chat => ({
      _id: chat._id,
      isGroup: chat.isGroup,
      isFavorite: chat.isFavorite || false,
      isArchived: chat.isArchived || false,
      name: chat.name,
      joinCode: chat.joinCode,
      members: chat.members,
      lastMessage: chat.lastMessage ? {
        _id: chat.lastMessage._id,
        text: chat.lastMessage.text,
        sender: chat.lastMessage.sender?.username || 'System',
        createdAt: chat.lastMessage.createdAt
      } : null,
      updatedAt: chat.updatedAt
    }));

    return res.status(200).json(formattedChats);
  } catch (err) {
    return res.status(500).json({ error: 'Failed to fetch chats.' });
  }
};

export const updateChatStatus = async (req, res) => {
  try {
    const { chatId } = req.params;
    const update = req.body;
    const updatedChat = await Chat.findByIdAndUpdate(chatId, update, { new: true });
    res.status(200).json(updatedChat);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

export const deleteChat = async (req, res) => {
  try {
    const { chatId } = req.params;
    const chat = await Chat.findById(chatId);
    if (!chat) return res.status(404).json({ error: "Chat not found" });

    await User.updateMany(
      { _id: { $in: chat.members } },
      { $pull: { chats: chatId } }
    );

    await Chat.findByIdAndDelete(chatId);
    res.status(200).json({ message: "Chat deleted" });
  } catch (err) {
    res.status(500).json({ error: "Failed to delete chat" });
  }
};

export const joinGroup = async (req, res) => {
  try {
    const { userId, joinCode } = req.body;

    const group = await Chat.findOne({ joinCode });
    if (!group) return res.status(404).json({ error: "Group not found" });

    if (group.members.includes(userId)) return res.status(400).json({ error: "Already in group" });

    group.members.push(userId);
    await group.save();

    await User.findByIdAndUpdate(userId, { $addToSet: { chats: group._id } });

    res.status(200).json({ message: `Joined ${group.name}` });
  } catch (err) {
    res.status(500).json({ error: "Failed to join group" });
  }
};

export const getOrCreateDirectChat = async (req, res) => {
  try {
    const { currentUserId, recipientId } = req.body;

    let chat = await Chat.findOne({
      isGroup: false,
      members: { $all: [currentUserId, recipientId], $size: 2 }
    });

    if (!chat) {
      chat = await Chat.create({
        isGroup: false,
        members: [currentUserId, recipientId],
      });
    }

    await User.updateMany(
      { _id: { $in: [currentUserId, recipientId] } },
      { $addToSet: { chats: chat._id } }
    );

    res.status(200).json(chat);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const searchEverything = async (req, res) => {
  try {
    const { query, currentUserId } = req.query;

    if (!query) return res.json([]);

    const currentUser = await User.findById(currentUserId).populate('chats');
    if (!currentUser) return res.status(404).json({ error: "User not found" });

    const existingContactIds = [];
    const existingGroupIds = [];

    currentUser.chats.forEach(chat => {
      if (chat.isGroup) {
        existingGroupIds.push(chat._id.toString());
      } else {
        const otherMember = chat.members.find(m => m.toString() !== currentUserId);
        if (otherMember) existingContactIds.push(otherMember.toString());
      }
    });

    const users = await User.find({
      username: { $regex: query, $options: 'i' },
      _id: { $nin: [currentUserId, ...existingContactIds] } 
    }).select('username _id').limit(10);

    const groups = await Chat.find({
      isGroup: true,
      name: { $regex: query, $options: 'i' },
      _id: { $nin: existingGroupIds }
    }).limit(10);

    const results = [
      ...users.map(u => ({ id: u._id, name: u.username, type: 'user' })),
      ...groups.map(g => ({ id: g._id, name: g.name, type: 'group', joinCode: g.joinCode }))
    ];

    res.status(200).json(results);
  } catch (error) {
    console.error('Search Error:', error);
    res.status(500).json({ message: error.message });
  }
};