# FitMe — Implementation Prompt

Scope: changes below only. No other files/features/behavior should change. Before editing, inspect the actual current implementation of each touched area (don't assume structure) — read the relevant files first, then edit. Do not refactor unrelated code. Update CHANGELOG.md with one line per item.

**DO NOT touch Smart Logger's Gemini call limits/quota logic anywhere in this task — Sparsh made recent changes there. Ask before modifying anything related to the 5/day limit or Gemini call structure.**

---

## 1. Community food database (crowdsourced, India-first)

Goal: replicate why Macros (josmantek) works for gym users — crowdsourced entries, not a licensed dataset.

- New Firestore collection `community_foods` (shared, not per-user). Schema: `id, name, brand (nullable — null means show "Generic" in UI), servingUnit, servingSize, calories, protein, carbs, fat, fiber (nullable), source ("user"|"seed"), addedBy (uid), verifiedCount (int), timesLoggedByAdder (int), createdAt, updatedAt, confidenceScore (float, see item 5)`.
- Extend the existing search fallback chain (OpenFoodFacts → USDA → Gemini) to check `community_foods` FIRST (fastest, most locally relevant, no API cost), before OpenFoodFacts.
- Seed `community_foods` from the existing `brands_india.json` (200 products) as `source: "seed"`.
- Do not change Nutritionix-removal decision.

## 2. New: "Add food to database" entry point + FitPoints incentive

Replaces the current favorite button's position in the search UI (favorite moves to its own tab — see item 6).

- New button lets a user manually enter a food into `community_foods`: name, brand (optional), barcode (optional, use existing scanner if present), serving unit/size, calories, macros.
- Award 2 FitPoints when the entry is added, PROVISIONALLY — do not treat this as verified/accurate yet.
- Quality signal (since there's no manual moderation): track `timesLoggedByAdder` — the number of times the *same user* who added the food logs it again. Define a threshold (e.g. 3+ uses by the adder over separate days) after which the entry is marked more trustworthy (surfaces into `verifiedCount`-style trust for search ranking, item 5). This is a heuristic, not proof of accuracy — do not award additional FitPoints automatically off this signal without Sparsh reviewing the threshold logic first, since it's gameable (flag this explicitly in a code comment).
- If this incentive gets abused (spam entries for easy points), that's a follow-up problem — note it in CHANGELOG, don't over-engineer anti-abuse now.

## 3. Smart Logger: stacked candidate cards, persistent loop stack

When Smart Logger (Gemini) returns multiple probable food matches with high confidence, don't auto-pick the top one — render them as a stack of cards in the chat (swipeable/stacked card UI), ranked by confidence, so the user can pick a different match if the top guess is wrong.

- Only trigger stacking when Gemini returns ≥2 candidates above a defined confidence threshold (keep threshold as a named constant, not inline magic).
- Single high-confidence match → no stack, log flow proceeds as today.
- **Stack behavior**: the stack does NOT empty/dismiss after a selection. It's a persistent, capped queue of 3–5 entries — when the user picks a card (or dismisses one), the stack re-fills/loops rather than closing. Cap at 5 max entries at once; if new candidates come in from a subsequent query, oldest entries drop off first (FIFO) once past the cap.
- Tapping a card selects that food and proceeds to the quantity/measurement screen (see item 9).
- This is a presentation-layer change only — do not touch Gemini call structure or limits (see top-level warning).

## 4. Smart Logger: open as full screen (not the chat widget)

- Tapping the Smart Logger entry point from wherever it's currently launched should open Smart Logger as its own **full screen**, not the inline chat-box widget.
- The existing chat-box widget behavior stays exactly as-is when Smart Logger is invoked *from within an existing chat context* (if that's a separate entry point in the current code) — audit how Smart Logger is currently triggered from both places before changing anything, since the two entry points must diverge in presentation but not in underlying logic/state handling.

## 5. Search: unified confidence ranking + brand/generic label

- Search results currently come from multiple sources (`community_foods`, OpenFoodFacts, USDA). Results should be ranked in a single merged list by confidence/relevance score, NOT grouped or biased by source — a high-confidence `community_foods` match can rank above a low-confidence OpenFoodFacts match and vice versa.
- Define `confidenceScore` per result: combine text-match quality (query-to-name similarity) with a source/trust weighting (e.g. seeded/verified community entries and OpenFoodFacts trusted higher than an unverified single-use community entry) — use your judgment on exact weights but keep the formula in one place (a single scoring function), not scattered per-source logic.
- Every search result card shows brand: the food's actual brand name if present, or the literal text **"Generic"** if `brand` is null (applies to OpenFoodFacts generic entries, USDA entries, and community entries added without a brand).

## 6. Measurement units: food-appropriate only, standardized

- Each food item (whether from OpenFoodFacts, USDA, Gemini, or `community_foods`) should carry a `validUnits` list rather than exposing every unit (g, ml, cup, piece, etc.) unconditionally.
- Solid/countable foods (e.g. roti, egg, banana) should not offer volume units (ml, l, fl_oz, cup for liquids). Liquid foods should not offer piece-count units. Base this on a food `type`/`category` field if one exists in the data source, or infer from the unit the source data itself provides (most APIs already return a base unit — trust that instead of exposing the full unit enum).
- Standardize the calorie/macro calculation so converting between valid units for a given food is always consistent (single source of truth per-100g or per-base-unit, then multiply — don't store separately-entered values per unit that can drift out of sync).
- This affects the quantity-selection screen's unit picker — audit it, don't rebuild it from scratch if the underlying data model already supports this.

## 7. Remember last-used quantity per food item

- When a user logs a food, store `lastUsedQuantity` + `lastUsedUnit` against that food's identity (its DB id, or a hash of name+brand for API-sourced foods not yet saved locally).
- Next time that same food is selected (via search, Smart Logger, or recents), pre-fill the quantity screen with the last-used quantity/unit instead of a default.
- Store this per-user (not global) — it's a personal habit, not a food-level default.

## 8. Fix: Smart Logger send button blocked by keyboard

Bug: typing in the Smart Logger text field doesn't allow sending until the keyboard is dismissed. This is very likely one of:
- The send button is positioned below the visible viewport when the keyboard is open (layout/`Scaffold` `resizeToAvoidBottomInset` or `SafeArea` issue), or
- The send action is wired only to a keyboard "submit"/IME action that isn't configured, or
- A gesture/focus conflict where the button exists but isn't receiving taps while keyboard has focus.

Diagnose by inspecting the actual widget tree for the Smart Logger input row before assuming which of the above it is. Fix without changing the rest of the input UI (attachment icons, character limit indicators, etc. if present).

## 9. Quantity selection page: show ingredients if present

- If the selected food item has an `ingredients` field (some OpenFoodFacts / community / recipe-derived items will), display it on the quantity-selection screen — collapsible/secondary, not competing with the primary calorie/macro/quantity UI.
- If no ingredients data exists for that food, hide the section entirely — don't show an empty state or "no ingredients available" filler.

## 10. Favorites as its own tab in search

- Search currently has favorite as a button that also surfaces favorited items inside Recents/Custom tabs. Change: favorites gets its **own tab** alongside the existing tabs (e.g. Recents, Custom, Favorites — match whatever the existing tab set is called).
- Favorited items must appear ONLY in the Favorites tab — remove them from showing in Recents or Custom tabs even if they'd otherwise qualify (e.g. a favorited food that was also recently logged should not also show in Recents).
- The button that used to toggle/show favorites is being replaced by the new "add food to database" button (item 2) in that same UI position.

## 11. Subscription/premium removal — ON HOLD

Do not implement yet. Sparsh wants a full list of current premium/gated features first, to decide whether some should be removed outright rather than made free. Once that list is provided and reviewed, this item will be scoped separately.

## 12. FitPoints/consistency streak: barbell plate colors

- Current bronze/silver/gold tiers render as brown/grey/yellow — fix the actual color values to real bronze (`#CD7F32`-ish), silver (`#C0C0C0`-ish), gold (`#FFD700`-ish) tones, not their washed-out equivalents.
- Additionally: the whole barbell (bar + all plates), not just the plates, should render in a single unified color matching the user's current tier (all bronze, all silver, or all gold) — not a bar with different-colored plates. Inspect the `CustomPainter` for the 3D rotating coin/barbell to see how bar and plate colors are currently split, then unify per-tier.

## 13. Fix authorization system

Audit the current auth flow (`features/auth`) end to end: sign-in, session persistence, token refresh, and any route guards. Report and fix concrete bugs found (e.g. broken session restore on app restart, unhandled expired-token state, guest→signed-in migration issues, Firebase rules mismatches) — don't guess in the abstract. If you find the auth system is functionally fine and just need a specific bug reproduced, ask for the exact failure symptom (what happens, when, on which screen) before making speculative changes here, since "fix the auth system" without a concrete repro risks masking the real bug.

---

## Database changes required (consolidated)
- New collection: `community_foods` (item 1) with fields listed there, including `timesLoggedByAdder` and `confidenceScore` (items 2, 5).
- Per-user: `lastUsedQuantity` + `lastUsedUnit` map keyed by food identity (item 7).
- Per-user: `favorites` should already exist — verify its current structure supports being queried independently for its own tab without also being merged into Recents/Custom queries (item 10) — this may require separating a currently-combined query.
- FitPoints: new transaction type/reason for "food entry added" (2 pts, item 2) — reuse the existing FitPoints award pathway (`features/fitpoints`), not the deprecated gamification duplicate.

## Constraints (apply to all items above)
- Don't change existing feature folder structure, theming system, or haptics/animation conventions already established in the codebase.
- Don't touch: Macro Fingerprint, workout/diet plan generation, gamification (Challenges, FitPoints core logic beyond color/new award type), rebalancer, recipes engine, notifications, backup/accounts — unless explicitly required by an item above.
- Migrate the duplicate `fitpoints_service.dart` (gamification vs fitpoints) only if directly touched by item 12's work; otherwise leave as a separate known issue.
- Do not touch Smart Logger's Gemini limits/quota (see warning at top) — ask first.
- Item 11 (subscription removal) is on hold — do not implement until Sparsh provides the premium feature list.
- After implementation, update CHANGELOG.md with one entry per item (1–13, excluding 11 if on hold).
 
App won't award points for just entering but rather when user submit a new food item, the app will tell the user that it will be verified and user will be awarded points after verification but the item can now be used by the user. If the user uses that item for atleast 3 times then the item will be verified and the points will be awarded. Now this isn't an actual verification but the user won't know that (anti abuse method maybe). And once the item is verified it will be shown to everyone using the app.
The non empty behaviour was for accidental swipe. If the user thinks that maybe the next one is more accurate and swipes off the card won't be lost and will come again after 2 cards. Once selected the stack can be removed and only the one selected can be shown. Also the buttons that are currently present will also be usable in the stack and the new (tapping the card) will also be operational for immediately logging (as there are buttons for edit/fav/delete/add).
Smart logger has 2 entry points - from the chatbox on home page and from the button in nav tab. Make both open it as screen instead of widget (forget the widget thing).
Also if the user selects one item everytime irrespective of its confidence score then its score should be increased so it comes to higher rank eventually.