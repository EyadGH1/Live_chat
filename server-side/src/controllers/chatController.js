import { Chat } from "../models/Chat.js";
import { Message } from "../models/Message.js";
import { User } from "../models/User.js";
import { ChatMember } from "../models/ChatMember.js";
import { Contact } from "../models/Contact.js";
import mongoose from "mongoose";

export const createChat = async (req, res) => {
  try {
    const { members, isGroup, name } = req.body;

    if (!members || members.length < 2)
      return res.status(400).json({ error: "At least 2 members required." });

    //Chat document
    const chat = await Chat.create({
      members,
      isGroup: isGroup || false,
      name: isGroup ? name : null
    });

    //  Create ChatMember entries for every member
    // This is what allows them to see the chat in their list
    const memberEntries = members.map((mId) => ({
      chatId: chat._id,
      userId: mId,
      isArchived: false,
      isFavorite: false,
    }));
    await ChatMember.insertMany(memberEntries);

    // Update the user documents
    await User.updateMany(
      { _id: { $in: members } },
      { $addToSet: { chats: chat._id } }
    );

    return res.status(201).json(chat);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Failed to create chat." });
  }
};

// Start or get existing chat with a contact
export const startChatWithContact = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const { userId, contactId } = req.body;

    // Verify they are contacts
    const contact = await Contact.findOne({
      userId,
      contactId,
      status: "accepted",
    }).session(session);

    if (!contact) {
      return res.status(403).json({ message: "Not in your contacts" });
    }

    // Check if chat already exists
    let dmChat = await Chat.findOne({
      isGroup: false,
      members: { $all: [userId, contactId], $size: 2 },
    }).session(session);

    if (!dmChat) {
      // Create new DM chat
      dmChat = await Chat.create(
        [
          {
            isGroup: false,
            members: [userId, contactId],
          },
        ],
        { session }
      );
      dmChat = dmChat[0];
    }

    // Ensure ChatMember documents exist (unarchive if needed)
    await ChatMember.bulkWrite(
      [
        {
          updateOne: {
            filter: { chatId: dmChat._id, userId },
            update: {
              $setOnInsert: { chatId: dmChat._id, userId },
              $set: { deletedAt: null, isArchived: false },
            },
            upsert: true,
          },
        },
        {
          updateOne: {
            filter: { chatId: dmChat._id, userId: contactId },
            update: {
              $setOnInsert: { chatId: dmChat._id, userId: contactId },
              $set: { deletedAt: null, isArchived: false },
            },
            upsert: true,
          },
        },
      ],
      { session }
    );

    await session.commitTransaction();
    session.endSession();

    return res.json({ chatId: dmChat._id });
  } catch (err) {
    await session.abortTransaction();
    session.endSession();
    console.error(err);
    return res.status(500).json({ message: "Server error" });
  }
};

export const getChatsByUserId = async (req, res) => {
  try {
    const userId = req.params.userId;
    const chatMembers = await ChatMember.find({ userId, deletedAt: null })
      .populate({
        path: "chatId",
        populate: [
          { path: "members", select: "username displayName profilePicture" },
          { path: "lastMessage", populate: { path: "sender", select: "username" } },
        ],
      })
      .sort({ isFavorite: -1, updatedAt: -1 });

    if (!chatMembers.length) return res.status(200).json([]);

    const formattedChats = chatMembers
      .filter((cm) => cm.chatId != null)
      .map((cm) => {
        const chat = cm.chatId;
        return {
          _id: chat._id,
          isGroup: chat.isGroup,
          profilePicture: chat.profilePicture,
          isFavorite: cm.isFavorite,
          isArchived: cm.isArchived,
          name: chat.isGroup
            ? chat.name
            : (function () {
              const partner = chat.members.find((m) => m._id.toString() !== userId);
              return (partner?.displayName && partner.displayName.trim() !== "")
                ? partner.displayName
                : (partner?.username || "Unknown");
            })(),
          members: chat.members,
          lastMessage: chat.lastMessage ? {
            _id: chat.lastMessage._id,
            text: chat.lastMessage.text,
            sender: chat.lastMessage.sender?.username || "System",
            createdAt: chat.lastMessage.createdAt,
          } : null,
          updatedAt: chat.updatedAt,
        };
      });

    return res.status(200).json(formattedChats);
  } catch (err) {
    res.status(500).json({ error: "Failed to fetch chats." });
  }
};

export const getSingleChat = async (req, res) => {
  try {
    const { chatId, userId } = req.params;

    if (!userId) {
      return res.status(400).json({ error: "userId is required" });
    }

    const chatMember = await ChatMember.findOne({
      userId,
      chatId,
      deletedAt: null
    })
      .populate({
        path: "chatId",
        populate: [
          { path: "members", select: "username displayName profilePicture" },
          { path: "lastMessage", populate: { path: "sender", select: "username" } },
        ],
      });

    // If no ChatMember found or chat doesn't exist
    if (!chatMember || !chatMember.chatId) {
      return res.status(404).json({ error: "Chat not found" });
    }

    const chat = chatMember.chatId;

    const formattedChat = {
      _id: chat._id,
      isGroup: chat.isGroup,
      profilePicture: chat.profilePicture,
      isFavorite: chatMember.isFavorite,
      isArchived: chatMember.isArchived,
      name: chat.isGroup
        ? chat.name
        : (function () {
          const partner = chat.members.find((m) => m._id.toString() !== userId);
          return (partner?.displayName && partner.displayName.trim() !== "")
            ? partner.displayName
            : (partner?.username || "Unknown");
        })(),
      members: chat.members,
      lastMessage: chat.lastMessage ? {
        _id: chat.lastMessage._id,
        text: chat.lastMessage.text,
        sender: chat.lastMessage.sender?.username || "System",
        createdAt: chat.lastMessage.createdAt,
      } : null,
      updatedAt: chat.updatedAt,
    };

    return res.status(200).json(formattedChat);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Failed to fetch chat" });
  }
};

