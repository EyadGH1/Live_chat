import { Message } from "./models/Message.js";
import { Chat } from "./models/Chat.js";

export const initializeSocket = (io) => {
    io.on('connection', (socket) => {
        console.log(`User connected: ${socket.id}`);

        socket.on('join_room', (roomName) => {
            for (const room of socket.rooms) {
                if (room !== socket.id) {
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

        // 1. Create and Save the Message
        const newMessage = new Message({
            chat: chatId,    // Links to Chat Schema
            sender: senderId, // Links to User Schema
            text: text,
            createdAt: new Date()
        });

        const savedMessage = await newMessage.save();
        console.log("✅ Message saved to DB:", savedMessage._id);

        // 2. Update the Chat document with the lastMessage ID
        const updatedChat = await Chat.findByIdAndUpdate(
            chatId, 
            { lastMessage: savedMessage._id },
            { new: true } // Returns the updated document
        );

        if (updatedChat) {
            console.log("✅ Chat updated with lastMessage");
        }

        // 3. Broadcast to the room
        io.to(chatId).emit('receive_message', {
            _id: savedMessage._id,
            sender: savedMessage.sender,
            text: savedMessage.text,
            createdAt: savedMessage.createdAt
        });

    } catch (err) {
        console.error("❌ Error in send_message:", err.message);
    }
});

        socket.on('typing_update', (data) => {
    const { room, sender, draft } = data;
    socket.to(room).emit('current_draft', {
        sender: sender,
        draft: draft,
    });
});
        socket.on('disconnect', () => {
            console.log(`User disconnected: ${socket.id}`);
        });
    });
};