# Mental Zen

## About the Project

Mental Zen is a mobile app that helps users keep track of their moods and reflect on their daily experiences. Users can write journal entries, look at their mood history, set reminders, and view reflection prompts based on their moods.

I wanted to create an app that makes journaling easier and helps people build healthier daily habits. The app is not meant to diagnose mental health conditions or replace professional help.

## Developer

Brandon Walker

I completed the project individually after no longer having a teammate.

## Features

- Create an account and log in.
- Create, edit, and delete journal entries.
- Save unfinished journal entries as drafts.
- Select moods and view mood trends.
- Track weekly journal goals.
- Receive daily journal reminders.
- Set quiet hours for reminders.
- Receive reflection prompts based on mood history.
- Enable or disable personalized reflections.
- View wellness resources.
- Keep journal entries private between accounts.

## Technologies Used

- Flutter
- Dart
- Firebase
- Android Studio Emulator
- Visual Studio Code
- GitHub

## Firebase Services

| Service | How I used it |
|---|---|
| Authentication | Account creation and login |
| Cloud Firestore | Saving journal entries and user information |
| Cloud Storage | Storing wellness resources |
| Cloud Functions | Checking weekly journal goals |
| Cloud Messaging | Sending push notifications |
| Remote Config | Changing journal prompts without updating the app |
| Analytics | Tracking app activity and journal saves |
| Crashlytics | Reporting app errors and crashes |

Cloud Functions and Cloud Storage were tested using the Firebase Emulator Suite.

## Reflection Feature

The app uses mood history to provide personalized reflection prompts. When there is not enough mood history, the app displays a general reflection prompt instead. Users can also turn off personalization in their settings.

The reflection feature is based on mood patterns and rules rather than a trained AI model. It does not provide medical advice or diagnose users.

## Privacy and Security

Users must sign in before accessing their private journal entries. Firestore security rules are used to restrict access to user data. Drafts and reminder settings are also stored locally using secure storage.

## How to Run the Project

Make sure Flutter, Firebase CLI, and an Android emulator are installed.

Download the project:

```bash
git clone https://github.com/simplyxpired/mental-zen.git
cd mental-zen
```

Install the dependencies:

```bash
flutter pub get
```

Start the Firebase emulators:

```bash
firebase emulators:start
```

Open another terminal and run:

```bash
flutter run
```

A matching Firebase project configuration is needed for cloud-connected services.

## Testing

I tested the main features of the app using an Android emulator and Flutter automated tests.

The project passed all 14 automated tests, and Flutter Analyze reported no issues during testing.

## AI Usage

I used ChatGPT to help me with some of the harder parts of this project because I ended up completing it without a teammate. AI helped me with Firebase integration, notification setup, debugging, writing tests, and fixing errors that I had trouble understanding.

I also used AI to help explain parts of the code and find solutions when the app was not working correctly. I ran the code and tested the features on my emulator to check whether the changes worked.

## Challenges

One of my biggest challenges was connecting all the Firebase services and getting them to work together. I also had problems with notification registration and building the release APK.

Since I was working individually, managing the different parts of the project was another challenge.

## Future Improvements

If I had more time, I would improve the reflection system, add more mood tracking options, improve journal conflict recovery, and add more customization to the app.

## GitHub Repository

https://github.com/simplyxpired/mental-zen