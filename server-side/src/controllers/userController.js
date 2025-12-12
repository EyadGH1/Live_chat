import { User } from '../models/User.js';
import bcrypt from 'bcrypt';

//CREATE USER (with Hashing)
export const createUser = async (req, res) => {
  try {
    // 1. Generate a salt
    const salt = await bcrypt.genSalt(10);
    
    // 2. Hash the password with the salt
    const hashedPassword = await bcrypt.hash(req.body.password, salt);

    // 3. Create user with the hashed password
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

//LOGIN USER (with Comparison)
export const loginUser = async (req, res) => {
  try {
    const { username, password } = req.body;

    // 1. Find user by username
    const user = await User.findOne({ username });

    if (!user) {
      return res.status(404).json({ message: "User not found" });
    }

    // 2. Compare the plain text password with the hashed password in DB
    const isMatch = await bcrypt.compare(password, user.password);

    if (!isMatch) {
      return res.status(400).json({ message: "Invalid password" });
    }

    // 3. Login success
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