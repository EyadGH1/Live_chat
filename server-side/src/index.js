import express from 'express';
import http from 'http';
import { Server } from 'socket.io';
import { connectDB } from './db.js';
import chatRoutes from './routes/chatRoutes.js';
import { initializeSocket } from './socket.js';
import userRoutes from './routes/userRoutes.js';
import dotenv from 'dotenv';
import cors from 'cors';      //Import cors
import morgan from 'morgan';  //Import morgan for logging

dotenv.config();

const app = express();
const server = http.createServer(app);

// Update Socket.io to allow connections from anywhere (good for dev)
const io = new Server(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST"]
  }
});

console.log("Loaded URI:", process.env.MONGO_URI);

connectDB();

//MIDDLEWARE
app.use(cors());              // Allow cross-origin requests
app.use(morgan('dev'));       //  Logs requests to the console
app.use(express.json());

initializeSocket(io);

//ROUTES
app.use('/api/chats', chatRoutes);
app.use('/users', userRoutes);

const PORT = 3000;

// Listen on '0.0.0.0' to allow access from physical devices on your network
server.listen(PORT, '0.0.0.0', () => {
  console.log(`Server listening on port ${PORT}`);
});