import { Message } from "../models/Message.js";


// GET all messages for a specific chat
export const getAllMessages = async (req, res) => {
    try {
        const { chatId } = req.params;
        // Search the 'chat' field in the Message collection
        const messages = await Message.find({ chat: chatId }).sort({ createdAt: -1 });
        res.status(200).json(messages);
    } catch (error) {
        res.status(500).json({ error: "Failed to load messages" });
    }
};

export const getMessagesPaginated = async (req, res) => {
    try {
        const { chatId } = req.params;
        const limit = parseInt(req.query.limit) || 20;
        const { before } = req.query;

        const query = { chat: chatId };

        if (before) {
            query.createdAt = { $lt: new Date(before) };
        }

        const messages = await Message.find(query)
            .sort({ createdAt: -1 })
            .limit(limit);

        res.status(200).json(messages);
    } catch (error) {
        res.status(500).json({ error: "Failed to load messages" });
    }
};

export const deleteMessage = async (req, res) => {
    try {
        const { messageId } = req.params;
        await Message.findByIdAndDelete(messageId);
        res.status(200).json({ message: "Message deleted" });
    } catch (error) {
        res.status(500).json({ error: "Failed to delete message" });
    }
};
