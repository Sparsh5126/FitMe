---
name: FitMe
description: Frictionless macro and workout logging, in an Apple Health-style grouped interface with one orange tint.
colors:
  accent: "#FF9500"
  accent-ink: "#000000"
  accent-text: "#A15E00"
  accent-tint: "#FF950026"
  grouped-ground: "#F2F2F7"
  group-surface: "#FFFFFF"
  fill: "#EDEDF0"
  separator: "#3C3C432E"
  ink: "#000000"
  ink-secondary: "#6C6C70"
  ink-disabled: "#8E8E93"
  control-disabled: "#D1D1D6"
  scrim: "#00000066"
  hud: "#1C1C1EF2"
  protein: "#007AFF"
  carbs: "#34C759"
  fats: "#AF52DE"
  water: "#32ADE6"
  success: "#217E38"
  warning: "#B25000"
  error: "#D70015"
  ai-indigo: "#5856D6"
  accent-dark: "#FF9F0A"
  accent-text-dark: "#FF9F0A"
  accent-tint-dark: "#FF9F0A33"
  grouped-ground-dark: "#000000"
  group-surface-dark: "#1C1C1E"
  fill-dark: "#2C2C2E"
  separator-dark: "#5454585C"
  ink-dark: "#FFFFFF"
  ink-secondary-dark: "#98989F"
  ink-disabled-dark: "#76767B"
  protein-dark: "#0A84FF"
  carbs-dark: "#30D158"
  fats-dark: "#BF5AF2"
  water-dark: "#64D2FF"
  success-dark: "#30D158"
  warning-dark: "#FFD60A"
  error-dark: "#FF453A"
  ai-indigo-dark: "#7D7AFF"
typography:
  large-title:
    fontFamily: "Inter, Roboto, sans-serif"
    fontSize: "34px"
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: "-0.8px"
  display:
    fontFamily: "Inter, Roboto, sans-serif"
    fontSize: "32px"
    fontWeight: 800
    lineHeight: 1.15
    letterSpacing: "-1.2px"
  stat:
    fontFamily: "Inter, Roboto, sans-serif"
    fontSize: "28px"
    fontWeight: 800
    lineHeight: 1.1
    letterSpacing: "-0.5px"
    fontFeature: "tnum"
  headline:
    fontFamily: "Inter, Roboto, sans-serif"
    fontSize: "22px"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.6px"
  title:
    fontFamily: "Inter, Roboto, sans-serif"
    fontSize: "17px"
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: "-0.3px"
  body:
    fontFamily: "Inter, Roboto, sans-serif"
    fontSize: "16px"
    fontWeight: 400
    lineHeight: 1.5
  body-secondary:
    fontFamily: "Inter, Roboto, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.45
  label:
    fontFamily: "Inter, Roboto, sans-serif"
    fontSize: "13px"
    fontWeight: 500
    lineHeight: 1.3
  caption:
    fontFamily: "Inter, Roboto, sans-serif"
    fontSize: "11px"
    fontWeight: 400
    lineHeight: 1.4
  group-header:
    fontFamily: "Inter, Roboto, sans-serif"
    fontSize: "11px"
    fontWeight: 700
    lineHeight: 1.3
    letterSpacing: "1.1px"
  nav-label:
    fontFamily: "Inter, Roboto, sans-serif"
    fontSize: "11px"
    fontWeight: 500
    lineHeight: 1.2
    letterSpacing: "0.1px"
rounded:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "20px"
  xxl: "24px"
  pill: "999px"
spacing:
  s2: "2px"
  s4: "4px"
  s8: "8px"
  s12: "12px"
  s16: "16px"
  s20: "20px"
  s24: "24px"
  s32: "32px"
  s40: "40px"
  s48: "48px"
  page: "16px"
