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
