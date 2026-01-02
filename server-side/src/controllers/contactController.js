import mongoose from 'mongoose';
import { User } from '../models/User.js';
import { Contact } from '../models/Contact.js';

export const sendContactRequest = async (req, res) => {
  try {
    const senderId = req.body.senderId;
    const username = req.body.username;

    console.log(senderId, username);

    if (!username) {
      return res.status(400).json({ message: 'Username is required' });
    }

    //find target user
    const targetUser = await User.findOne({ username });
    if (!targetUser) {
      return res.status(404).json({ message: 'User not found' });
    }

    if (targetUser._id.equals(senderId)) {
      return res.status(400).json({ message: 'You cannot add yourself' });
    }

   //check existing relationship
    const existing = await Contact.findOne({
      userId: senderId,
      contactId: targetUser._id,
    });

    if (existing) {
      return res.status(400).json({
        message: `Contact already ${existing.status}`,
      });
    }

    //create contact records for sender and target user. 
    await Contact.insertMany([
      {
        userId: senderId,
        contactId: targetUser._id,
        status: 'pending',
        requester: senderId
      },
      {
        userId: targetUser._id,
        contactId: senderId,
        status: 'pending',
        requester: senderId
      },
    ]);

    return res.status(201).json({
      message: 'Contact request sent',
    });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
};

export const getRequests = async (req, res) => {
  try {
    const userId = req.params.userId;   

    const requests = await Contact.find({
      userId,
      status: 'pending',
      requester: {$ne: userId}
    })
      .populate('contactId', 'username email')
      .sort({ createdAt: -1 });

    return res.json(requests);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
};


export const respondToRequest = async (req, res) => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {  
    const { requesterId, receiverId, action } = req.body;
    console.log(requesterId, receiverId, action);

    if (!requesterId || !['accept', 'reject'].includes(action)) {
      return res.status(400).json({ message: 'Invalid parameters' });
    }

    // Find the contact document for this user
    const contactDoc = await Contact.findOne({
      userId: receiverId,
      contactId: requesterId,
      status: 'pending',
    }).session(session);

    if (!contactDoc) {
      return res.status(404).json({ message: 'Request not found' });
    }

    if (action === 'reject') {
      // Delete both directional documents
      await Contact.deleteMany({
        $or: [
          { userId: receiverId, contactId: requesterId },
          { userId: requesterId, contactId: receiverId },
        ],
      }).session(session);

      await session.commitTransaction();
      session.endSession();
      return res.json({ message: 'Contact request rejected' });
    }

    if (action === 'accept') {
      // Update both documents to accepted
      await Contact.updateMany(
        {
          $or: [
            { userId: receiverId, contactId: requesterId },
            { userId: requesterId, contactId: receiverId },
          ],
        },
        { status: 'accepted' }
      ).session(session);

      await session.commitTransaction();
      session.endSession();
      return res.json({ message: 'Contact request accepted'});
    }
  } catch (err) {
    await session.abortTransaction();
    session.endSession();
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
};

export const getContacts = async (req, res) => {
  try {
    const userId = req.params.userId;

    const contacts = await Contact.find({
      userId,
      status: 'accepted',
    })
      .populate('contactId', 'username email displayName profilePicture')
      .sort({ isFavorite: -1, updatedAt: -1 });

    return res.json(contacts);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
};

export const updateContactStatus = async (req, res) => {
  try {
    const { id } = req.params;
    const updateData = req.body;
    const updated = await Contact.findByIdAndUpdate(id, updateData, { new: true });
    res.json(updated);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};

export const deleteContact = async (req, res) => {
  try {
    const contactId = req.params.contactId;
    const userId = req.body.userId;

    const contact = await Contact.findOne({
      userId,
      contactId
    });

    if (!contact) {
      return res.status(404).json({ message: 'Contact not found' });
    }

    await Contact.deleteOne({
      userId: userId,
      contactId: contactId,
    });

    res.json({ message: 'Contact deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};
