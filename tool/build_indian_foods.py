"""Builds assets/indian_foods.json from the Indian Nutrient Databank (INDB).

Source: Vijayakumar A, Dubasi HB, Awasthi A, Jaacks LM. "Development of an
Indian Food Composition Database." Current Developments in Nutrition, 2024.
doi:10.1016/j.cdnut.2024.103790 (open access, CC BY). Data from
github.com/lindsayjaacks/Indian-Nutrient-Databank-INDB- (INDB.xlsx).

INDB computes each recipe from its raw ingredients (IFCT 2017 and others).
Some recipes are clearly off, mostly deep-fried items that count all the frying
oil, and some serving weights are implausible. This script never edits a
value; it only drops rows that fail the checks below, or falls back from the
per-serving figure to the per-100 g figure when only the serving looks wrong.

Usage:  python tool/build_indian_foods.py <path-to-INDB.xlsx>
Needs:  openpyxl
"""

import json
import re
import sys
from pathlib import Path

import openpyxl

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "indian_foods.json"
COMMON = ROOT / "assets" / "common_foods.json"
GYM = ROOT / "assets" / "gym_foods.json"  # from tool/build_gym_foods.py

# Units INDB uses -> the unit the app understands, plus a plausible weight
# range in grams for ONE such serving. Outside the range, use per-100 g.
UNIT_MAP = {
    "bowl": ("katori", 80, 400), "small bowl": ("katori", 50, 250),
    "soup bowl": ("katori", 100, 400), "katori": ("katori", 50, 300),
    "plate": ("plate", 100, 600), "dish": ("plate", 100, 600),
    "portion": ("serving", 50, 400), "serving": ("serving", 50, 400),
    "glass": ("glass", 120, 400), "tall glass": ("glass", 150, 450),
    "cup": ("cup", 80, 300), "tea cup": ("cup", 60, 250),
    "ice cream cup": ("cup", 50, 200), "tablespoon": ("tbsp", 5, 30),
}
# Countable items: one piece should weigh 5-200 g.
PIECE_UNITS = {
    "piece", "biscuit", "cookie", "poori", "parantha", "paratha", "egg",
    "cutlet", "slice", "triangle", "sandwich", "pancake", "idli", "dosa",
    "chapati", "roti", "ladoo", "laddoo", "samosa", "kachori", "vada",
    "tikki", "kebab", "kabab", "roll", "muffin", "cake", "bar", "uttapam",
    "cheela", "chilla", "momo", "pakora", "bun", "burger", "pizza slice",
    "chicken breast", "fillet", "patty", "square", "barfi", "toast",
}
FRIED = re.compile(
    r"\b(poori|puri|pakora|pakoda|bhajji?a?|samosa|kachori|vada|bhatura|"
    r"cutlet|fritters?|fried|chakli|mathri|namak ?para|shakar ?para|"
    r"jalebi|gulab jamun|balushahi|imarti|malpua)\b",
    re.I,
)


def clean(name: str) -> str:
    name = name.replace("�", " ").replace("\xa0", " ")
    return re.sub(r"\s+", " ", name).strip()


def atwater_ok(kcal, p, c, f, tol=0.20):
    est = 4 * p + 4 * c + 9 * f
    if kcal <= 0:
        return False
    return abs(est - kcal) / kcal <= tol or abs(est - kcal) <= 15


def _variants(text: str):
    """'Potato parantha/paratha' -> {'potato parantha', 'potato paratha'}.
    A slash offers alternatives for that word only, not a new standalone name.
    A slash between whole phrases ('Dahi bhaat/ Perugu annam') splits phrases."""
    out = set()
    for phrase in re.split(r"\s*/\s+|\s+/\s*", text):  # spaced slash = phrases
        options = [[]]
        for tok in phrase.split():
            alts = [a for a in tok.split("/") if a]
            options = [o + [a] for o in options for a in alts]
        for o in options:
            p = re.sub(r"[^a-z ]", " ", " ".join(o).lower())
            p = re.sub(r"\s+", " ", p).strip()
            if p:
                out.add(p)
    return out


