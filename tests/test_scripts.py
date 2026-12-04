"""Offline tests of the mod's scripts (docs/specs: RCP, HOP, FEED, INFO, BIN, SAVE, MP): loads the real
scripts/PigFeedRecipe.lua and scripts/PlaceablePigFeedRobot.lua, in modDesc order, into Lua 5.1 (lupa; another Lua
of lupa when 5.1 is missing) after tests/stubs.lua (stand-ins for the engine), then runs tests/scenarios.lua.
Usage: python tests/test_scripts.py        (needs: pip install lupa)   exit code 0 = all passed"""
import os
import re
import sys
import xml.etree.ElementTree as ET

sys.dont_write_bytecode = True

try:
    import lupa.lua51 as lupa_rt
except ImportError:  # lupa built without Lua 5.1: the default runtime (5.4/5.5, stricter)
    import lupa as lupa_rt

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TESTS = os.path.join(PROJ, "tests")
# GIANTS Lua knows `continue`; same transformation as .github/ci/fs25_mod.py (line numbers stay)
CONTINUE_RE = re.compile(r"(?<![\w.:'\"])continue(?![\w])")

FAILS = []
COUNT = [0]


def check(ok, msg):
    COUNT[0] += 1
    if not ok:
        FAILS.append(msg)
        print("FAIL " + msg)


def read(*p):
    with open(os.path.join(*p), encoding="utf-8") as fh:
        return fh.read()


def lua_source(rel):
    return CONTINUE_RE.sub("do end", read(PROJ, rel))


def script_order():
    """The mod's scripts in the order the game loads them: extraSourceFiles, then the specializations."""
    md = ET.parse(os.path.join(PROJ, "modDesc.xml")).getroot()
    files = [e.get("filename") for e in md.findall("extraSourceFiles/sourceFile")]
    files += [e.get("filename") for e in md.findall("placeableSpecializations/specialization")]
    return files


def run_scenarios():
    order = script_order()
    check(order == ["scripts/PigFeedRecipe.lua", "scripts/PlaceablePigFeedRobot.lua"],
          "MOD-010 MOD-011 the recipe script loads before the specialization")
    lua = lupa_rt.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(read(TESTS, "stubs.lua"))
    g = lua.globals()
    # INFO-030 the mod's texts in English and German, as modDesc.xml defines them
    md = ET.parse(os.path.join(PROJ, "modDesc.xml")).getroot()
    for text in md.findall("l10n/text"):
        for lang, table in (("en", g.TEXTS_EN), ("de", g.TEXTS_DE)):
            if text.find(lang) is not None:
                table[text.get("name")] = text.findtext(lang)
    g.SRC_RECIPE = lua_source("scripts/PigFeedRecipe.lua")
    g.SRC_ROBOT = lua_source("scripts/PlaceablePigFeedRobot.lua")
    g.loadScript(g.SRC_RECIPE, "PigFeedRecipe.lua")
    g.loadScript(g.SRC_ROBOT, "PlaceablePigFeedRobot.lua")
    check(g.PlaceablePigFeedRobot.SPEC_TABLE_NAME == "spec_FS25_PigBarnWithRobot.pigFeedRobot",
          "the specialization's table is spec_<mod name>.pigFeedRobot")
    lua.execute(read(TESTS, "scenarios.lua"))
    for msg in list(g.FAILED.values()):
        FAILS.append(msg)
        print("FAIL " + msg)
    COUNT[0] += int(g.CHECKS)
    check(int(g.AREAS_RUN) == 7, "all seven scenario areas ran (%d)" % int(g.AREAS_RUN))
    check(int(g.CHECKS) > 250, "the Lua scenarios ran (%d checks)" % int(g.CHECKS))


def test_static():
    src = read(PROJ, "scripts", "PlaceablePigFeedRobot.lua")
    code = "\n".join(line.split("--")[0] for line in src.splitlines())
    rsrc = read(PROJ, "scripts", "PigFeedRecipe.lua")
    rcode = "\n".join(line.split("--")[0] for line in rsrc.splitlines())
    for word in ("pcall", "xpcall"):
        check(word not in code and word not in rcode, "no %s in the shipped scripts" % word)
    # INFO-020: the warnings are critical notifications
    check("FSBaseMission.INGAME_NOTIFICATION_CRITICAL" in code, "INFO-020 the warnings are critical notifications")


def main():
    for t in (run_scenarios, test_static):
        try:
            t()
        except Exception as e:  # a Lua error is a failure, the other test still runs
            FAILS.append("%s crashed: %s" % (t.__name__, e))
            print("FAIL %s crashed: %s" % (t.__name__, e))
    print("test_scripts: %d checks, %d failed" % (COUNT[0], len(FAILS)))
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
