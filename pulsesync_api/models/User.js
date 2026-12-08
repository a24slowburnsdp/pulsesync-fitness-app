const mongoose = require('mongoose');

const userSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    email: { type: String, required: true, unique: true, lowercase: true, trim: true },
    password: { type: String, required: true },
    dailyWaterTarget: { type: Number, default: 8 },
    dailySleepTarget: { type: Number, default: 8 },
    weeklyWorkoutTarget: { type: Number, default: 4 },
  },
  { timestamps: true }
);

module.exports = mongoose.model('User', userSchema);