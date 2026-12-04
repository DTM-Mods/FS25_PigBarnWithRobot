"""Offline checks of the mod's data: modDesc.xml, the barn and robot XML, the robot i3d, the images, the README and
the build settings, against docs/specs (MOD, STORE, BARN, ROBOT). Standard library only.
Usage: python tests/test_data.py        exit code 0 = all passed"""
import os
import re
import sys
import xml.etree.ElementTree as ET

sys.dont_write_bytecode = True

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FAILS = []
COUNT = [0]


def check(ok, msg):
    COUNT[0] += 1
    if not ok:
        FAILS.append(msg)
        print("FAIL " + msg)


def path(*p):
    return os.path.join(PROJ, *p)


def read(name):
    with open(path(name), encoding="utf-8") as fh:
        return fh.read()


def code_of(lua_text):
    """The Lua source without comments (enough for these files: no '--' inside strings)."""
    return "\n".join(line.split("--")[0] for line in lua_text.splitlines())


MD = ET.parse(path("modDesc.xml")).getroot()
BARN = ET.parse(path("placeables", "pigBarnRobot.xml")).getroot()
ROBOT = ET.parse(path("placeables", "pigFeedRobot.xml")).getroot()
RI3D = ET.parse(path("placeables", "pigFeedRobot.i3d")).getroot()
STORE = BARN.find("storeData")
HUS = BARN.find("husbandry")
LUA = read("scripts/PlaceablePigFeedRobot.lua")
RECIPE_LUA = read("scripts/PigFeedRecipe.lua")


def en(el):
    return el.find("en").text if el is not None and el.find("en") is not None else ""


def de(el):
    return el.find("de").text if el is not None and el.find("de") is not None else ""


def dds(rel):
    """(width, height, mipmaps, fourcc) of a .dds."""
    with open(path(rel), "rb") as fh:
        head = fh.read(128)
    if head[:4] != b"DDS ":
        return None
    h = int.from_bytes(head[12:16], "little")
    w = int.from_bytes(head[16:20], "little")
    mips = int.from_bytes(head[28:32], "little")
    fourcc = head[84:88] if int.from_bytes(head[80:84], "little") & 0x4 else b""
    return w, h, mips, fourcc


def lua_hoppers():
    """The HOPPERS table of PlaceablePigFeedRobot.lua as a list of dicts (in order)."""
    block = re.search(r"PlaceablePigFeedRobot\.HOPPERS = \{(.*?)\n\}", LUA, re.S).group(1)
    out = []
    for row in re.findall(r"\{([^{}]*)\}", block):
        d = {}
        for k, v in re.findall(r"(\w+)=([^,]+)", row):
            v = v.strip()
            d[k] = None if v == "nil" else (v.strip('"') if v.startswith('"') else int(v))
        out.append(d)
    return out


HOPPERS = lua_hoppers()


def num(text):
    """'1,000,000' / '1.000.000' -> 1000000"""
    return int(re.sub(r"[,.]", "", text))


# ------------------------------------------------------------------------------------------------------ MOD
def test_moddesc():
    check(en(MD.find("title")) == "Pig Barn With Feeding Robot (GEA)", "MOD-001 the mod list title")
    check(MD.findtext("author") == "DTM Mods, Fennell", "MOD-001 the author is 'DTM Mods, Fennell'")
    check(MD.get("descVersion") == "116", "MOD-002 descVersion is 116")
    mp = MD.find("multiplayer")
    check(mp is not None and mp.get("supported") == "true", "MOD-003 multiplayer supported")
    icon = MD.findtext("iconFilename")
    check(icon == "icon_pigBarnRobot.dds", "MOD-004 the mod icon is icon_pigBarnRobot.dds")
    check(os.path.isfile(path(icon)) and dds(icon) == (512, 512, 0, b"DXT1"),
          "MOD-004 the icon is 512x512 DXT1 without mipmaps")
    items = [e.get("xmlFilename") for e in MD.iter("storeItem")]
    check(items == ["placeables/pigBarnRobot.xml"], "MOD-005 exactly one store item, placeables/pigBarnRobot.xml")
    extra = [e.get("filename") for e in MD.findall("extraSourceFiles/sourceFile")]
    check(extra == ["scripts/PigFeedRecipe.lua"], "MOD-010 PigFeedRecipe.lua is the only extra source file")
    specs = MD.findall("placeableSpecializations/specialization")
    check(len(specs) == 1 and specs[0].get("name") == "pigFeedRobot"
          and specs[0].get("className") == "PlaceablePigFeedRobot"
          and specs[0].get("filename") == "scripts/PlaceablePigFeedRobot.lua",
          "MOD-011 the placeable specialization pigFeedRobot from scripts/PlaceablePigFeedRobot.lua")
    check(MD.find("specializations") is None and MD.find("vehicleTypes") is None,
          "MOD-011 no vehicle specializations or types")
    types = MD.findall("placeableTypes/type")
    check(len(types) == 1, "MOD-012 one placeable type")
    t = types[0] if types else ET.Element("type")
    check(t.get("name") == "pigHusbandryFeedingRobot" and t.get("parent") == "baseHusbandry"
          and t.get("className") == "Placeable"
          and t.get("filename") == "$dataS/scripts/placeables/Placeable.lua",
          "MOD-012 the type pigHusbandryFeedingRobot is a baseHusbandry Placeable")
    check([s.get("name") for s in t.findall("specialization")] ==
          ["husbandryLiquidManure", "husbandryWater", "husbandryStraw", "husbandryMeadow", "husbandryFeedingRobot",
           "pigFeedRobot"], "MOD-012 the type's specializations in order")
    check(BARN.get("type") == "pigHusbandryFeedingRobot", "MOD-012 the barn XML uses the type pigHusbandryFeedingRobot")
    texts = {e.get("name"): en(e) for e in MD.findall("l10n/text")}
    check(texts.get("storeItem_pigBarnRobot") == "Pig Barn With Feeding Robot (GEA)"
          and texts.get("function_pigBarnRobot") == "GEA feeding robot that mixes pig feed from your crops. Up to 1500 pigs.",
          "MOD-015 the two English shop texts of modDesc")
    info_keys = ["pigBarn_infoAlley", "pigBarn_infoStraw", "pigBarn_infoFoodUse", "pigBarn_infoProductivity",
                 "pigBarn_timeMonths", "pigBarn_timeDays", "pigBarn_timeHours", "pigBarn_perMonth", "pigBarn_warnLow",
                 "pigBarn_warnEmpty", "pigBarn_baseFeedSilo", "pigBarn_grainBin", "pigBarn_proteinBin",
                 "pigBarn_rootCropBin", "pigBarn_strawName"]
    check(sorted(texts) == sorted(info_keys + ["storeItem_pigBarnRobot", "function_pigBarnRobot"]),
          "MOD-015 modDesc has the two shop texts and the fifteen info texts, nothing else")
    for e in MD.findall("l10n/text"):
        if e.get("name") in info_keys:
            en_t, de_t = e.findtext("en"), e.findtext("de")
            check(en_t and de_t and en_t.count("%s") == de_t.count("%s") and "%" not in en_t.replace("%s", "")
                  and "%" not in de_t.replace("%s", ""),
                  "MOD-015 INFO-030 %s is in English and German with the same %%s placeholders" % e.get("name"))
    check(MD.find("l10n").get("filenamePrefix") is None, "MOD-014 no l10n files (no filenamePrefix)")
    check(not any(os.path.isdir(path(d)) for d in ("l10n", "translations")), "MOD-014 no l10n folder")
    check(MD.find("inputBinding") is None and MD.find("actions") is None, "MOD-014 no input bindings or actions")
    both = code_of(LUA) + code_of(RECIPE_LUA)
    check("addConsoleCommand" not in both and "registerActionEvent" not in both and "InputAction" not in both,
          "MOD-014 the scripts add no console commands and no key actions")