def keys_for(name: str):
    """Full lower-case names an item is known by: the English name and each
    bracketed alternative, with slash variants expanded."""
    out = set()
    eng = re.sub(r"\(.*?\)", "", name)
    for part in [eng] + re.findall(r"\((.*?)\)", name):
        out |= _variants(part)
    return out


def main(xlsx: str):
    wb = openpyxl.load_workbook(xlsx, read_only=True, data_only=True)
    rows = list(wb.worksheets[0].iter_rows(values_only=True))
    ix = {c: i for i, c in enumerate(rows[0])}

    common = json.loads(COMMON.read_text(encoding="utf-8"))
    # The original list padded 95 foods into 500 with numbered copies
    # ("Aloo Gobi 96") carrying invented macros. Keep only the real ones.
    common = [f for f in common if not re.search(r"\s\d+$", f["name"])]
    gym = json.loads(GYM.read_text(encoding="utf-8")) if GYM.exists() else []
    known = set()
    for f in common + gym:
        known |= keys_for(f["name"])
        for a in f.get("aliases", []):
            known |= keys_for(a)

    seen = set()
    out, report = [], {"kept_serving": 0, "kept_per100g": 0, "dropped": {}}

    def drop(reason, name):
        report["dropped"].setdefault(reason, []).append(name)

    for r in rows[1:]:
        code, name = r[ix["food_code"]], clean(r[ix["food_name"]] or "")
        g = lambda col: float(r[ix[col]] or 0)
        kcal, p, c, f = g("energy_kcal"), g("protein_g"), g("carb_g"), g("fat_g")
        if not name or kcal <= 0:
            drop("no data", name)
            continue
        if not atwater_ok(kcal, p, c, f):
            drop("energy does not match macros", name)
            continue
        if kcal > 600:
            drop("over 600 kcal per 100 g", name)
            continue
        # Fried snacks and sweets rarely exceed ~30 g fat per 100 g once
        # drained; INDB's that do count the whole frying medium.
        if FRIED.search(name) and (kcal > 450 or f > 30):
            drop("fried, frying oil likely over-counted", name)
            continue
        if keys_for(name) & known:
            drop("already in common foods", name)
            continue
        main_name = _variants(re.sub(r"\(.*?\)", "", name))
        if main_name & seen:
            drop("duplicate within INDB", name)
            continue

        item = {"id": f"indb_{code}", "name": name, "source": "INDB"}
        unit_raw = (r[ix["servings_unit"]] or "").strip().lower()
        s_kcal = float(r[ix["unit_serving_energy_kcal"]] or 0)
        grams = s_kcal / kcal * 100 if s_kcal else 0
        unit, lo, hi = UNIT_MAP.get(unit_raw, (None, 0, 0))
        if unit is None and unit_raw in PIECE_UNITS:
            unit, lo, hi = "piece", 5, 200
        use_serving = unit and lo <= grams <= hi and s_kcal <= 1100
        if use_serving:
            sg = lambda col: float(r[ix["unit_serving_" + col]] or 0)
            item.update(
                calories=round(s_kcal), protein=round(sg("protein_g")),
                carbs=round(sg("carb_g")), fats=round(sg("fat_g")),
                consumedAmount=1, consumedUnit=unit,
                servingWeightGrams=round(grams),
                servingDescription=f"1 {unit_raw} ≈ {round(grams)} g",
            )
            report["kept_serving"] += 1
        else:
            item.update(
                calories=round(kcal), protein=round(p), carbs=round(c),
                fats=round(f), consumedAmount=100, consumedUnit="g",
            )
            report["kept_per100g"] += 1
        seen |= main_name  # INDB repeats a few dishes under the same name
        out.append(item)

    out.sort(key=lambda x: x["name"].lower())
    OUT.write_text(json.dumps(out, ensure_ascii=False, indent=1), encoding="utf-8")
    COMMON.write_text(json.dumps(common, ensure_ascii=False, indent=1), encoding="utf-8")

    print(f"common_foods: kept {len(common)} real entries")
    print(f"indian_foods: {len(out)} items "
          f"({report['kept_serving']} per serving, {report['kept_per100g']} per 100 g)")
    for reason, names in report["dropped"].items():
        print(f"  dropped {len(names):4d}: {reason}  e.g. {names[:4]}")


if __name__ == "__main__":
    main(sys.argv[1])
