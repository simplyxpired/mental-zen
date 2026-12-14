# Mental Zen Test Results

Tester: Brandon Walker

Test Date: December 13, 2026

Testing Environment: Android Emulator

## Automated Testing

Commands used:

```bash
flutter analyze
flutter test
```

Results:

- Flutter Analyze: No issues found
- Total automated tests: 14
- Passed: 14
- Failed: 0

## Manual Testing

| Test | Expected Result | Result |
|---|---|---|
| User login | User can access their account | Pass |
| Invalid login | Error message is displayed | Pass |
| Create journal | Entry is saved | Pass |
| Edit journal | Changes are saved | Pass |
| Delete journal | Entry is removed | Pass |
| Save draft | Unfinished entry is preserved | Pass |
| Mood history | Mood information is displayed | Pass |
| Weekly goal | Cloud Function executes | Pass |
| Empty history | Empty journal screen is displayed | Pass |
| Journal reminders | Scheduled notification appears | Pass |
| Wellness resources | Resource is available | Pass |
| Insufficient mood data | General reflection is displayed | Pass |
| Remote Config | Journal prompt can be changed | Pass |
| Firebase Analytics | Journal save event is recorded | Pass |
| Crashlytics | Test crash is recorded | Pass |
| Cloud Storage | Wellness file is available in emulator | Pass |
| Cloud Messaging | Firebase test notification is received | Pass |
| Personalized reflection with sufficient data | Personalized prompt is generated | Needs further testing |
| Conflict recovery | Conflicting journal changes are handled | Needs further testing |

## Build Results

The debug APK was built and tested successfully. The release APK was also generated after working around a Crashlytics mapping file upload error.

Release APK installation and functionality should be verified separately.

## Conclusion

The main features of Mental Zen were tested successfully, and all 14 automated tests passed. Screenshots were collected to document the app features and Firebase services. Some advanced scenarios still require additional testing.