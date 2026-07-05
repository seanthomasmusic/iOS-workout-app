# Workout Tracker

A personal iOS workout tracking app built with SwiftUI and SwiftData. All data
lives on-device — no account, no network, no third-party dependencies.

## Features

- **Workout types** — Push, Pull, Legs, Upper/Lower Body, Full Body, Cardio,
  Core, Mobility, or Other. One tap on the home screen starts a session.
- **Live workout logging** — add exercises, log weight × reps per set, check
  sets off as you go. Sets are pre-filled from the last time you did that
  exercise, and each exercise shows a "Last: 135×10, 140×8" hint.
- **Supersets** — select 2+ exercises in the picker and tap "Superset", or tap
  "Create Superset" mid-workout to group existing exercises. Grouped exercises
  are labeled (Superset A, B, …) and kept together.
- **Rest timer** — starts automatically when you complete a set (configurable
  duration, ±15s adjustments, can be turned off in Settings).
- **Calendar** — month view with color-coded dots for each workout type. Tap a
  day to see and open that day's workouts.
- **Templates & repeat** — save any finished workout as a template, start
  workouts from templates, or repeat a past workout in one tap.
- **Exercise library** — ~60 common exercises seeded on first launch, grouped
  by muscle group, searchable, plus your own custom exercises.
- **Stats** — weekly volume chart (last 8 weeks), week streak, workout counts,
  personal records per exercise, and a per-exercise progress chart of your top
  set over time.
- **Settings** — lb/kg display, rest timer duration and auto-start.

## Requirements

- Xcode 16 or newer (the project uses Xcode 16's folder-synchronized groups)
- iOS 17.0+ on your iPhone
- A Mac to build from, and an Apple ID for code signing

## Getting it on your phone

1. Clone this repo on your Mac and open `WorkoutTracker.xcodeproj` in Xcode.
2. Select the **WorkoutTracker** target → **Signing & Capabilities** tab →
   pick your **Team** (add your Apple ID under Xcode → Settings → Accounts if
   needed). If the bundle ID collides, change it to something unique, e.g.
   `com.yourname.WorkoutTracker`.
3. Plug in your iPhone (or use Wi-Fi debugging), select it as the run
   destination, and press **⌘R**.
4. First run on a device: on the phone, go to Settings → General → VPN &
   Device Management and trust your developer certificate.

Note: with a **free** Apple ID, the app signature expires after 7 days — just
re-run from Xcode to refresh it (your data is preserved). A paid developer
account extends this to a year, and TestFlight removes the cable entirely.

## Notes

- Weights are stored exactly as entered; the lb/kg setting only changes the
  label, it does not convert numbers.
- For cardio or timed work (planks, etc.), use the reps field for minutes or
  seconds — whatever is consistent for you — or jot details in the workout
  notes.
- Deleting an exercise from the library keeps your workout history; those
  entries show as "Deleted Exercise".

## Project layout

```
WorkoutTracker/
├── WorkoutTrackerApp.swift      App entry point + SwiftData container
├── Models/Models.swift          Workout, WorkoutExercise, ExerciseSet, Exercise
├── SeedData.swift               Default exercise library
├── Utilities.swift              App state, haptics, formatting helpers
└── Views/
    ├── ContentView.swift        Tab bar + active-workout presentation
    ├── HomeView.swift           Start workouts, templates, recent
    ├── ActiveWorkoutView.swift  Live session: sets, supersets, rest timer
    ├── ExercisePickerView.swift Multi-select picker + new-exercise sheet
    ├── CalendarView.swift       Month calendar + day detail
    ├── WorkoutDetailView.swift  Past workout summary / repeat / template
    ├── ExerciseLibraryView.swift
    ├── StatsView.swift          Volume chart, streaks, PRs, per-exercise progress
    └── SettingsView.swift
```
