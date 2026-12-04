-- Small stand-ins for the FS25 engine globals the mod's scripts use, so tests/test_scripts.py can run the real
-- scripts in Lua 5.1 (lupa). Everything the scripts draw, send, log or notify is recorded for the scenarios.

FAILED = {}
CHECKS = 0
function check(ok, msg)
    CHECKS = CHECKS + 1
    if not ok then
        table.insert(FAILED, msg)
    end
end

function near(a, b, eps)
    return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (eps or 1e-6)
end

-- bit32 (FS25 has it; plain Lua 5.1 doesn't)
bit32 = {
    band = function(a, b)
        local r, bit = 0, 1
        while a > 0 and b > 0 do
            if a % 2 == 1 and b % 2 == 1 then
                r = r + bit
            end
            a, b, bit = math.floor(a / 2), math.floor(b / 2), bit * 2
        end
        return r
    end
}

g_currentModName = "FS25_PigBarnWithRobot"
g_currentModDirectory = "mods/FS25_PigBarnWithRobot/"

-- texts: the runner fills TEXTS_EN and TEXTS_DE from modDesc.xml; TEXTS is the language in use. Only texts asked for
-- with the mod's name count (the game keeps a mod's modDesc texts under its name).
TEXTS_EN, TEXTS_DE = {}, {}
TEXTS = TEXTS_EN
g_i18n = {
    hasText = function(self, key, env)
        return env == g_currentModName and TEXTS[key] ~= nil
    end,
    getText = function(self, key, env)
        if env ~= g_currentModName or TEXTS[key] == nil then
            return "Missing '" .. tostring(key) .. "'"
        end
        return TEXTS[key]
    end
}

-- logging ----------------------------------------------------------------------------------------------------
LOG = {}
local function logger(level)
    return function(fmt, ...)
        table.insert(LOG, {level = level, text = string.format(fmt, ...)})
    end
end
Logging = {error = logger("error"), warning = logger("warning"), info = logger("info")}

function logged(level, text)
    for _, e in ipairs(LOG) do
        if e.level == level and e.text == text then
            return true
        end
    end
    return false
end

function countLogged(level, pattern)
    local n = 0
    for _, e in ipairs(LOG) do
        if e.level == level and string.find(e.text, pattern, 1, true) then
            n = n + 1
        end
    end
    return n
end

Utils = {
    overwrittenFunction = function(old, new)
        return function(self, ...)
            return new(self, old, ...)
        end
    end
}
MathUtil = {round = function(x) return math.floor(x + 0.5) end}

-- fill types -------------------------------------------------------------------------------------------------
FT = {PIGFOOD = 1, MAIZE = 2, SORGHUM = 3, WHEAT = 4, BARLEY = 5, SOYBEAN = 6, CANOLA = 7, SUNFLOWER = 8, POTATO = 9,
      SUGARBEET = 10, STRAW = 11, OAT = 12, FORAGE = 13}
FT_NAMES = {}
for name, index in pairs(FT) do
    FT_NAMES[index] = name
end
FT_TITLES = {PIGFOOD = "Pig Food", MAIZE = "Corn", SORGHUM = "Sorghum", WHEAT = "Wheat", BARLEY = "Barley",
             SOYBEAN = "Soybeans", CANOLA = "Canola", SUNFLOWER = "Sunflowers", POTATO = "Potatoes",
             SUGARBEET = "Sugar Beet", STRAW = "Straw", FORAGE = "TMR"} -- OAT has no title
TEX = {[FT.WHEAT] = 11, [FT.BARLEY] = 12, [FT.SOYBEAN] = 21, [FT.POTATO] = 31, [FT.MAIZE] = 41}

g_fillTypeManager = {
    getFillTypeIndexByName = function(self, name) return FT[name] end,
    getFillTypeNameByIndex = function(self, index) return FT_NAMES[index] end,
    getFillTypeByIndex = function(self, index)
        local name = FT_NAMES[index]
        if name == nil then
            return nil
        end
        return {index = index, name = name, title = FT_TITLES[name]}
    end,
    getTextureArrayIndexByFillTypeIndex = function(self, index) return TEX[index] end
}
FillType = {STRAW = FT.STRAW}
FillTypeManager = {SEND_NUM_BITS = 8}
FSBaseMission = {INGAME_NOTIFICATION_CRITICAL = 3}
ClassIds = {SHAPE = 7, TRANSFORM_GROUP = 1}