def desc_lines(text):
    return [l.strip() for l in text.strip().splitlines()]


def test_description():
    d_en, d_de = en(MD.find("description")), de(MD.find("description"))
    l_en, l_de = desc_lines(d_en), desc_lines(d_de)
    check([l.split(":")[0] for l in l_en[:5]] ==
          ["Category", "Price", "Monthly upkeep", "Production recipe", "Configurations"],
          "MOD-020 the English description starts with the placeable template in order")
    check([l.split(":")[0] for l in l_de[:5]] ==
          ["Kategorie", "Preis", "Monatliche Unterhaltskosten", "Produktionsrezepte", "Konfigurationen"],
          "MOD-020 the German description starts with the placeable template in order")

    price = int(STORE.findtext("price"))
    upkeep = int(STORE.findtext("dailyUpkeep"))
    colors = len(BARN.findall("colorConfigurations/colorConfiguration"))
    solar = [c for c in BARN.iter("solarPanelsConfiguration") if c.get("price")]
    solar_price = int(solar[0].get("price")) if solar else -1
    check(STORE.findtext("category") == "animalpens" and l_en[0] == "Category: Animal Pens"
          and l_de[0] == "Kategorie: Tiergehege", "MOD-021 the category is Animal Pens (animalpens)")
    check(l_en[1] == "Price: ${:,}".format(price) and l_de[1] == "Preis: {} €".format("{:,}".format(price).replace(",", ".")),
          "MOD-021 the description price is the store price")
    check(l_en[2] == "Monthly upkeep: ${:,}".format(upkeep) and l_de[2] == "Monatliche Unterhaltskosten: {} €".format(upkeep),
          "MOD-021 the description upkeep is the store data's dailyUpkeep")
    m = re.match(r"Configurations: color \((\d+) colors\), solar panels \(\+\$([\d,]+)\)$", l_en[4])
    check(m is not None and int(m.group(1)) == colors == 13 and num(m.group(2)) == solar_price,
          "MOD-021 the English configurations line: 13 colors and the solar panel price")
    m = re.match(r"Konfigurationen: Farbe \((\d+) Farben\), Solarmodule \(\+([\d.]+) €\)$", l_de[4])
    check(m is not None and int(m.group(1)) == colors and num(m.group(2)) == solar_price,
          "MOD-021 the German configurations line: 13 colors and the solar panel price")

    # MOD-022: the recipe shares are the robot's fill amounts of its 30,000 l mixer
    states = {s.get("name"): s for s in ROBOT.iter("state")}
    mixer = int(ROBOT.find("robot/fillPlane").get("capacity"))
    share = {k: round(100 * int(states[k].get("deltaFillLevel")) / mixer) for k in
             ("FILL_MINERALFEED", "FILL_HAY", "FILL_SILAGE", "FILL_STRAW")}
    want_en = "Production recipe: base feed {}% + grains {}% + protein {}% + root crops {}% -> pig food".format(
        share["FILL_MINERALFEED"], share["FILL_HAY"], share["FILL_SILAGE"], share["FILL_STRAW"])
    want_de = "Produktionsrezepte: Grundfutter {} % + Getreide {} % + Eiweiß {} % + Hackfrüchte {} % -> Schweinefutter".format(
        share["FILL_MINERALFEED"], share["FILL_HAY"], share["FILL_SILAGE"], share["FILL_STRAW"])
    check(l_en[3].startswith(want_en) and share == {"FILL_MINERALFEED": 50, "FILL_HAY": 25, "FILL_SILAGE": 20,
                                                    "FILL_STRAW": 5},
          "MOD-022 the English recipe line is the robot's 50/25/20/5 fill split")
    check(l_de[3].startswith(want_de), "MOD-022 the German recipe line is the robot's fill split")

    # MOD-023: the capacity list
    cap = {c.get("fillType"): int(c.get("capacity")) for c in HUS.findall("storage/capacity")}
    hop = {h["label"]: h["capacity"] for h in HOPPERS}
    animals = HUS.find("animals")
    food = int(HUS.find("food").get("capacity"))
    water_auto = HUS.find("water").get("automaticWaterSupply") == "true"

    def fmt_en(n):
        return "{:,} l".format(n)

    def fmt_de(n):
        return "{:,} l".format(n).replace(",", ".")

    lines_en = {
        "Pigs: up to %s" % animals.get("maxNumAnimals"),
        "Food: " + fmt_en(food), "Straw: " + fmt_en(cap["STRAW"]),
        "Liquid manure: " + fmt_en(cap["LIQUIDMANURE"]), "Manure: " + fmt_en(cap["MANURE"]),
        "Protein bin: " + fmt_en(hop["protein bin"]), "Root crop bin: " + fmt_en(hop["root crop bin"]),
        "Grain bin: " + fmt_en(hop["grain bin"]), "Base feed silo: " + fmt_en(hop["base feed silo"]),
        "Robot mixer: " + fmt_en(mixer)}
    lines_de = {
        "Schweine: bis zu %s" % animals.get("maxNumAnimals"),
        "Futter: " + fmt_de(food), "Stroh: " + fmt_de(cap["STRAW"]),
        "Gülle: " + fmt_de(cap["LIQUIDMANURE"]), "Mist: " + fmt_de(cap["MANURE"]),
        "Eiweißbehälter: " + fmt_de(hop["protein bin"]), "Hackfruchtbehälter: " + fmt_de(hop["root crop bin"]),
        "Getreidebehälter: " + fmt_de(hop["grain bin"]), "Grundfuttersilo: " + fmt_de(hop["base feed silo"]),
        "Robotermischer: " + fmt_de(mixer)}
    check(lines_en <= set(l_en), "MOD-023 the English capacity list matches the XML and the script: %s"
          % sorted(lines_en - set(l_en)))
    check(lines_de <= set(l_de), "MOD-023 the German capacity list matches the XML and the script: %s"
          % sorted(lines_de - set(l_de)))
    check(water_auto and "Automatic water supply" in l_en and "Automatische Wasserversorgung" in l_de,
          "MOD-023 the automatic water supply")
    check(animals.get("maxNumAnimals") == "1500" and food == 800000 and mixer == 30000,
          "MOD-023 1500 pigs, 800,000 l food, 30,000 l mixer")

    hop_en = ["- Silo outside: base feed (corn or sorghum), 50%", "- Grain bin: grains (wheat or barley), 25%",
              "- Protein bin: protein (soybeans, canola or sunflowers), 20%",
              "- Root crop bin: root crops (potatoes or sugar beet), 5%"]
    hop_de = ["- Silo außen: Grundfutter (Mais oder Sorghum), 50 %", "- Getreidebehälter: Getreide (Weizen oder Gerste), 25 %",
              "- Eiweißbehälter: Eiweiß (Sojabohnen, Raps oder Sonnenblumen), 20 %",
              "- Hackfruchtbehälter: Hackfrüchte (Kartoffeln oder Zuckerrüben), 5 %"]
    check(all(l in l_en for l in hop_en), "MOD-024 the English description names the four hoppers and shares")
    check(all(l in l_de for l in hop_de), "MOD-024 the German description names the four hoppers and shares")

    version = MD.findtext("version")
    for lang, lines in (("English", l_en), ("German", l_de)):
        idx = [i for i, l in enumerate(lines) if l.startswith("Changelog ")]
        check(len(idx) == 1 and lines[idx[0]] == "Changelog %s:" % version
              and all(l.startswith("- ") for l in lines[idx[0] + 1:]) and len(lines) > idx[0] + 1,
              "MOD-025 the %s description ends with the changelog of %s" % (lang, version))

    for name in ("PropaineX", "Fennell"):
        check(name.lower() not in (d_en + d_de).lower(), "MOD-026 no %s in the descriptions" % name)
        barn_texts = " ".join(e.text or "" for e in BARN.iter() if e.text) + " ".join(
            v for e in BARN.iter() for v in e.attrib.values())
        check(name.lower() not in barn_texts.lower(), "MOD-026 no %s in the barn XML" % name)
        check(name.lower() not in " ".join(e.text or "" for e in MD.findall("l10n/text/en")).lower(),
              "MOD-026 no %s in the l10n texts" % name)


