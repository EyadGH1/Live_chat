import { Chat } from '../models/Chat.js';
import { Message } from '../models/Message.js';
import { User } from '../models/User.js';
import crypto from 'crypto';

export const createChat = async (req, res) => {
  try {
    const { members, isGroup, name, joinCode } = req.body;

    // Validation Logic
    if (!members || members.length < 2) return res.status(400).json({ error: 'At least 2 members required.' });

    let finalJoinCode = isGroup && !joinCode ? crypto.randomBytes(3).toString('hex') : joinCode;

    //Create the Chat
    const chat = await Chat.create({
      members,
      isGroup: isGroup || false,
      name: isGroup ? name : null,
      joinCode: isGroup ? finalJoinCode : null
    });

    // Update the 'chats' array for ALL members
    await User.updateMany(
      { _id: { $in: members } },
      { $addToSet: { chats: chat._id } } // $addToSet avoids duplicates
    );

    return res.status(201).json(chat);
  } catch (err) {
    res.status(500).json({ error: 'Failed to create chat.' });
  }
};

export const getChatsByUserId = async (req, res) => {
  try {
    const userId = req.params.id;

    //Instead of searching all chats we fetch the user's specific list
    const user = await User.findById(userId).populate({
      path: 'chats',
      populate: [
        { path: 'members', select: 'username' },
        { path: 'lastMessage', populate: { path: 'sender', select: 'username' } }
      ]
    });

    if (!user) return res.status(404).json({ error: "User not found" });

    // Format the response for your Flutter ChatModel
    const formattedChats = user.chats.map(chat => ({
      _id: chat._id,
      isGroup: chat.isGroup,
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

export const joinGroup = async (req, res) => {
  try {
    const { userId, joinCode } = req.body;

    const group = await Chat.findOne({ joinCode });
    if (!group) return res.status(404).json({ error: "Group not found" });

    if (group.members.includes(userId)) return res.status(400).json({ error: "Already in group" });

    // Update Group Members
    group.members.push(userId);
    await group.save();

    //  Update User's personal chat list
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

      // Link new chat to both users
      await User.updateMany(
        { _id: { $in: [currentUserId, recipientId] } },
        { $addToSet: { chats: chat._id } }
      );
    }

    res.status(200).json(chat);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const searchEverything = async (req, res) => {
  try {
    const { query, currentUserId } = req.query;

    if (!query) return res.json([]);

    //Get the current user's active chat list to find exclusions
    const currentUser = await User.findById(currentUserId).populate('chats');
    if (!currentUser) return res.status(404).json({ error: "User not found" });

    // Extract IDs of people I'm already talking to
    const existingContactIds = [];
    const existingGroupIds = [];

    currentUser.chats.forEach(chat => {
      if (chat.isGroup) {
        existingGroupIds.push(chat._id.toString());
      } else {
        // For private chats, find the "other" person's ID
        const otherMember = chat.members.find(m => m.toString() !== currentUserId);
        if (otherMember) existingContactIds.push(otherMember.toString());
      }
    });

    // 2. Search for NEW Users
    //Yourself AND people you already have a chat with
    const users = await User.find({
      username: { $regex: query, $options: 'i' },
      _id: { $nin: [currentUserId, ...existingContactIds] } 
    }).select('username _id').limit(10);

    // Search for NEW Groups
    // Exclude Groups you are already a member of
    const groups = await Chat.find({
      isGroup: true,
      name: { $regex: query, $options: 'i' },
      _id: { $nin: existingGroupIds }
    }).limit(10);

    //Unified Response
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