-- in-memory XML files ----------------------------------------------------------------------------------------
local XML = {}
XML.__index = XML
function newXML(values)
    return setmetatable({values = values or {}, deleted = false}, XML)
end
function XML:setString(key, v) self.values[key] = v end
function XML:setInt(key, v) self.values[key] = v end
function XML:setFloat(key, v) self.values[key] = v end
function XML:getString(key) return self.values[key] end
function XML:getFloat(key) return self.values[key] end
function XML:hasProperty(key)
    for k in pairs(self.values) do
        if k == key or string.sub(k, 1, #key + 1) == key .. "#" or string.sub(k, 1, #key + 1) == key .. "." then
            return true
        end
    end
    return false
end
function XML:delete() self.deleted = true end

XML_CREATE_FAILS = false
XMLFile = {
    create = function(name, filename, rootName, schema)
        if XML_CREATE_FAILS then
            return nil
        end
        local x = newXML()
        x.name, x.filename, x.rootName, x.schema = name, filename, rootName, schema
        CREATED_XML = x
        return x
    end
}
XMLValueType = {STRING = "STRING", FLOAT = "FLOAT"}

-- the game's animal food system (the class the recipe script hooks) ------------------------------------------
function makeAnimalFoodSystemClass()
    AnimalFoodSystem = {
        xmlSchema = "ANIMAL_FOOD_SCHEMA",
        loadMapData = function(self, ...)
            self.loadMapDataArgs = {...}
            return self.loadResult
        end
    }
end
makeAnimalFoodSystemClass()

-- the map's default PIGFOOD mixture (base maps) and PIG food groups
function defaultIngredients()
    return {
        {fillTypes = {FT.MAIZE, FT.SORGHUM}, weight = 0.5},
        {fillTypes = {FT.WHEAT, FT.BARLEY}, weight = 0.25},
        {fillTypes = {FT.SOYBEAN, FT.CANOLA, FT.SUNFLOWER}, weight = 0.2},
        {fillTypes = {FT.POTATO, FT.SUGARBEET}, weight = 0.05},
    }
end

function defaultPigGroups()
    return {
        {title = "Base Feed", fillTypes = {FT.MAIZE, FT.SORGHUM}},
        {title = "Grain", fillTypes = {FT.WHEAT, FT.BARLEY}},
        {title = "Protein", fillTypes = {FT.SOYBEAN, FT.CANOLA, FT.SUNFLOWER}},
        {title = "Root Crops", fillTypes = {FT.POTATO, FT.SUGARBEET}},
    }
end

PIG_TYPE = 3
function makeFoodSystem(opts)
    opts = opts or {}
    local fs = setmetatable({}, {__index = AnimalFoodSystem})
    fs.mission = opts.mission
    fs.recipes = {}
    fs.mixtures = {}
    if opts.ingredients ~= false then
        fs.mixtures[FT.PIGFOOD] = {ingredients = opts.ingredients or defaultIngredients()}
    end
    fs.animalFoods = {}
    if opts.groups ~= false then
        fs.animalFoods[PIG_TYPE] = {groups = opts.groups or defaultPigGroups()}
    end
    fs.acceptRecipes = opts.acceptRecipes ~= false
    fs.loadRecipesCalls = {}
    fs.getRecipeByFillTypeIndex = function(self, index) return self.recipes[index] end
    fs.getMixtureByFillType = function(self, index) return self.mixtures[index] end
    fs.getAnimalFood = function(self, typeIndex) return self.animalFoods[typeIndex] end
    fs.loadRecipes = function(self, xmlFile, baseDirectory)
        local copy = {}
        for k, v in pairs(xmlFile.values) do
            copy[k] = v
        end
        table.insert(self.loadRecipesCalls, {xml = xmlFile, baseDirectory = baseDirectory, values = copy,
                                             deletedBefore = xmlFile.deleted})
        if self.acceptRecipes then
            self.recipes[FT.PIGFOOD] = {fillType = FT.PIGFOOD}
        end
    end
    return fs
end

-- scene graph -------------------------------------------------------------------------------------------------
NODES = {}
NEXT_NODE = 100
function newNode(name, parent, opts)
    NEXT_NODE = NEXT_NODE + 1
    local id = NEXT_NODE
    opts = opts or {}
    NODES[id] = {name = name, children = {}, visible = opts.visible ~= false, shape = opts.shape == true,
                 params = opts.params}
    if parent ~= nil then
        table.insert(NODES[parent].children, id)
    end
    return id
end
function getName(id) return NODES[id].name end
function getNumOfChildren(id) return #NODES[id].children end
function getChildAt(id, i) return NODES[id].children[i + 1] end
function entityExists(id) return NODES[id] ~= nil and not NODES[id].deleted end
function getVisibility(id) return NODES[id].visible end
function setVisibility(id, v)
    NODES[id].visible = v
    table.insert(VIS_CALLS, {id, v})
end
function getHasClassId(id, classId) return classId == ClassIds.SHAPE and NODES[id].shape end
function getHasShaderParameter(id, p) return NODES[id].params ~= nil and NODES[id].params[p] ~= nil end
function setShaderParameter(id, p, x, y, z, w, shared)
    NODES[id].params[p] = x
    table.insert(SHADER_CALLS, {id = id, param = p, x = x, y = y, z = z, w = w, shared = shared})
end
function localToWorld(id, x, y, z) return x + 1000, y + 50, z + 2000 end
function localDirectionToWorld(id, x, y, z) return x, y, z end
function fillPlaneAdd(...)
    table.insert(FILL_PLANE_CALLS, {...})
end

-- specializations ----------------------------------------------------------------------------------------------
PlaceableHusbandryFeedingRobot = {name = "PlaceableHusbandryFeedingRobot"}
SpecializationUtil = {
    hasSpecialization = function(spec, list)
        for _, s in ipairs(list) do
            if s == spec then
                return true
            end
        end
        return false
    end,
    registerEventListener = function(placeableType, name, spec) table.insert(placeableType.listeners, {name, spec}) end,
    registerOverwrittenFunction = function(placeableType, name, fn) placeableType.overwritten[name] = fn end
}

-- network streams ------------------------------------------------------------------------------------------------
function streamWriteFloat32(id, v) table.insert(STREAM_OUT, {"f32", v}) end
function streamWriteUIntN(id, v, bits) table.insert(STREAM_OUT, {"uint", v, bits}) end
function streamWriteBool(id, v)
    table.insert(STREAM_OUT, {"bool", v})
    return v
end
local function pop(kind)
    local e = table.remove(STREAM_IN, 1)
    if e == nil or e[1] ~= kind then
        error("stream read " .. kind .. " but found " .. tostring(e and e[1]))
    end
    return e[2]
end
function streamReadFloat32(id) return pop("f32") end
function streamReadUIntN(id, bits)
    READ_BITS = bits
    return pop("uint")
end
function streamReadBool(id) return pop("bool") end

-- the mission ----------------------------------------------------------------------------------------------------
function resetWorld(opts)
    opts = opts or {}
    LOG, NOTES, UPDATEABLES, NODE_OBJECTS = {}, {}, {}, {}
    TEXTS = TEXTS_EN
    VIS_CALLS, SHADER_CALLS, FILL_PLANE_CALLS = {}, {}, {}
    STREAM_OUT, STREAM_IN = {}, {}
    XML_CREATE_FAILS = false
    CREATED_XML = nil
    FT.PIGFOOD = 1
    g_currentMission = {
        baseDirectory = "maps/testMap/",
        animalSystem = {getTypeIndexByName = function(self, name) return name == "PIG" and PIG_TYPE or nil end},
        environment = {currentMonotonicDay = 10, currentHour = 5, timeAdjustment = 1, daysPerPeriod = 1},
        playerFarmId = 1,
        getFarmId = function(self) return self.playerFarmId end,
        addIngameNotification = function(self, kind, text) table.insert(NOTES, {kind = kind, text = text}) end,
        addUpdateable = function(self, u) table.insert(UPDATEABLES, u) end,
        removeUpdateable = function(self, u)
            for i, x in ipairs(UPDATEABLES) do
                if x == u then
                    table.remove(UPDATEABLES, i)
                    REMOVED_UPDATEABLE = u
                    return
                end
            end
        end,
        getNodeObject = function(self, node) return NODE_OBJECTS[node] end
    }
    g_currentMission.animalFoodSystem = makeFoodSystem(opts)
    if opts.noFoodSystem then
        g_currentMission.animalFoodSystem = nil
    end
end

-- runs one area of scenarios; a Lua error there is a failure, the other areas still run
AREAS_RUN = 0
function runArea(n, fn)
    local ok, err = pcall(fn)
    if ok then
        AREAS_RUN = AREAS_RUN + 1
    else
        table.insert(FAILED, "scenario area " .. n .. " crashed: " .. tostring(err))
    end
end

function loadScript(src, name)
    local f, err = loadstring(src, "@" .. name)
    if f == nil then
        error(err)
    end
    f()
end
