# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

Built with Flutter and shipped Android-first (Play Store). The user has asked for an Apple-like design language (iOS / Human Interface Guidelines feel) running on Android; Android behaviour (system back gesture, permissions, notifications) still applies.

## Users

Gym-goers tracking their macros, mainly protein. They log at meals (homes, hostels, canteens) and right after workouts, often in bright daylight or harsh indoor light, usually one-handed and in a hurry.

## Product Purpose

FitMe makes logging food macros and micros nearly frictionless. Success: a typical meal or workout is logged in 10 seconds or less, and the user can see at a glance whether today is on track.

Core flows:
- Diet: scan a plate (camera + AI), search, or chat a meal ("2 eggs, toast"); log instantly, edit later.
- Workout: one-tap quick log (strength/cardio, intensity, duration), optional exercises with sets/reps, PR tracking.
- Weekly re-balancer adjusts daily targets from logged days; insights, yearly summary, streak and momentum.

## Positioning

Speed over ceremony: logging first, analysis second. No gamification (points, challenges, leagues). All data stays on the phone; AI features use the user's own Gemini key.

## Constraints

- Local-only storage; no accounts or cloud backup.
- AI is optional: search, barcode and recents must work without a key.
- Calories burned are estimates, shown for information only; they never change food targets.
- Logging must never take more taps because of visual changes.

## Brand Commitments

- The 3D streak dumbbell stays as the streak mark (it may be refined).
- Avoid: plain or template-like minimalism, flashy effects (glow, neon, heavy gradients), dense screens with competing numbers.
