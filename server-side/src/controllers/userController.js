import { User } from '../models/User.js';
import bcrypt from 'bcrypt';

export const createUser = async (req, res) => {
  try {
    
    const salt = await bcrypt.genSalt(10);
    
    
    const hashedPassword = await bcrypt.hash(req.body.password, salt);

    
    const user = await User.create({
      username: req.body.username,
      email: req.body.email,
      password: hashedPassword 
    });

    res.status(201).json(user);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
};

export const loginUser = async (req, res) => {
  try {
    const { identifier, password } = req.body; 

    const user = await User.findOne({
      $or: [
        { username: identifier },
        { email: identifier?.toLowerCase() } 
      ]
    });

    if (!user) {
      return res.status(404).json({ message: "User not found" });
    }

    const isMatch = await bcrypt.compare(password, user.password);

    if (!isMatch) {
      return res.status(400).json({ message: "Invalid password" });
    }

    res.status(200).json({
      message: "Login successful",
      user: {
        id: user._id,
        username: user.username,
        email: user.email
      }
    });

  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

export const searchUserByExactUsername = async (req, res) => {
  try {
    const { username } = req.query;
    if (!username) return res.status(400).json({ error: "Username query required" });

    const user = await User.findOne({ username }).select('username _id email');

    if (!user) {
      return res.status(404).json({ message: "User not found" });
    }

    res.status(200).json(user);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};