components:
  inset-group:
    backgroundColor: "{colors.group-surface}"
    rounded: "{rounded.md}"
    padding: "0"
  group-row:
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    padding: "12px 16px"
    height: "44px"
  group-header:
    textColor: "{colors.ink-secondary}"
    typography: "{typography.group-header}"
    padding: "24px 32px 8px"
  button-primary:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.accent-ink}"
    typography: "{typography.title}"
    rounded: "{rounded.lg}"
    padding: "16px 24px"
  button-secondary:
    backgroundColor: "{colors.group-surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.lg}"
    padding: "16px 24px"
  tab-center-action:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.accent-ink}"
    rounded: "{rounded.pill}"
    size: "48px"
  tab-center-action-off-home:
    backgroundColor: "{colors.fill}"
    textColor: "{colors.ink}"
    rounded: "{rounded.pill}"
    size: "48px"
  tab-bar:
    backgroundColor: "{colors.group-surface}"
    textColor: "{colors.ink-secondary}"
    typography: "{typography.nav-label}"
    height: "58px"
  segmented-track:
    backgroundColor: "{colors.group-surface}"
    rounded: "{rounded.md}"
    padding: "4px"
  segmented-selected:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.accent-ink}"
    rounded: "{rounded.md}"
    padding: "12px 0"
  chip:
    backgroundColor: "{colors.group-surface}"
    textColor: "{colors.ink}"
    typography: "{typography.label}"
    rounded: "{rounded.xl}"
    padding: "9px 16px"
  chip-selected:
    backgroundColor: "{colors.accent-tint}"
    textColor: "{colors.accent-text}"
    rounded: "{rounded.xl}"
    padding: "9px 16px"
  input:
    backgroundColor: "{colors.group-surface}"
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.md}"
  metric-bar:
    backgroundColor: "{colors.fill}"
    rounded: "{rounded.pill}"
    height: "6px"
  summary-ring:
    backgroundColor: "{colors.fill}"
    textColor: "{colors.ink}"
    typography: "{typography.stat}"
    size: "120px"
  bottom-sheet:
    backgroundColor: "{colors.grouped-ground}"
    rounded: "{rounded.xxl}"
    padding: "16px"
  snackbar:
    backgroundColor: "{colors.hud}"
    textColor: "{colors.group-surface}"
    rounded: "{rounded.md}"
---

# Design System: FitMe

## Overview

**Creative North Star: "The Health Companion"**

FitMe reads like a native Apple Health companion running on an Android phone: a gray grouped ground, white (or graphite) inset groups with hairline separators, calm Inter type, and exactly one loud thing per screen, the log action. The system is built for a hurried, one-handed glance in harsh light, so hierarchy comes from size, weight and grouping, never from decoration.

The primary look is a light/dark pair (FitMe Light and FitMe Dark) chosen automatically from the phone's appearance setting; light is the reference. The legacy themes (FitMe Default, an AMOLED orange look, and FitMe Ocean) stay selectable but are not this world and must not be used as references for new surfaces.

Density is moderate: one summary card per screen carrying one ring, slim bars beneath, grouped lists below. It rejects the dark neon-ring fitness dashboard with several competing rings, glow, neon and heavy gradients, and dense screens where numbers compete.

**Key Characteristics:**
- Grouped gray ground with inset 12px groups and hairline separators inset from the leading edge.
- One tint, FitMe orange, reserved for what can be pressed.
- Quiet system hues for data (protein blue, carbs green, fats purple, water cyan); calories stay neutral ink.
- One typeface (Inter); hierarchy from size and weight, tabular figures on every number.
- Flat surfaces; depth comes from tonal layering, not shadows.
- iOS-style motion: Cupertino page transitions, no ink splash, ease-out-cubic fills.

## Colors

Apple's system palette on a neutral grouped ground, with a single warm orange tint and four quiet data hues.

### Primary
- **FitMe Orange** (accent; dark: accent-dark): fills the one primary action per screen (the Log button, the center tab action on Home), the selected day in the week strip, switch tracks when on, the selected tab icon and label, text actions, and focus outlines on inputs. Selected segments and chips are neutral, not orange.
- **Orange Ink** (accent-ink, black): every glyph or label sitting on an orange fill. Black on orange holds well over 7:1; white falls near 2:1.
- **Burnt Orange Text** (accent-text; dark mode uses accent-text-dark): orange used as text on a light surface (text actions such as "Edit Goals", selected chip labels), darkened in light mode so it stays legible.
- **Orange Tint** (accent-tint, 15% in light; accent-tint-dark, 20% in dark): the wash behind a selected chip or a small pressable pill such as "+250 ml".

### Secondary
- **Data hues**: Protein Blue (protein), Carbs Green (carbs), Fats Purple (fats), Water Cyan (water), each with a dark-mode partner. They color metric bars, dots and chart series at full strength. When they color text, the code passes them through `AppTheme.readable()`, which darkens (light mode) or lightens (dark mode) the hue until it reaches 4.5:1 on its surface. They are never used on buttons.
- **AI Indigo** (ai-indigo): marks AI-assisted features (scan, chat), distinct from both the tint and the data hues.

