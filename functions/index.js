const {onCall, HttpsError} = require("firebase-functions/v2/https");

exports.checkWeeklyGoal = onCall((request) => {
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please sign in first."
    );
  }

  const goal = request.data?.goal;
  const completedDays = request.data?.completedDays;

  if (!Number.isInteger(goal) || goal < 1 || goal > 7) {
    throw new HttpsError(
      "invalid-argument",
      "The weekly goal must be between 1 and 7."
    );
  }

  if (
    !Number.isInteger(completedDays) ||
    completedDays < 0 ||
    completedDays > 7
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Invalid number of completed days."
    );
  }

  const percentage = Math.min(
    100,
    Math.round((completedDays / goal) * 100)
  );

  const remaining = Math.max(0, goal - completedDays);

  let message;

  if (completedDays >= goal) {
    message = "You reached your weekly goal!";
  } else if (remaining === 1) {
    message = "One more day to reach your goal.";
  } else {
    message = `${remaining} more days to reach your goal.`;
  }

  return {
    goal: goal,
    completedDays: completedDays,
    percentage: percentage,
    remaining: remaining,
    message: message
  };
});