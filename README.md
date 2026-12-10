# 🫧 Undertone — Anonymous Social Community App

[![Flutter Version](https://shields.io)](https://flutter.dev)
[![Firebase Backend](https://shields.io)](https://firebase.google.com)
[![Platform Support](https://shields.io)](#)
[![License: MIT](https://shields.io)](LICENSE)

> Share freely. Stay anonymous. 

Undertone is a cross-platform, privacy-focused social network built with Flutter and Firebase. It empowers users to communicate openly through pseudonymous posting, interest-driven community channels, intelligent AI-driven content moderation, and a premium tier monetization model.

---

## ✨ Key Features

### 🛡️ Core & Privacy
* **Anonymous Identity** — Auto-generated pseudonyms with zero Personally Identifiable Information (PII) collected.
* **Smart Moderation** — 3-strike compliance system paired with AI content filtering via the Perspective API.

### 💬 Engagement & Engagement
* **Trending Feed** — Reddit-style decay algorithm calculated server-side via Cloud Functions.
* **Topic Communities** — 8 pre-configured specialized discussion channels at launch.
* **Expressive Reactions** — 6 core reactions to gauge sentiment (Fire, Heart, Laugh, Sad, Shock, Down).

### 💎 Monetization & Scope
* **Premium Tier** — Ad-free browsing, expanded post limits, and custom avatar styling for $3.99/month.
* **Native Monetization** — Inline ads served via Google AdMob for free-tier users.
* **True Cross-Platform** — Native performance on both iOS and Android from a single codebase.

---

## 🛠️ Tech Stack

| Layer | Technology | Purpose / Framework |
| :--- | :--- | :--- |
| **Frontend** | Flutter 3.x (Dart) | UI Rendering & Core Framework |
| **State Management** | Riverpod 2.x | Unidirectional Data Flow & Dependency Injection |
| **Navigation** | GoRouter | Declarative routing and deep linking |
| **Authentication** | Firebase Anonymous Auth | Zero-friction, privacy-first sign-in |
| **Database** | Cloud Firestore | Real-time, scalable NoSQL document storage |
| **Storage** | Firebase Storage | Secure user-generated media hosting |
| **Backend Logic** | Cloud Functions (Node.js) | Serverless algorithms & database triggers |
| **Notifications** | Firebase Cloud Messaging | Push notifications and user alerts |
| **Ads** | Google AdMob | App monetization layer |
| **CI/CD** | GitHub Actions + Fastlane | Automated testing and deployment automation |

---

## 📁 Project Structure

```text
whispr/
├── .github/workflows/
│   └── ci_cd.yml                    # GitHub Actions pipeline
├── fastlane/
│   └── Fastfile                     # Automated iOS & Android deployment
├── functions/
│   └── index.js                     # Firebase Cloud Functions (Backend engine)
├── lib/
│   ├── main.dart                    # Application entry point
│   ├── app/
│   │   ├── constants.dart           # App-wide global constants
│   │   ├── router.dart              # GoRouter configuration & guards
│   │   └── theme.dart               # Theme tokens, palette, typography definitions
│   └── features/
│       ├── auth/                    # Pseudonymous auth modules
│       │   ├── data/auth_service.dart
│       │   ├── domain/user_model.dart
│       │   └── presentation/
│       │       ├── onboarding_screen.dart
│       │       └── splash_screen.dart
│       ├── community/               # Topic channels and groups
│       │   └── presentation/
│       │       ├── community_detail_screen.dart
│       │       └── community_screen.dart
│       ├── feed/                    # Home feeds and algorithmic timelines
│       │   ├── data/feed_provider.dart
│       │   └── presentation/
│       │       ├── feed_screen.dart
│       │       └── home_shell.dart
│       ├── post/                    # Content creation and viewing
│       │   ├── data/post_service.dart
│       │   ├── domain/post_model.dart
│       │   └── presentation/
│       │       ├── create_post_screen.dart
│       │       ├── post_card.dart
│       │       └── post_detail_screen.dart
│       └── profile/                 # User settings and premium status
│           └── presentation/
│               └── profile_screen.dart
├── firestore.rules                  # Firestore access security policies
├── storage.rules                    # Storage bucket security policies
└── pubspec.yaml                     # Project dependencies & configurations
```

---

## 🚀 Getting Started

### Prerequisites

Ensure your local development environment meets or exceeds the following requirements:
* **Flutter** 3.19+ (`flutter --version`)
* **Dart** 3.0+
* **Node.js** 20+ *(Required for Cloud Functions development)*
* **Firebase CLI** (`npm install -g firebase-tools`)
* **FlutterFire CLI** (`dart pub global activate flutterfire_cli`)
* **Xcode 15+** *(For compiling iOS applications)*
* **Android Studio & SDK** *(For compiling Android applications)*

### Step-by-Step Installation

#### 1. Repository Setup
Clone this repository to your local machine and navigate into the root directory:
```bash
git clone https://github.com/yourorg/whispr.git
cd whispr
```

#### 2. Install Project Dependencies
Fetch the required Dart and Flutter packages:
```bash
flutter pub get
```

#### 3. Setup Firebase
1. Open the [Firebase Console](https://console.firebase.google.com).
2. Provisions a new project explicitly named `whispr`.
3. Enable the following suite of services within the console:
   * **Authentication** (Enable the *Anonymous* sign-in provider)
   * **Cloud Firestore** (Start in *Production mode*)
   * **Firebase Storage**
   * **Firebase Cloud Messaging** (FCM)
   * **Firebase Analytics & Crashlytics**

#### 4. Configure Application Environment
Authenticate with the Firebase CLI and link your project parameters:
```bash
# Authenticate CLI with your Google account
firebase login

# Generate the required local firebase_options.dart file
flutterfire configure --project=your-firebase-project-id
```

Open `lib/main.dart` and uncomment the initializing logic:
```dart
import 'firebase_options.dart'; 
// Pass options configuration: DefaultFirebaseOptions.currentPlatform,
```

#### 5. Deploy Security Rules
Push security definitions for database structures directly to Firebase:
```bash
firebase deploy --only firestore:rules
firebase deploy --only storage:rules
```

#### 6. Deploy Backend Cloud Functions
Initialize and push backend functions to production:
```bash
cd functions
npm install
cd ..
firebase deploy --only functions
```

#### 7. Execute Runtime
Run the app on your preferred emulator or debugging device:
```bash
# Target iOS Simulator
flutter run -d ios

# Target Android Emulator
flutter run -d android

# Execute across all available endpoints
flutter run
```

---

## 🛠️ Configuration & Environment

### Environment Variables
Create a local `.env` file at the root level of your project. **Do not commit this file to public version control.**

```env
ADMOB_APP_ID_ANDROID=ca-app-pub-xxx~xxx
ADMOB_APP_ID_IOS=ca-app-pub-xxx~xxx
PERSPECTIVE_API_KEY=your-perspective-api-key
```

### Client Configuration

Every client-side credential and Firebase option lives in a single
**gitignored** file at the repository root. Create it from the example:

```bash
cp secrets.example.json secrets.json
```

```json
{
  "GIPHY_API_KEY": "your-giphy-api-key",
  "CLOUDINARY_CLOUD_NAME": "your-cloudinary-cloud-name",
  "CLOUDINARY_UPLOAD_PRESET": "your-unsigned-upload-preset",
  "FIREBASE": {
    "PROJECT_ID": "your-firebase-project-id",
    "MESSAGING_SENDER_ID": "your-firebase-messaging-sender-id",
    "STORAGE_BUCKET": "your-firebase-storage-bucket",
    "ANDROID": {
      "API_KEY": "your-android-firebase-api-key",
      "APP_ID": "your-android-firebase-app-id"
    },
    "IOS": {
      "API_KEY": "your-ios-firebase-api-key",
      "APP_ID": "your-ios-firebase-app-id",
      "BUNDLE_ID": "com.example.whispr"
    },
    "MACOS": {
      "API_KEY": "your-macos-firebase-api-key",
      "APP_ID": "your-macos-firebase-app-id",
      "BUNDLE_ID": "com.example.whispr"
    },
    "WEB": {
      "API_KEY": "your-web-firebase-api-key",
      "APP_ID": "your-web-firebase-app-id",
      "AUTH_DOMAIN": "your-project-id.firebaseapp.com",
      "MEASUREMENT_ID": "your-web-measurement-id"
    },
    "WINDOWS": {
      "API_KEY": "your-windows-firebase-api-key",
      "APP_ID": "your-windows-firebase-app-id",
      "AUTH_DOMAIN": "your-project-id.firebaseapp.com",
      "MEASUREMENT_ID": "your-windows-measurement-id"
    }
  }
}
```

The app bundles and loads this file during start-up, and the Android build
generates `android/app/google-services.json` from it. No `--dart-define` flags
are needed for normal runs:

```bash
flutter run
flutter build apk
```

If the file is missing, GIF search shows a "not configured" message,
image/video uploads fail with a clear error, and Firebase is left
uninitialized instead of sending an empty credential.

> `secrets.json` is bundled into the app, so treat these values as client
> identifiers rather than true secrets. Rotate them if they leak, and keep real
> server secrets (Cloudinary API secret, moderation keys) in Cloud Functions.
> Never commit `secrets.json` or the generated `google-services.json`.

### AdMob Target Configurations

#### Android
Add the configuration block within the `<application>` tag of `android/app/src/main/AndroidManifest.xml`:
```xml
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-YOUR_ADMOB_APP_ID~XXXXXXXXXX"/>
```

#### iOS
Inject the target keys inside the root dict mapping inside `ios/Runner/Info.plist`:
```xml
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-YOUR_ADMOB_APP_ID~XXXXXXXXXX</string>
```

---

## 🧪 Testing Protocol

Undertone relies on comprehensive automated testing pipelines to verify integrity before deployments.

```bash
# Run unit and state provider tests
flutter test

# Generate localized coverage breakdowns
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html

# Execute integration flows on active hardware devices
flutter test integration_test/
```

---

## 📦 App Store Deployment

### iOS Pipeline (TestFlight & App Store)
```bash
# Generate and match provisioning profiles with Fastlane Match
fastlane ios certs

# Push builds directly to active beta testers via TestFlight
fastlane ios beta

# Publish release candidates directly to the App Store review pipeline
fastlane ios release
```
**Required Repository Secrets (CI/CD):**
* `MATCH_GIT_URL` — Private repository URL handling encryption certificates.
* `MATCH_PASSWORD` — Shared passcode deciphering profile encryption hooks.
* `ASC_KEY_ID` / `ASC_ISSUER_ID` — App Store Connect access tags.
* `ASC_KEY_CONTENT` — Base encryption string payload extracted from your private `.p8` file.

### Android Pipeline (Google Play Console)
```bash
# Generate production signing keystore assets
keytool -genkey -v -keystore whispr.keystore -alias whispr -keyalg RSA -keysize 2048 -validity 10000

# Push builds into Google Play Console Internal Track rings
fastlane android beta

# Elevate internal builds directly into open Production tiers
fastlane android release
```
**Required Repository Secrets (CI/CD):**
* `KEYSTORE_BASE64` — Raw base64 string compilation formatting the key structure.
