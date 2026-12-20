# UILock

A Flutter productivity launcher for Android. During scheduled Focus sessions it
swaps your home screen for a minimal Focus Home Screen with only the apps you chose.

## Firebase setup

The Firebase config files are not in this repository. To build the app, create
your own Firebase project with an Android app (package `com.adliamadi.uilock`),
turn on Email/Password and Google sign-in, then generate the files:

```sh
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android
```

This writes `lib/firebase_options.dart`, `android/app/google-services.json` and
`firebase.json`. All three are listed in `.gitignore`.

For Google Sign-In, add your signing key's SHA-1 to the Android app in the
Firebase console (`./gradlew signingReport` inside `android/` prints it).

## Build

```sh
flutter pub get
flutter build apk --release
```
 
**A modern productivity launcher for Android, with time constraint scheduling.**
 
UILock is an Android home screen launcher that helps you focus at the times you choose. You plan your focus sessions once, and UILock switches your phone to a calm Focus Home Screen when a session starts, then switches back to your usual launcher when it ends. For example, if you want to avoid opening TikTok right after waking up, you can create a session from 5 AM until 7 AM on weekdays.
 
UILock does not block any app. Every app is still one tap away in the Menu, it just takes a moment longer to reach.
 
## Why UILock?
 
Most productivity launchers are either always on, or they need you to turn focus mode on and off by yourself. UILock sits in between:
 
- **Outside sessions**, your phone works as usual with your normal launcher.
- **During sessions**, the home screen only shows the clock, the date, and three shortcut apps that you picked.
 
So, you don't have to choose between a phone that is always restricted and a phone with no restriction at all.
 
## Features
 
- **Scheduled focus sessions:** set a name, start time, end time, and repeat days. Sessions can also run past midnight, for example from 22:00 until 06:30.
- **Turns on by itself:** the Focus Home Screen starts and ends on the exact minute, even when the app is closed.
- **Focus Home Screen:** a clock, the date, three shortcut apps, and a wallpaper of your choice.
- **Text-only Menu:** all other apps are listed from A to Z as plain text, with a letter index and search, so you open apps on purpose instead of out of habit.
- **Overlap check:** UILock won't save a session that clashes with an existing one, and shows which session it clashes with.
- **End Focus Early:** you can always end a session, but UILock asks you to take a breath first.
- **Heads-up notification:** get a reminder before a session starts (for example, 5 minutes before).
- **Themes:** System, Light, and Dark.
- **Private by design:** sessions are encrypted and stay on your phone. Logging in (Google or email) is optional and only confirms who you are.
 
## Permissions
 
UILock asks for these permissions during setup. You can change them any time in UILock Settings.
 
| Permission | Why it is needed |
|---|---|
| Default home app | Android only lets the default home app open a screen by itself. Outside sessions, the Home button still takes you to your usual launcher. |
| Notifications | Shows a heads-up before each session. |
| Alarms & reminders | Starts and ends sessions on the exact minute. |
| Open over other apps | Optional backup for some phones. |
 
## Tech stack
 
- **Framework:** Flutter (Dart)
- **Native Android:** Kotlin, connected to Flutter through a platform channel (listing and opening installed apps)
- **Local storage:** Hive
- **Minimum Android version:** Android 8.0 (API level 26)
 
## Getting started
 
### Requirements
 
- Flutter SDK 3.22 or newer
- Android SDK with API level 26 or newer
- An Android phone or emulator
 
> **Note:** an emulator is fine for the interface, but launcher behavior (the Home button, switching on time, restarts) should be tested on a real phone.
 
### Run it
 
```bash
git clone https://github.com/<your-username>/uilock.git
cd uilock
flutter pub get
flutter run
```
 
### Build an APK
 
```bash
flutter build apk --release
```
 
The APK will be in `build/app/outputs/flutter-apk/app-release.apk`.
 
## Limitations
 
- **Android only.** iOS does not allow apps to replace the default home screen.
- Some Android brands limit background tasks to save battery, so switching on time can depend on the phone and on the Alarms & reminders permission.
 
## About
 
UILock was built as a Final Year Project for the Bachelor of Computer Science at the Kulliyyah of Information and Communication Technology, International Islamic University Malaysia (IIUM).
 
- **Developers:** Muhammad Adli Amadi bin Junaidi and Muhammad Faris Lukman bin Mohd Jefri
- **Supervisor:** Assoc. Prof. Ts. Dr. Normi Sham bt. Awang Abu Bakar
 
The project supports Sustainable Development Goal 3 (Good Health and Well-being) and the Maqasid Shariah principle of Hifz al-Aql (Protection of the Mind).
 
## License
 
<!-- Choose a license (e.g. MIT) and add a LICENSE file, then update this section. -->
All rights reserved.
 
