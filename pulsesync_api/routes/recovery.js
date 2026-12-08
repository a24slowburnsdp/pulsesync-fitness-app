const express = require('express');
const RecoveryLog = require('../models/RecoveryLog');
const auth = require('../middleware/auth');

const router = express.Router();

router.use(auth);

// GET /api/recovery - Fetch all recovery logs for logged in user
router.get('/', async (req, res) => {
  try {
    const logs = await RecoveryLog.find({ userId: req.userId }).sort({ dateKey: -1 });
    res.status(200).json(logs);
  } catch (err) {
    res.status(500).json({ message: 'Failed to fetch recovery logs.', error: err.message });
  }
});

// POST /api/recovery - Create a new recovery check in
router.post('/', async (req, res) => {
  try {
    const {
      clientId,
      dateKey,
      sleepHours,
      waterGlasses,
      energyLevel,
      sorenessLevel,
      readinessScore,
      notes,
      updatedAt,
    } = req.body;

    if (
      !clientId ||
      !dateKey ||
      sleepHours === undefined ||
      waterGlasses === undefined ||
      energyLevel === undefined ||
      sorenessLevel === undefined ||
      readinessScore === undefined
    ) {
      return res.status(400).json({ message: 'Missing required recovery log fields.' });
    }

    const existing = await RecoveryLog.findOne({ userId: req.userId, clientId });
    if (existing) {
      return res.status(200).json(existing);
    }

    const log = await RecoveryLog.create({
      userId: req.userId,
      clientId,
      dateKey,
      sleepHours,
      waterGlasses,
      energyLevel,
      sorenessLevel,
      readinessScore,
      notes: notes || '',
      updatedAt: updatedAt ? new Date(updatedAt) : new Date(),
    });

    res.status(201).json(log);
  } catch (err) {
    res.status(500).json({ message: 'Failed to create recovery log.', error: err.message });
  }
});

// PUT /api/recovery/:clientId - Update a recovery check-in
router.put('/:clientId', async (req, res) => {
  try {
    const existing = await RecoveryLog.findOne({
      userId: req.userId,
      clientId: req.params.clientId,
    });

    if (!existing) {
      return res.status(404).json({ message: 'Recovery log not found.' });
    }

    const incomingUpdatedAt = req.body.updatedAt ? new Date(req.body.updatedAt) : new Date();
    if (incomingUpdatedAt < existing.updatedAt) {
      return res.status(200).json(existing);
    }

    const fields = [
      'dateKey',
      'sleepHours',
      'waterGlasses',
      'energyLevel',
      'sorenessLevel',
      'readinessScore',
      'notes',
    ];
    fields.forEach((field) => {
      if (req.body[field] !== undefined) {
        existing[field] = req.body[field];
      }
    });
    existing.updatedAt = incomingUpdatedAt;

    const saved = await existing.save();
    res.status(200).json(saved);
  } catch (err) {
    res.status(500).json({ message: 'Failed to update recovery log.', error: err.message });
  }
});

// DELETE /api/recovery/:clientId - Delete a recovery check-in
router.delete('/:clientId', async (req, res) => {
  try {
    await RecoveryLog.findOneAndDelete({
      userId: req.userId,
      clientId: req.params.clientId,
    });
    res.status(200).json({ message: 'Recovery log deleted.' });
  } catch (err) {
    res.status(500).json({ message: 'Failed to delete recovery log.', error: err.message });
  }
});

module.exports = router;