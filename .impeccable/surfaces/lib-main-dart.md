---
version: 1
slug: "lib-main-dart"
primary_target: "lib/main.dart"
related_targets: ["lib/features/app_shell.dart"]
---

Scope: whole app (all tabs, sheets, detail screens). Visitor mode: Operate.
Audience: gym-goers logging macros at meals and after workouts, often in bright light, one-handed.
Task: see today at a glance, log a meal or workout in under 10 seconds.
Constraints: Android (Flutter), Apple-like language requested by the user; follow system light/dark, light first; FitMe orange tint; keep 3D streak dumbbell.

## Direction contract

THESIS: FitMe reads like a native Apple Health companion: grouped inset lists, large titles, calm hierarchy, and one loud thing per screen, the log action. It refuses the dark neon-ring fitness dashboard with four competing rings.

OWN-WORLD: iOS grouped ground (light #F2F2F7, dark #000000) with white / #1C1C1E inset groups at 12 radius, hairline separators inset from the leading edge, Inter set to HIG text styles (34 large title, 22, 17 body, 15, 13 footnote), outline icons from one family. Orange #FF9500 (dark #FF9F0A) appears only on what can be pressed. Data colors are quiet system hues: protein blue, carbs green, fats purple, water cyan; calories stay neutral ink.

STORY: Open the app, read "1,240 kcal left" before anything else, glance at three slim macro bars, tap the orange button, log, done.

FIRST VIEWPORT: Large title (Today / date) with streak dumbbell at trailing edge; week strip; one inset card holding a single calorie ring with remaining kcal and three macro bars plus water underneath; "Logged" grouped list below; flat translucent tab bar with hairline top and a filled orange circular center action.

FORM: user-pinned Apple HIG language (pinned brief beats the roll); concept-seed key 15e9b78e assigned grounded index 5, applied only to open dimensions. Raise from the warm consumer-app challenger: the accent is reserved strictly for actionable elements.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
