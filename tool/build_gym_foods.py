"""Builds assets/gym_foods.json from USDA FoodData Central (SR Legacy).

Source: U.S. Department of Agriculture, Agricultural Research Service.
FoodData Central, SR Legacy (April 2018). fdc.nal.usda.gov. Public domain
(CC0). Bulk CSV: FoodData_Central_sr_legacy_food_csv_2018-04.zip.

Every value comes from USDA's per-100 g figures. A serving is either a USDA
portion record (e.g. "1 large" egg = 50 g, matched by its modifier text) or a
fixed gram amount stated below (e.g. a 30 g scoop), scaled from per-100 g.
Nothing is typed in by hand except names and serving choices.

Usage:  python tool/build_gym_foods.py <path-to-unzipped-SR-Legacy-folder>
"""

import csv
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "gym_foods.json"

# Nutrient ids in FoodData Central.
KCAL, PROTEIN, CARBS, FAT = "1008", "1003", "1005", "1004"

# (app name, fdc_id, serving)
# serving: ("portion", "<USDA modifier>", unit)  -> USDA's own gram weight
#          ("grams", g, unit, "description")     -> fixed weight, scaled
#          None                                   -> per 100 g
FOODS = [
    # Eggs
    ("Boiled Egg (large)", "173424", ("portion", "large", "piece")),
    ("Whole Egg, raw (large)", "171287", ("portion", "large", "piece")),
    ("Egg White (large)", "172183", ("portion", "large", "piece")),
    ("Egg Yolk (large)", "172184", ("grams", 17, "piece", "1 large yolk ≈ 17 g")),
    ("Fried Egg (large)", "173423", ("portion", "large", "piece")),
    ("Scrambled Egg (1 large egg)", "172187", ("portion", "large", "piece")),
    ("Poached Egg (large)", "172186", ("portion", "large", "piece")),
    ("Omelette (1 large egg)", "172185", ("portion", "large", "piece")),
    # Chicken and other meat
    ("Chicken Breast, cooked (roasted)", "171477", None),
    ("Chicken Breast, cooked (half breast)", "171477",
     ("portion", "breast, bone and skin removed", "piece")),
    ("Chicken Thigh, cooked (skinless)", "172388", None),
    ("Chicken Drumstick, cooked (skinless)", "172376", None),
    ("Chicken Wing, cooked (with skin)", "173630", None),
    ("Chicken Mince, cooked", "171117", None),
    ("Turkey Breast, roasted", "174516", None),
    ("Lean Beef Mince 95%, cooked", "171791", None),
    ("Sirloin Steak, lean, cooked", "168634", None),
    # Fish and seafood
    ("Tuna, canned in water (drained)", "171986", None),
    ("Salmon, cooked", "175168", None),
    ("Tilapia, cooked", "175177", None),
    ("Cod, cooked", "171956", None),
    ("Prawns / Shrimp, cooked", "175180", None),
    # Dairy and protein powders
    ("Whey Protein (1 scoop)", "173180", ("grams", 30, "scoop", "1 scoop ≈ 30 g")),
    # Not included: USDA's generic "whey isolate" and "soy protein powder"
    # (58 g protein/100 g) don't match current isolates (~90 g); use the
    # product label or online search for those.
    ("Greek Yogurt, plain nonfat", "170894", None),
    ("Greek Yogurt, plain lowfat", "170903", None),
    ("Cottage Cheese, lowfat 1%", "173417", None),
    ("Mozzarella, part skim", "170847", None),
    ("Milk, whole (glass)", "171265", ("grams", 250, "glass", "1 glass ≈ 250 ml")),
    ("Milk, toned 2% (glass)", "171267", ("grams", 250, "glass", "1 glass ≈ 250 ml")),
    ("Milk, skimmed (glass)", "171269", ("grams", 250, "glass", "1 glass ≈ 250 ml")),
    # Plant protein
    ("Tofu, firm", "172448", None),
    ("Tempeh", "174272", None),
    ("Soybeans, boiled", "174271", None),
    ("Edamame, cooked", "168411", None),
    ("Chickpeas (kabuli chana), boiled", "173757", None),
    ("Lentils (masoor), boiled", "172421", None),
    ("Kidney Beans (rajma), boiled", "173740", None),
    # Carbs
    ("Oats, rolled (dry)", "173904", ("grams", 40, "serving", "40 g dry")),
    ("Oatmeal, cooked with water", "173905", None),
    ("White Rice, cooked", "168878", None),
    ("Quinoa, cooked", "168917", None),
    ("Sweet Potato, baked", "168483", None),
    ("Potato, boiled", "170440", None),
    ("Whole Wheat Bread (slice)", "172688", ("grams", 32, "slice", "1 slice ≈ 32 g")),
    ("Pasta, cooked", "169737", None),
    # Nuts, seeds, fats
    ("Peanut Butter (1 tbsp)", "172470", ("grams", 16, "tbsp", "1 tbsp ≈ 16 g")),
    ("Almonds (handful)", "170567", ("grams", 28, "serving", "about 23 almonds ≈ 28 g")),
    ("Walnuts (handful)", "170187", ("grams", 28, "serving", "about 14 halves ≈ 28 g")),
    ("Peanuts, dry roasted (handful)", "173806", ("grams", 28, "serving", "≈ 28 g")),
    ("Chia Seeds (1 tbsp)", "170554", ("grams", 12, "tbsp", "1 tbsp ≈ 12 g")),
    ("Flaxseed (1 tbsp)", "169414", ("grams", 10, "tbsp", "1 tbsp ≈ 10 g")),
    ("Pumpkin Seeds (1 tbsp)", "170556", ("grams", 10, "tbsp", "1 tbsp ≈ 10 g")),
    ("Olive Oil (1 tbsp)", "171413", ("grams", 13.5, "tbsp", "1 tbsp ≈ 13.5 g")),
    ("Ghee (1 tsp)", "173412", ("grams", 5, "tsp", "1 tsp ≈ 5 g")),
    ("Butter (1 tsp)", "173430", ("grams", 5, "tsp", "1 tsp ≈ 5 g")),
    ("Honey (1 tbsp)", "169640", ("grams", 21, "tbsp", "1 tbsp ≈ 21 g")),
    # Fruit and veg
    ("Banana (medium)", "173944", ("portion", "medium (7\" to 7-7/8\" long)", "piece")),
    ("Apple (medium)", "171688", ("portion", "medium (3\" dia)", "piece")),
    ("Orange (medium)", "169097", ("portion", "fruit (2-5/8\" dia)", "piece")),
    ("Watermelon (cup, diced)", "167765", ("portion", "cup, diced", "cup")),
    ("Papaya (cup, cubes)", "169926", ("portion", "cup 1\" pieces", "cup")),
    ("Pineapple (cup, chunks)", "168193", ("portion", "cup, chunks", "cup")),
    ("Grapes (cup)", "174683", ("portion", "cup", "cup")),
    ("Mango (cup, pieces)", "169910", ("portion", "cup pieces", "cup")),
    ("Guava (fruit)", "173044", ("portion", "fruit, without refuse", "piece")),
    ("Pomegranate (½ cup arils)", "169134", ("grams", 87, "serving", "½ cup arils ≈ 87 g")),
    ("Strawberries (cup)", "167762", ("portion", "cup, whole", "cup")),
    ("Avocado", "171705", None),
    ("Broccoli, boiled", "169967", None),
    ("Spinach, raw", "168462", None),
    # Drinks
    ("Black Coffee (cup)", "171890", ("grams", 240, "cup", "1 cup ≈ 240 ml")),
    ("Black Tea (cup)", "173227", ("grams", 240, "cup", "1 cup ≈ 240 ml")),
    ("Orange Juice, fresh (glass)", "169098", ("grams", 250, "glass", "1 glass ≈ 250 ml")),
    ("Coconut Water (glass)", "174831", ("grams", 250, "glass", "1 glass ≈ 250 ml")),
]


