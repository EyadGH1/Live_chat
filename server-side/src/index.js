import express from 'express';
import http from 'http';
import { Server } from 'socket.io';
import { connectDB } from './db.js';
import chatRoutes from './routes/chatRoutes.js';
import { initializeSocket } from './socket.js';

const app = express();
const server = http.createServer(app);
const io = new Server(server);

connectDB();

app.use(express.json());

initializeSocket(io);

app.use('/api/chats', chatRoutes);


const PORT = 3000;

server.listen(PORT, () => {
  console.log(`Server listening on port ${PORT}`);
});