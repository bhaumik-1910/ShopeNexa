# 🔥 Firebase Setup Guide — ShopNexa

Complete step-by-step guide to connect Firebase to the ShopNexa Flutter app.

---

## STEP 1 — Create Firebase Project

1. Open [https://console.firebase.google.com](https://console.firebase.google.com)
2. Click **"Add project"**
3. Enter project name: `shopnexa-app`
4. Enable Google Analytics → Click **Continue**
5. Select Analytics account (or create new) → Click **Create project**
6. Wait ~30 seconds → Click **Continue**

---

## STEP 2 — Enable Firebase Services

### 2.1 Authentication
1. Left sidebar → **Build → Authentication**
2. Click **"Get started"**
3. **Sign-in method** tab → Enable:
   - ✅ **Email/Password** → Enable → Save
   - ✅ **Google** → Enable → Enter support email → Save

### 2.2 Cloud Firestore
1. Left sidebar → **Build → Firestore Database**
2. Click **"Create database"**
3. Select **"Start in production mode"** → Next
4. Choose location: `asia-south1` (Mumbai) → **Enable**

### 2.3 Firebase Storage
1. Left sidebar → **Build → Storage**
2. Click **"Get started"**
3. Select **"Start in production mode"** → Next
4. Same location as Firestore → **Done**

### 2.4 Cloud Messaging (Push Notifications)
1. Left sidebar → **Build → Cloud Messaging**
2. No extra setup needed — auto-enabled

### 2.5 Analytics + Crashlytics
- Analytics: enabled when you created the project
- Crashlytics: Left sidebar → **Run → Crashlytics** → **Enable**

---

## STEP 3 — Add Android App

1. Firebase Console → Project Overview → **Add app → Android** (🤖 icon)
2. **Android package name**: `com.shopnexa.app`
   > ⚠️ Must match your `android/app/build.gradle` → `applicationId`
3. **App nickname**: `ShopNexa Android`
4. **Debug signing certificate SHA-1** (needed for Google Sign-In):

```powershell
# Run this in your project folder
cd android
.\gradlew signingReport
```
Copy the `SHA1` value from output → paste in Firebase

5. Click **Register app**
6. Download **`google-services.json`**
7. Place it at: `android/app/google-services.json`
8. Click **Next → Next → Continue to console**

### Update android/build.gradle
```groovy
// android/build.gradle (project level)
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.4.2'
        classpath 'com.google.firebase:firebase-crashlytics-gradle:3.0.2'
    }
}
```

### Update android/app/build.gradle
```groovy
// android/app/build.gradle (app level)
plugins {
    id 'com.google.gms.google-services'
    id 'com.google.firebase.crashlytics'
}

android {
    defaultConfig {
        applicationId "com.shopnexa.app"
        minSdkVersion 21        // Required for Firebase
        targetSdkVersion 34
    }
}
```

---

## STEP 4 — Add iOS App (if needed)

1. Firebase Console → Project Overview → **Add app → iOS** (🍎 icon)
2. **iOS bundle ID**: `com.shopnexa.app`
3. **App nickname**: `ShopNexa iOS`
4. Click **Register app**
5. Download **`GoogleService-Info.plist`**
6. Open Xcode → drag file into `Runner/` folder
   > ✅ Check "Copy items if needed"
7. Click **Next → Next → Continue to console**

---

## STEP 5 — Install FlutterFire CLI & Configure

```powershell
# 1. Install FlutterFire CLI (one-time)
dart pub global activate flutterfire_cli

# 2. Login to Firebase
firebase login

# 3. Run in your project root (e:\ecommerce)
flutterfire configure --project=shopnexa-app
```

**When prompted:**
- Select platforms: ✅ Android, ✅ iOS, ✅ Web (as needed)
- This auto-generates `lib/firebase_options.dart`

> ⚠️ **ShopNexa uses a custom dynamic `firebase_options.dart`** that reads from `.env`
> So after running `flutterfire configure`, copy the values into your `.env` file instead.

---

## STEP 6 — Fill in your .env File

Open `e:\ecommerce\.env` and fill in all the values:

```bash
# From Firebase Console → Project Settings → Android app
FIREBASE_ANDROID_API_KEY=AIzaSy...
FIREBASE_ANDROID_APP_ID=1:123456789:android:abc123
FIREBASE_ANDROID_PROJECT_ID=shopnexa-app
FIREBASE_ANDROID_STORAGE_BUCKET=shopnexa-app.appspot.com
FIREBASE_ANDROID_MESSAGING_SENDER_ID=123456789

# From Firebase Console → Project Settings → iOS app
FIREBASE_IOS_API_KEY=AIzaSy...
FIREBASE_IOS_APP_ID=1:123456789:ios:def456
FIREBASE_IOS_PROJECT_ID=shopnexa-app
FIREBASE_IOS_STORAGE_BUCKET=shopnexa-app.appspot.com
FIREBASE_IOS_MESSAGING_SENDER_ID=123456789
FIREBASE_IOS_BUNDLE_ID=com.shopnexa.app

# From Firebase Console → Project Settings → Web app
FIREBASE_WEB_API_KEY=AIzaSy...
FIREBASE_WEB_APP_ID=1:123456789:web:ghi789
FIREBASE_WEB_PROJECT_ID=shopnexa-app
FIREBASE_WEB_STORAGE_BUCKET=shopnexa-app.appspot.com
FIREBASE_WEB_MESSAGING_SENDER_ID=123456789
FIREBASE_WEB_AUTH_DOMAIN=shopnexa-app.firebaseapp.com
FIREBASE_WEB_MEASUREMENT_ID=G-XXXXXXXXXX
```

**Where to find values:**
```
Firebase Console
  → Project Settings (gear icon ⚙️)
  → "Your apps" section
  → Click each app → copy values
```

---

## STEP 7 — Deploy Security Rules

```powershell
# Install Firebase CLI (one-time)
npm install -g firebase-tools

# Login
firebase login

# Initialize in project (select Firestore + Storage)
cd e:\ecommerce
firebase init

# Deploy both rules
firebase deploy --only firestore:rules,storage
```

> The rules files are already written:
> - `e:\ecommerce\firestore.rules` ✅
> - `e:\ecommerce\storage.rules` ✅

---

## STEP 8 — Enable Developer Mode (Windows only)

Required for Flutter symlinks:

```powershell
start ms-settings:developers
```

→ Toggle **Developer Mode** ON → Restart terminal

---

## STEP 9 — Run the App

```powershell
cd e:\ecommerce

# Get packages
flutter pub get

# Run in debug mode (uses .env)
flutter run

# Run on specific device
flutter run -d <device-id>

# List connected devices
flutter devices
```

---

## STEP 10 — Create First Admin User

1. Open the app → **Register** a new account with your email
2. Go to **Firebase Console → Firestore Database**
3. Navigate to: `users → {your-uid}`
4. Click ✏️ Edit field:
   - `role` → change to: `admin`
   - `isBlocked` → set to: `false`
5. Save
6. In the app, navigate to `/admin/dashboard`

---

## STEP 11 — Google Sign-In SHA-1 (Required)

Without this, Google login will fail:

```powershell
cd e:\ecommerce\android
.\gradlew signingReport
```

Copy **SHA1** → Firebase Console → Project Settings → Your Android App → **Add fingerprint** → Save

---

## Verification Checklist

| Step | Status |
|---|---|
| Firebase project created | ☐ |
| Authentication: Email/Password enabled | ☐ |
| Authentication: Google Sign-In enabled | ☐ |
| Firestore Database created | ☐ |
| Storage bucket created | ☐ |
| Android app added + `google-services.json` placed | ☐ |
| iOS app added + `GoogleService-Info.plist` placed | ☐ |
| `.env` file filled with real API keys | ☐ |
| Security rules deployed | ☐ |
| Developer Mode enabled (Windows) | ☐ |
| `flutter pub get` runs without errors | ☐ |
| `flutter run` launches app | ☐ |
| Admin user role set in Firestore | ☐ |

---

## Common Errors & Fixes

| Error | Fix |
|---|---|
| `PlatformException: ApiException: 10` | Add SHA-1 fingerprint in Firebase Console |
| `No Firebase App '[DEFAULT]' has been created` | Ensure `Firebase.initializeApp()` runs before `runApp()` |
| `PERMISSION_DENIED` in Firestore | Deploy `firestore.rules` or check user role |
| `google-services.json` not found | Place file at `android/app/google-services.json` |
| `minSdkVersion` error | Set `minSdkVersion 21` in `android/app/build.gradle` |
| Storage upload fails | Deploy `storage.rules` + check file size limit |
| `.env` values not loading | Verify `.env` is listed under `assets:` in `pubspec.yaml` |
