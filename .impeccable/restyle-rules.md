# FitMe restyle rules (for screen restyle agents)

Goal: every screen matches the new Apple Health-style grouped look already built on Home (`lib/features/nutrition/screens/home_screen.dart`). Read that file and `lib/core/widgets/grouped.dart` first. This is a visual restyle: keep every feature, flow, callback, provider, piece of copy that states facts, and tap count. Never add taps to logging.

## Use the shared system
- Import `package:fitme/core/theme/app_theme.dart` (gives `AppTheme.*` colors, `AppTheme.text.*` styles, `Space`, `Radii`, `TypeScale`, `FontWeights`, `FixedColors`).
- Import `package:fitme/core/widgets/grouped.dart` and use: `LargeTitle` (tab-root titles), `GroupHeader` (small uppercase label above a group), `InsetGroup` (rounded white/graphite group with hairline separators; pass `inset: false` if the screen already pads horizontally), `GroupRow` (icon, title, subtitle, trailing value, chevron), `MetricBar`, `SummaryRing`, `PrimaryButton` (the one filled action), `displayName()` for food names, `formatCount()` for numbers.
- No hard-coded colors, font sizes, radii or spacing. Use tokens. Keep `const` where valid.

## Layout
- Ground is `AppTheme.background` (grouped gray / black). Content sits in `InsetGroup`s, not floating one-off cards with borders. Lists of similar items are ONE group with separators, never a stack of separate cards.
- Pushed screens: plain `Scaffold` + `AppBar(title: Text('…'))` using theme defaults (centered 17 semibold title, back chevron comes from the theme). Remove custom back-button rows.
- Tab roots (Menu, Insights, Profile): `LargeTitle` at top; use `SafeArea(bottom: false)` and add bottom padding `MediaQuery.paddingOf(context).bottom + Space.s24` to the scroll view so content clears the floating tab bar.
- Bottom sheets: background `AppTheme.background`, top radius `Radii.xxl`, a 36x5 `AppTheme.textDisabled` drag handle, content in groups, `PrimaryButton` at bottom.
- Spacing: groups separated by `GroupHeader` (it carries its own top space) or `Space.s24`; inside groups use the row padding from `GroupRow`.

## Color
- Orange (`AppTheme.accent`) only on things that can be pressed: primary buttons, the selected state of a control the user is acting on is NEUTRAL (see controls), links/text buttons, tappable icons. Never on headings, static numbers, avatars, decorative borders or info boxes.
- Text/icons ON an orange fill: `AppTheme.onAccent` (black). Never `AppTheme.background`/`backgroundPrimary`/white on orange.
- Orange text on light surfaces: use `AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent`.
- Tinted orange backgrounds: only `AppTheme.accent.withValues(alpha: 0.14)` for tappable pills.
- Data colors: `proteinColor`, `carbsColor`, `fatsColor`, `waterColor`; calories use `AppTheme.textPrimary` (ink). AI-assisted things use `AppTheme.info`. Errors `AppTheme.error`, success `AppTheme.success`.
- Secondary text `AppTheme.textSecondary`; disabled/placeholder `AppTheme.textDisabled`; separators `AppTheme.border`.
- No gradients, glows, colored shadows, or colored borders on cards.

## Controls
- Segmented controls: track `AppTheme.surfaceSecondary`, selected thumb `AppTheme.surface` (light) / `AppTheme.surfaceElevated` (dark) with ink text and a soft shadow; unselected text `textSecondary`. Not an orange fill.
- Choice chips: unselected `AppTheme.surface` with ink text; selected `AppTheme.textPrimary` fill with `AppTheme.background` text (neutral ink), radius pill.
- Steppers/minor icon buttons: neutral (`textPrimary` / `textSecondary`), not orange.
- Text fields: filled `AppTheme.surface`, radius `Radii.md`, no border; focused border `AppTheme.accent` 1.5px.
- One `PrimaryButton` per screen/sheet.

## Type
- Use `AppTheme.text.*`: `display` (onboarding headings), `heading`, `title`/`subheading`, `body`, `bodySecondary`, `label`, `caption`, `overline`, `stat`, `statMedium`. Weights from `FontWeights`; nothing heavier than bold except the existing logo.
- Numbers that change use `fontFeatures: [FontFeature.tabularFigures()]`.

## Icons
- Material Icons only, outline style: prefer `Icons.xxx_outlined`; use `_rounded` only where no outlined variant exists. Filled icons only for a selected state. No emoji or unicode glyphs as icons (🪄 → `Icons.auto_awesome_outlined` in `AppTheme.info`; arrows → `Icons.chevron_right_rounded` etc.).

## Process
- Edit ONLY the files assigned to you. Other agents are editing other files in parallel; do not touch shared files (`lib/core/theme/*`, `lib/core/widgets/grouped.dart`, `app_shell.dart`, `home_screen.dart`). If a shared component is missing something, build it locally in your file.
- When done, run `flutter analyze <your files>` from D:\Projects\fitme and fix every error. Do not run the full test suite or builds; do not commit.
- Report: per file, what changed, anything you could not do, and any behaviour you were unsure about.