def test_readme():
    md = read("README.md")
    rows = dict(re.findall(r"^\| (.+?) \| (.+?) \|$", md, re.M))
    cap = {c.get("fillType"): int(c.get("capacity")) for c in HUS.findall("storage/capacity")}
    hop = {h["label"]: h["capacity"] for h in HOPPERS}
    mixer = int(ROBOT.find("robot/fillPlane").get("capacity"))

    def lit(n):
        return "{:,} l".format(n)

    want = {"Price": "{:,}".format(int(STORE.findtext("price"))),
            "Upkeep": "%s / month" % STORE.findtext("dailyUpkeep"),
            "Pigs": "up to {:,}".format(int(HUS.find("animals").get("maxNumAnimals"))),
            "Food": lit(int(HUS.find("food").get("capacity"))), "Straw": lit(cap["STRAW"]),
            "Liquid manure": lit(cap["LIQUIDMANURE"]), "Manure": lit(cap["MANURE"]),
            "Protein bin": lit(hop["protein bin"]), "Root crop bin": lit(hop["root crop bin"]),
            "Grain bin": lit(hop["grain bin"]), "Base feed silo": lit(hop["base feed silo"]),
            "Robot mixer": lit(mixer), "Water": "Automatic supply"}
    for k, v in want.items():
        check(rows.get(k) == v, "MOD-030 the README Specs row %s is %r (found %r)" % (k, v, rows.get(k)))
    check(rows.get("Price") == "800,000" and rows.get("Pigs") == "up to 1,500", "MOD-030 price 800,000, 1,500 pigs")
    shares = {"Silo outside": "50%", "Grain bin": "25%", "Protein bin": "20%", "Root crop bin": "5%"}
    table = re.findall(r"^\| (Silo outside|Grain bin|Protein bin|Root crop bin) \| .+? \| (\d+%) \|$", md, re.M)
    check(dict(table) == shares and [r[0] for r in table] == list(shares),
          "MOD-031 the README hopper table: silo 50%, grain 25%, protein 20%, root crops 5%")

    # MOD-032: the patch notes start with the current version, the README lists every PATCH_NOTES.md version
    version = MD.findtext("version")
    readme_versions = re.findall(r"^### (\d+\.\d+\.\d+\.\d+)\s*$", md, re.M)
    notes_versions = re.findall(r"^## (\d+\.\d+\.\d+\.\d+)\s*$", read("PATCH_NOTES.md"), re.M)
    check(readme_versions[:1] == [version] and notes_versions[:1] == [version],
          "MOD-032 the README patch notes and PATCH_NOTES.md start with %s (found %r, %r)"
          % (version, readme_versions[:1], notes_versions[:1]))
    key = lambda v: tuple(int(x) for x in v.split("."))
    check(set(notes_versions) <= set(readme_versions)
          and readme_versions == sorted(readme_versions, key=key, reverse=True),
          "MOD-032 the README patch notes list every PATCH_NOTES.md version, newest first (missing %r)"
          % sorted(set(notes_versions) - set(readme_versions)))

    # MOD-033: modhub/README.md shows the current version and author
    hub = read("modhub/README.md")
    want_version = "| Version | %s |" % " ".join("`%s`" % x for x in version.split("."))
    check(want_version in hub, "MOD-033 modhub/README.md gives the version %s" % version)
    check("| Author | %s |" % MD.findtext("author") in hub, "MOD-033 modhub/README.md gives the modDesc author")


