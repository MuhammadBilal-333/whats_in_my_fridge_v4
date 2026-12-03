# What's in My Fridge?

A Flutter recipe discovery, ingredient-matching, and AI Chef mobile application featuring Pakistani, Indian, Asian, and International cuisines.

## Features
- **11-Screen Figma-Aligned UI/UX**:
  - **Splash Screen**: Soft sage-green gradient, custom `BrandLogo`, and smooth fade transition.
  - **Login / Sign Up & Guest Access**: Email/password authentication, Google/Apple sign-in hooks, and instant **Continue as Guest** mode.
  - **Home Dashboard**: Time-aware greeting, search bar, interactive **Ingredients in Your Fridge** banner & quick-add input, 2x2 Quick Action grid (*Surprise Me*, *Ask AI Chef*, *My Favorites*, *Recipe History*), and live ingredient-matched recipe recommendations.
  - **Recipe Search & Categories**: Search by recipe name, cuisine, or ingredient; Popular Searches chips; 3x2 visual Categories grid; dedicated **Categories** screen with *Eat Healthy, Live Happy* banner.
  - **Recipe Details & Dark Cooking Mode**: Hero image, ratings, segmented *Ingredients* / *Instructions* tabs, fridge-match indicator, *Ask AI About This Recipe* shortcut, and dark-themed **Cooking Mode** with step progress dots and an interactive countdown timer.
  - **AI Chef Chat**: Context-aware culinary assistant powered by **Groq** (`llama-3.3-70b-versatile`) via a secure Firebase Cloud Function, with a built-in offline/local recipe fallback.
  - **My Favorites & Recipe History**: Pre-seeded mock data on first launch, 2-column Favorites grid, timestamped Recipe History (*Today*, *Yesterday*, *N Days Ago*), and search filtering.
  - **Profile & Settings**: Profile photo picker, *Edit Profile* dialog, Light/Dark/System theme switcher, Notifications toggle, About/Help/Privacy dialogs, and Logout.
- **103 Structured Recipes**: Located in `assets/data/recipes.json` covering Pakistani, Indian, Asian, and International dishes with Unsplash photography, quantities, timings, ratings, and instructions.

---

## Getting Started (Local / Guest Mode)
1. Extract the project ZIP and open the `whats_in_my_fridge` folder in your IDE (Antigravity, VS Code, or Android Studio).
2. Install dependencies and generate any missing platform scaffolding if needed:
   ```bash
   flutter pub get
   flutter run
   ```
3. Tap **Continue as Guest** on the Login screen to explore all recipes, ingredient matching, favorites, history, cooking mode, and local AI Chef suggestions immediately.

---

## Firebase Setup (Auth, Firestore & Storage)
1. Create a Firebase project in the [Firebase Console](https://console.firebase.google.com/).
2. Install the FlutterFire CLI and configure your project:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
3. In Firebase Console:
   - Enable **Email/Password** (and optionally Google/Apple) under **Authentication → Sign-in method**.
   - Create a **Cloud Firestore** database and **Firebase Storage** bucket.
4. Deploy the included hardened Firestore security rules (`firestore.rules`):
   ```bash
   firebase deploy --only firestore:rules
   ```

---

## Secure Groq AI Chef Backend Setup (No API Keys in Client Code)
To keep your Groq API key encrypted and out of client source code, the key is stored in **Google Cloud Secret Manager** via Firebase Functions v2 (`functions/index.js`):

1. Install Firebase CLI and log in:
   ```bash
   npm install -g firebase-tools
   firebase login
   ```
2. Store your Groq API key as an encrypted Firebase secret (it will never appear in Dart or JS code):
   ```bash
   firebase functions:secrets:set GROQ_API_KEY
   ```
   Paste your `gsk_...` key from [Groq Console](https://console.groq.com/keys) when prompted.
3. Install function dependencies and deploy `askChef`:
   ```bash
   cd functions
   npm install
   cd ..
   firebase deploy --only functions:askChef
   ```
4. Copy the deployed HTTPS function URL and pass it at runtime via `--dart-define`:
   ```bash
   flutter run --dart-define=AI_CHEF_ENDPOINT=https://YOUR_REGION-YOUR_PROJECT.cloudfunctions.net/askChef
   ```

---

## Project Structure
- `lib/core/` — `app.dart`, `theme.dart` (Material 3 light/dark design system)
- `lib/models/` — `recipe.dart` (`Recipe`, `RecipeIngredient`, `HistoryEntry`)
- `lib/services/` — `app_services.dart` (auth, ingredient matching, favorites, history, theme & preferences)
- `lib/widgets/` — `brand_logo.dart`, `recipe_card.dart`
- `lib/screens/` — `splash_screen.dart`, `auth_screen.dart`, `main_shell.dart`, `home_screen.dart`, `search_screen.dart`, `categories_screen.dart`, `recipe_detail_screen.dart`, `ai_chef_screen.dart`, `saved_screen.dart`, `history_screen.dart`, `profile_screen.dart`, `settings_screen.dart`
- `assets/data/recipes.json` — 103 curated recipes with Unsplash URLs
- `functions/index.js` — Secure Firebase Cloud Function proxying Groq API
- `firestore.rules` — Hardened per-user Firestore security rules
