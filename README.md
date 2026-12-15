# Bolo mobile (বলো)

The Flutter app for Bolo: English for Bangla speakers, aimed at the moment coming up in your life, like an interview, a visa officer, a first client call or a new job.

Android and iOS. It works fully offline with the content bundled in the app, or reads the same content live from the Bolo backend.

## What's in the app

| Tab | What it does |
| --- | --- |
| Today | Pick a mission (the moment you're preparing for) and its date. Shows the days left and the steps for today. |
| Say it | Type what you want to say in Bangla, Banglish (`deri hobe`) or English and get the English in casual, polite and formal registers. Each one can be played aloud. |
| Stories | Bangla stories with English words woven in, as series of chapters or single everyday stories. Tap a word for its meaning, then check yourself; the story's words are saved. |
| Words | All 4,285 words, advanced first, with search, a level filter and saving. |
| Calls | Scripted practice calls. The phone speaks the other person's lines; on your turn a timer runs, with hints if you get stuck. |
| More | Grammar lessons with quizzes, red-pen fixes for common mistakes, sound-pair listening drills, and your progress. |

Every list has the same A1–C2 level filter, and the level you pick carries across the whole app. Progress (mission, steps, saved words, scores, streak) is stored on the device.

Speech uses the phone's built-in text-to-speech voice. There is no AI and no account.

## Run it

You need Flutter 3.50 or newer (Dart 3.14).

```bash
flutter pub get
flutter run                     # bundled content, works offline
```

To read content from the backend instead:

```bash
flutter run --dart-define=DEMO_CONTENT=false \
            --dart-define=API_URL=http://10.0.2.2:4000/api/v1
```

`10.0.2.2` is your computer as seen from the Android emulator. Use `http://localhost:4000/api/v1` on the iOS simulator, and your machine's LAN address on a real phone. Debug Android builds allow plain `http`; release builds expect `https`.

| Define | Default | Meaning |
| --- | --- | --- |
| `DEMO_CONTENT` | `true` | `true` reads `assets/content/*.json`. `false` reads the backend's public `/life/*` endpoints. |
| `API_URL` | `http://10.0.2.2:4000/api/v1` | Backend base URL, used when `DEMO_CONTENT=false`. |

## Content

`assets/content/` is a copy of `english-fluency-backend/prisma/seed-data/content/`, the same files the backend seeds its database from. After you change content there, copy the files across again:

```bash
cp ../english-fluency-backend/prisma/seed-data/content/*.json assets/content/
```

Content added through the admin panel lives in the backend database. The app sees it in API mode (`DEMO_CONTENT=false`).

## Project layout

```
lib/
  main.dart                 app entry: ProviderScope + MaterialApp.router
  app/                      config (dart-defines), router (go_router), theme
  data/                     models, story markup parser, content repositories, providers
  state/learner.dart        on-device progress (shared_preferences)
  services/speech.dart      text-to-speech
  ui/screens/               one file per area
  ui/widgets/common.dart    async view, level chips, word sheet, listen button
test/                       markup, bundled-content integrity, app smoke test
```

The app uses Riverpod 3 for state, go_router for navigation, and `material_ui` for widgets (the Material package split out of the Flutter SDK). Fonts are Anek Bangla and Tiro Bangla from Google Fonts.

## Checks

```bash
flutter analyze
flutter test
```

CI runs both on every pull request, along with the malware check that the other Bolo repositories also run.
