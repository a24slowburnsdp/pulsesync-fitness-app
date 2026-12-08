const express = require('express');
const Workout = require('../models/Workout');
const auth = require('../middleware/auth');

const router = express.Router();

// Protect all workout routes with JWT auth
router.use(auth);

// GET /api/workouts - Fetch all workouts for logged in user
router.get('/', async (req, res) => {
  try {
    const workouts = await Workout.find({ userId: req.userId }).sort({ performedAt: -1 });
    res.status(200).json(workouts);
  } catch (err) {
    res.status(500).json({ message: 'Failed to fetch workouts.', error: err.message });
  }
});

// POST /api/workouts - Create a new workout
router.post('/', async (req, res) => {
  try {
    const {
      clientId,
      title,
      category,
      durationMinutes,
      caloriesBurned,
      intensity,
      exercises,
      notes,
      performedAt,
      updatedAt,
    } = req.body;

    if (!clientId || !title || !durationMinutes || !performedAt) {
      return res.status(400).json({
        message: 'clientId, title, durationMinutes, and performedAt are required.',
      });
    }

    // If this offline record was already synced in an earlier retry, return it cleanly
    const existing = await Workout.findOne({ userId: req.userId, clientId });
    if (existing) {
      return res.status(200).json(existing);
    }

    const workout = await Workout.create({
      userId: req.userId,
      clientId,
      title,
      category: category || 'Strength',
      durationMinutes,
      caloriesBurned: caloriesBurned ?? 0,
      intensity: intensity || 'Moderate',
      exercises: exercises || [],
      notes: notes || '',
      performedAt: new Date(performedAt),
      updatedAt: updatedAt ? new Date(updatedAt) : new Date(),
    });

    res.status(201).json(workout);
  } catch (err) {
    res.status(500).json({ message: 'Failed to create workout.', error: err.message });
  }
});

// PUT /api/workouts/:clientId - Update a workout
router.put('/:clientId', async (req, res) => {
  try {
    const { clientId } = req.params;
    const existing = await Workout.findOne({ userId: req.userId, clientId });

    if (!existing) {
      return res.status(404).json({ message: 'Workout not found.' });
    }

    const incomingUpdatedAt = req.body.updatedAt ? new Date(req.body.updatedAt) : new Date();

    // Conflict resolution: only overwrite if incoming change is newer or equal
    if (incomingUpdatedAt < existing.updatedAt) {
      return res.status(200).json(existing);
    }

    const fields = [
      'title',
      'category',
      'durationMinutes',
      'caloriesBurned',
      'intensity',
      'exercises',
      'notes',
    ];
    fields.forEach((field) => {
      if (req.body[field] !== undefined) {
        existing[field] = req.body[field];
      }
    });
    if (req.body.performedAt !== undefined) {
      existing.performedAt = new Date(req.body.performedAt);
    }
    existing.updatedAt = incomingUpdatedAt;

    const saved = await existing.save();
    res.status(200).json(saved);
  } catch (err) {
    res.status(500).json({ message: 'Failed to update workout.', error: err.message });
  }
});

// DELETE /api/workouts/:clientId - Delete a workout
router.delete('/:clientId', async (req, res) => {
  try {
    await Workout.findOneAndDelete({
      userId: req.userId,
      clientId: req.params.clientId,
    });
    // Return 200 even if already deleted so offline delete retries succeed cleanly
    res.status(200).json({ message: 'Workout deleted.' });
  } catch (err) {
    res.status(500).json({ message: 'Failed to delete workout.', error: err.message });
  }
});

module.exports = router;