export const updateChatStatus = async (req, res) => {
  try {
    const { chatId } = req.params;
    const { userId, ...updateData } = req.body;

    const updatedMember = await ChatMember.findOneAndUpdate(
      { chatId, userId },
      updateData,
      { new: true }
    );

    res.status(200).json(updatedMember);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

export const deleteChat = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const chatId = req.params.chatId;
    const userId = req.body.userId;

    const chatMember = await ChatMember.findOne({ chatId, userId }).session(
      session
    );

    if (!chatMember) {
      await session.abortTransaction();
      session.endSession();
      return res.status(404).json({ error: "Chat not found" });
    }

    await ChatMember.deleteOne({ chatId, userId }).session(session);

    // Check if there are any remaining ChatMembers for this chat
    const remainingMembers = await ChatMember.countDocuments({
      chatId,
    }).session(session);

    // If no members left, delete the entire chat and messages
    if (remainingMembers === 0) {
      await Message.deleteMany({ chat: chatId }).session(session);
      await Chat.findByIdAndDelete(chatId).session(session);
      await session.commitTransaction();
      session.endSession();
      return res.status(200).json({
        message: "Chat deleted permanently",
      });
    }

    await session.commitTransaction();
    session.endSession();
    return res.status(200).json({
      message: "Chat removed from your list",
    });
  } catch (err) {
    await session.abortTransaction();
    session.endSession();
    console.error(err);
    res.status(500).json({ error: "Failed to delete chat" });
  }
};

export const addGroupMembers = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();
  try {
    const { chatId } = req.params;
    const { newMemberIds } = req.body; // Array of user IDs to add

    // Update the Chat members array
    const chat = await Chat.findByIdAndUpdate(
      chatId,
      { $addToSet: { members: { $each: newMemberIds } } },
      { new: true, session }
    );

    if (!chat) throw new Error("Chat not found");

    // Create ChatMember entries so it appears in their Home Screen
    const memberEntries = newMemberIds.map((mId) => ({
      chatId,
      userId: mId,
      isArchived: false,
      isFavorite: false,
    }));
    await ChatMember.insertMany(memberEntries, { session });

    // Update User models
    await User.updateMany(
      { _id: { $in: newMemberIds } },
      { $addToSet: { chats: chatId } },
      { session }
    );

    await session.commitTransaction();

    await chat.populate([
      { path: 'members', select: 'username email displayName profilePicture' },
      { path: 'lastMessage' }
    ]);

    const io = req.app.get('socketio');

    io.to(chatId).emit('members_added', {
      chatId,
      newMembers: chat.members
    });

    res.status(200).json({ message: "Members added successfully", chat });
  } catch (err) {
    await session.abortTransaction();
    res.status(500).json({ error: err.message });
  } finally {
    session.endSession();
  }
};

// Leaving group logic
export const leaveGroup = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const { chatId } = req.params;
    const { userId } = req.body;

    // Find the chat and verify it's a group
    const chat = await Chat.findById(chatId).session(session);
    if (!chat) {
      await session.abortTransaction();
      session.endSession();
      return res.status(404).json({ error: "Chat not found" });
    }

    if (!chat.isGroup) {
      await session.abortTransaction();
      session.endSession();
      return res.status(400).json({ error: "Cannot leave a DM chat" });
    }

    // Check if user is a member
    if (!chat.members.includes(userId)) {
      await session.abortTransaction();
      session.endSession();
      return res.status(400).json({ error: "Not a member of this group" });
    }

    // Remove user from Chat.members
    chat.members = chat.members.filter((m) => m.toString() !== userId);

    // If group admin is leaving, assign new admin (first remaining member)
    if (chat.groupAdmin?.toString() === userId && chat.members.length > 0) {
      chat.groupAdmin = chat.members[0];
    }

    await chat.save({ session });

    // Remove ChatMember entry
    await ChatMember.deleteOne({ chatId, userId }).session(session);

    // Remove chat from User chats array
    await User.findByIdAndUpdate(
      userId,
      { $pull: { chats: chatId } },
      { session }
    );

    // If no members left, delete the entire chat and its messages
    if (chat.members.length === 0) {
      await Message.deleteMany({ chat: chatId }).session(session);
      await Chat.findByIdAndDelete(chatId).session(session);

      await session.commitTransaction();
      session.endSession();
      return res.status(200).json({
        message: "Group deleted (last member left)",
      });
    }

    await session.commitTransaction();
    session.endSession();

    const io = req.app.get('socketio');

    if (io) {
      io.to(chatId).emit('member_left', {
        chatId,
        userId
      });
    }

    return res.status(200).json({
      message: "Left group successfully",
      newAdmin: chat.groupAdmin,
    });
  } catch (err) {
    await session.abortTransaction();
    session.endSession();
    console.error("Leave group error:", err);
    res.status(500).json({ error: "Failed to leave group" });
  }
};

export const updateGroupInfo = async (req, res) => {
  try {
    const { chatId } = req.params;
    const { name, profilePicture } = req.body;

    const updateFields = {};
    if (name !== undefined && name !== null) updateFields.name = name;
    if (profilePicture !== undefined) updateFields.profilePicture = profilePicture;

    const updatedChat = await Chat.findByIdAndUpdate(
      chatId,
      { $set: updateFields },
      { new: true }
    ).populate('members', 'username displayName profilePicture');

    const io = req.app.get('io');
    if (io) io.emit('group_updated', updatedChat);

    res.json(updatedChat);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};