def test_zip():
    wf = read(".github/workflows/build.yml")
    active = "\n".join(l.split("#")[0] for l in wf.splitlines())
    check("zip-name" not in active and os.path.basename(PROJ) == "FS25_PigBarnWithRobot"
          or re.search(r"zip-name:\s*FS25_PigBarnWithRobot\b", active) is not None,
          "MOD-040 the zip is FS25_PigBarnWithRobot.zip")
    check("FS25_PigBarnWithRobot.zip" in read("README.md"), "MOD-040 the README installs FS25_PigBarnWithRobot.zip")
    need = ["scripts/PigFeedRecipe.lua", "scripts/PlaceablePigFeedRobot.lua", MD.findtext("iconFilename")]
    need += [e.get("filename") for e in MD.iter() if e.get("filename") and not e.get("filename").startswith("$")]
    need += [e.get("xmlFilename") for e in MD.iter("storeItem")]
    need += ["placeables/" + os.path.basename(e.get("filename")) for e in HUS.iter("feedingRobot")]
    need.append(ROBOT.findtext("filename"))
    img = STORE.findtext("image")
    need.append(img[:-4] + ".dds")
    for f in RI3D.iter("File"):
        fn = f.get("filename")
        if not fn.startswith("$"):
            need.append("placeables/" + fn)
    shapes = RI3D.find("Shapes").get("externalShapesFile")
    need.append("placeables/" + shapes)
    for rel in sorted(set(need)):
        check(os.path.isfile(path(rel)), "MOD-041 %s exists in the mod" % rel)
    check(shapes == "pigFeedRobot.i3d.shapes" and ROBOT.findtext("filename") == "placeables/pigFeedRobot.i3d",
          "MOD-041 the robot model and its shapes file")


