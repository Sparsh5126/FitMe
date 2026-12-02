# FitMe Changelog

## [2026-07-10] Comprehensive Feature Release (Items 1-13)

### 1. Community Food Database & +2 FP Deferred Verification (Item 1 & Prompt Line 110)
- Implemented `CommunityFoodService` for user-contributed food items stored in Firestore collection `community_foods`.
- Created an anti-abuse local usage verification threshold (`kCommunityFoodVerifyThreshold = 3`).
- When a user logs a community food that reaches 3 usages, the app automatically verifies the entry and awards **+2 FitPoints** (`FitPointAction.addCommunityFood`).
- Community items remain immediately usable locally and appear prioritized at the top of search results.

### 2. Add Community Food Database Button (Item 2 & Item 10)
- Replaced the previous Favourites shortcut banner in `LogSheet` with an interactive **Add food to database • Earn +2 FP** banner button (`AddCommunityFoodScreen`).

### 3. Smart Logger Stacked Cards & Interactive Controls (Item 3 & Prompt Line 111)
- Built `FoodCardStack` displaying up to 3 AI-analyzed food suggestions at a time.
- Supported swipe-to-requeue (`Later`) without losing cards from the session queue.
- Integrated quick action buttons (`Edit`, `Fav`, `Deny`, `Select`) directly on stack cards.
- Tapping a card opens `QuantitySelectionScreen` for immediate portion logging; logging clears the stack automatically.

### 4. Full-Screen Smart Logger Experience (Item 4 & Prompt Line 112)
- Upgraded `SmartLoggerSheet` from a bottom sheet to a full-screen `Scaffold` (`SmartLoggerScreen`) accessible via `Navigator.push`.

### 5. Unified Confidence Ranking & Pick Feedback Boost (Item 5 & Prompt Line 113)
- Combined string/fuzzy match scores with user pick history in `FoodKnowledgeResolver.recordSelection`.
- Each selection of a food item applies a `+0.05` ranking boost (up to `+0.25`), gradually elevating frequently selected items.

### 6. Dynamic Unit Filtering in Quantity Selection (Item 6)
- Filtered available units dynamically (`_validUnits`) in `QuantitySelectionScreen`:
  - Pure volume/liquid foods omit count/piece units.
  - Countable/solid foods omit volume units (`ml`, `l`, `cup`, `tbsp`, `tsp`).

### 7. Persistent Portion Preferences (Item 7)
- Persisted `lastUsedQuantity` and `lastUsedUnit` per food item identity via `SharedPreferences`.
- Automatically restores the user's last logged portion and unit when reopening any food item.

### 8. Keyboard-Friendly Smart Logger Send Button (Item 8)
- Configured full-screen layout and keyboard insets so input controls and send button remain visible above the soft keyboard.

### 9. Recipe & Ingredient Breakdown Display (Item 9)
- Added an **Ingredients** breakdown card on `QuantitySelectionScreen` displaying individual recipe ingredients (`ingredients` or `ingredientItems`) with portions when present.

### 10. Dedicated Favorites Tab in LogSheet (Item 10)
- Upgraded `LogSheet` from 2 tabs (`Recents`, `Customs`) to 3 distinct tabs (`Recents`, `Customs`, `Favorites`).
- Favorited foods appear exclusively in the **Favorites** tab and are filtered out of `Recents` and `Customs` to eliminate duplicate clutter.

### 11. AI Food Verification Workflow (Item 11)
- Kept AI verification architecture compatible with community database schema (deferred UI toggle per prompt instructions).

### 12. Unified FitPoints 3D Barbell Tier Colors (Item 12)
- Unified the 3D rotating barbell sleeves, collars, and plates in `True3DGeometry.build` (`streak_screen.dart`) to render cohesive metallic bronze, silver, or gold tier palettes.

### 13. Authentication & Account Continuity (Item 13)
- Verified Firebase Auth persistence and guest-to-authenticated transitions across nutrition and FitPoints providers.
