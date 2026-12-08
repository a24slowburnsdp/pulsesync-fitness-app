const mongoose = require('mongoose');

const fitnessGoalSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    clientId: { type: String, required: true },
    title: { type: String, required: true, trim: true },
    unit: { type: String, required: true, trim: true }, // km, workouts, minutes, etc.
    targetValue: { type: Number, required: true, min: 1 },
    currentValue: { type: Number, default: 0, min: 0 },
    isCompleted: { type: Boolean, default: false },
    deadline: { type: Date, default: null },
    updatedAt: { type: Date, required: true },
  },
  { timestamps: false }
);

fitnessGoalSchema.index({ userId: 1, clientId: 1 }, { unique: true });

module.exports = mongoose.model('FitnessGoal', fitnessGoalSchema);