# ---------------------------------------------------------------------------------------------------- STORE
def test_store():
    check(STORE.findtext("name") == "$l10n_storeItem_pigBarnRobot" and STORE.findtext("brand") == "RUDOLFHOERMANN"
          and STORE.findtext("species") == "PLACEABLE" and STORE.findtext("category") == "animalpens",
          "STORE-001 name, brand RUDOLFHOERMANN, species PLACEABLE, category animalpens")
    check([f.text for f in STORE.findall("functions/function")] ==
          ["$l10n_function_pigBarnRobot", "$l10n_function_animalPenPig", "$l10n_function_adjustableMeadow"],
          "STORE-002 the three function lines in order")
    check(STORE.findtext("price") == "800000" and STORE.findtext("dailyUpkeep") == "700"
          and STORE.findtext("lifetime") == "1000", "STORE-003 price 800,000, upkeep 700, lifetime 1000")
    brush = STORE.find("brush")
    check(brush is not None and brush.findtext("type") == "husbandry" and brush.findtext("category") == "animals"
          and brush.findtext("tab") == "pigs", "STORE-004 brush husbandry / animals / pigs")
    img = STORE.findtext("image")
    check(img == "placeables/store_pigBarnRobot.png", "STORE-005 the XML names store_pigBarnRobot.png")
    check(os.path.isfile(path("placeables/store_pigBarnRobot.dds"))
          and dds("placeables/store_pigBarnRobot.dds") == (512, 512, 0, b"DXT5"),
          "STORE-005 store_pigBarnRobot.dds is 512x512 DXT5 without mipmaps")
    check(BARN.findtext("base/filename") == "$data/placeables/rudolfHormann/cowBarnBig/cowBarnBig.i3d"
          and BARN.findtext("base/canBeRenamed") == "true", "STORE-006 the base game's cowBarnBig.i3d, renameable")

    mats = BARN.findall("colorConfigurations/material")
    colors = [c.get("color") for c in BARN.findall("colorConfigurations/colorConfiguration")]
    check(len(mats) == 1 and mats[0].get("slotName") == "mainColor_mat", "STORE-010 colors on mainColor_mat")
    check(colors == ["RUDOLFHOERMANN_" + c for c in (
        "GREEN", "BEIGE", "RED", "BLUE", "DARKGREY", "LIGHTGREY", "WHITEALU", "GREYALU", "OXIDRED", "WOODDARK",
        "WOODBRIGHT", "LIGHTGREEN", "DARKBEIGE")], "STORE-010 the 13 colors in order")
    sol = BARN.findall("solarPanels/solarPanelsConfigurations/solarPanelsConfiguration")
    check(len(sol) == 2, "STORE-011 two solar panel configurations")
    if len(sol) == 2:
        oc = sol[0].findall("objectChange")
        check(sol[0].get("name") == "$l10n_ui_no" and sol[0].get("isActive") == "false" and len(oc) == 1
              and oc[0].get("node") == "solarPanels" and oc[0].get("visibilityActive") == "false"
              and sol[0].get("price") is None, "STORE-011 'No' is inactive and hides solarPanels")
        check(sol[1].get("name") == "$l10n_ui_yes" and sol[1].get("isActive") == "true"
              and sol[1].get("price") == "187500" and sol[1].get("incomePerHour") == "652",
              "STORE-011 'Yes' is active, 187,500, 652 per hour")

    pl = BARN.find("placement")
    check(pl.get("useRandomYRotation") == "false" and pl.get("useManualYRotation") == "true"
          and len(pl.findall("testAreas/testArea")) == 2 and len(BARN.findall("clearAreas/clearArea")) == 3,
          "STORE-020 manual rotation, two test areas, three clear areas")
    lev = BARN.find("leveling")
    lv = lev.findall("levelAreas/levelArea")
    pa = lev.findall("paintAreas/paintArea")
    check(lev.get("requireLeveling") == "true" and lev.get("maxSlope") == "75" and lev.get("maxEdgeAngle") == "30"
          and lev.get("maxSmoothDistance") == "10" and len(lv) == 4
          and all(a.get("groundType") == "dirt" for a in lv), "STORE-021 four dirt level areas, slope 75, edge 30, 10")
    check([a.get("groundType") for a in pa] == ["gravel", "gravel", "gravel", "concrete"]
          and pa[3].get("startNode") == "levelAreaStart02" and pa[3].get("widthNode") == "levelAreaWidth02"
          and pa[3].get("heightNode") == "levelAreaHeight02", "STORE-021 three gravel areas, the robot yard concrete")
    toa = BARN.findall("tipOcclusionUpdateAreas/tipOcclusionUpdateArea")
    ai = BARN.findall("ai/updateAreas/updateArea")
    check(len(toa) == 2 and [a.attrib for a in toa] == [a.attrib for a in ai],
          "STORE-022 two tip occlusion areas, the same as the AI update areas")
    check(len(BARN.findall("indoorAreas/indoorArea")) == 7, "STORE-022 seven indoor areas")
    raw = read("placeables/pigBarnRobot.xml")
    indoor = re.search(r"<indoorAreas>(.*?)</indoorAreas>", raw, re.S).group(1)
    path_part = indoor.split("<!-- robot path -->")
    check(len(path_part) == 2 and path_part[1].count("<indoorArea ") == 5 and path_part[0].count("<indoorArea ") == 2,
          "STORE-022 five of the indoor areas are along the robot's path")

    objs = BARN.findall("animatedObjects/animatedObject")
    check([o.get("saveId") for o in objs] == ["milk", "rollingDoor1", "rollingDoor2", "door2", "door3", "door4",
                                              "door5", "door6", "slidingDoor"], "STORE-030 the nine doors and gates")
    ctl = [o.find("controls") for o in objs]
    check(all(c is not None and c.get("posAction") == "ACTIVATE_HANDTOOL" and c.get("triggerNode")
              and c.get("posText", "").startswith("action_open") and c.get("negText", "").startswith("action_close")
              for c in ctl), "STORE-030 every door opens and closes by hand with the game's texts")
    dep = objs[-1].find("dependency")
    check(dep is not None and dep.get("animatedObjectIndex") == "6" and dep.get("minTime") == "0"
          and dep.get("maxTime") == "0", "STORE-030 the sliding door depends on animated object 6 at time 0")

    parts = BARN.findall("dynamicallyLoadedParts/dynamicallyLoadedPart")
    check([(p.get("node"), p.get("linkNode"), p.get("filename")) for p in parts] ==
          [("0", "lightSwitch", "$data/shared/assets/lights/terraLed/switch.i3d"),
           ("0", "control", "$data/placeables/rudolfHormann/controlPanel/controlPanel.i3d")]
          and [(o.get("node"), o.get("rotationActive")) for o in parts[1].findall("objectChange")] ==
          [("0|0", "0 -120 0"), ("0|1", "0 120 0")] and not parts[0].findall("objectChange"),
          "STORE-035 the light switch at lightSwitch, the control panel at control with its parts turned -120 and 120")

    lights = BARN.find("lights")
    groups = lights.findall("group")
    shared = lights.findall("sharedLight")
    check(len(groups) == 1 and groups[0].get("weatherRequiredFlags") == "NIGHT", "STORE-031 one night light group")
    check(sum(1 for s in shared if s.get("filename").endswith("light150W.xml")) == 22
          and sum(1 for s in shared if s.get("filename").endswith("fluorescentTube50W.xml")) == 6
          and len(shared) == 28 and all(s.get("groupIndex") == "1" for s in shared),
          "STORE-031 22 floodlights and 6 tubes in group 1")
    check(lights.find("realLights/low/light") is not None and lights.find("realLights/high/light") is not None,
          "STORE-031 real lights for low and high")

    markers = [m.get("filename").rsplit("/", 1)[1] for m in BARN.findall("triggerMarkers/triggerMarker")]
    check(markers == ["markerIconFood.i3d", "markerIconAnimals.i3d", "markerIconSlurry.i3d"],
          "STORE-032 food, animal and slurry markers")
    hs = BARN.findall("hotspots/hotspot")
    check(len(hs) == 1 and hs[0].get("type") == "PIG" and hs[0].get("teleportNode") == "teleportNode",
          "STORE-032 a PIG hotspot with a teleport node")
    check(BARN.find("infoTrigger").get("triggerNode") == "infoTriggerVector", "STORE-032 the info trigger")
    deleted = [d.get("node") for d in BARN.findall("deletedNodes/deletedNode")]
    check(sorted(deleted) == sorted(["infoTrigger", "milkTrigger", "aiLoadingNodeMilk", "milkingRobot1",
                                     "milkingRobot2", "milkingRobot3", "milkContainer", "markerMilk"]),
          "STORE-033 the milking parts and the cow barn's info trigger are deleted")

    ids = [m.get("id") for m in BARN.iter("i3dMapping")]
    check(len(ids) == len(set(ids)), "STORE-040 no mapping id is defined twice")
    attrs = ("node", "startNode", "endNode", "widthNode", "heightNode", "linkNode", "triggerNode", "teleportNode",
             "exactFillRootNode", "aiNode")
    # node indices of a dynamically loaded part's own i3d ("0", "0|1") are not names of the barn
    part_nodes = set()
    for part in BARN.iter("dynamicallyLoadedPart"):
        part_nodes.add(part)
        part_nodes.update(part.iter("objectChange"))
    used = set()
    for el in BARN.iter():
        if el.tag == "i3dMapping":
            continue
        for a in attrs:
            v = el.get(a)
            if v is None or (a == "node" and el in part_nodes):
                continue
            used.add(v)
    missing = sorted(v for v in used if v not in ids)
    check(not missing, "STORE-040 every node the barn XML uses has an i3d mapping (missing: %s)" % missing)
    check(len(used) > 100, "STORE-040 the node list was read (%d nodes)" % len(used))


