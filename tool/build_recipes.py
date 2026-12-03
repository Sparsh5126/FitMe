"""Generates lib/features/recipes/data/recipes_data.dart.

Each ingredient names a source food and a weight in grams; its calories and
macros are computed from that source's per-100 g values, and the recipe
totals are the sum. No macro is typed by hand.

Sources:
  usda:<fdc_id>  USDA FoodData Central, SR Legacy (April 2018), public domain.
  fitme:paneer   The app's own Paneer entry (assets/common_foods.json, cf019).
                 Neither USDA nor INDB lists plain paneer, so this one value is
                 an unsourced estimate (265 kcal, P18 C3 F20 per 100 g).

Usage:  python tool/build_recipes.py <path-to-unzipped-SR-Legacy-folder>
"""

import csv
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "lib" / "features" / "recipes" / "data" / "recipes_data.dart"
KCAL, PROTEIN, CARBS, FAT = "1008", "1003", "1005", "1004"
FITME = {"paneer": (265, 18, 3, 20)}

# Ingredient sources: short key -> (display name, source).
ING = {
    "oats": ("Rolled Oats", "usda:173904"),
    "whey": ("Whey Protein", "usda:173180"),
    "milk": ("Milk (toned 2%)", "usda:171267"),
    "banana": ("Banana", "usda:173944"),
    "pb": ("Peanut Butter", "usda:172470"),
    "honey": ("Honey", "usda:169640"),
    "egg": ("Egg", "usda:171287"),
    "eggwhite": ("Egg White", "usda:172183"),
    "chicken": ("Chicken Breast (cooked)", "usda:171477"),
    "thigh": ("Chicken Thigh, skinless", "usda:172388"),
    "mince": ("Chicken Mince", "usda:171117"),
    "tuna": ("Tuna in Water (drained)", "usda:171986"),
    "salmon": ("Salmon", "usda:175168"),
    "rice": ("Cooked White Rice", "usda:168878"),
    "quinoa": ("Cooked Quinoa", "usda:168917"),
    "sweetpotato": ("Sweet Potato", "usda:168483"),
    "potato": ("Boiled Potato", "usda:170440"),
    "bread": ("Whole Wheat Bread", "usda:172688"),
    "tortilla": ("Whole Wheat Tortilla", "usda:174081"),
    "atta": ("Whole Wheat Flour (atta)", "usda:168893"),
    "besan": ("Besan (gram flour)", "usda:174288"),
    "paneer": ("Paneer", "fitme:paneer"),
    "tofu": ("Firm Tofu", "usda:172448"),
    "soya": ("Soya Chunks (dry)", "usda:174275"),  # defatted soy flour = TVP
    "chana": ("Boiled Chickpeas", "usda:173757"),
    "rajma": ("Boiled Rajma", "usda:173740"),
    "moong": ("Boiled Moong Dal", "usda:174257"),
    "masoor": ("Boiled Masoor Dal", "usda:172421"),
    "sprouts": ("Moong Sprouts", "usda:169957"),
    "greek": ("Greek Yogurt (nonfat)", "usda:170894"),
    "curd": ("Curd (whole milk)", "usda:171284"),
    "cottage": ("Cottage Cheese (1%)", "usda:173417"),
    "strawberry": ("Strawberries", "usda:167762"),
    "chia": ("Chia Seeds", "usda:170554"),
    "almond": ("Almonds", "usda:170567"),
    "onion": ("Onion", "usda:170000"),
    "tomato": ("Tomato", "usda:170457"),
    "capsicum": ("Capsicum", "usda:170427"),
    "peas": ("Green Peas", "usda:170017"),
    "cucumber": ("Cucumber", "usda:168409"),
    "lettuce": ("Lettuce", "usda:169247"),
    "spinach": ("Spinach", "usda:168462"),
    "broccoli": ("Broccoli", "usda:169967"),
    "carrot": ("Carrot", "usda:170393"),
    "oil": ("Cooking Oil", "usda:172336"),
    "olive": ("Olive Oil", "usda:171413"),
    "ghee": ("Ghee", "usda:173412"),
}

# (id, title, emoji, tags, minutes, [(ing, grams, amount, unit)], steps)
# amount/unit is what the user sees; grams drives the numbers. For "g" and
# "ml" the amount equals grams.
G = lambda k, g: (k, g, g, "g")
ML = lambda k, g: (k, g, g, "ml")
PC = lambda k, g, n: (k, g * n, n, "piece")

