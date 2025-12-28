import express from 'express';
import http from 'http';
import { Server } from 'socket.io';
import { connectDB } from './db.js';
import { initializeSocket } from './socket.js';
import dotenv from 'dotenv';
import cors from 'cors';      
import morgan from 'morgan';  

import chatRoutes from './routes/chatRoutes.js';
import userRoutes from './routes/userRoutes.js';
import messageRoutes from './routes/messageRoutes.js';
import contactRoutes from './routes/contactRoutes.js';

dotenv.config();

const app = express();
const server = http.createServer(app);

const io = new Server(server, {
  cors: {
    // Dynamic origin handler to support Chrome, Emulators, and Physical Devices
    origin: (origin, callback) => {
      // Allow requests with no origin (like mobile apps/curl) or any origin (Chrome)
      if (!origin || origin) {
        callback(null, true);
      } else {
        callback(new Error('Not allowed by CORS'));
      }
    },
    methods: ["GET", "POST"],
    credentials: true
  },
  // Keeps connection stable across Flutter platforms
  transports: ['websocket', 'polling'] 
});

console.log("Loaded URI:", process.env.MONGO_URI);

connectDB();

// MIDDLEWARE
app.use(cors({
  origin: true, // Dynamically allow any origin
  credentials: true,
}));
app.use(morgan('dev')); 
app.use(express.json());

// Pass the io
initializeSocket(io);

// ROUTES
app.use('/chats', chatRoutes);
app.use('/users', userRoutes);
app.use('/messages', messageRoutes);
app.use('/contacts', contactRoutes);

const PORT = 3000;

// mmake the server visable on all local networks
server.listen(PORT, '0.0.0.0', () => {
  console.log(`Server listening on port ${PORT}`);
  console.log(`Access locally: http://localhost:${PORT}`);
  console.log(`Access on network: http://YOUR_PC_IP:${PORT}`);
});