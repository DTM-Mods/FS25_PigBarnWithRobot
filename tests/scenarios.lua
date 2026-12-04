-- Scenarios for the mod's two scripts, run by tests/test_scripts.py after tests/stubs.lua and the scripts
-- (scripts/PigFeedRecipe.lua, then scripts/PlaceablePigFeedRobot.lua, in modDesc order). Every check names the
-- requirement of docs/specs it checks.

local P = PlaceablePigFeedRobot
local SPEC = P.SPEC_TABLE_NAME
local SILO, GRAIN, PROTEIN, ROOT = 1, 2, 3, 4 -- group order = HOPPERS order

local function count(t)
    local n = 0
    for _ in pairs(t) do
        n = n + 1
    end
    return n
end

local function setOf(list)
    local s = {}
    for _, v in ipairs(list) do
        s[v] = true
    end
    return s
end

local function sameSet(a, b)
    for k in pairs(a) do
        if not b[k] then
            return false
        end
    end
    for k in pairs(b) do
        if not a[k] then
            return false
        end
    end
    return true
end

-- a robot like the game's FeedingRobot, as far as the script uses it
local function makeRobot(opts)
    opts = opts or {}
    local robot = {
        state = {LOADING = 1, PAUSED = 2, RESET = 3, DRIVING = 4},
        stateIndex = opts.stateIndex or 2,
        unloadingSpots = {},
        infos = {{title = "Silage"}, {title = "Straw"}},
        started = 0,
        feedingFactor = 0,
        fillLevels = opts.fillLevels or {},
        spotUpdates = {},
        removed = {}
    }
    local caps = {400000, 120000, 500000, 1000000}
    for i = 1, 4 do
        robot.unloadingSpots[i] = {fillLevel = 0, capacity = caps[i]}
    end
    if opts.noStart ~= true then
        robot.start = function(self)
            self.started = self.started + 1
            if self.blockStart then
                self.requestedStart = false
            else
                self.requestedStart = true
                self.stateIndex = self.state.RESET
            end
        end
    end
    if opts.noFeedingFactor ~= true then
        robot.getFeedingFactor = function(self) return self.feedingFactor end
    end
    robot.updateUnloadingSpot = function(self, spot) table.insert(self.spotUpdates, spot) end
    robot.getFillLevel = function(self, ft) return self.fillLevels[ft] or 0 end
    robot.removeFillLevel = function(self, amount, ft)
        local a = math.min(amount, self.fillLevels[ft] or 0)
        self.fillLevels[ft] = (self.fillLevels[ft] or 0) - a
        table.insert(self.removed, {ft, a})
        return a
    end
    return robot
end

local TRIGGER_NAMES = {"exactFillRootNodeMineralFeedGround", "exactFillRootNodeHay", "exactFillRootNodeHayGround",
                       "exactFillRootNodeSilage", "exactFillRootNodeSilageGround", "exactFillRootNodeStraw",
                       "exactFillRootNodeStrawGround"}

-- a pig barn with the specialization loaded (onLoad), not yet placed
local function makeBarn(opts)
    opts = opts or {}
    local root = newNode("cowBarnBig")
    local robot = nil
    if not opts.noRobot then
        robot = makeRobot(opts.robot)
        if not opts.noRobotNode then
            local robotNode = newNode("dairyFeedRobot", root)
            robot.robotNode = robotNode
            robot.robot = {node = robotNode}
            if not opts.noDoor then
                local effects = newNode("effects", robotNode)
                robot.doorNode = newNode("effectGrainDoorRight", effects)
            end
        end
    end

    local bins = {}
    for _, name in ipairs({"fillVolumeHay", "fillVolumeSilage", "fillVolumeStraw"}) do
        local base = newNode(name, root)
        bins[name] = {base = base}
        if not (opts.noPlanes and opts.noPlanes[name]) then
            local visible = not (opts.hiddenPlanes and opts.hiddenPlanes[name])
            bins[name].plane = newNode(name .. "Plane", base, {shape = true, params = {fillTypeId = 0}, visible = visible})
            bins[name].sub = newNode(name .. "Sub", bins[name].plane, {shape = true, params = {fillTypeId = 0}})
            bins[name].noParam = newNode(name .. "NoParam", bins[name].plane, {shape = true})
            bins[name].group = newNode(name .. "Group", bins[name].plane, {shape = false, params = {fillTypeId = 0}})
        end
    end

    local triggers = {}
    local skip = opts.skipTriggers or {}
    -- the silo's trigger sits two levels down, the others right under the root (HOP-020: anywhere under the root)
    local siloGroup = newNode("siloOutside", newNode("robotYard", root))
    for _, name in ipairs(TRIGGER_NAMES) do
        if not skip[name] then
            local node = newNode(name, name == "exactFillRootNodeMineralFeedGround" and siloGroup or root)
            local obj = {target = robot, exactFillRootNode = node, fillTypes = {[FT.FORAGE] = true},
                         fillTypeConversions = {{from = FT.FORAGE}}}
            obj.setTarget = function(self, t) self.target = t end
            NODE_OBJECTS[node] = obj
            triggers[name] = obj
        end
    end
    -- the feed alley's own trigger points at the barn, not at the robot
    local alleyNode = newNode("exactFillRootNodeHayAlley", root)
    local alley = {target = "barn", exactFillRootNode = alleyNode, fillTypes = {[1] = true},
                   fillTypeConversions = {}, setTarget = function(self, t) self.target = t end}
    NODE_OBJECTS[alleyNode] = alley

    local p = {
        isServer = opts.isServer ~= false,
        isClient = opts.isClient ~= false,
        rootNode = root,
        dirtyCount = 0,
        foodCalls = {},
        freeFood = 1e9,
        litersPerHour = 1000,
        owner = 1,
        totalFood = 5000,
        strawLevel = 20000,
        prod = 0.876,
        hourCalls = {},
        robot = robot,
        bins = bins,
        triggers = triggers,
        alley = alley
    }
    p[SPEC] = {}
    if robot ~= nil then
        p.spec_husbandryFeedingRobot = {feedingRobot = robot}
    end
    p.spec_husbandryStraw = {inputLitersPerHour = 100}
    p.getNextDirtyFlag = function(self) return 8 end
    p.raiseDirtyFlags = function(self, flag)
        self.dirtyCount = self.dirtyCount + 1
        self.lastDirty = flag
    end
    p.getFoodLitersPerHour = function(self) return self.litersPerHour end
    p.getFreeFoodCapacity = function(self, ft)
        self.freeAskedFor = ft
        return self.freeFood
    end
    p.addFood = function(self, farmId, amount, ft, fpd, toolType, extra)
        local added = amount
        if self.alleyRoom ~= nil then
            added = math.min(amount, self.alleyRoom)
            self.alleyRoom = self.alleyRoom - added
        end
        table.insert(self.foodCalls, {farmId = farmId, amount = amount, fillType = ft, fpd = fpd, added = added})
        return added
    end
    p.getOwnerFarmId = function(self) return self.owner end
    p.getTotalFood = function(self) return self.totalFood end
    p.getHusbandryFillLevel = function(self, ft)
        self.fillLevelAskedFor = ft
        return self.strawLevel
    end
    p.getGlobalProductionFactor = function(self) return self.prod end
    p.hourChanged = function(self, hour) table.insert(self.hourCalls, hour) end

    P.onLoad(p, nil)
    return p
end

local function spec(p)
    return p[SPEC]
end

local function placed(opts)
    local p = makeBarn(opts)
    P.onFinalizePlacement(p)
    return p
end

local function sumFood(p)
    local s = 0
    for _, c in ipairs(p.foodCalls) do
        s = s + c.amount
    end
    return s
end

local function infoTexts(p)
    local t = {}
    P.updateInfo(p, function(self, infoTable) table.insert(infoTable, {title = "Animals", text = "1500"}) end, t)
    return t
end

local function infoByTitle(t)
    local m = {}
    for _, line in ipairs(t) do
        m[line.title] = line.text
    end
    return m
end