RECIPES = [
    ("r001", "High Protein Oats Bowl", "🥣", ["breakfast", "high-protein", "quick"], 5,
     [G("oats", 50), ("whey", 30, 1, "scoop"), ML("milk", 200), PC("banana", 118, 0.5), G("pb", 8)],
     ["Microwave oats with milk for 2–3 minutes, stirring halfway.",
      "Let it cool a minute, then stir in the whey until smooth.",
      "Top with sliced banana and the peanut butter."]),
    ("r002", "Paneer Bhurji Wrap", "🌯", ["lunch", "vegetarian", "high-protein"], 15,
     [PC("tortilla", 46, 1), G("paneer", 100), G("onion", 40), G("tomato", 50), G("capsicum", 30), G("oil", 5)],
     ["Sauté onion in oil until soft, add tomato and capsicum.",
      "Crumble in the paneer with salt, turmeric and chilli; cook 3 minutes.",
      "Warm the tortilla, fill and roll."]),
    ("r003", "Mass Gainer Smoothie", "🥤", ["high-calorie", "post-workout", "quick"], 5,
     [ML("milk", 350), PC("banana", 118, 2), G("oats", 40), G("pb", 32), ("whey", 30, 1, "scoop"), G("honey", 21)],
     ["Blend everything with a few ice cubes until smooth.",
      "Drink within 30 minutes of training or as a snack."]),
    ("r004", "Dal Chawal with Curd", "🍛", ["lunch", "budget", "vegetarian"], 25,
     [G("rice", 200), G("masoor", 150), G("curd", 100), G("ghee", 5)],
     ["Pressure-cook masoor dal with turmeric and salt (2–3 whistles).",
      "Temper with ghee, cumin and garlic; pour over the dal.",
      "Serve with rice and a bowl of curd."]),
    ("r005", "Chicken Rice Bowl", "🍗", ["lunch", "high-protein", "post-workout", "non-veg"], 25,
     [G("chicken", 150), G("rice", 180), G("broccoli", 100), G("oil", 5)],
     ["Season chicken with salt, pepper, garlic and paprika.",
      "Pan-sear 5–6 minutes a side until cooked through; rest and slice.",
      "Steam the broccoli and serve over rice."]),
    ("r006", "Masala Omelette with Toast", "🍳", ["breakfast", "quick", "non-veg"], 10,
     [PC("egg", 50, 3), G("onion", 30), G("tomato", 30), G("oil", 5), PC("bread", 32, 2)],
     ["Whisk eggs with chopped onion, tomato, chilli, salt and coriander.",
      "Cook in oil on medium heat, fold when set.",
      "Serve with toasted bread."]),
    ("r007", "Egg White Scramble", "🥚", ["breakfast", "high-protein", "quick", "non-veg"], 8,
     [PC("eggwhite", 33, 6), PC("egg", 50, 1), G("spinach", 30), G("onion", 20), G("oil", 3)],
     ["Wilt spinach and onion in oil.",
      "Add whites and the whole egg; stir gently until just set.",
      "Season with salt, pepper and chilli flakes."]),
    ("r008", "Grilled Chicken Salad", "🥗", ["lunch", "high-protein", "non-veg"], 20,
     [G("chicken", 150), G("lettuce", 80), G("cucumber", 60), G("tomato", 60), G("chana", 60), G("olive", 10)],
     ["Grill seasoned chicken and slice.",
      "Toss lettuce, cucumber, tomato and chickpeas.",
      "Top with chicken; dress with olive oil, lemon, salt and pepper."]),
    ("r009", "Tuna Sandwich", "🥪", ["lunch", "quick", "high-protein", "non-veg"], 5,
     [G("tuna", 100), PC("bread", 32, 2), G("greek", 30), G("onion", 20), G("lettuce", 20)],
     ["Mix tuna with Greek yogurt, chopped onion, salt and pepper.",
      "Spread on bread with lettuce and close."]),
    ("r010", "Greek Yogurt Parfait", "🍓", ["breakfast", "quick", "vegetarian", "high-protein"], 5,
     [G("greek", 200), G("strawberry", 80), G("oats", 30), G("chia", 10), G("honey", 10)],
     ["Layer yogurt, strawberries and oats in a glass.",
      "Top with chia seeds and a drizzle of honey."]),
    ("r011", "Soya Chunks Curry", "🍲", ["lunch", "budget", "vegetarian", "high-protein"], 25,
     [G("soya", 50), G("onion", 60), G("tomato", 80), G("curd", 30), G("oil", 7)],
     ["Boil soya chunks 5 minutes, squeeze out the water.",
      "Cook onion in oil until golden; add ginger-garlic, tomato and spices.",
      "Add soya and whisked curd, simmer 10 minutes."]),
    ("r012", "Besan Chilla", "🥞", ["breakfast", "budget", "vegetarian"], 15,
     [G("besan", 60), G("onion", 30), G("tomato", 30), G("spinach", 20), G("oil", 5)],
     ["Whisk besan with water, salt, ajwain and turmeric into a thin batter.",
      "Stir in chopped onion, tomato and spinach.",
      "Spread on a hot greased pan; cook both sides until golden."]),
    ("r013", "Chana Chaat", "🥙", ["quick", "budget", "vegetarian"], 10,
     [G("chana", 150), G("onion", 40), G("tomato", 50), G("cucumber", 50)],
     ["Mix chickpeas with chopped onion, tomato and cucumber.",
      "Season with lemon, chaat masala, salt and coriander."]),
    ("r014", "Rajma Chawal", "🫘", ["lunch", "budget", "vegetarian"], 40,
     [G("rajma", 150), G("rice", 200), G("onion", 50), G("tomato", 80), G("oil", 7)],
     ["Cook onion in oil, add ginger-garlic, tomato and rajma masala.",
      "Add boiled rajma with some cooking water; simmer 15 minutes.",
      "Serve over rice."]),
    ("r015", "Overnight Protein Oats", "🫙", ["breakfast", "high-protein", "quick"], 5,
     [G("oats", 50), ML("milk", 150), G("greek", 100), G("chia", 10), PC("banana", 118, 0.5)],
     ["Stir oats, milk, yogurt and chia together in a jar.",
      "Refrigerate overnight; top with banana in the morning."]),
    ("r016", "Peanut Butter Banana Toast", "🍞", ["breakfast", "quick", "vegetarian", "budget"], 5,
     [PC("bread", 32, 2), G("pb", 32), PC("banana", 118, 1)],
     ["Toast the bread, spread peanut butter.",
      "Top with banana slices and a pinch of cinnamon."]),
    ("r017", "Tofu Veg Stir Fry", "🥢", ["lunch", "vegetarian", "high-protein"], 20,
     [G("tofu", 200), G("broccoli", 80), G("capsicum", 60), G("carrot", 50), G("rice", 150), G("oil", 7)],
     ["Press and cube tofu; sear in oil until golden.",
      "Add vegetables and stir-fry 4 minutes with soy sauce, garlic and chilli.",
      "Serve over rice."]),
    ("r018", "Paneer Tikka", "🍢", ["vegetarian", "high-protein"], 30,
     [G("paneer", 150), G("curd", 50), G("capsicum", 60), G("onion", 50), G("oil", 5)],
     ["Marinate paneer and vegetables in curd, tikka masala and salt for 20 minutes.",
      "Skewer and grill or air-fry at 200 °C for 10–12 minutes."]),
    ("r019", "Moong Sprouts Salad", "🌱", ["quick", "budget", "vegetarian"], 10,
     [G("sprouts", 150), G("chana", 60), G("onion", 30), G("tomato", 40), G("cucumber", 40)],
     ["Steam sprouts 3 minutes (optional) and cool.",
      "Mix with chopped vegetables, lemon, salt and chaat masala."]),
    ("r020", "Protein Pancakes", "🥞", ["breakfast", "post-workout", "high-protein"], 15,
     [G("oats", 40), ("whey", 30, 1, "scoop"), PC("egg", 50, 2), PC("banana", 118, 0.5), ML("milk", 60)],
     ["Blend everything into a thick batter.",
      "Cook small pancakes on a lightly greased pan, 1–2 minutes a side."]),
    ("r021", "Chicken Keema Matar", "🍛", ["dinner", "high-protein", "non-veg"], 30,
     [G("mince", 150), G("peas", 60), G("onion", 60), G("tomato", 80), G("oil", 7)],
     ["Brown onion in oil, add ginger-garlic and spices.",
      "Add mince and cook until no longer pink; add tomato and peas.",
      "Simmer 10 minutes. Serve with roti or rice."]),
    ("r022", "Salmon with Sweet Potato", "🐟", ["dinner", "high-protein", "non-veg"], 30,
     [G("salmon", 150), G("sweetpotato", 200), G("broccoli", 100), G("olive", 5)],
     ["Bake sweet potato wedges at 200 °C for 25 minutes.",
      "Season salmon and pan-sear 4 minutes a side.",
      "Serve with steamed broccoli."]),
    ("r023", "Cottage Cheese Fruit Bowl", "🍓", ["breakfast", "quick", "vegetarian", "high-protein"], 3,
     [G("cottage", 200), G("strawberry", 100), G("almond", 15)],
     ["Top cottage cheese with strawberries and almonds."]),
    ("r024", "Chicken Thigh & Quinoa", "🍗", ["dinner", "high-protein", "non-veg"], 30,
     [G("thigh", 150), G("quinoa", 150), G("spinach", 40), G("tomato", 60), G("olive", 5)],
     ["Season thighs and roast at 210 °C for 22–25 minutes.",
      "Toss quinoa with spinach, tomato, olive oil and lemon.",
      "Serve together."]),
    ("r025", "Moong Dal Khichdi", "🍲", ["dinner", "budget", "vegetarian"], 25,
     [G("moong", 120), G("rice", 150), G("carrot", 40), G("peas", 40), G("ghee", 7)],
     ["Pressure-cook rice and moong dal with turmeric, salt and vegetables.",
      "Temper with ghee, cumin and hing; stir through."]),
    ("r026", "Aloo Paratha with Curd", "🫓", ["breakfast", "vegetarian", "high-calorie"], 30,
     [G("atta", 80), G("potato", 120), G("ghee", 10), G("curd", 100)],
     ["Knead atta into a soft dough.",
      "Mash potato with salt, chilli and coriander; stuff into 2 dough balls and roll.",
      "Cook on a tawa with ghee; serve with curd."]),
]