# ----------------------------------------------------------------------------------------------------- BARN
def test_barn():
    check(HUS.get("saveId") == "Animals_PIG" and HUS.get("hasStatistics") == "false", "BARN-001 save id, no statistics")
    an = HUS.find("animals")
    check(an.get("type") == "PIG" and an.get("baseMaxNumAnimals") == "1500" and an.get("maxNumAnimals") == "1500",
          "BARN-001 up to 1500 pigs")
    check(an.find("navigation").get("shape") == "navigationMeshShape" and an.find("loadingTrigger") is not None,
          "BARN-001 navigation mesh and loading trigger")

    st = HUS.find("storage")
    cap = {c.get("fillType"): c.get("capacity") for c in st.findall("capacity")}
    check(st.get("isExtension") == "false" and st.get("fillTypes").split() == ["LIQUIDMANURE", "STRAW", "MANURE"]
          and cap == {"LIQUIDMANURE": "1500000", "STRAW": "1000000", "MANURE": "1200000"},
          "BARN-010 storage: liquid manure 1,500,000, straw 1,000,000, manure 1,200,000")
    us = HUS.find("unloadingStation")
    trig = us.findall("unloadTrigger")
    check(us.get("supportsExtension") == "true" and us.get("storageRadius") == "65"
          and us.get("hideFromPricesMenu") == "true", "BARN-011 unloading station: extensions in 65 m, hidden")
    check(len(trig) == 2 and trig[0].get("exactFillRootNode") == "exactFillRootNodeStraw"
          and trig[0].get("fillTypes") == "STRAW" and trig[1].get("fillTypes").split() == ["MANURE", "LIQUIDMANURE"],
          "BARN-011 straw at the straw bin, manure and liquid manure tipping")
    bt = us.findall("baleTrigger")
    check(len(bt) == 1 and bt[0].get("triggerNode") == "baleTrigger" and bt[0].get("fillTypes") == "STRAW",
          "BARN-012 straw bales in the feed alley, fillTypes STRAW")
    ls = HUS.find("loadingStation")
    lt = ls.findall("loadTrigger")
    check(ls.get("supportsExtension") == "true" and ls.get("storageRadius") == "50" and len(lt) == 1
          and lt[0].get("triggerNode") == "lqiuidManureTrigger"
          and lt[0].get("fillTypes").split() == ["LIQUIDMANURE", "MANURE"]
          and lt[0].get("fillLitersPerSecond") == "2000" and lt[0].get("aiNode") == "aiLoadingNodeLiquidManure",
          "BARN-013 manure and liquid manure load at the slurry point, 2000 l/s, extensions in 50 m")
    straw = HUS.find("straw")
    check(straw.find("manure").get("factor") == "1.5" and straw.find("strawPlane").get("node") == "strawPlane",
          "BARN-014 straw to manure 1.5, straw plane")
    w = HUS.find("water")
    check(HUS.find("liquidManure") is not None and w.get("automaticWaterSupply") == "true"
          and len(w.findall("waterPlaces/waterPlace")) == 4, "BARN-015 liquid manure, automatic water, 4 places")
    food = HUS.find("food")
    check(food.get("capacity") == "800000" and len(food.findall("foodPlaces/foodPlace")) == 8
          and food.find("dynamicFoodPlane").get("defaultFillType") == "pigFood",
          "BARN-020 feed alley 800,000 l, eight food places, pig food plane")
    ft = food.findall("unloadTrigger")
    check(len(ft) == 1 and ft[0].get("exactFillRootNode") == "exactFillRootNodeFood" and ft[0].get("fillTypes") is None,
          "BARN-021 food tips straight into the feed alley without a fill type list")

    fr = HUS.find("feedingRobot")
    check(fr.get("linkNode") == "dairyFeedF4500" and fr.get("class") == "FeedingRobot"
          and fr.get("filename") == "placeables/pigFeedRobot.xml", "BARN-030 the robot is pigFeedRobot.xml")
    sp = [(s.get("node"), s.get("direction"), s.get("stopAtEnd"), s.get("isFeeding"), s.get("fakeLength"))
          for s in fr.findall("splines/spline")]
    check(sp == [("geaSplineReverse", "-1", None, None, None), (None, None, None, None, "1"),
                 ("geaSplineToSilage", "1", "true", None, None), ("geaSplineToStraw", "1", "true", None, None),
                 ("geaSplineToHay", "1", "true", None, None), ("geaSplineToMineralFeed", "1", "true", None, None),
                 ("geaSplineToBarn", "1", None, None, None), ("geaSplineFeeding", "1", None, "true", None),
                 ("geaSplineToGarage", "1", None, None, None)], "BARN-031 the nine splines in order")
    ao = fr.findall("animatedObjects/animatedObject")
    check(len(ao) == 1 and ao[0].get("index") == "2" and ao[0].get("direction") == "1",
          "BARN-032 the robot opens animated object 2")
    sec = HUS.findall("fence/section") + HUS.findall("fence/sections/section")
    check(HUS.find("fence").get("xmlFilename").endswith("cowFence.xml") and len(sec) == 1
          and sec[0].get("customizable") == "true" and len(sec[0].findall("node")) == 4,
          "BARN-040 one customizable cow fence section of four nodes")
    check(HUS.find("meadow/createTask/terrainGroundType").get("name") == "dirt", "BARN-040 a meadow on dirt")