-- =========================================================================================================== RCP
runArea(1, function()
    resetWorld()
    local fs = makeFoodSystem({mission = g_currentMission})
    fs.loadResult = true
    local r = fs:loadMapData("xmlFile", "key")
    check(r == true and fs.loadMapDataArgs[1] == "xmlFile" and fs.loadMapDataArgs[2] == "key",
        "RCP-001 the game's loadMapData runs with its arguments and its result is passed on")
    check(#fs.loadRecipesCalls == 1 and fs.recipes[FT.PIGFOOD] ~= nil,
        "RCP-001 after a successful load the PIGFOOD recipe is added")

    resetWorld()
    fs = makeFoodSystem({mission = g_currentMission})
    fs.loadResult = nil
    r = fs:loadMapData()
    check(r == nil and #fs.loadRecipesCalls == 1, "RCP-001 a load that returns nil (not false) still adds the recipe")
    fs = makeFoodSystem({mission = g_currentMission})
    fs.loadResult = "ok"
    check(fs:loadMapData() == "ok", "RCP-001 the load's result is passed on unchanged")

    fs = makeFoodSystem({mission = g_currentMission})
    fs.loadResult = false
    r = fs:loadMapData()
    check(r == false and #fs.loadRecipesCalls == 0 and fs.recipes[FT.PIGFOOD] == nil,
        "RCP-002 a load that returns false adds no recipe")

    -- RCP-003: the script loaded without AnimalFoodSystem
    resetWorld()
    local saved = AnimalFoodSystem
    AnimalFoodSystem = nil
    loadScript(SRC_RECIPE, "PigFeedRecipe.lua")
    check(logged("error", "PigBarnWithRobot: AnimalFoodSystem not found, the pig feeding robot will not work"),
        "RCP-003 without AnimalFoodSystem the script logs an error")
    check(AnimalFoodSystem == nil, "RCP-003 without AnimalFoodSystem nothing is hooked")
    resetWorld()
    AnimalFoodSystem = {xmlSchema = "S"}
    loadScript(SRC_RECIPE, "PigFeedRecipe.lua")
    check(AnimalFoodSystem.loadMapData == nil
        and logged("error", "PigBarnWithRobot: AnimalFoodSystem not found, the pig feeding robot will not work"),
        "RCP-003 without loadMapData nothing is hooked and the error is logged")
    resetWorld()
    local original = saved
    AnimalFoodSystem = {xmlSchema = "S", loadMapData = function(self) return true end}
    local plain = AnimalFoodSystem.loadMapData
    loadScript(SRC_RECIPE, "PigFeedRecipe.lua")
    check(AnimalFoodSystem.loadMapData ~= plain and #LOG == 0, "RCP-003 with loadMapData the script hooks it quietly")
    AnimalFoodSystem = original

    -- RCP-010
    resetWorld()
    fs = makeFoodSystem({mission = g_currentMission})
    FT.PIGFOOD = nil
    PigFeedRecipe.addRecipe(fs)
    FT.PIGFOOD = 1
    check(logged("error", "PigBarnWithRobot: fill type PIGFOOD not found, the pig feeding robot will not work")
        and #fs.loadRecipesCalls == 0, "RCP-010 without a PIGFOOD fill type: error and no recipe")

    -- RCP-011
    resetWorld()
    fs = makeFoodSystem({mission = g_currentMission})
    local existing = {fillType = FT.PIGFOOD, map = true}
    fs.recipes[FT.PIGFOOD] = existing
    PigFeedRecipe.addRecipe(fs)
    check(#fs.loadRecipesCalls == 0 and fs.recipes[FT.PIGFOOD] == existing and #LOG == 0 and CREATED_XML == nil,
        "RCP-011 an existing PIGFOOD recipe is left as it is")

    -- RCP-012
    for _, case in ipairs({{ingredients = false}, {ingredients = {}}, {nilIngredients = true}}) do
        resetWorld()
        fs = makeFoodSystem({mission = g_currentMission, ingredients = case.ingredients})
        if case.nilIngredients then
            fs.mixtures[FT.PIGFOOD] = {}
        end
        PigFeedRecipe.addRecipe(fs)
        check(logged("error", "PigBarnWithRobot: the map has no PIGFOOD mixture, the pig feeding robot will not work")
            and #fs.loadRecipesCalls == 0, "RCP-012 no PIGFOOD mixture or no ingredients: error and no recipe")
    end

    -- RCP-013
    resetWorld()
    XML_CREATE_FAILS = true
    fs = makeFoodSystem({mission = g_currentMission})
    PigFeedRecipe.addRecipe(fs)
    check(logged("error", "PigBarnWithRobot: could not create the recipe xml") and #fs.loadRecipesCalls == 0,
        "RCP-013 no recipe xml: error and no recipe")

    -- RCP-020 .. RCP-024
    resetWorld()
    fs = makeFoodSystem({mission = g_currentMission})
    PigFeedRecipe.addRecipe(fs)
    local x = CREATED_XML
    check(x ~= nil and x.name == "pigFeedRecipe" and x.filename == "mods/FS25_PigBarnWithRobot/pigFeedRecipe.xml"
        and x.rootName == "animalFood" and x.schema == AnimalFoodSystem.xmlSchema,
        "RCP-020 the in-memory xml pigFeedRecipe with root animalFood and the animal food schema")
    local call = fs.loadRecipesCalls[1]
    check(call ~= nil and call.xml == x and call.baseDirectory == "maps/testMap/" and not call.deletedBefore,
        "RCP-020 the game's loadRecipes reads it with the mission's base directory")
    check(x.deleted, "RCP-020 the xml is deleted afterwards")
    local v = call.values
    local R = "animalFood.recipes.recipe(0)"
    check(v[R .. "#fillType"] == "PIGFOOD", "RCP-020 recipe(0) has fillType PIGFOOD")
    local savedXml = false
    for k in pairs(v) do
        if string.find(k, "save", 1, true) then
            savedXml = true
        end
    end
    check(not savedXml and x.saved == nil, "RCP-020 the recipe xml is never saved")
    local wantNames = {"MAIZE SORGHUM", "WHEAT BARLEY", "SOYBEAN CANOLA SUNFLOWER", "POTATO SUGARBEET"}
    local wantPct = {50, 25, 20, 5}
    local wantTitle = {"Base Feed", "Grain", "Protein", "Root Crops"}
    for i = 1, 4 do
        local k = string.format("%s.ingredient(%d)", R, i - 1)
        check(v[k .. "#name"] == "pigFeed" .. i and v[k .. "#fillTypes"] == wantNames[i],
            "RCP-021 ingredient " .. i .. " is pigFeed" .. i .. " with " .. wantNames[i])
        check(v[k .. "#minPercentage"] == 0 and v[k .. "#maxPercentage"] == wantPct[i],
            "RCP-022 ingredient " .. i .. " has min 0 and max " .. wantPct[i])
        check(v[k .. "#title"] == wantTitle[i], "RCP-023 ingredient " .. i .. " is titled " .. wantTitle[i])
    end
    check(v[R .. ".ingredient(4)#name"] == nil, "RCP-021 one ingredient per mixture ingredient, no more")
    check(logged("info", "PigBarnWithRobot: registered PIGFOOD feeding robot recipe (4 ingredients)"),
        "RCP-024 the success is logged with the number of ingredients")

    -- mission from g_currentMission, or none
    resetWorld()
    fs = makeFoodSystem({})
    g_currentMission.baseDirectory = "maps/other/"
    PigFeedRecipe.addRecipe(fs)
    check(fs.loadRecipesCalls[1].baseDirectory == "maps/other/", "RCP-020 without its own mission: g_currentMission's base directory")
    resetWorld()
    fs = makeFoodSystem({})
    g_currentMission = nil
    PigFeedRecipe.addRecipe(fs)
    check(#fs.loadRecipesCalls == 1 and fs.loadRecipesCalls[1].baseDirectory == nil,
        "RCP-020 without any mission: no base directory")
    check(CREATED_XML.values[R .. ".ingredient(0)#title"] == "Corn, Sorghum",
        "RCP-023 without the animal system the crop titles are joined with ', '")

    -- order and rounding
    resetWorld()
    fs = makeFoodSystem({mission = g_currentMission, ingredients = {
        {fillTypes = {FT.POTATO}, weight = 0.004},
        {fillTypes = {FT.WHEAT}, weight = 0.126},
        {fillTypes = {FT.SOYBEAN}, weight = 0.124},
        {fillTypes = {FT.MAIZE}, weight = 0.746}}})
    PigFeedRecipe.addRecipe(fs)
    v = fs.loadRecipesCalls[1].values
    check(v[R .. ".ingredient(0)#fillTypes"] == "POTATO" and v[R .. ".ingredient(3)#fillTypes"] == "MAIZE",
        "RCP-021 the ingredients keep the mixture's order")
    check(v[R .. ".ingredient(0)#maxPercentage"] == 1, "RCP-022 a share under 0.5% still gets 1")
    check(v[R .. ".ingredient(1)#maxPercentage"] == 13 and v[R .. ".ingredient(2)#maxPercentage"] == 12
        and v[R .. ".ingredient(3)#maxPercentage"] == 75, "RCP-022 the share in percent is rounded")

    -- titles without groups: fill type title, else its name, else "?"
    resetWorld()
    fs = makeFoodSystem({mission = g_currentMission, groups = false})
    local ing = PigFeedRecipe.getRecipeIngredients(fs, {ingredients = {
        {fillTypes = {FT.WHEAT, FT.OAT, 99}, weight = 0.3}}})
    check(#ing == 1 and ing[1].title == "Wheat, OAT, ?" and ing[1].weight == 0.3 and ing[1].fillTypes[2] == FT.OAT,
        "RCP-023 without a PIG food group: titles, else names, else '?', joined with ', '")
    fs = makeFoodSystem({mission = g_currentMission, groups = {{title = "Grain", fillTypes = {FT.BARLEY, FT.WHEAT}}}})
    ing = PigFeedRecipe.getRecipeIngredients(fs, {ingredients = {{fillTypes = {FT.WHEAT, FT.OAT}, weight = 1},
                                                                 {fillTypes = {FT.OAT, FT.WHEAT}, weight = 1}}})
    check(ing[1].title == "Grain" and ing[2].title == "OAT, Wheat",
        "RCP-023 the group is found by the ingredient's first fill type only")

    -- RCP-024 failure
    resetWorld()
    fs = makeFoodSystem({mission = g_currentMission, acceptRecipes = false})
    PigFeedRecipe.addRecipe(fs)
    check(logged("error", "PigBarnWithRobot: failed to register the PIGFOOD recipe, the pig feeding robot will not work")
        and countLogged("info", "registered") == 0, "RCP-024 a recipe the game didn't take is logged as an error")
end)

-- =========================================================================================================== HOP
runArea(2, function()
    resetWorld()
    local H = P.HOPPERS
    check(#H == 4, "HOP-001 four hoppers")
    local want = {
        {"MAIZE", "exactFillRootNodeMineralFeed", 1000000, 4, nil, "base feed silo"},
        {"WHEAT", "exactFillRootNodeHay", 500000, 3, "fillVolumeHay", "grain bin"},
        {"SOYBEAN", "exactFillRootNodeSilage", 400000, 1, "fillVolumeSilage", "protein bin"},
        {"POTATO", "exactFillRootNodeStraw", 120000, 2, "fillVolumeStraw", "root crop bin"},
    }
    for i, w in ipairs(want) do
        local h = H[i]
        check(h.marker == w[1] and h.nodePrefix == w[2] and h.capacity == w[3] and h.spotIndex == w[4]
            and h.volumeNode == w[5] and h.label == w[6], "HOP-001 hopper " .. i .. " is the " .. w[6])
    end
    local p = makeBarn()
    local g = spec(p).groups
    check(#g == 4 and g[1].hopper == H[1] and g[2].hopper == H[2] and g[3].hopper == H[3] and g[4].hopper == H[4],
        "HOP-001 the barn has the four groups in hopper order")
    check(g[SILO].capacity == 1000000 and g[GRAIN].capacity == 500000 and g[PROTEIN].capacity == 400000
        and g[ROOT].capacity == 120000, "HOP-001 the group capacities")

    -- HOP-002 groups from the mixture, whatever its order; a map's extra crop
    resetWorld({ingredients = {
        {fillTypes = {FT.POTATO, FT.SUGARBEET}, weight = 0.05},
        {fillTypes = {FT.SOYBEAN, FT.CANOLA, FT.SUNFLOWER}, weight = 0.2},
        {fillTypes = {FT.WHEAT, FT.BARLEY, FT.OAT}, weight = 0.25},
        {fillTypes = {FT.MAIZE, FT.SORGHUM}, weight = 0.5}}})
    p = makeBarn()
    g = spec(p).groups
    check(g[SILO].hopper.marker == "MAIZE" and g[GRAIN].hopper.marker == "WHEAT" and g[ROOT].hopper.marker == "POTATO",
        "HOP-002 the groups follow the hoppers, not the mixture's order")
    check(sameSet(g[GRAIN].fillTypeSet, setOf({FT.WHEAT, FT.BARLEY, FT.OAT}))
        and sameSet(g[SILO].fillTypeSet, setOf({FT.MAIZE, FT.SORGHUM}))
        and sameSet(g[PROTEIN].fillTypeSet, setOf({FT.SOYBEAN, FT.CANOLA, FT.SUNFLOWER}))
        and sameSet(g[ROOT].fillTypeSet, setOf({FT.POTATO, FT.SUGARBEET})),
        "HOP-002 each hopper takes every crop of its ingredient, including a map's extra crop")
    resetWorld({ingredients = {
        {fillTypes = {FT.MAIZE}, weight = 0.5},
        {fillTypes = {FT.WHEAT}, weight = 0.25},
        {fillTypes = {FT.SOYBEAN}, weight = 0.2},
        {fillTypes = {FT.POTATO}, weight = 0.03},
        {fillTypes = {FT.SUGARBEET, FT.POTATO}, weight = 0.02}}})
    p = makeBarn()
    g = spec(p).groups
    check(sameSet(g[ROOT].fillTypeSet, setOf({FT.SUGARBEET, FT.POTATO})) and near(g[ROOT].weight, 0.02),
        "HOP-002 when two ingredients hold the marker, the last one wins")

    -- HOP-003 shares
    resetWorld({ingredients = {
        {fillTypes = {FT.MAIZE, FT.SORGHUM}, weight = 2},
        {fillTypes = {FT.WHEAT}, weight = 1},
        {fillTypes = {FT.SOYBEAN}, weight = 1},
        {fillTypes = {FT.POTATO}, weight = 0},
        {fillTypes = {FT.OAT}, weight = 4}}})
    p = makeBarn()
    g = spec(p).groups
    check(near(g[SILO].weight, 0.25) and near(g[GRAIN].weight, 0.125) and near(g[PROTEIN].weight, 0.125)
        and near(g[ROOT].weight, 0), "HOP-003 a share is the weight over the sum of all ingredient weights")
    check(g[SILO].foodFillType == FT.MAIZE and g[GRAIN].foodFillType == FT.WHEAT,
        "HOP-003 the food fill type is the ingredient's first fill type")
    resetWorld({ingredients = {
        {fillTypes = {FT.MAIZE}, weight = 0}, {fillTypes = {FT.WHEAT}, weight = 0},
        {fillTypes = {FT.SOYBEAN}, weight = 0}, {fillTypes = {FT.POTATO}, weight = 0}}})
    g = spec(makeBarn()).groups
    check(#g == 4 and g[SILO].weight == 0 and g[ROOT].weight == 0, "HOP-003 a weight sum of 0 gives shares of 0")
    resetWorld()
    g = spec(makeBarn()).groups
    check(near(g[SILO].weight, 0.5) and near(g[GRAIN].weight, 0.25) and near(g[PROTEIN].weight, 0.2)
        and near(g[ROOT].weight, 0.05), "HOP-003 the base map's shares 50/25/20/5")

    -- HOP-004 a marker no ingredient has
    local ingr = defaultIngredients()
    table.remove(ingr, 4)
    resetWorld({ingredients = ingr})
    g = spec(makeBarn()).groups
    check(#g == 3 and g[1].hopper.marker == "MAIZE" and g[3].hopper.marker == "SOYBEAN",
        "HOP-004 a hopper whose marker no ingredient holds has no group")
    check(logged("warning", "PigBarnWithRobot: no pig food group contains POTATO, its hopper stays empty"),
        "HOP-004 the missing group is logged")

    -- HOP-009 no mixture, or one without ingredients
    for _, case in ipairs({{ingredients = false}, {noFoodSystem = true}, {noPigFood = true}, {nilIngredients = true},
            {ingredients = {}}}) do
        resetWorld(case)
        if case.noPigFood then
            FT.PIGFOOD = nil
        end
        if case.nilIngredients then
            g_currentMission.animalFoodSystem.mixtures[FT.PIGFOOD] = {}
        end
        p = makeBarn()
        FT.PIGFOOD = 1
        check(#spec(p).groups == 0
            and logged("warning", "PigBarnWithRobot: the map has no PIGFOOD mixture, the hoppers can't take anything"),
            "HOP-009 no PIGFOOD mixture: a warning and no hoppers")
        check(countLogged("warning", "no PIGFOOD mixture") == 1 and countLogged("warning", "no pig food group") == 0,
            "HOP-009 one warning only, no 'no pig food group' warning for each hopper")
    end
    resetWorld({ingredients = false})
    p = placed()
    p.litersPerHour = 1000
    P.feedFromHoppers(p)
    check(#p.foodCalls == 0 and p.robot.started == 0 and p.dirtyCount == 0, "FEED-006 a barn without hoppers does nothing")
    local t = infoTexts(p)
    check(#t == 5 and t[2].title == "Feed alley lasts" and t[3].title == "Straw lasts",
        "INFO-001 a barn without hoppers lists no hopper lines")
    check(infoByTitle(t)["Pigs eat"] == "0 l / month" and infoByTitle(t)["Feed alley lasts"] == "5,000 l (-)",
        "INFO-005 INFO-002 a barn without hoppers: the pigs eat 0 l / month, the feed alley shows no time")

    -- HOP-006 titles
    resetWorld()
    g = spec(makeBarn()).groups
    check(g[SILO].title == "Base Feed" and g[GRAIN].title == "Grain" and g[PROTEIN].title == "Protein"
        and g[ROOT].title == "Root Crops" and g[GRAIN].info.title == "Grain",
        "HOP-006 the groups are titled with the PIG food group titles")
    resetWorld({groups = false})
    g = spec(makeBarn()).groups
    check(g[SILO].title == "Corn, Sorghum" and g[PROTEIN].title == "Soybeans, Canola, Sunflowers",
        "HOP-006 without a PIG food group the crop titles are joined with ', '")
    resetWorld({groups = false, ingredients = {
        {fillTypes = {FT.MAIZE}, weight = 1}, {fillTypes = {FT.WHEAT, FT.OAT}, weight = 1},
        {fillTypes = {FT.SOYBEAN}, weight = 1}, {fillTypes = {FT.POTATO}, weight = 1}}})
    g = spec(makeBarn()).groups
    check(g[GRAIN].title == "Wheat, ?", "HOP-006 a crop without a title shows '?'")
    resetWorld({groups = {{title = "Grain", fillTypes = {FT.BARLEY, FT.WHEAT}}}})
    g = spec(makeBarn()).groups
    check(g[GRAIN].title == "Grain" and g[SILO].title == "Corn, Sorghum",
        "HOP-006 the group is found by the first fill type")

    -- HOP-007
    resetWorld()
    p = makeBarn()
    local empty = true
    for _, gr in ipairs(spec(p).groups) do
        empty = empty and gr.fillLevel == 0 and gr.lastFillType == nil
    end
    check(empty, "HOP-007 a new barn's hoppers are empty with no crop tipped")

    -- HOP-008
    check(P.prerequisitesPresent({PlaceableHusbandryFeedingRobot}) == true
        and P.prerequisitesPresent({{}}) == false, "HOP-008 the specialization needs the feeding robot husbandry")
    local pt = {listeners = {}, overwritten = {}}
    P.registerOverwrittenFunctions(pt)
    check(pt.overwritten.updateFeeding == P.updateFeeding and pt.overwritten.updateInfo == P.updateInfo
        and count(pt.overwritten) == 2, "HOP-008 updateFeeding and updateInfo are replaced")
    P.registerEventListeners(pt)
    local names = {}
    for _, l in ipairs(pt.listeners) do
        names[l[1]] = l[2] == P
    end
    check(names.onLoad and names.onFinalizePlacement and names.onReadStream and names.onWriteStream
        and names.onReadUpdateStream and names.onWriteUpdateStream and names.onHourChanged and names.onDelete
        and #pt.listeners == 8, "FEED-030 MP-001 MP-010 the specialization listens to load, placement, streams, hours and delete")

    -- HOP-010 .. HOP-013 tipping
    resetWorld()
    p = placed()
    g = spec(p).groups
    local tg = g[GRAIN].target
    check(tg:getIsFillTypeAllowed(FT.WHEAT) == true and tg:getIsFillTypeAllowed(FT.BARLEY) == true
        and tg:getIsFillTypeAllowed(FT.MAIZE) == false and tg:getIsFillTypeAllowed(FT.PIGFOOD) == false,
        "HOP-010 a hopper accepts only its group's crops")
    check(tg:getIsToolTypeAllowed(1) == true and tg:getIsToolTypeAllowed("SHOVEL") == true,
        "HOP-010 every tool type may tip")
    check(tg:getFreeCapacity(FT.WHEAT) == 500000 and tg:getFreeCapacity(FT.MAIZE) == 0,
        "HOP-011 free capacity: the capacity for a group crop, 0 for any other")
    g[GRAIN].fillLevel = 499000
    check(tg:getFreeCapacity(FT.BARLEY) == 1000, "HOP-011 free capacity is the capacity minus the level")
    g[GRAIN].fillLevel = 600000
    check(tg:getFreeCapacity(FT.BARLEY) == 0, "HOP-011 the free capacity is never below 0")
    g[GRAIN].fillLevel = 0

    p.dirtyCount = 0
    local applied = tg:addFillLevelFromTool(1, 3000, FT.BARLEY, nil, 1, nil)
    check(applied == 3000 and g[GRAIN].fillLevel == 3000, "HOP-012 tipping adds the amount and reports it")
    check(g[GRAIN].lastFillType == FT.BARLEY, "HOP-013 the hopper remembers the crop last tipped")
    check(p.dirtyCount == 1 and p.lastDirty == spec(p).dirtyFlag and spec(p).dirtyFlag == 8,
        "HOP-013 MP-010 the server marks the levels for sending")
    check(p.robot.unloadingSpots[3].fillLevel == 3000, "HOP-013 BIN-001 the bin shows the new level")
    g[GRAIN].fillLevel = 499500
    applied = tg:addFillLevelFromTool(1, 3000, FT.WHEAT, nil, 1, nil)
    check(applied == 500 and g[GRAIN].fillLevel == 500000 and g[GRAIN].lastFillType == FT.WHEAT,
        "HOP-012 tipping takes at most the free capacity and reports what it took")
    check(tg:addFillLevelFromTool(1, 100, FT.WHEAT) == 0 and g[GRAIN].fillLevel == 500000,
        "HOP-012 a full hopper takes nothing")
    g[GRAIN].fillLevel = 0
    p.dirtyCount = 0
    check(tg:addFillLevelFromTool(1, 100, FT.MAIZE) == 0 and tg:addFillLevelFromTool(1, 0, FT.WHEAT) == 0
        and tg:addFillLevelFromTool(1, -50, FT.WHEAT) == 0 and g[GRAIN].fillLevel == 0 and p.dirtyCount == 0
        and g[GRAIN].lastFillType == FT.WHEAT, "HOP-012 a foreign crop or an amount of 0 or less takes nothing")

    resetWorld()
    p = placed({isServer = false})
    g = spec(p).groups
    p.dirtyCount = 0
    g[GRAIN].target:addFillLevelFromTool(1, 100, FT.WHEAT)
    check(g[GRAIN].fillLevel == 100 and p.dirtyCount == 0, "HOP-013 only the server marks the levels for sending")

    -- HOP-020 .. HOP-023 triggers
    resetWorld()
    p = makeBarn()
    check(#p.robot.infos == 2, "(setup) the robot has its own ingredient lines")
    P.onFinalizePlacement(p)
    g = spec(p).groups
    local tr = p.triggers
    local function pointed(name, group)
        local o = tr[name]
        return o.target == group.target and sameSet(o.fillTypes, group.fillTypeSet) and next(o.fillTypeConversions) == nil
    end
    check(pointed("exactFillRootNodeHay", g[GRAIN]) and pointed("exactFillRootNodeHayGround", g[GRAIN]),
        "HOP-020 both grain bin triggers point at the grain hopper with its crops and no conversions")
    check(pointed("exactFillRootNodeSilage", g[PROTEIN]) and pointed("exactFillRootNodeSilageGround", g[PROTEIN])
        and pointed("exactFillRootNodeStraw", g[ROOT]) and pointed("exactFillRootNodeStrawGround", g[ROOT])
        and pointed("exactFillRootNodeMineralFeedGround", g[SILO]),
        "HOP-020 every bin and silo trigger points at its hopper, also one deeper under the barn's root")
    check(p.alley.target == "barn" and p.alley.fillTypes[FT.PIGFOOD] == true,
        "HOP-020 a trigger that points elsewhere stays as it is")
    check(#p.robot.infos == 0, "HOP-022 the robot's own ingredient lines are removed")
    check(countLogged("warning", "hopper triggers found") == 0, "HOP-023 seven triggers for four groups: no warning")
    local first = g[GRAIN].target
    tr.exactFillRootNodeHay.target = "changed"
    P.onFinalizePlacement(p)
    check(tr.exactFillRootNodeHay.target == "changed" and g[GRAIN].target == first and #UPDATEABLES == 1,
        "HOP-021 the triggers are connected only once per barn")

    resetWorld()
    p = makeBarn({noRobot = true})
    P.onFinalizePlacement(p)
    check(spec(p).hoppersConnected == nil and spec(p).groups[1].target == nil and #UPDATEABLES == 0,
        "HOP-021 without a feeding robot nothing is connected")

    resetWorld()
    p = placed({skipTriggers = {exactFillRootNodeHayGround = true, exactFillRootNodeStrawGround = true}})
    check(logged("warning", "PigBarnWithRobot: only 5 hopper triggers found for 4 pig food groups"),
        "HOP-023 fewer than 2 x groups - 1 triggers are logged")
    resetWorld()
    p = placed({skipTriggers = {exactFillRootNodeHayGround = true}})
    check(logged("warning", "PigBarnWithRobot: only 6 hopper triggers found for 4 pig food groups"),
        "HOP-023 one trigger short of 2 x groups - 1 is logged")
end)

-- ========================================================================================================== FEED
runArea(3, function()
    -- FEED-001 server vs client, order
    resetWorld()
    local p = placed()
    local g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    local seen = nil
    local r1, r2 = P.updateFeeding(p, function(self)
        seen = {load = spec(p).loadTotal, spots = {}}
        for i, s in ipairs(p.robot.unloadingSpots) do
            seen.spots[i] = s.fillLevel
        end
        return "a", "b"
    end)
    check(seen ~= nil and seen.load > 0, "FEED-001 the server feeds from the hoppers before the game's feeding")
    check(seen.spots[1] == 0 and seen.spots[2] == 0 and seen.spots[3] == 0 and seen.spots[4] == 0,
        "FEED-007 the game's feeding sees every robot spot at 0")
    check(p.robot.unloadingSpots[3].fillLevel == math.floor(g[GRAIN].fillLevel)
        and p.robot.unloadingSpots[4].fillLevel == math.floor(g[SILO].fillLevel)
        and p.robot.unloadingSpots[3].fillLevel > 0, "FEED-007 the spot levels are put back afterwards")
    check(r1 == "a" and r2 == "b", "FEED-007 the game's results are passed on")

    resetWorld()
    p = placed({isServer = false})
    g = spec(p).groups
    g[GRAIN].fillLevel = 100000
    local called = false
    P.updateFeeding(p, function() called = true end)
    check(called and g[GRAIN].fillLevel == 100000 and spec(p).loadTotal == 0,
        "FEED-001 a client takes nothing from the hoppers but runs the game's feeding")

    -- FEED-002 .. FEED-005
    resetWorld()
    p = placed({robot = {stateIndex = 2}})
    g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    g_currentMission.environment.timeAdjustment = 2
    p.dirtyCount = 0
    P.feedFromHoppers(p)
    local s = spec(p)
    -- need = 1000 l/h * 2 * 1.5 = 3000
    check(near(s.load[SILO], 1500) and near(s.load[GRAIN], 750) and near(s.load[PROTEIN], 600)
        and near(s.load[ROOT], 150), "FEED-002 FEED-003 the need is l/h x time adjustment x 1.5, shared by the groups")
    check(near(g[SILO].fillLevel, 98500) and near(g[GRAIN].fillLevel, 99250) and near(g[ROOT].fillLevel, 99850),
        "FEED-005 what the groups give leaves the hoppers")
    check(near(s.loadTotal, 3000) and near(s.loadAtStart, 3000) and p.dirtyCount >= 1 and p.lastDirty == s.dirtyFlag,
        "FEED-005 it becomes the robot's load and the levels are marked for sending")
    check(P.FEED_FACTOR == 1.5, "FEED-002 the feed factor is 1.5")

    resetWorld()
    p = placed()
    g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    g_currentMission.environment.timeAdjustment = nil
    P.feedFromHoppers(p)
    check(near(spec(p).loadTotal, 1500), "FEED-002 without a time adjustment it counts as 1")

    resetWorld()
    p = placed()
    g = spec(p).groups
    g[SILO].fillLevel = 0
    g[GRAIN].fillLevel = 100000
    g[PROTEIN].fillLevel = 100
    g[ROOT].fillLevel = 100000
    P.feedFromHoppers(p)
    s = spec(p)
    check((s.load[SILO] or 0) == 0 and near(s.load[GRAIN], 375) and near(s.load[PROTEIN], 100)
        and near(s.load[ROOT], 75), "FEED-003 an empty hopper gives nothing, a low one what it has, the others their share")
    check(g[PROTEIN].fillLevel == 0, "FEED-005 a hopper never goes below 0")

    resetWorld()
    p = placed()
    g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    p.freeFood = 600
    P.feedFromHoppers(p)
    s = spec(p)
    check(near(s.load[SILO], 300) and near(s.load[GRAIN], 150) and near(s.load[PROTEIN], 120)
        and near(s.load[ROOT], 30) and near(s.loadTotal, 600), "FEED-004 more than the alley has room for is scaled to fit")
    check(p.freeAskedFor == g[1].foodFillType and p.freeAskedFor == FT.MAIZE,
        "FEED-004 the room is asked for the first group's food fill type")
    check(near(g[GRAIN].fillLevel, 100000 - 150), "FEED-004 FEED-005 only the scaled amount leaves the hopper")

    -- FEED-006 no need
    resetWorld()
    p = placed()
    g = spec(p).groups
    g[GRAIN].fillLevel = 5000
    p.litersPerHour = 0
    p.strawLevel = 0
    p.dirtyCount = 0
    P.feedFromHoppers(p)
    check(g[GRAIN].fillLevel == 5000 and spec(p).loadTotal == 0 and p.robot.started == 0 and p.dirtyCount == 0,
        "FEED-006 with no need nothing leaves the hoppers")
    check(#NOTES == 1 and NOTES[1].text == "Pig barn: the straw is empty", "FEED-006 the warnings are still checked")

    -- FEED-010 .. FEED-016 dropping the load
    resetWorld()
    p = placed()
    g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    p.owner = 5
    P.feedFromHoppers(p) -- load 1500, the robot starts (stateIndex RESET)
    s = spec(p)
    check(near(s.loadTotal, 1500) and #p.foodCalls == 0 and p.robot.started == 1,
        "FEED-010 the load waits for the robot's feeding spline")
    p.robot.feedingFactor = 0.25
    P.updateLoad(p, s, 16)
    check(near(sumFood(p), 375) and near(s.loadTotal, 1125), "FEED-010 at factor 0.25 a quarter of the load is dropped")
    local c = p.foodCalls[1]
    check(c.fpd ~= nil and c.fpd.node == p.robot.doorNode and c.fpd.width == 1 and c.fpd.length == 1 and c.farmId == 5,
        "FEED-011 the load lands at the discharge door over 1 x 1 m for the owner farm")
    local byType = {}
    for _, call in ipairs(p.foodCalls) do
        byType[call.fillType] = (byType[call.fillType] or 0) + call.amount
    end
    check(near(byType[FT.MAIZE], 187.5) and near(byType[FT.WHEAT], 93.75) and near(byType[FT.SOYBEAN], 75)
        and near(byType[FT.POTATO], 18.75), "FEED-012 each drop is shared by the groups' loads, as their food fill types")
    P.updateLoad(p, s, 16)
    check(near(sumFood(p), 375), "FEED-010 the same factor drops nothing more")
    p.robot.feedingFactor = 0.5
    P.updateLoad(p, s, 16)
    check(near(sumFood(p), 750), "FEED-010 at factor 0.5 half the load has been dropped")
    p.robot.feedingFactor = 1.7
    P.updateLoad(p, s, 16)
    check(near(sumFood(p), 1500) and s.loadTotal == 0, "FEED-010 the factor is held at 1")
    check(near(g[GRAIN].fillLevel, 100000 - 375), "FEED-040 nothing returns while the alley takes it all")

    -- FEED-015 spline done
    resetWorld()
    p = placed()
    g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    s = spec(p)
    p.robot.feedingFactor = "x"
    P.updateLoad(p, s, 16)
    check(#p.foodCalls == 0, "FEED-010 a factor that isn't a number counts as 0")
    p.robot.feedingFactor = 0.4
    P.updateLoad(p, s, 16)
    p.robot.feedingFactor = 0
    P.updateLoad(p, s, 16)
    local last = p.foodCalls[#p.foodCalls]
    check(near(sumFood(p), 1500) and s.loadTotal == 0 and last.fpd ~= nil and last.fpd.node == p.robot.doorNode,
        "FEED-015 when the feeding spline is done the rest is dropped at the door")

    -- FEED-011 without the door node / without the robot node
    resetWorld()
    p = placed({noDoor = true})
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    p.robot.feedingFactor = 1
    P.updateLoad(p, spec(p), 16)
    check(p.foodCalls[1].fpd.node == p.robot.robotNode, "FEED-011 without the door node the robot node")
    resetWorld()
    p = placed({noRobotNode = true})
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    p.robot.feedingFactor = 1
    P.updateLoad(p, spec(p), 16)
    check(#p.foodCalls > 0 and p.foodCalls[1].fpd == nil, "FEED-011 without a robot node the game's place")

    -- FEED-040 FEED-041 the alley is full
    local function sumAdded(barn)
        local t = 0
        for _, c in ipairs(barn.foodCalls) do
            t = t + (c.added or 0)
        end
        return t
    end
    local function feedEverywhere(barn)
        local t = spec(barn).loadTotal + sumAdded(barn)
        for _, gr in ipairs(spec(barn).groups) do
            t = t + gr.fillLevel
        end
        return t
    end
    resetWorld()
    p = placed()
    g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    g[ROOT].fillLevel = 120000
    P.feedFromHoppers(p) -- root gives 75, back to 119925
    s = spec(p)
    p.alleyRoom = 0
    p.dirtyCount = 0
    g[ROOT].fillLevel = 119990 -- refilled meanwhile
    local before = feedEverywhere(p)
    p.robot.feedingFactor = 1
    P.updateLoad(p, s, 16)
    check(near(g[GRAIN].fillLevel, 100000), "FEED-040 what the alley doesn't take goes back into its hopper")
    check(g[ROOT].fillLevel == 120000, "FEED-040 a return fills the hopper at most to its capacity")
    check(p.dirtyCount == 1 and p.robot.unloadingSpots[3].fillLevel == 100000,
        "FEED-040 a return marks the levels for sending and updates the bins")
    check(p.robot.unloadingSpots[4].fillLevel == 100000 and p.robot.unloadingSpots[1].fillLevel == 100000
        and p.robot.unloadingSpots[2].fillLevel == 120000, "BIN-002 a return from the feed alley updates all bins")
    check(near(s.load[ROOT], 65) and near(s.loadTotal, 65) and s.load[GRAIN] == 0,
        "FEED-041 what doesn't fit back into the topped-up hopper stays on the robot")
    check(near(feedEverywhere(p), before), "FEED-041 no feed is lost when the barn and the hopper are full")
    p.alleyRoom = 1000
    P.updateLoad(p, s, 16)
    check(near(sumAdded(p), 65) and s.loadTotal == 0 and g[ROOT].fillLevel == 120000
        and p.foodCalls[#p.foodCalls].fillType == FT.POTATO and p.foodCalls[#p.foodCalls].fpd.node == p.robot.doorNode,
        "FEED-041 FEED-010 the kept feed is dropped again once the alley has room")

    -- FEED-041 every hopper full: everything stays on the robot, nothing is marked, the next hour drops it first
    resetWorld()
    p = placed()
    g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = gr.capacity
    end
    P.feedFromHoppers(p)
    s = spec(p)
    for _, gr in ipairs(g) do
        gr.fillLevel = gr.capacity -- topped up meanwhile
    end
    p.alleyRoom = 0
    p.dirtyCount = 0
    local spotsBefore = #p.robot.spotUpdates
    p.robot.feedingFactor = 0.5
    P.updateLoad(p, s, 16)
    p.robot.feedingFactor = 0
    P.updateLoad(p, s, 16)
    check(near(s.loadTotal, 1500) and near(s.load[SILO], 750) and near(s.load[ROOT], 75)
        and #p.foodCalls > 0 and sumAdded(p) == 0, "FEED-041 feed nobody takes stays on the robot, all of it")
    check(p.dirtyCount == 0 and #p.robot.spotUpdates == spotsBefore and g[GRAIN].fillLevel == g[GRAIN].capacity,
        "FEED-041 nothing is marked for sending when the hopper levels didn't change")
    p.robot.stateIndex = p.robot.state.PAUSED -- round over
    p.alleyRoom = 1500
    p.freeFood = 0
    local calls = #p.foodCalls
    P.feedFromHoppers(p)
    check(near(sumAdded(p), 1500) and s.loadTotal == 0 and #p.foodCalls == calls + 4
        and p.foodCalls[calls + 1].fpd == nil, "FEED-041 FEED-018 the kept load goes into the barn first at the next hour")
    resetWorld()
    p = placed()
    g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    p.alleyRoom = 1000
    p.robot.feedingFactor = 1
    P.updateLoad(p, spec(p), 16)
    local back = 0
    for _, gr in ipairs(g) do
        back = back + gr.fillLevel
    end
    check(near(sumFood(p) - 0, 1500) and near(back, 400000 - 1000), "FEED-040 only what the alley didn't take returns")
    resetWorld()
    p = placed()
    g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    p.addFood = function(self, farmId, amount) table.insert(self.foodCalls, {amount = amount}) end -- reports nothing
    p.robot.feedingFactor = 1
    P.updateLoad(p, spec(p), 16)
    check(near(g[GRAIN].fillLevel, 100000) and near(g[SILO].fillLevel, 100000) and spec(p).loadTotal == 0,
        "FEED-040 a barn that reports nothing about what it took counts as having taken nothing")

    -- FEED-014
    resetWorld()
    p = placed()
    s = spec(p)
    s.load = {100, 0.0004, 50, 0}
    s.loadTotal = 150.0004
    s.loadAtStart = 150.0004
    P.dropLoad(p, s, 75, nil)
    check(s.load[2] == 0 and near(s.loadTotal, 75, 1e-3), "FEED-014 a remainder under 0.001 l counts as 0")
    P.dropLoad(p, s, 0, nil)
    P.dropLoad(p, s, -5, nil)
    check(near(s.loadTotal, 75, 1e-3) and #p.foodCalls == 3, "FEED-010 dropping 0 or less does nothing")
    P.dropLoad(p, s, 1e6, nil)
    check(s.loadTotal == 0 and near(sumFood(p), 150.0004, 1e-3), "FEED-010 a drop is at most the load")

    -- FEED-016 round done / timeout
    resetWorld()
    p = placed()
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    s = spec(p)
    p.robot.stateIndex = p.robot.state.DRIVING
    P.updateLoad(p, s, 16)
    check(#p.foodCalls == 0, "FEED-016 nothing is dropped while the robot is on its round without feeding")
    p.robot.stateIndex = p.robot.state.PAUSED
    P.updateLoad(p, s, 16)
    check(near(sumFood(p), 1500) and p.foodCalls[1].fpd == nil and s.loadTotal == 0,
        "FEED-016 when the round ended without feeding the rest goes where the game puts food")

    resetWorld()
    p = placed({robot = {noStart = true}})
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    s = spec(p)
    P.updateLoad(p, s, 299000)
    P.updateLoad(p, s, 999)
    check(#p.foodCalls == 0 and P.LOAD_TIMEOUT == 300000, "FEED-016 the load waits up to 5 minutes")
    P.updateLoad(p, s, 2)
    check(near(sumFood(p), 1500) and p.foodCalls[1].fpd == nil, "FEED-016 after 5 minutes the load goes into the barn")

    -- FEED-017 no feeding spline / no robot
    resetWorld()
    p = placed({robot = {noFeedingFactor = true}})
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    check(near(sumFood(p), 1500) and p.foodCalls[1].fpd == nil and spec(p).loadTotal == 0,
        "FEED-017 a robot without a feeding spline: the load goes into the barn right away")
    spec(p).load = {10, 0, 0, 0}
    spec(p).loadTotal = 10
    P.updateLoad(p, spec(p), 16)
    check(near(sumFood(p), 1510), "FEED-017 a load left on such a robot is flushed every frame")
    resetWorld()
    p = placed({noRobot = true})
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    check(near(sumFood(p), 1500) and spec(p).loadTotal == 0 and spec(p).robotStartPending == false,
        "FEED-017 FEED-022 without a robot: the load goes into the barn right away, nothing pending")

    -- FEED-018 the next hour
    resetWorld()
    p = placed()
    g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    s = spec(p)
    p.robot.stateIndex = p.robot.state.PAUSED -- held back, still has its load
    P.feedFromHoppers(p)
    check(#p.foodCalls == 4 and p.foodCalls[1].fpd == nil and near(sumFood(p), 1500),
        "FEED-018 last hour's load goes into the barn first when the robot is idle")
    check(near(s.loadTotal, 1500) and near(s.loadAtStart, 1500), "FEED-018 the new hour starts a new load")

    resetWorld()
    p = placed()
    g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    s = spec(p)
    p.robot.feedingFactor = 0.2
    P.updateLoad(p, s, 16) -- 300 dropped, 1200 left
    p.robot.stateIndex = p.robot.state.DRIVING
    P.feedFromHoppers(p)
    check(near(sumFood(p), 300) and near(s.loadTotal, 2700) and near(s.loadAtStart, 3000),
        "FEED-018 on its round (fast forward) the new feed joins the load it is dropping")
    p.robot.stateIndex = p.robot.state.LOADING
    spec(p).load = {0, 0, 0, 0}
    spec(p).loadTotal = 0
    P.updateLoad(p, s, 16)
    local before = #p.foodCalls
    s.load = {100, 0, 0, 0}
    s.loadTotal = 100
    P.feedFromHoppers(p)
    check(p.foodCalls[before + 1] ~= nil and p.foodCalls[before + 1].amount == 100,
        "FEED-018 a LOADING robot counts as idle: the old load goes in first")

    -- FEED-019 a new load starts fresh
    resetWorld()
    p = placed({robot = {noStart = true}}) -- the robot stays PAUSED
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    s = spec(p)
    P.updateLoad(p, s, 299000) -- almost 5 minutes old
    P.feedFromHoppers(p) -- the old load goes in, a new one starts
    check(near(sumFood(p), 1500) and near(s.loadTotal, 1500) and s.loadAge == 0,
        "FEED-019 (setup) the next hour put the old load in and started a new one")
    P.updateLoad(p, s, 2000)
    check(near(sumFood(p), 1500) and near(s.loadTotal, 1500),
        "FEED-019 a new load's 5-minute clock starts at 0")

    resetWorld()
    p = placed()
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    s = spec(p)
    p.robot.feedingFactor = 0.5
    P.updateLoad(p, s, 16)
    p.robot.feedingFactor = 0
    P.updateLoad(p, s, 16) -- spline done: the rest at the door
    p.robot.stateIndex = p.robot.state.PAUSED
    P.feedFromHoppers(p) -- next hour: a new load, the robot starts again
    P.updateLoad(p, s, 16) -- on its way to the bins, not feeding yet
    check(near(sumFood(p), 1500) and near(s.loadTotal, 1500),
        "FEED-019 a new load waits for the feeding spline again, whatever the last round did")

    resetWorld()
    p = placed({robot = {stateIndex = 4}}) -- already on its round, nothing on board
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    s = spec(p)
    check(near(s.loadTotal, 1500) and p.robot.started == 0, "FEED-019 (setup) a new load on a robot on its round")
    p.robot.stateIndex = p.robot.state.PAUSED
    P.updateLoad(p, s, 16)
    check(near(sumFood(p), 1500) and p.foodCalls[1].fpd == nil and s.loadTotal == 0,
        "FEED-019 a robot that was on its round counts as having left PAUSED: its round's end drops the load")

    -- FEED-020 .. FEED-022 starting the robot
    resetWorld()
    p = placed()
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    check(p.robot.started == 1 and spec(p).robotStartPending == false, "FEED-020 after loading feed the robot starts")
    resetWorld()
    p = placed({robot = {stateIndex = 1}})
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    check(p.robot.started == 0 and spec(p).robotStartPending == true, "FEED-020 a LOADING robot: the start stays pending")
    p.robot.stateIndex = p.robot.state.PAUSED
    local wd = UPDATEABLES[1]
    wd.update(wd, 16)
    check(p.robot.started == 1 and spec(p).robotStartPending == false, "FEED-020 FEED-033 the pending start is retried")
    resetWorld()
    p = placed({robot = {stateIndex = 4}})
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    check(p.robot.started == 0 and spec(p).robotStartPending == false,
        "FEED-020 a robot already on its round isn't started again")
    resetWorld()
    p = placed()
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 0
    end
    P.feedFromHoppers(p)
    check(p.robot.started == 0 and spec(p).robotStartPending == false, "FEED-020 no feed loaded: the robot isn't asked")

    resetWorld()
    p = placed()
    p.robot.blockStart = true
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    check(p.robot.started == 1 and spec(p).robotStartPending == true, "FEED-021 a held-back start stays pending")
    wd = UPDATEABLES[1]
    wd.update(wd, 16)
    check(p.robot.started == 2, "FEED-021 the first retry comes on the next frame")
    wd.update(wd, 300)
    check(p.robot.started == 2, "FEED-021 no retry within 500 ms")
    wd.update(wd, 250)
    check(p.robot.started == 3, "FEED-021 the next retry after 500 ms")
    p.robot.blockStart = false
    wd.update(wd, 600)
    check(p.robot.started == 4 and spec(p).robotStartPending == false, "FEED-021 once the robot starts nothing is pending")
    wd.update(wd, 600)
    check(p.robot.started == 4, "FEED-021 no retries after the start")

    resetWorld()
    p = placed()
    p.robot.requestedStart = false -- left over from an earlier held-back start
    p.robot.start = function(self)
        self.started = self.started + 1
        self.stateIndex = self.state.RESET
    end
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    check(p.robot.started == 1 and spec(p).robotStartPending == false,
        "FEED-021 a robot that left PAUSED has started, whatever its old start request says")

    resetWorld()
    p = placed({robot = {noStart = true}})
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    check(spec(p).robotStartPending == false, "FEED-022 a robot without a start function: nothing pending")

    -- FEED-023 a robot whose state can't be read isn't started
    for _, case in ipairs({"no state index", "no PAUSED state"}) do
        resetWorld()
        p = placed()
        if case == "no state index" then
            p.robot.stateIndex = nil
        else
            p.robot.state = {LOADING = 1, RESET = 3, DRIVING = 4}
        end
        for _, gr in ipairs(spec(p).groups) do
            gr.fillLevel = 100000
        end
        P.feedFromHoppers(p)
        check(spec(p).loadTotal > 0 and p.robot.started == 0 and spec(p).robotStartPending == false,
            "FEED-023 " .. case .. ": the robot isn't asked to start and nothing is pending")
        local wd = UPDATEABLES[1]
        wd.update(wd, 600)
        check(p.robot.started == 0, "FEED-023 " .. case .. ": no retry either")
        P.feedFromHoppers(p)
        check(spec(p).loadAtStart > 0 and #p.foodCalls > 0,
            "FEED-023 " .. case .. ": the next hour puts the old load into the barn (FEED-018)")
    end

    -- FEED-030 .. FEED-033 watchdog
    resetWorld()
    p = placed()
    check(#UPDATEABLES == 1 and spec(p).watchdog == UPDATEABLES[1], "FEED-030 the server adds the watchdog")
    local dog = UPDATEABLES[1]
    P.onDelete(p)
    check(#UPDATEABLES == 0 and REMOVED_UPDATEABLE == dog and spec(p).watchdog == nil,
        "FEED-030 deleting the barn removes the watchdog")
    P.onDelete(p)
    check(#UPDATEABLES == 0, "FEED-030 a second delete does nothing")
    resetWorld()
    p = placed({isServer = false})
    check(#UPDATEABLES == 0 and spec(p).watchdog == nil, "FEED-030 clients have no watchdog")

    resetWorld()
    p = placed()
    s = spec(p)
    check(s.lastHourKey == 10 * 24 + 5, "FEED-031 the hour key is day x 24 + hour, recorded at placement")
    g_currentMission.environment.currentMonotonicDay = 11
    g_currentMission.environment.currentHour = 7
    P.onHourChanged(p, 7)
    check(s.lastHourKey == 11 * 24 + 7, "FEED-031 the hourly update records the hour key")
    resetWorld()
    p = placed({isServer = false})
    g_currentMission.environment.currentHour = 9
    P.onHourChanged(p, 9)
    check(spec(p).lastHourKey == nil, "FEED-031 only the server records the hour key")

    resetWorld()
    p = placed()
    s = spec(p)
    dog = UPDATEABLES[1]
    dog.update(dog, 16)
    dog.update(dog, 16)
    check(#p.hourCalls == 0, "FEED-032 nothing runs while the hour hasn't changed")
    g_currentMission.environment.currentHour = 6
    dog.update(dog, 16)
    dog.update(dog, 16)
    check(#p.hourCalls == 0, "FEED-032 the watchdog waits two frames after it saw the new hour")
    dog.update(dog, 16)
    check(#p.hourCalls == 1 and p.hourCalls[1] == 6, "FEED-032 then it runs the barn's hourly update itself")
    check(logged("warning", "PigBarnWithRobot: the hourly update for hour 6 did not arrive (another mod failed while handling it), running it for this barn"),
        "FEED-032 and logs it")
    dog.update(dog, 16)
    dog.update(dog, 16)
    dog.update(dog, 16)
    check(#p.hourCalls == 1, "FEED-032 once per hour")
    g_currentMission.environment.currentHour = 7
    dog.update(dog, 16)
    P.onHourChanged(p, 7)
    dog.update(dog, 16)
    dog.update(dog, 16)
    dog.update(dog, 16)
    check(#p.hourCalls == 1, "FEED-032 an hourly update that arrives keeps the watchdog quiet")

    -- FEED-033 first frame syncs the bins, every frame drops the load
    resetWorld()
    p = placed()
    g = spec(p).groups
    g[PROTEIN].fillLevel = 4321.9
    dog = UPDATEABLES[1]
    check(p.robot.unloadingSpots[1].fillLevel == 0, "FEED-033 (setup) the bins aren't drawn at placement on the server")
    dog.update(dog, 16)
    check(p.robot.unloadingSpots[1].fillLevel == 4321 and spec(p).binsSynced == true,
        "FEED-033 the watchdog's first frame brings the bins up to date")
    g[PROTEIN].fillLevel = 10
    dog.update(dog, 16)
    check(p.robot.unloadingSpots[1].fillLevel == 4321, "FEED-033 only the first frame syncs the bins")
    spec(p).load = {0, 0, 200, 0}
    spec(p).loadTotal = 200
    spec(p).loadAtStart = 200
    p.robot.feedingFactor = 0.5
    dog.update(dog, 16)
    check(near(sumFood(p), 100), "FEED-033 every frame the watchdog drops the robot's load")
end)

-- ========================================================================================================== INFO
runArea(4, function()
    resetWorld()
    local p = placed()
    local g = spec(p).groups
    g[GRAIN].fillLevel = 12000
    g_currentMission.environment.daysPerPeriod = 3
    local t = infoTexts(p)
    local titles = {}
    for i, line in ipairs(t) do
        titles[i] = line.title
    end
    check(table.concat(titles, "|") == "Animals|Feed alley lasts|Base Feed|Grain|Protein|Root Crops|Straw lasts|Pigs eat|Productivity",
        "INFO-001 the lines after the game's own, in order: " .. table.concat(titles, "|"))
    local m = infoByTitle(t)
    check(m["Feed alley lasts"] == "5,000 l (5 h)", "INFO-002 the feed alley at the pigs' full rate: " .. tostring(m["Feed alley lasts"]))
    check(m["Grain"] == "12,000 l (2 days)" and m["Base Feed"] == "0 l (0 h)",
        "INFO-003 a hopper line shows its level and time left at its group's rate: " .. tostring(m["Grain"]))
    check(m["Straw lasts"] == "2.8 months" and p.fillLevelAskedFor == FT.STRAW,
        "INFO-004 the straw time left at inputLitersPerHour: " .. tostring(m["Straw lasts"]))
    check(m["Pigs eat"] == "72,000 l / month", "INFO-005 pigs eat per month: " .. tostring(m["Pigs eat"]))
    check(m["Productivity"] == "88 %", "INFO-006 the productivity in percent, rounded: " .. tostring(m["Productivity"]))

    g_currentMission.environment.timeAdjustment = 2
    m = infoByTitle(infoTexts(p))
    -- grain rate 1000 * 2 * 0.25 = 500 l/h: 12000 l = 24 h; straw 100 * 2 = 200 l/h: 100 h
    check(m["Grain"] == "12,000 l (1 days)", "INFO-007 the group rate uses the time adjustment and the share: " .. tostring(m["Grain"]))
    check(m["Straw lasts"] == "1.4 months", "INFO-004 the straw use uses the time adjustment: " .. tostring(m["Straw lasts"]))
    check(m["Pigs eat"] == "144,000 l / month", "INFO-005 a month is 24 h x days per period: " .. tostring(m["Pigs eat"]))

    resetWorld()
    p = placed()
    p.totalFood = nil
    p.getHusbandryFillLevel = nil
    p.getGlobalProductionFactor = nil
    t = infoTexts(p)
    m = infoByTitle(t)
    check(m["Feed alley lasts"] == nil and m["Straw lasts"] == nil and m["Productivity"] == nil and #t == 6,
        "INFO-002 INFO-004 INFO-006 lines without data are left out")
    p.getTotalFood = nil
    check(#infoTexts(p) == 6, "INFO-002 a barn without getTotalFood has no feed alley line")
    p.getHusbandryFillLevel = function() return "x" end
    check(infoByTitle(infoTexts(p))["Straw lasts"] == nil, "INFO-004 a straw level that isn't a number: no line")

    resetWorld()
    p = placed()
    g = spec(p).groups
    g[GRAIN].fillLevel = 500
    p.litersPerHour = nil
    m = infoByTitle(infoTexts(p))
    check(m["Grain"] == "500 l (-)" and m["Pigs eat"] == "0 l / month" and m["Feed alley lasts"] == "5,000 l (-)",
        "INFO-007 no food rate: a rate of 0")
    p.getFoodLitersPerHour = nil
    m = infoByTitle(infoTexts(p))
    check(m["Grain"] == "500 l (-)", "INFO-007 no food function: a rate of 0")

    -- INFO-005 a mixture share no hopper takes isn't counted
    resetWorld({ingredients = {
        {fillTypes = {FT.MAIZE, FT.SORGHUM}, weight = 0.5},
        {fillTypes = {FT.WHEAT, FT.BARLEY}, weight = 0.25},
        {fillTypes = {FT.SOYBEAN, FT.CANOLA, FT.SUNFLOWER}, weight = 0.2},
        {fillTypes = {FT.SUGARBEET}, weight = 0.05}}})
    p = placed()
    check(#spec(p).groups == 3 and infoByTitle(infoTexts(p))["Pigs eat"] == "22,800 l / month",
        "INFO-005 the pigs eat the hopper groups' rates together: " .. tostring(infoByTitle(infoTexts(p))["Pigs eat"]))

    -- INFO-010 liters
    resetWorld()
    p = placed()
    g = spec(p).groups
    g[SILO].fillLevel = 1234567.4
    g[GRAIN].fillLevel = 999.5
    g[PROTEIN].fillLevel = -20
    g[ROOT].fillLevel = 1000
    p.totalFood = 12
    m = infoByTitle(infoTexts(p))
    check(string.sub(m["Base Feed"], 1, 11) == "1,234,567 l", "INFO-010 thousands get commas: " .. m["Base Feed"])
    check(string.sub(m["Grain"], 1, 7) == "1,000 l", "INFO-010 liters are rounded: " .. m["Grain"])
    check(string.sub(m["Protein"], 1, 3) == "0 l", "INFO-010 below 0 shows 0: " .. m["Protein"])
    check(string.sub(m["Root Crops"], 1, 7) == "1,000 l" and string.sub(m["Feed alley lasts"], 1, 4) == "12 l",
        "INFO-010 small numbers stay as they are")

    -- INFO-011 time format
    resetWorld()
    g_currentMission.environment.daysPerPeriod = 3
    local f = P.formatTimeLeft
    check(f(100, 1) == "1.4 months" and f(72, 1) == "1.0 months", "INFO-011 a month or more: months with one decimal")
    check(f(71.9, 1) == "2 days" and f(24, 1) == "1 days", "INFO-011 a day or more: whole days")
    check(f(23.9, 1) == "23 h" and f(0, 1) == "0 h", "INFO-011 below a day: whole hours")
    check(f(5, 0) == "-" and f(5, -1) == "-", "INFO-011 no use: '-'")
    g_currentMission.environment.daysPerPeriod = nil
    check(f(24, 1) == "1.0 months", "INFO-011 without days per period a month is 24 h")

    -- INFO-020 .. INFO-023 warnings
    resetWorld()
    p = placed()
    g = spec(p).groups
    -- rates per hour: silo 500, grain 250, protein 200, root 50; a month = 24 h
    g[SILO].fillLevel = 100000
    g[GRAIN].fillLevel = 6000 -- 24 h: exactly a month, not low
    g[PROTEIN].fillLevel = 4799 -- under 24 h: low
    g[ROOT].fillLevel = 0.5 -- empty
    p.strawLevel = 2399 -- 100 l/h: under a month
    P.checkSupplies(p, spec(p))
    local texts = {}
    for _, n in ipairs(NOTES) do
        texts[n.text] = n.kind
    end
    check(texts["Pig barn: the protein bin is low, 23 h left"] == FSBaseMission.INGAME_NOTIFICATION_CRITICAL,
        "INFO-020 a low hopper: a critical notification with the time left")
    check(texts["Pig barn: the root crop bin is empty"] == FSBaseMission.INGAME_NOTIFICATION_CRITICAL,
        "INFO-020 a hopper under 1 l is empty")
    check(texts["Pig barn: the straw is low, 23 h left"] ~= nil, "INFO-020 low straw warns too")
    check(#NOTES == 3, "INFO-021 exactly a month left isn't low (" .. #NOTES .. " notes)")
    check(P.LOW_SUPPLY_MONTHS == 1, "INFO-021 low means less than one month")
    P.checkSupplies(p, spec(p))
    check(#NOTES == 3, "INFO-021 each warns only once")
    g[PROTEIN].fillLevel = 0
    P.checkSupplies(p, spec(p))
    check(#NOTES == 4 and NOTES[4].text == "Pig barn: the protein bin is empty", "INFO-021 a low hopper that runs empty warns again")
    g[PROTEIN].fillLevel = 100000
    P.checkSupplies(p, spec(p))
    g[PROTEIN].fillLevel = 100
    P.checkSupplies(p, spec(p))
    check(#NOTES == 5 and NOTES[5].text == "Pig barn: the protein bin is low, 0 h left",
        "INFO-021 after a refill it can warn again")
    g[SILO].fillLevel = 0
    g[GRAIN].fillLevel = 0
    P.checkSupplies(p, spec(p))
    local names = {}
    for _, n in ipairs(NOTES) do
        names[#names + 1] = n.text
    end
    check(names[6] == "Pig barn: the base feed silo is empty" and names[7] == "Pig barn: the grain bin is empty",
        "INFO-020 the hopper names in the warnings")

    resetWorld()
    p = placed()
    p.litersPerHour = 0
    p.spec_husbandryStraw = nil
    p.strawLevel = 0
    P.checkSupplies(p, spec(p))
    check(#NOTES == 0, "INFO-022 nothing warns while it isn't used")
    resetWorld()
    p = placed()
    g_currentMission.playerFarmId = 2
    P.checkSupplies(p, spec(p))
    check(#NOTES == 0, "INFO-022 players of other farms get no warnings")
    resetWorld()
    p = placed({isClient = false})
    P.checkSupplies(p, spec(p))
    check(#NOTES == 0, "INFO-022 a dedicated server gets no warnings")
    resetWorld()
    p = placed()
    p.getHusbandryFillLevel = nil
    P.checkSupplies(p, spec(p))
    check(#NOTES == 4, "INFO-020 without a straw level only the hoppers warn")

    resetWorld()
    p = placed()
    for _, gr in ipairs(spec(p).groups) do
        gr.fillLevel = 100000
    end
    spec(p).groups[ROOT].fillLevel = 10
    P.feedFromHoppers(p)
    check(#NOTES == 1 and NOTES[1].text == "Pig barn: the root crop bin is empty",
        "INFO-023 the warnings are checked after the hourly feeding")

    -- INFO-030 .. INFO-032 the texts in German
    resetWorld()
    TEXTS = TEXTS_DE
    p = placed()
    g = spec(p).groups
    g[GRAIN].fillLevel = 12000
    g_currentMission.environment.daysPerPeriod = 3
    m = infoByTitle(infoTexts(p))
    check(m["Futtergang reicht"] == "5,000 l (5 Std.)" and m["Stroh reicht"] == "2.8 Monate"
        and m["Grain"] == "12,000 l (2 Tage)" and m["Schweine fressen"] == "72,000 l / Monat"
        and m["Produktivität"] == "88 %",
        "INFO-030 INFO-031 the info box in German: Futtergang reicht, Stroh reicht, Schweine fressen, Produktivität, "
        .. "Monate, Tage, Std., l / Monat")
    g_currentMission.environment.daysPerPeriod = 1
    g[SILO].fillLevel = 100000
    g[GRAIN].fillLevel = 0.5
    g[PROTEIN].fillLevel = 4799
    g[ROOT].fillLevel = 0
    p.strawLevel = 0
    P.checkSupplies(p, spec(p))
    local de = {}
    for _, n in ipairs(NOTES) do
        de[n.text] = true
    end
    check(de["Schweinestall: der Getreidebehälter ist leer"] and de["Schweinestall: der Hackfruchtbehälter ist leer"]
        and de["Schweinestall: der Eiweißbehälter wird knapp, noch 23 Std. übrig"]
        and de["Schweinestall: das Stroh ist leer"] and #NOTES == 4,
        "INFO-030 INFO-031 the warnings in German, with the German names")
    g[SILO].fillLevel = 0
    P.checkSupplies(p, spec(p))
    check(#NOTES == 5 and NOTES[5].text == "Schweinestall: das Grundfuttersilo ist leer",
        "INFO-031 the base feed silo's German name")
    -- INFO-032 the titles are read when the barn loads, the rest whenever it is shown
    TEXTS = TEXTS_EN
    m = infoByTitle(infoTexts(p))
    check(m["Futtergang reicht"] ~= nil and m["Futtergang reicht"] == "5,000 l (5 h)",
        "INFO-032 the titles stay as loaded; the times follow the texts as they are shown")

    -- INFO-030 without the mod's texts everything falls back to the English
    resetWorld()
    TEXTS = {}
    p = placed()
    g = spec(p).groups
    g[GRAIN].fillLevel = 12000
    g_currentMission.environment.daysPerPeriod = 3
    t = infoTexts(p)
    titles = {}
    for i, line in ipairs(t) do
        titles[i] = line.title
    end
    m = infoByTitle(t)
    check(table.concat(titles, "|") == "Animals|Feed alley lasts|Base Feed|Grain|Protein|Root Crops|Straw lasts|Pigs eat|Productivity"
        and m["Grain"] == "12,000 l (2 days)" and m["Straw lasts"] == "2.8 months" and m["Pigs eat"] == "72,000 l / month",
        "INFO-030 without the texts the info box falls back to the English: " .. table.concat(titles, "|"))
    g[ROOT].fillLevel = 0
    p.strawLevel = 2399
    g_currentMission.environment.daysPerPeriod = 1
    g[SILO].fillLevel = 100000
    g[PROTEIN].fillLevel = 100000
    P.checkSupplies(p, spec(p))
    local en = {}
    for _, n in ipairs(NOTES) do
        en[n.text] = true
    end
    check(en["Pig barn: the root crop bin is empty"] and en["Pig barn: the straw is low, 23 h left"],
        "INFO-030 without the texts the warnings fall back to the English")
    TEXTS = TEXTS_EN
end)

-- =========================================================================================================== BIN
runArea(5, function()
    resetWorld()
    local p = placed()
    local g = spec(p).groups
    local spots = p.robot.unloadingSpots
    g[SILO].fillLevel = 2000000
    g[GRAIN].fillLevel = 1234.7
    g[PROTEIN].fillLevel = -3
    g[ROOT].fillLevel = 0
    p.robot.spotUpdates = {}
    P.updateBinVisuals(p, spec(p))
    check(spots[4].fillLevel == 1000000 and spots[3].fillLevel == 1234 and spots[1].fillLevel == 0 and spots[2].fillLevel == 0,
        "BIN-001 the levels are copied as whole liters between 0 and the spot capacity")
    local updated = {}
    for _, sp in ipairs(p.robot.spotUpdates) do
        updated[sp] = true
    end
    check(updated[spots[4]] and updated[spots[3]] and not updated[spots[1]] and not updated[spots[2]],
        "BIN-001 the robot redraws the spots whose level changed")
    p.robot.spotUpdates = {}
    spots[3].capacity = nil
    g[GRAIN].fillLevel = 600000
    P.updateBinVisuals(p, spec(p))
    check(spots[3].fillLevel == 500000, "BIN-001 without a spot capacity the hopper's capacity holds")
    spots[3].capacity = 500000

    -- BIN-002 a tip updates only its own bin
    resetWorld()
    p = placed()
    g = spec(p).groups
    spots = p.robot.unloadingSpots
    g[SILO].fillLevel = 777
    g[GRAIN].target:addFillLevelFromTool(1, 100, FT.WHEAT)
    check(spots[3].fillLevel == 100 and spots[4].fillLevel == 0, "BIN-002 a tip only updates its own bin")
    P.feedFromHoppers(p)
    check(spots[4].fillLevel == math.floor(g[SILO].fillLevel) and spots[4].fillLevel > 0,
        "BIN-002 the hourly feeding updates all bins")

    -- BIN-003 a client draws the bins at placement
    resetWorld()
    p = makeBarn({isServer = false})
    spec(p).groups[GRAIN].fillLevel = 2500
    spec(p).groups[SILO].fillLevel = 800.7
    P.onFinalizePlacement(p)
    check(p.robot.unloadingSpots[3].fillLevel == 2500 and p.robot.unloadingSpots[4].fillLevel == 800
        and #UPDATEABLES == 0, "BIN-003 a client brings the bins up to date when the barn is placed")

    -- BIN-010 robot draws or the barn draws
    resetWorld()
    p = makeBarn({isServer = false, hiddenPlanes = {fillVolumeHay = true}})
    P.onFinalizePlacement(p)
    g = spec(p).groups
    check(g[GRAIN].binMode == nil and #FILL_PLANE_CALLS == 0, "BIN-010 an empty bin decides nothing yet")
    g[GRAIN].fillLevel = 2000
    g[PROTEIN].fillLevel = 3000
    P.updateBinVisuals(p, spec(p))
    check(g[GRAIN].binMode == "manual" and g[PROTEIN].binMode == "robot",
        "BIN-010 a fill volume the robot leaves hidden is drawn by the barn, a visible one by the robot")
    local planeHay = p.bins.fillVolumeHay.plane
    local planeSil = p.bins.fillVolumeSilage.plane
    local hayCalls, silCalls = 0, 0
    for _, c in ipairs(FILL_PLANE_CALLS) do
        if c[1] == planeHay then
            hayCalls = hayCalls + 1
        elseif c[1] == planeSil then
            silCalls = silCalls + 1
        end
    end
    check(hayCalls == 1 and silCalls == 0, "BIN-010 only the barn-drawn bin gets a pile from the barn")
    local c = FILL_PLANE_CALLS[1]
    check(c[2] == 2000 and c[3] == -1.5 + 1000 and c[4] == 50 and c[5] == -1.5 + 2000
        and c[6] == 3 and c[7] == 0 and c[8] == 0 and c[9] == 0 and c[10] == 0 and c[11] == 3,
        "BIN-011 the pile adds the change in liters over a 3 x 3 m square centered on the fill plane")
    check(P.BIN_SPREAD == 3 and NODES[planeHay].visible == true, "BIN-011 the fill plane shows a filled bin")
    g[GRAIN].fillLevel = 2000.6
    P.updateBinVisuals(p, spec(p))
    check(#FILL_PLANE_CALLS == 1, "BIN-011 a change under 1 l draws nothing")
    g[GRAIN].fillLevel = 2500
    P.updateBinVisuals(p, spec(p))
    check(#FILL_PLANE_CALLS == 2 and FILL_PLANE_CALLS[2][2] == 500, "BIN-011 only the change is added")
    g[GRAIN].fillLevel = 0
    P.updateBinVisuals(p, spec(p))
    check(FILL_PLANE_CALLS[3][2] == -2500 and NODES[planeHay].visible == false,
        "BIN-011 an emptied bin removes its pile and hides the fill plane")

    resetWorld()
    p = makeBarn({isClient = false, hiddenPlanes = {fillVolumeHay = true}})
    P.onFinalizePlacement(p)
    g = spec(p).groups
    g[GRAIN].fillLevel = 2000
    g[GRAIN].lastFillType = FT.WHEAT
    P.updateBinVisuals(p, spec(p))
    check(#FILL_PLANE_CALLS == 0 and #SHADER_CALLS == 0 and g[GRAIN].binMode == nil
        and p.robot.unloadingSpots[3].fillLevel == 2000,
        "BIN-010 BIN-020 a dedicated server copies the levels but draws nothing, no crop look either")

    -- BIN-014 missing fill plane
    resetWorld()
    p = makeBarn({isServer = false, noPlanes = {fillVolumeHay = true, fillVolumeSilage = true}})
    P.onFinalizePlacement(p)
    g = spec(p).groups
    g[GRAIN].fillLevel = 100
    g[PROTEIN].fillLevel = 100
    P.updateBinVisuals(p, spec(p))
    P.updateBinVisuals(p, spec(p))
    check(countLogged("warning", "no fill volume found") == 2
        and countLogged("warning", "no fill volume found in the grain bin") == 1
        and countLogged("warning", "no fill volume found in the protein bin") == 1
        and logged("warning", "PigBarnWithRobot: no fill volume found in the grain bin, the bins can't show their crops"),
        "BIN-014 a missing fill plane is logged once for each bin, naming that bin")
    local base = p.bins.fillVolumeHay.base
    local plane = newNode("late", base, {shape = true, params = {fillTypeId = 0}, visible = false})
    P.updateBinVisuals(p, spec(p))
    check(g[GRAIN].volumeShape == plane and g[GRAIN].binMode == "manual", "BIN-014 the script looks again next time")

    -- BIN-013 the silo
    resetWorld()
    p = makeBarn({isServer = false})
    P.onFinalizePlacement(p)
    g = spec(p).groups
    g[SILO].fillLevel = 5000
    g[SILO].lastFillType = FT.MAIZE
    P.updateBinVisuals(p, spec(p))
    check(g[SILO].binMode == nil and g[SILO].volumeShape == nil and #FILL_PLANE_CALLS == 0 and #SHADER_CALLS == 0
        and p.robot.unloadingSpots[4].fillLevel == 5000, "BIN-013 nothing is drawn for the silo, its level is copied")

    -- BIN-020 / BIN-021 crop look
    resetWorld()
    p = makeBarn({isServer = false})
    P.onFinalizePlacement(p)
    g = spec(p).groups
    local spotShape = newNode("spotShape", p.rootNode, {shape = true, params = {fillTypeId = 0}})
    p.robot.unloadingSpots[3].fillVolume = {volume = spotShape}
    local bins = p.bins.fillVolumeHay
    g[GRAIN].target:addFillLevelFromTool(1, 1000, FT.BARLEY)
    check(NODES[bins.plane].params.fillTypeId == 11 and NODES[bins.sub].params.fillTypeId == 11
        and NODES[spotShape].params.fillTypeId == 11, "BIN-020 the bin's shapes get the crop's texture index minus 1")
    check(NODES[bins.group].params.fillTypeId == 0, "BIN-020 a node that isn't a shape is left alone")
    check(NODES[p.bins.fillVolumeSilage.plane].params.fillTypeId == 0, "BIN-020 other bins keep their crop")
    local shaderCount = #SHADER_CALLS
    check(shaderCount == 3 and SHADER_CALLS[1].param == "fillTypeId" and SHADER_CALLS[1].y == 0
        and SHADER_CALLS[1].shared == false, "BIN-020 only shapes with fillTypeId are set")
    P.updateBinVisuals(p, spec(p))
    check(#SHADER_CALLS == shaderCount, "BIN-021 nothing changes while the level and crop stay")
    g[GRAIN].target:addFillLevelFromTool(1, 10, FT.WHEAT)
    check(NODES[bins.plane].params.fillTypeId == 10, "BIN-021 another crop tipped is shown")
    g[GRAIN].fillLevel = 5000
    shaderCount = #SHADER_CALLS
    P.updateBinVisuals(p, spec(p))
    check(#SHADER_CALLS == shaderCount + 3, "BIN-021 a level change sets the crop again")

    resetWorld()
    p = makeBarn({isServer = false})
    P.onFinalizePlacement(p)
    g = spec(p).groups
    g[GRAIN].fillLevel = 1000
    P.updateBinVisuals(p, spec(p))
    check(#SHADER_CALLS == 0, "BIN-021 no crop tipped: no crop look")
    g[GRAIN].lastFillType = FT.OAT -- no texture
    g[GRAIN].fillLevel = 1100
    P.updateBinVisuals(p, spec(p))
    check(#SHADER_CALLS == 0 and g[GRAIN].shownFillType == nil, "BIN-021 a crop without a texture changes nothing")
end)

-- ========================================================================================================== SAVE
runArea(6, function()
    resetWorld()
    local p = placed()
    local g = spec(p).groups
    g[SILO].fillLevel = 1000
    g[GRAIN].fillLevel = 2000.5
    g[GRAIN].lastFillType = FT.BARLEY
    g[ROOT].fillLevel = 30
    spec(p).load = {[1] = 50, [3] = 7}
    local x = newXML()
    P.saveToXMLFile(p, x, "pl.pigFeedRobot", {})
    local v = x.values
    local K = "pl.pigFeedRobot.hopper("
    check(v[K .. "0)#group"] == "MAIZE" and v[K .. "1)#group"] == "WHEAT" and v[K .. "2)#group"] == "SOYBEAN"
        and v[K .. "3)#group"] == "POTATO" and v[K .. "4)#group"] == nil, "SAVE-001 one entry per hopper with its marker")
    check(v[K .. "0)#fillLevel"] == 1050 and v[K .. "1)#fillLevel"] == 2000.5 and v[K .. "2)#fillLevel"] == 7
        and v[K .. "3)#fillLevel"] == 30, "SAVE-001 the level includes the feed the robot hasn't dropped")
    check(v[K .. "0)#robotLoad"] == 50 and v[K .. "1)#robotLoad"] == 0 and v[K .. "2)#robotLoad"] == 7
        and v[K .. "3)#robotLoad"] == 0, "SAVE-004 the robot's undropped load is saved per hopper")
    check(v[K .. "1)#lastFillType"] == "BARLEY" and v[K .. "0)#lastFillType"] == nil,
        "SAVE-001 the crop last tipped, left out when none")
    check(v["pl.pigFeedRobot#robotSpots"] == "visual", "SAVE-002 robotSpots='visual' is saved")

    local reg = {}
    local schema = {
        setXMLSpecializationType = function(self, t) table.insert(reg, {"type", t}) end,
        register = function(self, kind, path, desc) table.insert(reg, {kind, path}) end
    }
    P.registerSavegameXMLPaths(schema, "B")
    local paths = {}
    for _, r in ipairs(reg) do
        if r[1] ~= "type" then
            paths[r[2]] = r[1]
        end
    end
    check(reg[1][1] == "type" and reg[1][2] == "PigFeedRobot" and reg[#reg][1] == "type" and reg[#reg][2] == nil,
        "SAVE-003 the paths are registered under PigFeedRobot")
    check(paths["B.hopper(?)#group"] == "STRING" and paths["B.hopper(?)#fillLevel"] == "FLOAT"
        and paths["B.hopper(?)#lastFillType"] == "STRING" and paths["B#robotSpots"] == "STRING"
        and paths["B.hopper(?)#robotLoad"] == "FLOAT" and count(paths) == 5,
        "SAVE-003 every saved path is registered with its type")

    -- loading
    resetWorld()
    p = makeBarn()
    x = newXML({
        ["k#robotSpots"] = "visual",
        ["k.hopper(0)#group"] = "POTATO", ["k.hopper(0)#fillLevel"] = 500000, ["k.hopper(0)#lastFillType"] = "SUGARBEET",
        ["k.hopper(1)#group"] = "OAT", ["k.hopper(1)#fillLevel"] = 99,
        ["k.hopper(2)#group"] = "WHEAT", ["k.hopper(2)#fillLevel"] = 4000, ["k.hopper(2)#lastFillType"] = "MAIZE",
        ["k.hopper(3)#group"] = "MAIZE", ["k.hopper(3)#fillLevel"] = -5, ["k.hopper(3)#lastFillType"] = "NOPE",
        ["k.hopper(4)#group"] = "SOYBEAN", ["k.hopper(4)#lastFillType"] = "CANOLA",
    })
    P.loadFromXMLFile(p, x, "k")
    g = spec(p).groups
    check(g[GRAIN].fillLevel == 4000, "SAVE-010 entries are matched by marker, whatever their order")
    check(g[SILO].fillLevel == 0 and g[ROOT].fillLevel == 120000 and g[PROTEIN].fillLevel == 0,
        "SAVE-013 SAVE-014 levels are held between 0 and the capacity, missing or negative is 0")
    check(spec(p).load[ROOT] == 380000 and spec(p).loadTotal == 380000 and spec(p).load[SILO] == 0
        and spec(p).load[GRAIN] == 0 and spec(p).load[PROTEIN] == 0,
        "SAVE-014 an old savegame: what is above the hopper's capacity goes back on the robot")
    check(g[ROOT].lastFillType == FT.SUGARBEET and g[PROTEIN].lastFillType == FT.CANOLA,
        "SAVE-012 a known crop of the group is kept")
    check(g[GRAIN].lastFillType == nil and g[SILO].lastFillType == nil,
        "SAVE-012 a crop of another group or an unknown name isn't kept")
    local total = 0
    for _, gr in ipairs(g) do
        total = total + gr.fillLevel
    end
    check(total == 124000, "SAVE-010 an entry whose marker no hopper has is ignored")
    check(spec(p).robotStockMoved == true, "SAVE-021 robotSpots='visual' marks the stock as moved")

    -- round trip
    resetWorld()
    p = placed()
    g = spec(p).groups
    g[GRAIN].fillLevel = 321
    g[GRAIN].lastFillType = FT.WHEAT
    x = newXML()
    P.saveToXMLFile(p, x, "r")
    local q = makeBarn()
    P.loadFromXMLFile(q, x, "r")
    check(spec(q).groups[GRAIN].fillLevel == 321 and spec(q).groups[GRAIN].lastFillType == FT.WHEAT
        and spec(q).robotStockMoved == true and spec(q).loadTotal == 0, "SAVE-001 SAVE-010 what is saved is read back")

    -- round trip while the robot carries feed and the hopper was refilled to full meanwhile
    resetWorld()
    p = placed()
    g = spec(p).groups
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p) -- the robot carries 750 / 375 / 300 / 75
    g[GRAIN].fillLevel = g[GRAIN].capacity
    g[SILO].fillLevel = 2000
    x = newXML()
    P.saveToXMLFile(p, x, "r")
    q = makeBarn()
    P.loadFromXMLFile(q, x, "r")
    local sq = spec(q)
    check(sq.groups[GRAIN].fillLevel == g[GRAIN].capacity and near(sq.load[GRAIN], 375)
        and sq.groups[SILO].fillLevel == 2000 and near(sq.load[SILO], 750) and near(sq.groups[ROOT].fillLevel, 99925)
        and near(sq.load[ROOT], 75) and near(sq.load[PROTEIN], 300),
        "SAVE-013 a refilled hopper and the robot's load both come back")
    check(near(sq.loadTotal, 1500) and near(sq.loadAtStart, 1500) and sq.loadAge == 0 and sq.robotSeenFeeding == false
        and sq.robotLeftPause == false, "SAVE-015 the load read back starts a new load")
    P.onFinalizePlacement(q)
    P.updateLoad(q, sq, 16)
    check(#q.foodCalls == 0 and near(sq.loadTotal, 1500), "SAVE-015 the load read back isn't dropped at once")
    P.updateLoad(q, sq, P.LOAD_TIMEOUT)
    check(near(sumFood(q), 1500) and sq.loadTotal == 0 and q.foodCalls[1].fpd == nil,
        "SAVE-015 FEED-016 the load read back goes into the barn after 5 minutes")

    -- new format: odd values lose nothing either
    resetWorld()
    p = makeBarn()
    P.loadFromXMLFile(p, newXML({
        ["k#robotSpots"] = "visual",
        ["k.hopper(0)#group"] = "MAIZE", ["k.hopper(0)#fillLevel"] = 1000, ["k.hopper(0)#robotLoad"] = 1500,
        ["k.hopper(1)#group"] = "POTATO", ["k.hopper(1)#fillLevel"] = 130000, ["k.hopper(1)#robotLoad"] = 5000,
        ["k.hopper(2)#group"] = "WHEAT", ["k.hopper(2)#fillLevel"] = 600, ["k.hopper(2)#robotLoad"] = -3,
        ["k.hopper(3)#group"] = "SOYBEAN", ["k.hopper(3)#fillLevel"] = 10.0005, ["k.hopper(3)#robotLoad"] = 0.0005,
    }), "k")
    g = spec(p).groups
    s = spec(p)
    check(g[SILO].fillLevel == 0 and s.load[SILO] == 1000, "SAVE-013 a load above the level: all of it on the robot")
    check(g[ROOT].fillLevel == 120000 and s.load[ROOT] == 10000,
        "SAVE-013 above the capacity: the rest goes on the robot with its load")
    check(g[GRAIN].fillLevel == 600 and s.load[GRAIN] == 0, "SAVE-013 a negative robotLoad counts as 0")
    check(near(g[PROTEIN].fillLevel, 10) and s.load[PROTEIN] == 0 and s.loadTotal == 11000,
        "SAVE-015 a remainder under 0.001 l counts as 0")

    -- SAVE-020 older versions
    resetWorld()
    p = makeBarn({robot = {fillLevels = {[FT.WHEAT] = 1000, [FT.BARLEY] = 200, [FT.SORGHUM] = 500, [FT.POTATO] = 130000,
                                         [FT.OAT] = 50}}})
    P.loadFromXMLFile(p, newXML({["k.hopper(0)#group"] = "POTATO", ["k.hopper(0)#fillLevel"] = 100}), "k")
    P.onFinalizePlacement(p)
    g = spec(p).groups
    check(g[GRAIN].fillLevel == 0, "SAVE-020 (setup) nothing moved at placement")
    p.dirtyCount = 0
    local dog = UPDATEABLES[1]
    dog.update(dog, 16)
    check(g[GRAIN].fillLevel == 1200 and g[SILO].fillLevel == 500, "SAVE-020 the robot's crops move into their hoppers")
    check(g[ROOT].fillLevel == 120000 and p.robot.fillLevels[FT.POTATO] == 10100,
        "SAVE-020 as much as fits in the hopper")
    check(p.robot.fillLevels[FT.OAT] == 50 and p.robot.fillLevels[FT.WHEAT] == 0,
        "SAVE-020 crops of no group stay in the robot")
    check(p.dirtyCount >= 1 and spec(p).robotStockMoved == true, "SAVE-020 the move is marked for sending, once")
    p.robot.fillLevels[FT.WHEAT] = 999
    P.moveRobotStock(p, spec(p))
    P.feedFromHoppers(p)
    check(p.robot.fillLevels[FT.WHEAT] == 999, "SAVE-020 the stock moves only once")

    resetWorld()
    p = placed({robot = {fillLevels = {[FT.WHEAT] = 1000}}})
    p.litersPerHour = 0
    P.feedFromHoppers(p)
    check(spec(p).groups[GRAIN].fillLevel == 1000, "SAVE-020 the first feeding moves the stock too")

    resetWorld()
    p = placed({isServer = false, robot = {fillLevels = {[FT.WHEAT] = 1000}}})
    P.updateBinVisuals(p, spec(p))
    check(spec(p).groups[GRAIN].fillLevel == 0 and p.robot.fillLevels[FT.WHEAT] == 1000,
        "SAVE-020 only the server moves the stock")

    resetWorld()
    p = makeBarn({robot = {fillLevels = {[FT.WHEAT] = 1000}}})
    P.loadFromXMLFile(p, newXML({["k#robotSpots"] = "visual"}), "k")
    P.onFinalizePlacement(p)
    dog = UPDATEABLES[1]
    dog.update(dog, 16)
    P.feedFromHoppers(p)
    check(spec(p).groups[GRAIN].fillLevel == 0 and p.robot.fillLevels[FT.WHEAT] == 1000,
        "SAVE-021 a barn saved with robotSpots='visual' moves nothing")
end)

-- ============================================================================================================ MP
runArea(7, function()
    resetWorld()
    local p = placed()
    local g = spec(p).groups
    g[SILO].fillLevel = 11
    g[GRAIN].fillLevel = 22
    g[GRAIN].lastFillType = FT.BARLEY
    g[PROTEIN].fillLevel = 33
    g[ROOT].fillLevel = 44
    g[ROOT].lastFillType = FT.SUGARBEET
    P.onWriteStream(p, 1, {})
    local o = STREAM_OUT
    check(#o == 8 and o[1][1] == "f32" and o[1][2] == 11 and o[2][1] == "uint" and o[2][2] == 0 and o[2][3] == 8
        and o[3][2] == 22 and o[4][2] == FT.BARLEY and o[5][2] == 33 and o[6][2] == 0 and o[7][2] == 44
        and o[8][2] == FT.SUGARBEET, "MP-001 per hopper the level (float32) and the crop last tipped (0 for none)")

    -- the robot carries feed (loaded this hour, and kept from a full barn): still only the hoppers are sent
    for _, gr in ipairs(g) do
        gr.fillLevel = 100000
    end
    P.feedFromHoppers(p)
    p.alleyRoom = 0
    g[ROOT].fillLevel = g[ROOT].capacity
    p.robot.feedingFactor = 1
    P.updateLoad(p, spec(p), 16)
    STREAM_OUT = {}
    P.onWriteStream(p, 1, {})
    o = STREAM_OUT
    check(spec(p).loadTotal > 0 and near(spec(p).load[ROOT], 75) and #o == 8 and o[1][2] == g[SILO].fillLevel
        and o[3][2] == g[GRAIN].fillLevel and o[5][2] == g[PROTEIN].fillLevel and o[7][2] == g[ROOT].fillLevel,
        "MP-013 the stream holds the hopper levels only, not the robot's load")
    STREAM_OUT = {}
    P.onWriteUpdateStream(p, 1, {getIsServer = function() return false end}, 8)
    check(#STREAM_OUT == 9 and STREAM_OUT[8][2] == g[ROOT].fillLevel, "MP-013 an update holds no load either")

    resetWorld()
    local q = placed({isServer = false})
    STREAM_IN = {{"f32", 5000}, {"uint", FT.WHEAT}, {"f32", 6000}, {"uint", 0}, {"f32", 7000}, {"uint", FT.SOYBEAN},
                 {"f32", 800}, {"uint", 0}}
    P.onReadStream(q, 1, {})
    g = spec(q).groups
    check(g[SILO].fillLevel == 5000 and g[SILO].lastFillType == FT.WHEAT and g[GRAIN].fillLevel == 6000
        and g[GRAIN].lastFillType == nil and g[PROTEIN].lastFillType == FT.SOYBEAN and g[ROOT].fillLevel == 800
        and #STREAM_IN == 0 and READ_BITS == 8, "MP-002 the client reads them in the same order, 0 = no crop")
    check(q.robot.unloadingSpots[4].fillLevel == 5000 and q.robot.unloadingSpots[3].fillLevel == 6000
        and q.robot.unloadingSpots[1].fillLevel == 7000 and q.robot.unloadingSpots[2].fillLevel == 800,
        "MP-002 BIN-002 and updates all its bins")

    -- updates
    resetWorld()
    p = placed()
    g = spec(p).groups
    g[GRAIN].fillLevel = 9
    local toClient = {getIsServer = function() return false end}
    local toServer = {getIsServer = function() return true end}
    P.onWriteUpdateStream(p, 1, toClient, 8 + 2)
    check(#STREAM_OUT == 9 and STREAM_OUT[1][1] == "bool" and STREAM_OUT[1][2] == true and STREAM_OUT[4][2] == 9,
        "MP-010 with the levels marked the server sends the flag and the levels")
    STREAM_OUT = {}
    P.onWriteUpdateStream(p, 1, toClient, 2 + 4 + 16)
    check(#STREAM_OUT == 1 and STREAM_OUT[1][2] == false, "MP-010 without the mark only a clear flag")
    STREAM_OUT = {}
    P.onWriteUpdateStream(p, 1, toServer, 8)
    check(#STREAM_OUT == 0, "MP-012 a client writes no update")

    resetWorld()
    q = placed({isServer = false})
    g = spec(q).groups
    STREAM_IN = {{"bool", true}, {"f32", 0.4}, {"uint", 0}, {"f32", 6000}, {"uint", FT.WHEAT}, {"f32", 7000},
                 {"uint", 0}, {"f32", 800}, {"uint", 0}}
    P.onReadUpdateStream(q, 1, 0, toServer)
    check(g[GRAIN].fillLevel == 6000 and g[GRAIN].lastFillType == FT.WHEAT and #STREAM_IN == 0,
        "MP-011 a set flag: the client takes the new levels")
    check(q.robot.unloadingSpots[3].fillLevel == 6000, "MP-011 and updates its bins")
    check(#NOTES == 2 and NOTES[1].text == "Pig barn: the base feed silo is empty"
        and NOTES[2].text == "Pig barn: the root crop bin is low, 16 h left", "MP-011 INFO-023 and checks the warnings")
    STREAM_IN = {{"bool", false}}
    P.onReadUpdateStream(q, 1, 0, toServer)
    check(g[GRAIN].fillLevel == 6000 and #STREAM_IN == 0 and #NOTES == 2, "MP-011 a clear flag changes nothing")
    STREAM_IN = {{"bool", true}}
    P.onReadUpdateStream(q, 1, 0, toClient)
    check(#STREAM_IN == 1, "MP-012 the server reads no update")
end)