def dart_str(s: str) -> str:
    return "'" + s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$") + "'"


def num(x: float) -> str:
    return str(int(x)) if float(x).is_integer() else f"{x:g}"


def main(folder: str):
    d = Path(folder)
    need = {src.split(":")[1] for _, src in ING.values() if src.startswith("usda:")}
    per100 = {}
    for r in csv.DictReader(open(d / "food_nutrient.csv", encoding="utf-8")):
        if r["fdc_id"] in need and r["nutrient_id"] in (KCAL, PROTEIN, CARBS, FAT):
            per100.setdefault(r["fdc_id"], {})[r["nutrient_id"]] = float(r["amount"])

    def values(key):
        _, src = ING[key]
        kind, ref = src.split(":")
        if kind == "fitme":
            return FITME[ref]
        n = per100[ref]
        return n[KCAL], n[PROTEIN], n[CARBS], n[FAT]

    lines = [
        "// GENERATED by tool/build_recipes.py from USDA FoodData Central values.",
        "// Do not edit macros by hand: change the recipe in the script and re-run.",
        "",
        "import 'package:fitme/features/recipes/models/recipe_model.dart';",
        "import 'package:fitme/features/nutrition/models/custom_meal_ingredient.dart';",
        "",
        "final List<RecipeModel> predefinedRecipes = [",
    ]
    for rid, title, emoji, tags, mins, ings, steps in RECIPES:
        tot = [0.0] * 4
        ing_lines = []
        for key, grams, amount, unit in ings:
            v = [x * grams / 100 for x in values(key)]
            tot = [a + b for a, b in zip(tot, v)]
            c, p, cb, f = (round(x) for x in v)
            ing_lines.append(
                f"      CustomMealIngredient(foodId: 'ing_{key}', name: {dart_str(ING[key][0])}, "
                f"amount: {num(amount)}, unit: '{unit}', calories: {c}, protein: {p}, carbs: {cb}, fats: {f}, "
                f"baseAmount: {num(amount)}, baseCal: {c}, basePro: {p}, baseCarb: {cb}, baseFat: {f}),"
            )
        c, p, cb, f = (round(x) for x in tot)
        lines += [
            "  RecipeModel(",
            f"    id: '{rid}',",
            f"    title: {dart_str(title)},",
            f"    emoji: '{emoji}',",
            f"    tags: [{', '.join(dart_str(t) for t in tags)}],",
            f"    prepMinutes: {mins},",
            f"    calories: {c}, protein: {p}, carbs: {cb}, fats: {f},",
            "    ingredients: [",
            *ing_lines,
            "    ],",
            "    steps: [",
            *[f"      {dart_str(s)}," for s in steps],
            "    ],",
            "  ),",
        ]
        print(f"{title:30} {c:4} kcal  P{p:3} C{cb:3} F{f:3}")
    lines.append("];")
    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main(sys.argv[1])
