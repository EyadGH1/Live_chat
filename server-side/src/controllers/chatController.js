import { Chat } from '../models/Chat.js';
import { Message } from '../models/Message.js';
import { User } from '../models/User.js';
import crypto from 'crypto';

export const createChat = async (req, res) => {
  try {
    const { members, isGroup, name, joinCode } = req.body;

    if (!members || members.length < 2) {
      return res.status(400).json({ error: 'A chat must have at least 2 members.' });
    }

    if (isGroup && !name) {
      return res.status(400).json({ error: 'Group chats require a name.' });
    }

    // join code if creating a group
    let finalJoinCode = joinCode;
    if (isGroup && !joinCode) {
      finalJoinCode = crypto.randomBytes(3).toString('hex');
    }

    const chat = await Chat.create({
      members,
      isGroup: isGroup || false,
      name: isGroup ? name : null,
      joinCode: isGroup ? finalJoinCode : null
    });

    return res.status(201).json(chat);

  } catch (err) {
    console.error('Error creating chat:', err);
    res.status(500).json({ error: 'Failed to create chat.' });
  }
};

export const getChatsByUserId = async (req, res) => {
  try {
    const userId = req.params.id;

    const chats = await Chat.find({ members: userId })
      .populate('members', 'username')  //only populate username
      .sort({ updatedAt: -1 });        //latest updated first

    //Includes the last message for each chat
    const chatsWithLastMessage = await Promise.all(
      chats.map(async (chat) => {
        const lastMessage = await Message.findOne({ chat: chat._id })
          .sort({ createdAt: -1 })
          .populate('sender', 'username');

        return {
          _id: chat._id,
          isGroup: chat.isGroup,
          name: chat.name,
          joinCode: chat.joinCode,
          members: chat.members,
          lastMessage: lastMessage
            ? {
                _id: lastMessage._id,
                text: lastMessage.text,
                sender: lastMessage.sender?.username ?? 'Unknown user',
                createdAt: lastMessage.createdAt
              }
            : null, // if no messages yet
          updatedAt: chat.updatedAt
        };
      })
    );

    return res.status(200).json(chatsWithLastMessage);

  } catch (err) {
    console.error('Error getting chats by userId:', err);
    return res.status(500).json({ error: 'Failed to fetch chats.' });
  }
};

export const joinGroup = async(req, res) => {
  try{
    const userId = req.body.userId;
    const joinCode = req.body.joinCode;
    
    const user = await User.findById(userId);
    if(!user){
      return res.status(400).json({error: "User not found"});
    }

    const group = await Chat.findOne({joinCode});
    if(!group){
      return res.status(400).json({error: "Group not found"});
    }

    console.log(group)

    if(group.members.includes(userId)){
      return res.status(400).json({error: "User already in this group"});
    }

    group.members.push(userId);
    await group.save();

    return res.status(200).json({
      message: `Successfully joined group ${group.name}`
    })
  }catch(err){
    console.error('Error joining group: ', err);
    res.status(500).json({error: "Failed to join group"});
  }
};

