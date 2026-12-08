const express = require('express');
const FitnessGoal = require('../models/FitnessGoal');
const auth = require('../middleware/auth');

const router = express.Router();

router.use(auth);

// GET /api/goals - Fetch all fitness goals for logged in user
router.get('/', async (req, res) => {
  try {
    const goals = await FitnessGoal.find({ userId: req.userId }).sort({ updatedAt: -1 });
    res.status(200).json(goals);
  } catch (err) {
    res.status(500).json({ message: 'Failed to fetch goals.', error: err.message });
  }
});

// POST /api/goals - Create a new fitness goal
router.post('/', async (req, res) => {
  try {
    const {
      clientId,
      title,
      unit,
      targetValue,
      currentValue,
      isCompleted,
      deadline,
      updatedAt,
    } = req.body;

    if (!clientId || !title || !unit || targetValue === undefined) {
      return res.status(400).json({
        message: 'clientId, title, unit, and targetValue are required.',
      });
    }

    const existing = await FitnessGoal.findOne({ userId: req.userId, clientId });
    if (existing) {
      return res.status(200).json(existing);
    }

    const goal = await FitnessGoal.create({
      userId: req.userId,
      clientId,
      title,
      unit,
      targetValue,
      currentValue: currentValue ?? 0,
      isCompleted: isCompleted ?? false,
      deadline: deadline ? new Date(deadline) : null,
      updatedAt: updatedAt ? new Date(updatedAt) : new Date(),
    });

    res.status(201).json(goal);
  } catch (err) {
    res.status(500).json({ message: 'Failed to create goal.', error: err.message });
  }
});

// PUT /api/goals/:clientId - Update a fitness goal
router.put('/:clientId', async (req, res) => {
  try {
    const existing = await FitnessGoal.findOne({
      userId: req.userId,
      clientId: req.params.clientId,
    });

    if (!existing) {
      return res.status(404).json({ message: 'Goal not found.' });
    }

    const incomingUpdatedAt = req.body.updatedAt ? new Date(req.body.updatedAt) : new Date();
    if (incomingUpdatedAt < existing.updatedAt) {
      return res.status(200).json(existing);
    }

    const fields = ['title', 'unit', 'targetValue', 'currentValue', 'isCompleted'];
    fields.forEach((field) => {
      if (req.body[field] !== undefined) {
        existing[field] = req.body[field];
      }
    });
    if (req.body.deadline !== undefined) {
      existing.deadline = req.body.deadline ? new Date(req.body.deadline) : null;
    }
    existing.updatedAt = incomingUpdatedAt;

    const saved = await existing.save();
    res.status(200).json(saved);
  } catch (err) {
    res.status(500).json({ message: 'Failed to update goal.', error: err.message });
  }
});

// DELETE /api/goals/:clientId - Delete a fitness goal
router.delete('/:clientId', async (req, res) => {
  try {
    await FitnessGoal.findOneAndDelete({
      userId: req.userId,
      clientId: req.params.clientId,
    });
    res.status(200).json({ message: 'Goal deleted.' });
  } catch (err) {
    res.status(500).json({ message: 'Failed to delete goal.', error: err.message });
  }
});

module.exports = router;