def main(folder: str):
    d = Path(folder)
    rows = lambda name: csv.DictReader(open(d / name, encoding="utf-8"))
    desc = {r["fdc_id"]: r["description"] for r in rows("food.csv")}
    ids = {f[1] for f in FOODS}
    per100 = {}
    for r in rows("food_nutrient.csv"):
        if r["fdc_id"] in ids and r["nutrient_id"] in (KCAL, PROTEIN, CARBS, FAT):
            per100.setdefault(r["fdc_id"], {})[r["nutrient_id"]] = float(r["amount"])
    portions = {}
    for r in rows("food_portion.csv"):
        if r["fdc_id"] in ids:
            portions.setdefault(r["fdc_id"], []).append(r)

    out, problems = [], []
    for name, fdc, serving in FOODS:
        if fdc not in desc or len(per100.get(fdc, {})) < 4:
            problems.append(f"{name}: fdc {fdc} missing or incomplete")
            continue
        n = per100[fdc]
        item = {"id": f"gym_{fdc}", "name": name, "source": "USDA SR Legacy",
                "usdaDescription": desc[fdc]}
        if serving is None:
            grams, unit, amount, sdesc = 100, "g", 100, None
        elif serving[0] == "portion":
            match = [p for p in portions.get(fdc, [])
                     if p["modifier"] == serving[1] and float(p["amount"]) in (0.5, 1)]
            if not match:
                problems.append(f"{name}: no USDA portion '{serving[1]}' "
                                f"(have {[p['modifier'] for p in portions.get(fdc, [])]})")
                continue
            p = match[0]
            grams = float(p["gram_weight"])  # USDA's weight for that amount
            unit, amount = serving[2], 1
            sdesc = f"1 {serving[2]} ≈ {round(grams)} g (USDA: {p['amount']} {serving[1]})"
        else:
            _, grams, unit, sdesc = serving
            amount = 1
        f = grams / 100
        item.update(
            calories=round(n[KCAL] * f), protein=round(n[PROTEIN] * f),
            carbs=round(n[CARBS] * f), fats=round(n[FAT] * f),
            consumedAmount=amount, consumedUnit=unit,
        )
        if unit != "g":
            item["servingWeightGrams"] = round(grams, 1)
            item["servingDescription"] = sdesc
        out.append(item)

    OUT.write_text(json.dumps(out, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"gym_foods: {len(out)} items")
    for p in problems:
        print("  PROBLEM:", p)


if __name__ == "__main__":
    main(sys.argv[1])
