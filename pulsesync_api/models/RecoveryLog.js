const mongoose = require('mongoose');

const recoveryLogSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    clientId: { type: String, required: true },
    dateKey: { type: String, required: true },
    sleepHours: { type: Number, required: true, min: 0, max: 24 },
    waterGlasses: { type: Number, required: true, min: 0, max: 30 },
    energyLevel: { type: Number, required: true, min: 1, max: 5 },
    sorenessLevel: { type: Number, required: true, min: 1, max: 5 },
    readinessScore: { type: Number, required: true, min: 0, max: 100 },
    notes: { type: String, default: '' },
    updatedAt: { type: Date, required: true },
  },
  { timestamps: false }
);

recoveryLogSchema.index({ userId: 1, clientId: 1 }, { unique: true });

module.exports = mongoose.model('RecoveryLog', recoveryLogSchema);