### Neutral
- **Grouped Ground** (grouped-ground; dark: pure black): the page and bottom-sheet background.
- **Group Surface** (group-surface; dark: graphite #1C1C1E): inset groups, cards, inputs, chips at rest, the light tab bar.
- **System Fill** (fill): empty track of rings and bars, the segmented control track, the off-Home center action, switch track when off.
- **Hairline Separator** (separator): row dividers inside groups and the tab bar's top edge.
- **Ink / Secondary Ink / Disabled Ink** (ink, ink-secondary, ink-disabled): primary text and the calorie ring; labels, captions and group headers; chevrons and disabled text.
- **HUD** (hud): the floating snackbar, dark in both appearances.

### Named Rules
**The Pressable Orange Rule.** Orange appears only on something the user can press, or on the selected state of something pressable. Never on data, headings, decorative icons or illustration.

**The Neutral Calories Rule.** Calories are ink, not a color. The summary ring and the remaining-kcal number use ink; only the macros and water get hues.

**The Ink-on-Orange Rule.** Anything placed on an orange fill uses Orange Ink (black), in both appearances.

**The Readable Data Rule.** A data hue that colors words or numbers goes through `AppTheme.readable()`; bars, dots and chart lines stay vivid.

## Typography

**Display Font:** Inter (with Roboto, sans-serif)
**Body Font:** Inter
**Label/Mono Font:** Inter with tabular figures for numbers

**Character:** A single neutral grotesque doing every job. Headings tighten their tracking and get heavy; body text stays regular and open, so a screen reads quickly in poor light.

### Hierarchy
- **Large Title** (700, 34px, -0.8px tracking): tab-root titles (Insights, Profile, Menu), the FitMe wordmark on Home, and the one key number in the summary ring ("2,421"), which is the largest type in the first viewport.
- **Display** (bold, 32px): onboarding step headings.
- **Stat** (800, 28px, 1.1, tabular): secondary big numbers (streak count, stat grids).
- **Headline** (700, 22px, 1.2): screen titles on pushed screens and dialog titles.
- **Title** (600, 17px, 1.3): section titles ("Personal Details"), card titles, sheet titles.
- **Body** (400, 16px, 1.5; one step under HIG 17 for Android density): row titles (set at 500 inside group rows), form text.
- **Body Secondary** (400, 14px, 1.45): explanations and list subtitles.
- **Label** (500, 13px, 1.3): metric-bar labels (600 in ink), row subtitles, chip labels.
- **Caption** (400, 11px): ring captions ("kcal left"), timestamps, metadata.
- **Group Header** (700, 11px, 1.1px tracking, uppercase): the label above an inset group ("LOGGED", "DURATION"). The uppercase transform is applied by the group header, not the style.
- **Nav Label** (500, 11px): tab-bar labels. 11px is the floor: nothing in the app is set smaller.

### Named Rules
**The Tabular Numbers Rule.** Every number that can change (kcal, grams, counts, "current / goal") uses tabular figures and is formatted with a thousands separator ("1,240").

**The Title-Case Names Rule.** All-caps database names ("PANEER TIKKA") are shown in title case; mixed-case names are left alone.

## Layout

A single scrolling column on a 4px grid. The page gutter is 16px; inset groups sit inside it. Group headers start 32px from the screen edge (gutter plus row padding) so their text lines up with row text, with 24px above and 8px below. Tight relationships use 4 to 8px; separate sections use 24px or more.

Rows are at least 44px tall with 12px vertical and 16px horizontal padding; leading icons sit 12px before the text. Inside a summary card the ring sits left and the three macro bars stack to its right, with water on its own row beneath a hairline.

The first viewport on Home: large title with the streak dumbbell at the trailing edge, a month label and week strip, one summary card (ring plus three macro bars plus water), then the "Logged" group. The tab bar floats: a 64px capsule inset 16px from the edges, and tab content scrolls beneath it with a fade at the edge. Tab-root scroll views add the bottom inset plus 24px so their last row clears it.

**The One Ring Rule.** A screen carries at most one summary ring. Further measures use slim metric bars or rows.

## Elevation & Depth

The system is flat. Groups and cards have no shadow (the floating tab bar is the one exception: a soft 24px blur, 8px offset shadow at 10% black in light, 45% in dark, because it sits above content); depth comes from tonal layering: a gray (or black) ground, a white (or graphite) group, a system fill for tracks. In dark mode the step from black ground to #1C1C1E group does all the work. The theme defines a soft light-mode shadow ladder, but feature code does not use it; a shadow is not part of the standard group or card.

Modal surfaces (bottom sheets, dialogs) separate themselves with the scrim (40% black in light, 60% in dark) and their top radius, not with a cast shadow.

**The Tone-Not-Shadow Rule.** To lift something, move it one tonal step (ground, then surface, then fill), never add a drop shadow.

## Shapes

Continuous, moderate rounding drawn from one scale. Inset groups, inputs, segmented controls and snackbars use 12px. Primary buttons use 12px. Chips are fully round. Bottom sheets round their top corners at 24px and carry a 4px pill drag handle. Bars, the center action, avatars and drag handles are fully round. Separators are 0.5px hairlines, inset 16px from the leading edge (or past the leading icon); groups never take an outline stroke.

## Components

### Buttons
Confident and few: one orange button per screen.
- **Shape:** 12px radius, 50px tall, full-width at the foot of sheets (`PrimaryButton`).
- **Primary:** FitMe Orange fill, black label, no elevation; disabled turns System Fill with disabled ink; loading shows a neutral spinner.
- **Secondary:** ink label with a hairline outline, same radius.
- **Text action:** Burnt Orange Text with an optional leading outline icon ("Edit Goals"), used for edit actions in section headers.
- **Press:** no ripple; a 4% ink highlight and a light haptic on primary actions.

### Chips
- **Style:** Group Surface fill, ink label, fully round.
- **Selected:** ink fill with ground-colored label (neutral; orange is kept for actions).

### Segmented control
- **Track:** System Fill with 4px inset padding.
- **Selected segment:** a raised neutral thumb (Group Surface in light, elevated graphite in dark, soft shadow in light) with an ink label; unselected labels in secondary ink.

### Cards / Containers (Inset Group)
- **Corner Style:** 12px.
- **Background:** Group Surface.
- **Shadow Strategy:** none (see Elevation & Depth).
- **Border:** none; rows inside are divided by inset hairlines.
- **Internal Padding:** rows carry their own 12px by 16px padding; a summary card pads 16px.

### Inputs / Fields
- **Style:** filled with Group Surface, no stroke, 12px radius; labels and hints in secondary ink.
- **Focus:** a 1.5px orange outline.

### Navigation
- **Tab bar:** a floating frosted capsule, 64px tall, inset 16px: backdrop blur 24 with a 1.4x saturation boost, 72% surface fill, 0.5px hairline border; with the system high-contrast setting it turns opaque with a stronger border. Five slots: Menu, Insights, center action, Search/Chat, Profile. Filled Material Rounded icons at 24px (HIG prefers filled tab glyphs); labels 11px. Selected tab is orange (icon and label), others secondary ink. Selection gives a selection-click haptic.
- **Center action:** a 48px circle. On Home it is filled orange with a black glyph (camera for diet, plus for workout) and opens the log flow; on other tabs it turns System Fill with an ink home glyph. It animates between states over 200ms (ease-out cubic).
- **Pages:** Cupertino slide transitions on every platform; the system back gesture still applies.

### Summary Ring (signature)
The one ring per screen: 120px, a 10px round-capped stroke over a System Fill track, the Stat number centered with a caption beneath. On Home it shows remaining calories in ink. Fills animate over 600ms, ease-out cubic.

### Metric Bar (signature)
A label (12px, 600, ink) with "current / goal unit" at the trailing edge (tabular), above a 6px pill bar on a System Fill track, colored with the metric's data hue. Over goal turns the bar and the current value to error red only where going over is bad. Fills animate over 450ms.

### Group Row and Group Header
A row: optional leading icon, a title (14px, 500) with an optional subtitle (12px label), a trailing value or a 20px chevron in disabled ink, minimum 44px tall. A header: a short uppercase label above a group, in secondary ink, with an optional trailing action. Headers name a group of rows; they do not decorate a screen title.

### Snackbar
A floating dark HUD (12px radius, no elevation) with white text and an orange action, in both appearances.

## Do's and Don'ts

### Do:
- **Do** build lists and settings from Inset Group, Group Row and Group Header rather than ad-hoc cards.
- **Do** keep orange to pressable things and selected states (The Pressable Orange Rule), with black ink on every orange fill.
- **Do** read every color, radius, size and space from the tokens (AppTheme roles, Space, Radii, TypeScale); feature code holds no raw color values.
- **Do** use tabular figures and thousands separators for every changing number.
- **Do** use one icon family (Material Rounded) at 20 to 24px.
- **Do** keep fills and transitions on ease-out cubic (150 / 300 / 450ms) with no ink splash.

### Don't:
- **Don't** put more than one summary ring on a screen, or color calories.
- **Don't** use orange for data, headings or decoration, or use the data hues on buttons.
- **Don't** add drop shadows, glow or neon to groups, cards or buttons; lift with tone instead.
- **Don't** fill surfaces or buttons with gradients. A chart's area fill that fades its own series color to transparent is the only gradient this world uses.
- **Don't** put light or white text on an orange fill.
- **Don't** use emoji as icons or as display art.
- **Don't** take visual cues from the legacy FitMe Default (AMOLED orange) or FitMe Ocean themes.