# ---------------------------------------------------------------------------------------------------- ROBOT
I3D_TAGS = ("TransformGroup", "Shape", "ReferenceNode", "Light", "Camera", "Dynamic", "AudioSource",
            "TerrainTransformGroup")


def i3d_children(node):
    return [c for c in node if c.tag in I3D_TAGS]


def resolve(scene, index):
    comp, _, rest = index.partition(">")
    n = i3d_children(scene)[int(comp)]
    for p in [p for p in rest.split("|") if p != ""]:
        n = i3d_children(n)[int(p)]
    return n


def test_robot():
    r = ROBOT.find("robot")
    door = r.find("door")
    check(ROBOT.findtext("filename") == "placeables/pigFeedRobot.i3d" and r.get("node") == "dairyFeedRobot"
          and r.get("triggerNode") == "geaTrigger" and r.get("maxSpeed") == "5" and r.get("acceleration") == "1"
          and r.get("deceleration") == "2", "ROBOT-001 the robot node, trigger, speed 5, acceleration 1, deceleration 2")
    check(door.get("node") == "doorRight" and door.get("duration") == "1" and door.get("maxRotZ") == "50",
          "ROBOT-001 the discharge door opens to 50 degrees in 1 second")
    check(r.find("mixer").get("recipe") == "PIGFOOD", "ROBOT-002 the mixer uses the PIGFOOD recipe")
    check('setString(recipeKey .. "#fillType", "PIGFOOD")' in RECIPE_LUA,
          "ROBOT-002 PigFeedRecipe.lua registers the PIGFOOD recipe")
    eff = r.findall("dischargeEffects/effectNode")
    check(r.find("fillPlane").get("capacity") == "30000" and eff[0].get("effectNode") == "effectGrainDoorRight"
          and eff[0].get("defaultFillType") == "pigFood", "ROBOT-003 30,000 l mixer, pig food discharge")
    check(ROBOT.find("playerTrigger").get("node") == "playerDetectionTrigger", "ROBOT-004 the player detection trigger")

    spots = ROBOT.findall("unloadingSpots/unloadingSpot")
    got = [(s.get("fillTypes"), int(s.get("capacity")), [t.get("exactFillRootNode") for t in s.findall("unloadTrigger")],
            s.find("fillVolume").get("node") if s.find("fillVolume") is not None else None) for s in spots]
    check(got == [("SOYBEAN", 400000, ["exactFillRootNodeSilage", "exactFillRootNodeSilageGround"], "fillVolumeSilage"),
                  ("POTATO", 120000, ["exactFillRootNodeStraw", "exactFillRootNodeStrawGround"], "fillVolumeStraw"),
                  ("WHEAT", 500000, ["exactFillRootNodeHay", "exactFillRootNodeHayGround"], "fillVolumeHay"),
                  ("MAIZE", 1000000, ["exactFillRootNodeMineralFeedGround"], None)],
          "ROBOT-010 the four unloading spots in order")
    check([s.get("markerNode") for s in spots] == ["iconSilageDecal", "iconStrawDecal", "iconHayDecal",
                                                    "iconMineralFeedDecal"],
          "ROBOT-012 each spot's marker is its bunker sign decal, in spot order")
    check(len(HOPPERS) == 4, "ROBOT-011 the script has four hoppers")
    for h in HOPPERS:
        s = got[h["spotIndex"] - 1] if 1 <= h["spotIndex"] <= len(got) else (None, None, [], None)
        check(s[0] == h["marker"] and s[1] == h["capacity"] and s[3] == h["volumeNode"]
              and s[2] and all(t.startswith(h["nodePrefix"]) for t in s[2]),
              "ROBOT-011 the %s matches robot spot %d" % (h["label"], h["spotIndex"]))
    # no trigger of one spot starts with another hopper's prefix
    for i, s in enumerate(got):
        owners = [h["label"] for h in HOPPERS for t in s[2] if t.startswith(h["nodePrefix"])]
        check(len(set(owners)) == 1, "ROBOT-011 spot %d's triggers belong to exactly one hopper" % (i + 1))

    states = {s.get("name"): s.attrib for s in ROBOT.iter("state")}
    trans = [(t.get("from"), t.get("to")) for t in ROBOT.iter("transition")]
    chain = ["PAUSED", "RESET", "DRIVE_TO_SILAGE", "FILL_SILAGE", "WAIT_AFTER_SILAGE", "DRIVE_TO_STRAW", "FILL_STRAW",
             "WAIT_AFTER_STRAW", "DRIVE_TO_HAY", "FILL_HAY", "WAIT_AFTER_HAY", "DRIVE_TO_MINERALFEED",
             "FILL_MINERALFEED", "WAIT_AFTER_MINERALFEED", "DRIVING", "FINISHED", "PAUSED"]
    check(trans == [("LOADING", "PAUSED")] + list(zip(chain, chain[1:])), "ROBOT-020 the round's transitions in order")
    check(states["DRIVE_TO_STRAW"]["startMixingAnimation"] == "true"
          and states["DRIVING"]["stopMixingAnimation"] == "true"
          and [k for k, v in states.items() if v.get("startMixingAnimation") == "true"] == ["DRIVE_TO_STRAW"],
          "ROBOT-020 mixing starts on the way to the root crop bin and stops for DRIVING")
    fills = {k: (int(v["deltaFillLevel"]), int(v["unloadingSpotIndex"])) for k, v in states.items()
             if k.startswith("FILL_")}
    check(fills == {"FILL_SILAGE": (6000, 1), "FILL_STRAW": (1500, 2), "FILL_HAY": (7500, 3),
                    "FILL_MINERALFEED": (15000, 4)}, "ROBOT-021 the fill amounts and their spots")
    check(sum(v[0] for v in fills.values()) == int(r.find("fillPlane").get("capacity")),
          "ROBOT-021 the fill amounts add up to the 30,000 l mixer")
    check(all(states["WAIT_AFTER_" + k]["waitDuration"] == "2" for k in ("SILAGE", "STRAW", "HAY", "MINERALFEED"))
          and [states["FILL_" + k]["waitDuration"] for k in ("SILAGE", "STRAW", "HAY", "MINERALFEED")]
          == ["6", "6", "6", "3"], "ROBOT-022 waits of 2 s, fills of 6 s and the silo's 3 s")

    scene = RI3D.find("Scene")
    maps = {m.get("id"): m.get("node") for m in ROBOT.iter("i3dMapping")}
    for mid, idx in maps.items():
        try:
            name = resolve(scene, idx).get("name")
        except (IndexError, ValueError):
            name = None
        check(name == mid, "ROBOT-030 mapping %s (%s) resolves to its node (found %s)" % (mid, idx, name))
    check(len(maps) == 51, "ROBOT-030 all 51 mappings were checked")
    used = set()
    for el in ROBOT.iter():
        for a in ("node", "triggerNode", "markerNode", "exactFillRootNode", "effectNode", "linkNode"):
            v = el.get(a)
            if v and el.tag != "i3dMapping":
                used.add(v)
    check(sorted(v for v in used if v not in maps) == [], "ROBOT-030 every node the robot XML uses has a mapping: %s"
          % sorted(v for v in used if v not in maps))
    files = [f.get("filename") for f in RI3D.iter("File")]
    check(files and all(f.startswith("$data/") or f.startswith("$dataS/menu/hud/fillTypes/") for f in files),
          "ROBOT-031 the robot's textures come from $data and the game's fill type icons")
    icons = sorted(f.rsplit("/", 1)[1] for f in files if f.startswith("$dataS/"))
    check(icons == ["hud_fill_maize.png", "hud_fill_potato.png", "hud_fill_soyBean.png", "hud_fill_wheat.png"],
          "ROBOT-031 the bunker signs use the wheat, corn, soybean and potato icons")
    check(RI3D.find("Shapes").get("externalShapesFile") == "pigFeedRobot.i3d.shapes"
          and os.path.isfile(path("placeables", "pigFeedRobot.i3d.shapes")), "ROBOT-031 the shapes file ships")


def main():
    for t in (test_moddesc, test_description, test_readme, test_zip, test_store, test_barn, test_robot):
        try:
            t()
        except Exception as e:  # a crash is a failure, the other tests still run
            FAILS.append("%s crashed: %r" % (t.__name__, e))
            print("FAIL %s crashed: %r" % (t.__name__, e))
    print("test_data: %d checks, %d failed" % (COUNT[0], len(FAILS)))
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
