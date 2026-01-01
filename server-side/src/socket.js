import { Message } from "./models/Message.js";
import { Chat } from "./models/Chat.js";

const roomDrafts = {};
const onlineUsers = new Set();

export const initializeSocket = (io) => {
    io.on('connection', (socket) => {
        console.log(`User connected: ${socket.id}`);

        const userId = socket.handshake.query.userId;
        if (userId) {
            onlineUsers.add(userId);
            socket.join(userId);
            console.log(`User ${userId} joined personal room`);
            broadcastStatus(io, userId, true);
        }

        socket.on('join_room', async (roomName) => {
            for (const room of socket.rooms) {
                if (room !== socket.id && room !== userId) {
                    socket.leave(room);
                    console.log(`User ${socket.id} left room ${room}`);
                }
            }

            socket.join(roomName);
            console.log(`User ${socket.id} joined room: ${roomName}`);
            
            if (roomDrafts[roomName]) {
                socket.emit('initial_typing_state', roomDrafts[roomName]);
            }

            const chat = await Chat.findById(roomName).lean();
            if (chat) {
                const presence = {};
                chat.members.forEach(m => {
                    presence[m.toString()] = onlineUsers.has(m.toString());
                });
                socket.emit('room_presence', presence);
            }

            socket.emit('room_joined', roomName);
        });

        socket.on('send_message', async (data) => {
            try {
                const { chatId, senderId, text, imageUrl } = data;

                const chat = await Chat.findById(chatId);
                const recipient = chat.members.find(m => m.toString() !== senderId);
                const isRecipientOnline = recipient ? onlineUsers.has(recipient.toString()) : false;
                const initialStatus = isRecipientOnline ? 'delivered' : 'sent';

                const newMessage = new Message({
                    chat: chatId,
                    sender: senderId,
                    text: text,
                    imageUrl: imageUrl,
                    status: initialStatus,
                    createdAt: new Date()
                });

                const savedMessage = await newMessage.save();

                const updatedChat = await Chat.findByIdAndUpdate(
                    chatId,
                    { lastMessage: savedMessage._id },
                    { new: true }
                ).populate('members');

                if (updatedChat) {
                    const payload = {
                        _id: savedMessage._id,
                        chatId: chatId,
                        sender: senderId,
                        text: savedMessage.text,
                        imageUrl: savedMessage.imageUrl,
                        status: savedMessage.status,
                        createdAt: savedMessage.createdAt
                    };

                    updatedChat.members.forEach(member => {
                        io.to(member._id.toString()).emit('receive_message_global', payload);
                    });
                }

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

    const activeTypers = new Set();

    socket.on('typing_update', async (data) => {
        const { room, sender, senderId, draft } = data;
        const typingKey = `${room}_${senderId}`;

        if (!roomDrafts[room]) roomDrafts[room] = {};
        
        if (draft.length > 0) {
            roomDrafts[room][senderId] = { sender, senderId, draft };
        } else {
            delete roomDrafts[room][senderId];
        }

        socket.to(room).emit('current_draft', {
            sender,
            senderId,
            draft,
        });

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
            if (userId) {
                onlineUsers.delete(userId);
                broadcastStatus(io, userId, false);
            }
            console.log(`User disconnected: ${socket.id}`);
        });
    });
};

async function broadcastStatus(io, userId, isOnline) {
    const userChats = await Chat.find({ members: userId }).lean();
    userChats.forEach(chat => {
        chat.members.forEach(memberId => {
            if (memberId.toString() !== userId) {
                io.to(memberId.toString()).emit('user_status_update', {
                    userId,
                    isOnline
                });
            }
        });
    });
}