const mongoose = require('mongoose');

const exerciseSchema = new mongoose.Schema(
  {
    name: { type: String, required: true },
    sets: { type: Number, default: 3 },
    reps: { type: Number, default: 10 },
    isCompleted: { type: Boolean, default: false },
  },
  { _id: false }
);

const workoutSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    clientId: { type: String, required: true },
    title: { type: String, required: true, trim: true },
    category: {
      type: String,
      enum: ['Strength', 'Cardio', 'Flexibility', 'HIIT', 'Recovery'],
      default: 'Strength',
    },
    durationMinutes: { type: Number, required: true, min: 1 },
    caloriesBurned: { type: Number, default: 0, min: 0 },
    intensity: {
      type: String,
      enum: ['Low', 'Moderate', 'High'],
      default: 'Moderate',
    },
    exercises: { type: [exerciseSchema], default: [] },
    notes: { type: String, default: '' },
    performedAt: { type: Date, required: true },
    updatedAt: { type: Date, required: true },
  },
  { timestamps: false }
);

// each user has unique clientId records for safe offline/online syncing
workoutSchema.index({ userId: 1, clientId: 1 }, { unique: true });

module.exports = mongoose.model('Workout', workoutSchema);