import { Message } from "./models/Message.js";
import { Chat } from "./models/Chat.js";

export const initializeSocket = (io) => {
    io.on('connection', (socket) => {
        console.log(`User connected: ${socket.id}`);

        const userId = socket.handshake.query.userId;
        if (userId) {
            socket.join(userId);
            console.log(`User ${userId} joined personal room`);
        }

        socket.on('join_room', (roomName) => {
            for (const room of socket.rooms) {
                if (room !== socket.id && room !== userId) {
                    socket.leave(room);
                    console.log(`User ${socket.id} left room ${room}`);
                }
            }

            socket.join(roomName);
            console.log(`User ${socket.id} joined room: ${roomName}`);
            socket.emit('room_joined', roomName);
        });

        socket.on('send_message', async (data) => {
            try {
                const { chatId, senderId, text } = data;

                const chat = await Chat.findById(chatId);
                const recipient = chat.members.find(m => m.toString() !== senderId);
                const isRecipientOnline = recipient ? io.sockets.adapter.rooms.has(recipient.toString()) : false;
                const initialStatus = isRecipientOnline ? 'delivered' : 'sent';

                // 1. Create and Save the Message
                const newMessage = new Message({
                    chat: chatId,    // Links to Chat Schema
                    sender: senderId, // Links to User Schema
                    text: text,
                    status: initialStatus,
                    createdAt: new Date()
                });

                const savedMessage = await newMessage.save();
                console.log("Message saved to DB:", savedMessage._id);

                // 2. Update the Chat document with the lastMessage ID
                const updatedChat = await Chat.findByIdAndUpdate(
                    chatId,
                    { lastMessage: savedMessage._id },
                    { new: true } // Returns the updated document
                ).populate('members');

                if (updatedChat) {
                    console.log("Chat updated with lastMessage");

                    const payload = {
                        _id: savedMessage._id,
                        chatId: chatId,
                        sender: senderId,
                        text: savedMessage.text,
                        status: savedMessage.status,
                        createdAt: savedMessage.createdAt
                    };

                    updatedChat.members.forEach(member => {
                        io.to(member._id.toString()).emit('receive_message_global', payload);
                    });
                }

                // Broadcast to the room
                io.to(chatId).emit('receive_message', {
                    _id: savedMessage._id,
                    chatId: chatId,
                    sender: savedMessage.sender,
                    text: savedMessage.text,
                    status: savedMessage.status,
                    createdAt: savedMessage.createdAt
                });

            } catch (err) {
                console.error("Error in send_message:", err.message);
            }
        });

    // A simple in-memory cache to prevent redundant DB hits
    const activeTypers = new Set();

    socket.on('typing_update', async (data) => {
        const { room, sender, senderId, draft } = data;
        const typingKey = `${room}_${senderId}`;
        // Broadcast the draft characters immediately to everyone in the room
        socket.to(room).emit('current_draft', {
            sender,
            senderId,
            draft,
        });
        // Only query DB and notify chat list if the "typing state" actually changed
        if (draft.length > 0 && !activeTypers.has(typingKey)) {
            activeTypers.add(typingKey);
            broadcastGlobalTyping(room, senderId, true);
        } else if (draft.length === 0 && activeTypers.has(typingKey)) {
            activeTypers.delete(typingKey);
            broadcastGlobalTyping(room, senderId, false);
        }
    });

async function broadcastGlobalTyping(room, senderId, isTyping) {
    const chat = await Chat.findById(room).lean(); 
    if (!chat) return;
    
    chat.members.forEach(memberId => {
        if (memberId.toString() !== senderId) {
            io.to(memberId.toString()).emit('user_typing_global', {
                chatId: room,
                isTyping
            });
        }
    });
}

        socket.on('mark_as_seen', async ({ chatId, userId }) => {
            try {
                await Message.updateMany(
                    { chat: chatId, sender: { $ne: userId }, status: { $ne: 'seen' } },
                    { $set: { status: 'seen' } }
                );

                io.to(chatId).emit('messages_seen_update', { chatId });
            } catch (err) {
                console.error(err);
            }
        });

        socket.on('delete_message', (data) => {
            const { chatId, messageId } = data;
            io.to(chatId).emit('message_deleted', { messageId });
        });

        socket.on('disconnect', () => {
            console.log(`User disconnected: ${socket.id}`);
        });
    });
};