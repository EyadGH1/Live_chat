import express from 'express';
import http from 'http';
import { Server } from 'socket.io';
import { connectDB } from './db.js';
import { Message } from './models/Message.js';


const app = express();
const server = http.createServer(app);
const io = new Server(server);

const PORT = 3000;

connectDB();

// SOCKET.IO LOGIC 
io.on('connection', (socket) => {
  console.log(`User connected: ${socket.id}`);

  // 1. ROOM JOINING
  socket.on('join_room', (roomName) => {
    // Leave any previous rooms before joining a new one
    for (const room of socket.rooms) {
        if (room !== socket.id) {
            socket.leave(room);
            console.log(`User ${socket.id} left room ${room}`);
        }
    }
    
    // Join the specified room
    socket.join(roomName);
    console.log(`User ${socket.id} joined room: ${roomName}`);
    
    // Optional: Notify the user they have joined
    socket.emit('room_joined', roomName);
  });

  // 2. MESSAGE SENDING (and 3. ROOM BROADCASTING)
  socket.on('send_message', (data) => {
    const { room, sender, message } = data;
    
    // Validate that the user is actually in the room they claim to send to
    if (socket.rooms.has(room)) {
      console.log(`[${room}] ${sender}: ${message}`);

      // Emit the message to all clients *in that room*, including the sender
      io.to(room).emit('receive_message', {
        sender: sender,
        message: message,
        room: room,
        timestamp: new Date().toLocaleTimeString()
      });
    } else {
      console.warn(`User ${socket.id} tried to send a message to room ${room} without joining it.`);
      socket.emit('error_message', 'You must join the room before sending a message.');
    }
  });

  //  LIVE TYPING LOGIC 
  socket.on('typing_update', (data) => {
    const { room, sender, draft } = data;
    console.log(`[${room}] ${sender} is typing: ${draft}`);    
    if (socket.rooms.has(room)) {

      socket.to(room).emit('current_draft', {
        sender: sender,
        draft: draft,
      });
    }
  });
  

  // 4. DISCONNECTION
  socket.on('disconnect', () => {
    console.log(`User disconnected: ${socket.id}`);
  });
});

// --Serve a basic index page (for testing the socket connection in a browser) ---
app.get('/test-save-db', (req, res) => {
  const message = new Message({
    text: "Hello",
    author: "Arturo",
    room: "general"
  });

  message.save();
  res.send("Message saved")
});

server.listen(PORT, () => {
  console.log(`Server listening on port ${PORT}`);
});