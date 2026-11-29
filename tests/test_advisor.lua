-- Offline tests for LevelAdvisor against tests/wowstub.lua.
-- Run: lua tests/test_advisor.lua   (from the repo root)
-- The fixture is the real /fp level survey of a level 20 Human Priest in
-- Redridge (2026-11-28, build 71139), cut down to what the advisers read.

package.path = "./tests/?.lua;" .. package.path
local Stub = require("wowstub")
Stub.echo = os.getenv("ECHO") == "1"

local passed, failed = 0, 0
local function check(cond, msg)
	if cond then
		passed = passed + 1
	else
		failed = failed + 1
		io.stderr:write("FAIL: " .. msg .. "\n")
	end
end

local FILES = { "Core.lua", "Data/Zones.lua", "Data/Gear.lua", "Data/Dungeons.lua", "Data/Nodes.lua", "Builds/DRUID.lua", "Builds/HUNTER.lua", "Builds/MAGE.lua", "Builds/PALADIN.lua", "Builds/PRIEST.lua", "Builds/ROGUE.lua", "Builds/SHAMAN.lua", "Builds/WARLOCK.lua", "Builds/WARRIOR.lua", "Gather.lua", "Snapshot.lua", "Advice/Talents.lua", "Advice/Zones.lua", "Advice/Dungeons.lua", "Advice/Quests.lua", "Advice/Gathering.lua", "Advice/Gear.lua", "UI.lua" }
local TREE = dofile("tests/fixtures/priest_tree.lua")

-- name, min, max, continent, category (116 zone, 2 dungeon, 118 battleground)
local ACTIVITIES = {
	{ "Custom", 0, 0, 0, 120 },
	{ "Warsong Gulch", 20, 29, 489, 118 },
	{ "Elwynn Forest", 1, 14, 0, 116 },
	{ "Westfall", 8, 24, 0, 116 },
	{ "Loch Modan", 8, 24, 0, 116 },
	{ "Redridge Mountains", 13, 30, 0, 116 },
	{ "Duskwood", 18, 34, 0, 116 },
	{ "Wetlands", 18, 34, 0, 116 },
	{ "Hillsbrad Foothills", 18, 34, 0, 116 },
	{ "Silverpine Forest", 8, 24, 0, 116 },
	{ "Stranglethorn Vale", 28, 50, 0, 116 },
	{ "Darkshore", 8, 24, 1, 116 },
	{ "Ashenvale", 18, 34, 1, 116 },
	{ "The Barrens", 8, 30, 1, 116 },
	{ "Stonetalon Mountains", 13, 32, 1, 116 },
	{ "Thousand Needles", 23, 40, 1, 116 },
	{ "Deadmines", 17, 26, 36, 2 },
	{ "Shadowfang Keep", 20, 30, 33, 2 },
}

-- The real quest log at level 20 (2026-11-28), cut down: header rows have no
-- id; then title, id, level, relative difficulty, complete, trivial.
local QUESTS = {
	{ "Duskwood" },
	{ "Raven Hill", 163, 20, 2, true },
	{ "The Hermit", 165, 25, 4, true },
	{ "Gnomeregan" },
	{ "Gyrodrillmatic Excavationators", 2928, 30, 4 },
	{ "Loch Modan" },
	{ "Thelsamar Blood Sausages", 418, 11, 0, false, true },
	{ "Resupplying the Excavation", 273, 15, 1 },
	{ "Redridge Mountains" },
	{ "The Lost Tools", 125, 16, 1 },
	{ "Redridge Goulash", 92, 18, 2 },
	{ "Blackrock Menace", 20, 21, 2 },
	{ "Solomon's Law", 91, 23, 3 },
	{ "WANTED: Lieutenant Fangore", 180, 26, 4 },
	{ "Stormwind City" },
	{ "Rethban Ore", 347, 24, 3 },
	{ "The Deadmines" },
	{ "Collecting Memories", 168, 18, 2 },
	{ "Oh Brother...", 167, 20, 2 },
	{ "Westfall" },
	{ "Goretusk Liver Pie", 22, 12, 0, false, true },
}

-- slot -> name, quality, itemLevel, minLevel, subType, equipLoc
local GEAR = {
	[5] = { "Spellbinder Robe", 2, 17, 12, "Cloth", "INVTYPE_ROBE" },
	[6] = { "Calico Belt", 0, 14, 9, "Cloth", "INVTYPE_WAIST" },
	[7] = { "Ogre Loincloth", 3, 22, 17, "Cloth", "INVTYPE_LEGS" },
	[8] = { "Kimbra Boots", 2, 24, 0, "Cloth", "INVTYPE_FEET" },
	[9] = { "Aetherwisp Bracers", 3, 18, 13, "Cloth", "INVTYPE_WRIST" },
	[10] = { "Tomb Robber's Gloves", 2, 17, 0, "Cloth", "INVTYPE_HAND" },
	[11] = { "Volcanic Rock Ring", 2, 21, 16, "Miscellaneous", "INVTYPE_FINGER" },
	[12] = { "Minor Channeling Ring", 2, 24, 0, "Miscellaneous", "INVTYPE_FINGER" },
	[15] = { "Seer's Cape", 2, 17, 12, "Cloth", "INVTYPE_CLOAK" },
	[16] = { "Staff of Westfall", 3, 24, 0, "Staves", "INVTYPE_2HWEAPON" },
	[18] = { "Cookie's Stirring Rod", 3, 22, 17, "Wands", "INVTYPE_RANGEDRIGHT" },
}

local world -- what the stubbed client answers; tests change it between sessions

local function install()
	_G.UnitLevel = function() return world.level end
	_G.UnitClass = function() return "Priest", "PRIEST", 5 end
	_G.UnitFactionGroup = function() return world.faction, world.faction end
	local maps = {
		[1433] = { mapID = 1433, name = "Redridge Mountains", mapType = 3, parentMapID = 1415 },
		[9001] = { mapID = 9001, name = "Lakeshire Inn", mapType = 5, parentMapID = 1433 },
		[1453] = { mapID = 1453, name = "Stormwind City", mapType = 3, parentMapID = 1415 },
	}
	_G.C_Map = {
		GetBestMapForUnit = function() return world.mapID end,
		GetMapInfo = function(id) return maps[id] end,
	}
	_G.C_LFGList = {
		GetAvailableActivities = function()
			local ids = {}
			for i = 1, #world.activities do ids[i] = 800 + i end
			return ids
		end,
		GetActivityInfoTable = function(id)
			local a = world.activities[id - 800]
			return { fullName = a[1], minLevel = 0, minLevelSuggestion = a[2], maxLevelSuggestion = a[3], mapID = a[4], categoryID = a[5], maxNumPlayers = 5 }
		end,
	}
	_G.GetInventoryItemLink = function(_, slot)
		local g = world.gear[slot]
		if g then return "|cff1eff00|Hitem:" .. slot .. "|h[" .. g[1] .. "]|h|r" end
	end
	_G.GetInventoryItemQuality = function(_, slot)
		local g = world.gear[slot]
		return g and g[2]
	end
	local item = setmetatable({}, { __index = _G.C_Item })
	item.GetItemInfo = function(link)
		if world.itemsUncached then return nil end
		local slot = tonumber(link:match("Hitem:(%d+)"))
		local g = world.gear[slot]
		return g[1], link, g[2], g[3], g[4], "Armor", g[5], 1, g[6]
	end
	_G.C_Item = item
	_G.UISpecialFrames = {}

	-- professions: indices with a nil gap, as the client returns them
	local profs = world.professions or {}
	_G.GetProfessions = function() return profs[1] and 1 or nil, profs[2] and 2 or nil, nil, nil, profs[3] and 3 or nil end
	_G.GetProfessionInfo = function(i)
		local p = profs[i]
		return p[1], 0, p[2], p[3], 2, 0, p[4], 0
	end
	_G.C_Map.GetPlayerMapPosition = function() return { GetXY = function() return 0.21864861, 0.45006 end } end
	_G.GameTooltipTextLeft1 = { GetText = function() return world.tooltip end }

	local qById = {}
	for _, q in ipairs(world.quests or {}) do if q[2] then qById[q[2]] = q end end
	_G.C_QuestLog = {
		GetNumQuestLogEntries = function() return #(world.quests or {}), 0 end,
		GetInfo = function(i)
			local q = world.quests[i]
			if not q[2] then return { title = q[1], isHeader = true } end
			return { title = q[1], questID = q[2], level = q[3], suggestedGroup = 0, isHeader = false, isHidden = false }
		end,
		IsComplete = function(id) return qById[id][5] == true end,
		IsQuestTrivial = function(id) return qById[id][6] == true end,
	}
	_G.C_PlayerInfo = { GetContentDifficultyQuestForPlayer = function(id) if world.noRelative then return nil end return qById[id][4] end }

	-- talents: the real tree, with the ranks the test world sets by name
	local byNode, byEntry, byDef = {}, {}, {}
	for _, n in ipairs(TREE) do byNode[n.id], byEntry[n.entry], byDef[n.def] = n, n, n end
	_G.GetNumUnspentTalents = function() return world.unspent or 0 end
	_G.C_ClassTalents = { GetActiveConfigID = function() if world.noTalents then return nil end return 5730574 end }
	_G.C_Traits = {
		GetConfigInfo = function() return { treeIDs = { 1114 } } end,
		GetTreeNodes = function()
			local ids = {}
			for i, n in ipairs(TREE) do ids[i] = n.id end
			return ids
		end,
		GetNodeInfo = function(_, id)
			local n = byNode[id]
			if world.dropTalent == n.name then return nil end
			local rank = (world.ranks or {})[n.name] or 0
			return { ID = id, posX = n.x, posY = n.y, maxRanks = n.max, currentRank = rank, canPurchaseRank = world.cannotBuy ~= n.name, entryIDs = { n.entry } }
		end,
		GetEntryInfo = function(_, entry) return { definitionID = byEntry[entry].def } end,
		GetDefinitionInfo = function(def) return { spellID = byDef[def].spell } end,
	}
	local names = {}
	for _, n in ipairs(TREE) do names[n.spell] = n.name end
	local spell = setmetatable({}, { __index = _G.C_Spell })
	spell.GetSpellName = function(id) return names[id] end
	spell.GetSpellDescription = function(id) if names[id] == "Shadow Focus" then return "Reduces your target's chance to resist your Shadow spells." end return "" end
	_G.C_Spell = spell
end

local function startSession(savedDb)
	Stub.reset()
	install()
	_G.LevelAdvisorDB = nil
	_G.ForeverProbe = nil
	local ns = Stub.loadAddon("addons/LevelAdvisor", "LevelAdvisor", FILES)
	_G.LevelAdvisorDB = savedDb
	Stub.fire("ADDON_LOADED", "LevelAdvisor")
	Stub.fire("PLAYER_LOGIN")
	return ns, _G.LevelAdvisorFrame
end

local function texts(section)
	local out = {}
	for _, line in ipairs(section.lines) do out[#out + 1] = line.tone .. "|" .. line.text end
	return table.concat(out, "\n")
end
local function has(section, s)
	return texts(section):find(s, 1, true) ~= nil
end
local function printed(s)
	for _, line in ipairs(Stub.printed) do
		if line:find(s, 1, true) then return true end
	end
	return false
end

------------------------------------------------------------------
-- A. the level 20 priest in Redridge
------------------------------------------------------------------
world = { level = 20, faction = "Alliance", mapID = 9001, activities = ACTIVITIES, gear = GEAR, quests = QUESTS }
local ns, frame = startSession(nil)
check(frame ~= nil and not frame:IsShown(), "window exists and starts hidden")
check(_G.UISpecialFrames[1] == "LevelAdvisorFrame", "Escape closes the window")

local snap = ns.Snapshot.take()
check(snap.level == 20 and snap.classFile == "PRIEST" and snap.faction == "Alliance", "snapshot basics")
check(snap.zone == "Redridge Mountains" and snap.mapID == 1433, "zone comes from the zone map, not the inn's micro map; got " .. tostring(snap.zone))
check(#snap.zones == 14 and #snap.dungeons == 2, "activities split into zones and dungeons, got " .. #snap.zones .. " and " .. #snap.dungeons)
check(snap.gear[6].itemLevel == 14 and snap.gear[6].quality == 0 and snap.gear[1] == nil, "gear read by slot")
check(next(snap.unresolved) == nil, "nothing unresolved for a full fixture")

local z = ns.Advice.zones(snap)
check(has(z, "good|You are in Redridge Mountains (13 to 30, Eastern Kingdoms): a good fit"), "current zone verdict\n" .. texts(z))
check(has(z, "good|  Stonetalon Mountains (13 to 32, Kalimdor)"), "a second prime zone is listed")
check(has(z, "warn|  Westfall (8 to 24, Eastern Kingdoms)") and has(z, "warn|  Loch Modan"), "zones mostly below the level are marked finish up")
check(has(z, "info|  Duskwood (18 to 34, Eastern Kingdoms)") and has(z, "info|  Ashenvale"), "zones mostly above the level are marked growing into")
check(has(z, "info|  Thousand Needles (23 to 40, Kalimdor) at level 23"), "a zone opening within three levels is announced")
check(not has(z, "Stranglethorn") and not has(z, "Elwynn"), "zones far above or below are left out")
check(not has(z, "The Barrens") and not has(z, "Silverpine"), "the other faction's zones are left out")
check(has(z, "(2 zones of the other faction left out.)"), "and the omission is stated")
check(not has(z, "Warsong") and not has(z, "Deadmines"), "battlegrounds and dungeons are not zones")

local g = ns.Advice.gear(snap)
check(g.lines[1].text == "Neck: empty" and g.lines[2].text == "Shoulders: empty", "empty slots come first: " .. g.lines[1].text)
check(g.lines[3].text == "Waist: Calico Belt (item level 14, poor quality), 8 behind", "then the worst filled slot: " .. g.lines[3].text)
check(has(g, "warn|Back: Seer's Cape (item level 17), 5 behind") and has(g, "warn|Chest: Spellbinder Robe") and has(g, "warn|Hands: Tomb Robber's Gloves"), "the item level 17 pieces are behind")
check(not has(g, "Wrist") and not has(g, "Legs:") and not has(g, "Main hand"), "pieces within four levels are not nagged\n" .. texts(g))
check(has(g, "bad|Neck: empty") and has(g, "bad|Shoulders: empty"), "empty slots that should be filled by 20")
check(has(g, "Empty, but normal at this level: Head (common from about 22), Trinket 1 (common from about 30), Trinket 2"), "scarce slots are explained, not nagged")
check(not has(g, "Off hand"), "a two-handed staff fills the off hand")
check(has(g, "good|7 slots are fine for level 20 (item level 18 or better)."), "the fine count\n" .. texts(g))

-- the window
ns.handleSlash("")
check(frame:IsShown(), "/la opens the window")
check(frame.header.text == "Level 20 Priest", "header text, got " .. tostring(frame.header.text))
check(frame.body.text:find("Next talent point", 1, true) and frame.body.text:find("Where to quest", 1, true) and frame.body.text:find("Dungeons", 1, true) and frame.body.text:find("Quest log", 1, true) and frame.body.text:find("Gear to upgrade", 1, true), "all five sections drawn")
check(frame.height > 300 and frame.scroll.scrollChild == frame.content, "window height follows the text, inside a scroll frame")
ns.handleSlash("")
check(not frame:IsShown(), "/la again closes it")
ns.handleSlash("gear chat")
check(printed("Gear to upgrade") and printed("Waist: Calico Belt"), "/la gear prints to chat")
ns.handleSlash("nonsense")
check(printed("/la zones      the window on where to quest"), "an unknown command prints help")

-- level up: the event's level wins until the client catches up
ns.handleSlash("")
Stub.fire("PLAYER_LEVEL_UP", 21)
Stub.time = Stub.time + 1
Stub.runTimers()
check(frame.header.text == "Level 21 Priest", "level-up refresh uses the event's level, got " .. tostring(frame.header.text))
world.level = 21
Stub.fire("PLAYER_EQUIPMENT_CHANGED", 6)
Stub.fire("PLAYER_EQUIPMENT_CHANGED", 7)
check(#Stub.timers == 1, "a burst of events schedules one refresh")
Stub.runTimers()
ns.handleSlash("")

-- position is saved as scalars and restored
frame.scripts.OnDragStop(frame)
check(type(LevelAdvisorDB.pos) == "table" and LevelAdvisorDB.pos[1] == "TOPLEFT" and LevelAdvisorDB.pos[2] == 40, "position saved")
local ns2, frame2 = startSession({ pos = { "TOPLEFT", 40, -60 } })
check(frame2.points[1][1] == "TOPLEFT" and frame2.points[1][4] == 40, "position restored")
ns2.handleSlash("reset")
check(LevelAdvisorDB.pos == nil and frame2.points[1][1] == "TOPLEFT" and frame2.points[1][4] == 30 and frame2.points[1][5] == -110, "/la reset returns the window to the upper left")

------------------------------------------------------------------
-- B. other characters and failure cases
------------------------------------------------------------------
-- a Horde character sees the Horde zones and not the Alliance ones
world = { level = 20, faction = "Horde", mapID = 1453, activities = ACTIVITIES, gear = {} }
ns = startSession(nil)
snap = ns.Snapshot.take()
z = ns.Advice.zones(snap)
check(has(z, "The Barrens") and not has(z, "Redridge") and not has(z, "Westfall"), "faction filter works for the Horde\n" .. texts(z))
check(has(z, "info|You are in Stormwind City, which has no level range"), "a city has no verdict")
g = ns.Advice.gear(snap)
check(has(g, "bad|Main hand: empty") and has(g, "bad|Off hand: empty"), "an empty character lists empty slots")

-- outleveled zone, and a level nothing covers
world = { level = 31, faction = "Alliance", mapID = 1433, activities = ACTIVITIES, gear = GEAR }
ns = startSession(nil)
z = ns.Advice.zones(ns.Snapshot.take())
check(has(z, "bad|You are in Redridge Mountains (13 to 30, Eastern Kingdoms): outleveled"), "outleveled verdict\n" .. texts(z))
world = { level = 60, faction = "Alliance", mapID = 1433, activities = ACTIVITIES, gear = GEAR }
ns = startSession(nil)
z = ns.Advice.zones(ns.Snapshot.take())
check(has(z, "No zone lists your level."), "no zone for the level is said plainly")

-- the group finder answers nothing: unresolved, not an error
world = { level = 20, faction = "Alliance", mapID = 1433, activities = {}, gear = GEAR }
ns = startSession(nil)
snap = ns.Snapshot.take()
z = ns.Advice.zones(snap)
check(has(z, "Unresolved: the group finder listed no zones"), "empty activity list is reported\n" .. texts(z))
_G.C_LFGList = nil
snap = ns.Snapshot.take()
check(snap.unresolved.zones == "C_LFGList missing", "missing API is reported")

-- secret level, uncached items
world = { level = Stub.SECRET, faction = "Alliance", mapID = 1433, activities = ACTIVITIES, gear = GEAR }
ns, frame = startSession(nil)
snap = ns.Snapshot.take()
check(snap.level == nil and snap.unresolved.level ~= nil, "a secret level is unresolved")
check(has(ns.Advice.zones(snap), "Unresolved") and has(ns.Advice.gear(snap), "Unresolved"), "both advisers say so")
ns.handleSlash("")
check(frame.header.text == "Level ? Priest", "the window still draws, got " .. tostring(frame.header.text))
world = { level = 20, faction = "Alliance", mapID = 1433, activities = ACTIVITIES, gear = GEAR, itemsUncached = true }
ns = startSession(nil)
g = ns.Advice.gear(ns.Snapshot.take())
check(has(g, "Unresolved (item details not loaded yet, try again): Main hand"), "uncached items are unresolved, not empty\n" .. texts(g))

-- an adviser that throws is contained
world = { level = 20, faction = "Alliance", mapID = 1433, activities = ACTIVITIES, gear = GEAR }
ns, frame = startSession(nil)
ns.Advice.gear = function() error("boom") end
ns.handleSlash("")
check(frame.body.text:find("This section failed", 1, true) and frame.body.text:find("Where to quest", 1, true), "a failing section does not take the window down")

-- conclusions go to ForeverProbe's log when it is loaded
local logged = {}
ns, frame = startSession(nil)
_G.ForeverProbe = { debug = function(src, fmt, ...) logged[#logged + 1] = src .. " " .. string.format(fmt, ...) end }
ns.handleSlash("zones chat")
check(#logged > 5 and logged[1]:find("LA advice (chat zones) for level 20 PRIEST in Redridge Mountains", 1, true), "advice recorded through ForeverProbe: " .. tostring(logged[1]))
_G.ForeverProbe = nil

------------------------------------------------------------------
-- C. talents
------------------------------------------------------------------
local AT20 = { ["Wand Specialization"] = 2, ["Spirit Tap"] = 5, ["Improved Shadow Word: Pain"] = 2, ["Shadow Focus"] = 2 }
local function talentsFor(w)
	world = w
	world.faction, world.mapID, world.activities, world.gear = "Alliance", 1433, ACTIVITIES, GEAR
	local a, f = startSession(nil)
	local s = a.Snapshot.take()
	return a.Advice.talents(s), s, a, f
end

-- the real character: 11 points spent, on the build, nothing to spend
local t, tsnap = talentsFor({ level = 20, ranks = AT20, unspent = 0 })
local count = 0
for _ in pairs(tsnap.talents.byName) do count = count + 1 end
check(count == 52, "52 talents read (53 nodes less the off-grid placeholder), got " .. count)
check(tsnap.talents.byName["Spirit Tap"].rank == 5 and tsnap.talents.byName["Shadowform"].max == 1, "ranks and maximums read")
check(has(t, "good|No points to spend.") and has(t, "info|At level 21: Shadow Focus (to 3/5)"), "next point named for level 21\n" .. texts(t))
check(has(t, "info|  Reduces your target's chance to resist your Shadow spells."), "the talent's description is shown when the client has one")
check(has(t, "info|Then: 22 Shadow Reach, 23 Shadow Reach, 24 Mind Flay."), "the following picks are previewed")
check(not has(t, "respec") and not has(t, "Off the build"), "no respec in this build, and nothing off it")
check(has(t, "info|Source: DoubleZug's guide"), "the source is stated")

-- level 21 with the point waiting
t = talentsFor({ level = 21, ranks = AT20, unspent = 1 })
check(t.lines[1].tone == "warn" and t.lines[1].text == "Spend now: Shadow Focus (to 3/5)", "the point to spend comes first: " .. t.lines[1].text)
-- two points banked: both named, in order
t = talentsFor({ level = 22, ranks = AT20, unspent = 2 })
check(t.lines[1].text == "Spend now: Shadow Focus (to 3/5)" and t.lines[2].text == "Spend now: Shadow Reach (to 1/2)", "two banked points are both named")
-- the client disagrees about purchasability
t = talentsFor({ level = 21, ranks = AT20, unspent = 1, cannotBuy = "Shadow Focus" })
check(has(t, "bad|The client says that talent cannot be bought yet"), "a pick the client refuses is flagged")
-- a point spent off the build
local off = { ["Wand Specialization"] = 2, ["Spirit Tap"] = 5, ["Improved Shadow Word: Pain"] = 2, ["Shadow Focus"] = 1, ["Blackout"] = 1 }
t = talentsFor({ level = 20, ranks = off, unspent = 0 })
check(has(t, "good|No points to spend.") and has(t, "info|Next on the build when you have a point: Shadow Focus (to 2/5)") and has(t, "info|Off the build: Blackout 1."), "off-build points are reported without scolding\n" .. texts(t))
-- the client reports 0 unspent while a point is waiting (seen in game at 21)
t = talentsFor({ level = 21, ranks = AT20, unspent = 0 })
check(t.lines[1].tone == "warn" and t.lines[1].text == "Spend now: Shadow Focus (to 3/5)" and not has(t, "No points to spend"), "an unspent point is found by counting, whatever the client's number says\n" .. texts(t))
-- the optional respec is mentioned around 40 only
local at39 = { ["Wand Specialization"] = 2, ["Spirit Tap"] = 5, ["Improved Shadow Word: Pain"] = 2, ["Shadow Focus"] = 5, ["Shadow Reach"] = 2, ["Mind Flay"] = 1,
	["Improved Mind Flay"] = 2, ["Vampiric Embrace"] = 1, ["Shadow Weaving"] = 3, ["Silence"] = 1, ["Devouring Contagion"] = 2, ["Improved Mind Blast"] = 1, ["Darkness"] = 3 }
t = talentsFor({ level = 39, ranks = at39, unspent = 0 })
check(has(t, "info|At level 40: Darkness (to 4/5)") and has(t, "info|Optional at 40: pay for a respec that drops Wand Specialization"), "the optional respec note appears near 40\n" .. texts(t))

-- the whole route passes the tier gates of the client's own tree:
-- a talent on row n needs 5 * n points already spent in its tab
local function legal(steps, label)
	local pos = {}
	for _, n in ipairs(TREE) do if n.y < 10000 then pos[n.name] = n end end
	local spent, ranks, total = { 0, 0, 0 }, {}, 0
	for i, step in ipairs(steps) do
		local n = pos[step.talent]
		if not n then check(false, label .. ": unknown talent " .. step.talent) return 0 end
		local tab = n.x < 4000 and 1 or (n.x < 8000 and 2 or 3)
		local row = math.floor((n.y - 2130) / 600 + 0.5)
		ranks[step.talent] = (ranks[step.talent] or 0) + 1
		if spent[tab] < row * 5 then check(false, ("%s: step %d %s needs %d points in its tab, has %d"):format(label, i, step.talent, row * 5, spent[tab])) end
		if ranks[step.talent] > n.max then check(false, label .. ": " .. step.talent .. " over its maximum rank") end
		if step.talent == "Improved Mind Flay" and not ranks["Mind Flay"] then check(false, label .. ": Improved Mind Flay before Mind Flay") end
		if step.talent == "Shadowform" and not ranks["Vampiric Embrace"] then check(false, label .. ": Shadowform before Vampiric Embrace") end
		spent[tab] = spent[tab] + 1
		total = total + 1
	end
	return total, spent
end
local _, _, adv = talentsFor({ level = 20, ranks = AT20 })
local route = adv.Advice.talentPlan(adv.Data.builds.PRIEST, false)
local n, tabs = legal(route, "priest")
check(n == 51 and tabs[1] == 17 and tabs[2] == 3 and tabs[3] == 31 and route[51].level == 60, "the route is 51 legal points ending 17/3/31 at level 60")
check(route[12].talent == "Shadow Focus" and route[12].level == 21 and route[33].talent == "Shadowform" and route[33].level == 42, "Shadow Focus at 21 and Shadowform at 42 with no respec")

-- every class whose tree has been surveyed (tests/fixtures/<class>_tree.lua,
-- written by scripts/export-tree.py): the build's names exist, no talent
-- goes over its maximum rank, and every step passes the tier gates. Tabs
-- are the three groups of x positions; rows are 600 apart from the top.
local function checkAgainstTree(class)
	local f = io.open("tests/fixtures/" .. class:lower() .. "_tree.lua")
	if not f then return false end
	f:close()
	local nodes = dofile("tests/fixtures/" .. class:lower() .. "_tree.lua")
	local xs, seen, top = {}, {}, math.huge
	for _, nd in ipairs(nodes) do
		if nd.y < 10000 then
			if not seen[nd.x] then seen[nd.x] = true; xs[#xs + 1] = nd.x end
			top = math.min(top, nd.y)
		end
	end
	table.sort(xs)
	local gaps = {}
	for i = 2, #xs do gaps[#gaps + 1] = { at = xs[i], size = xs[i] - xs[i - 1] } end
	table.sort(gaps, function(a, b) return a.size > b.size end)
	local cut1, cut2 = math.min(gaps[1].at, gaps[2].at), math.max(gaps[1].at, gaps[2].at)
	local pos = {}
	for _, nd in ipairs(nodes) do if nd.y < 10000 then pos[nd.name] = nd end end
	local b = adv.Data.builds[class]
	local steps = adv.Advice.talentPlan(b, false)
	local spent, ranks, problems = { 0, 0, 0 }, {}, {}
	for i, step in ipairs(steps) do
		local nd = pos[step.talent]
		if not nd then
			problems[#problems + 1] = "unknown talent " .. step.talent
		else
			local tabIndex = nd.x < cut1 and 1 or (nd.x < cut2 and 2 or 3)
			local row = math.floor((nd.y - top) / 600 + 0.5)
			ranks[step.talent] = (ranks[step.talent] or 0) + 1
			if spent[tabIndex] < row * 5 then
				problems[#problems + 1] = ("step %d (level %d) %s needs %d points in its tab, has %d"):format(i, step.level, step.talent, row * 5, spent[tabIndex])
			end
			if ranks[step.talent] > nd.max then
				problems[#problems + 1] = step.talent .. " over its maximum rank " .. nd.max
			end
			spent[tabIndex] = spent[tabIndex] + 1
		end
	end
	check(#problems == 0, class .. " build against the surveyed tree: " .. table.concat(problems, "; "))
	return true
end
local surveyed = {}
for class in pairs(adv.Data.builds) do
	if checkAgainstTree(class) then surveyed[#surveyed + 1] = class end
end
table.sort(surveyed)
check(#surveyed >= 2, "builds checked against surveyed trees: " .. table.concat(surveyed, ", "))
io.stderr:write("builds checked against a surveyed tree: " .. table.concat(surveyed, ", ") .. "\n")

-- a build with a respec still works (no shipped build has one now)
local RESPEC = { name = "test", firstLevel = 10, respecLevel = 40, respecMarker = "Shadowform", respecSummary = "all in",
	early = { { "Spirit Tap", 5 } }, respec = { { "Spirit Tap", 5 }, { "Shadowform", 1 } }, late = { { "Darkness", 2 } } }
adv.Data.builds.TESTCLASS = RESPEC
local function fake(level, ranks, unspent)
	local byName = {}
	for _, name in ipairs({ "Spirit Tap", "Shadowform", "Darkness" }) do byName[name] = { rank = ranks[name] or 0, max = 5 } end
	return { level = level, classFile = "TESTCLASS", className = "Test", unresolved = {}, talents = { unspent = unspent, byName = byName } }
end
t = adv.Advice.talents(fake(20, { ["Spirit Tap"] = 5 }, 0))
check(has(t, "good|The build is complete.") and has(t, "info|At level 40: respec, all in."), "a respec build announces the respec\n" .. texts(t))
t = adv.Advice.talents(fake(40, { ["Spirit Tap"] = 5 }, 1))
check(t.lines[1].text == "Respec at a class trainer: all in." and has(t, "In this order: Spirit Tap 5, Shadowform 1."), "and says respec at the level\n" .. texts(t))
t = adv.Advice.talents(fake(41, { ["Spirit Tap"] = 5, ["Shadowform"] = 1 }, 1))
check(t.lines[1].text == "Spend now: Darkness (to 1/5)", "and moves to the late list after it\n" .. texts(t))

-- failure cases: no build for the class, tree unreadable, a renamed talent
t = talentsFor({ level = 20, ranks = AT20, noTalents = true })
check(has(t, "Unresolved: no active talent config"), "no talent config is unresolved\n" .. texts(t))
t = talentsFor({ level = 20, ranks = AT20, dropTalent = "Mind Flay" })
check(has(t, "bad|Build out of date: not in the talent tree: Mind Flay."), "a talent missing from the client marks the build out of date")
t = talentsFor({ level = 8, ranks = {} })
check(has(t, "info|Talents start at level 10. First point: Wand Specialization."), "below level 10 the first point is named\n" .. texts(t))
t = talentsFor({ level = 8, ranks = {}, dropTalent = "Mind Flay" })
check(has(t, "bad|Build out of date: not in the talent tree: Mind Flay."), "and the build is still checked against the tree below level 10")
check(has(adv.Advice.talents({ level = 20, classFile = "MONK", className = "Monk", unresolved = {} }), "No build for Monk yet."), "a class without a build file says so")

-- every class has a build file with one point per level and no gaps
local expectTo = { DRUID = 39, HUNTER = 60, MAGE = 60, PALADIN = 39, PRIEST = 60, ROGUE = 60, SHAMAN = 60, WARLOCK = 60, WARRIOR = 39 }
for class, to in pairs(expectTo) do
	local b = adv.Data.builds[class]
	check(b ~= nil and b.publishedTo == to and type(b.source) == "string" and b.respecLevel == nil, class .. " build present, published to " .. to)
	if b then
		local steps = adv.Advice.talentPlan(b, false)
		check(#steps == to - 9 and steps[1].level == 10 and steps[#steps].level == to, class .. " has one point per level from 10 to " .. to .. ", got " .. #steps)
	end
end

-- a class the client has not been surveyed for: the adviser is pure, so a
-- hand-made snapshot is enough. A level 12 hunter with two points spent.
local function tree(build, ranks, max)
	local byName = {}
	for _, run in ipairs(build.early) do
		byName[run[1]] = { rank = ranks[run[1]] or 0, max = max or 5 }
	end
	return byName
end
local HUNTER = adv.Data.builds.HUNTER
local hs = { level = 12, classFile = "HUNTER", className = "Hunter", unresolved = {}, talents = { unspent = 1, byName = tree(HUNTER, { ["Deadly Aspects"] = 2 }) } }
t = adv.Advice.talents(hs)
check(t.lines[1].text == "Spend now: Lethal Attacks (to 1/5)" and has(t, "Then: 13 Lethal Attacks, 14 Lethal Attacks, 15 Lethal Attacks."), "a no-respec class gets its next point\n" .. texts(t))
check(not has(t, "respec") and has(t, "info|Source: Finsemble model, 22 Nov 2026; not yet checked in play."), "no respec talk, and the source is stated")
-- the build asks for more ranks than this client's tree allows
hs.talents.byName = tree(HUNTER, { ["Deadly Aspects"] = 2 }, 3)
t = adv.Advice.talents(hs)
check(has(t, "bad|Build out of date") and has(t, "Lethal Attacks (build wants 5, the tree allows 3)"), "a rank cap mismatch stops the advice\n" .. texts(t))
-- a route published only to 39, finished
local WARRIOR = adv.Data.builds.WARRIOR
local full = {}
for _, run in ipairs(WARRIOR.early) do full[run[1]] = (full[run[1]] or 0) + run[2] end
t = adv.Advice.talents({ level = 41, classFile = "WARRIOR", className = "Warrior", unresolved = {}, talents = { unspent = 2, byName = tree(WARRIOR, full) } })
check(has(t, "info|This route is published to level 39 only; nothing to recommend past it yet."), "a route that ends at 39 says so\n" .. texts(t))

-- the level-up reminder in chat
local _, _, la, lf = talentsFor({ level = 20, ranks = AT20, unspent = 0 })
local banners, errorLines = {}, {}
_G.ChatTypeInfo = { RAID_WARNING = { r = 1, g = 0.3, b = 0 } }
_G.RaidWarningFrame = {}
_G.RaidNotice_AddMessage = function(_, text) banners[#banners + 1] = text end
_G.UIErrorsFrame = { AddMessage = function(_, text) errorLines[#errorLines + 1] = text end }
Stub.fire("PLAYER_LEVEL_UP", 21) -- the client's unspent count stays 0, as it did in game
Stub.time = Stub.time + 3
Stub.runTimers()
check(printed("Spend now: Shadow Focus (to 3/5)  (/la for more)"), "level up prints the point to spend")
check(#banners == 1 and banners[1] == "Talent point: Shadow Focus (to 3/5)" and #errorLines == 0, "and flashes it across the middle of the screen: " .. tostring(banners[1]))
-- without the banner the error line is used; with neither nothing breaks
_G.RaidNotice_AddMessage = nil
la.handleSlash("flash")
check(#errorLines == 1 and errorLines[1] == "Talent point: Shadow Focus (to 3/5)", "the error line is the fallback")
_G.UIErrorsFrame = nil
la.handleSlash("flash")
check(#errorLines == 1, "with no way to flash, nothing is raised")
-- nothing to spend: silent on level up, but /la flash still shows the line
world.ranks = { ["Wand Specialization"] = 2, ["Spirit Tap"] = 5, ["Improved Shadow Word: Pain"] = 2, ["Shadow Focus"] = 3 }
_G.UIErrorsFrame = { AddMessage = function(_, text) errorLines[#errorLines + 1] = text end }
world.level = 21
la.Snapshot.forget()
check(la.announceTalent(false) == nil and #errorLines == 1, "no point to spend, no flash on level up")
la.handleSlash("flash")
check(errorLines[2] == "No points to spend.", "/la flash shows the line either way: " .. tostring(errorLines[2]))
world.ranks, world.level = AT20, 20
_G.ChatTypeInfo, _G.RaidWarningFrame, _G.UIErrorsFrame = nil, nil, nil
check(not lf:IsShown(), "and does not open the window")
la.handleSlash("talents chat")
check(printed("Next talent point (Shadow leveling: wand opening, Shadowform at 42, no respec)"), "/la talents prints the section")
-- a section whose file did not load is skipped, not shown as a failure
la.Advice.talents = nil
la.handleSlash("")
check(not lf.body.text:find("failed", 1, true) and lf.body.text:find("Where to quest", 1, true), "a missing section is skipped")

------------------------------------------------------------------
-- D. dungeons and the quest log
------------------------------------------------------------------
local MORE = { { "Blackfathom Deeps", 24, 32, 48, 2 }, { "Gnomeregan", 29, 38, 90, 2 }, { "Hall of Thanes", 13, 20, 3065, 2 },
	{ "Scarlet Monastery - Graveyard", 30, 38, 189, 2 }, { "Scholomance", 58, 60, 289, 2 } }
local ALL = {}
for _, a in ipairs(ACTIVITIES) do ALL[#ALL + 1] = a end
for _, a in ipairs(MORE) do ALL[#ALL + 1] = a end
world = { level = 20, faction = "Alliance", mapID = 1433, activities = ALL, gear = GEAR, quests = QUESTS, ranks = AT20 }
local dn, dframe = startSession(nil)
local ds = dn.Snapshot.take()
check(#ds.quests == 14 and ds.quests[1].zone == "Duskwood" and ds.quests[1].complete == true and ds.quests[14].trivial == true, "quest log read with zone headers, got " .. #ds.quests)
check(dn.dungeonFor("The Deadmines", ds.dungeons).name == "Deadmines" and dn.dungeonFor("Scarlet Monastery", ds.dungeons).name == "Scarlet Monastery - Graveyard" and dn.dungeonFor("Redridge Mountains", ds.dungeons) == nil, "log headers matched to dungeons, wings included")

local d = dn.Advice.dungeons(ds)
check(d.lines[1].text == "In range at level 20:" and d.lines[2].text == "  Deadmines (17 to 26, Westfall): a good fit, 2 quests in your log" and d.lines[2].tone == "good", "the dungeon you hold quests for comes first\n" .. texts(d))
check(has(d, "info|  Shadowfang Keep (20 to 30, Silverpine Forest, Horde territory): on the hard side") and has(d, "warn|  Hall of Thanes (13 to 20): nearly outleveled"), "early and late dungeons are labelled")
check(has(d, "head|Opening soon:") and has(d, "info|  Blackfathom Deeps (24 to 32, Ashenvale) at level 24"), "a dungeon opening within four levels is announced")
check(has(d, "info|You hold 1 quest for Gnomeregan (29 to 38, Dun Morogh): too high for now."), "quests held for a dungeon far above are pointed out")
check(not has(d, "Scholomance") and not has(d, "Scarlet"), "dungeons far above with no quests are left out")

local q = dn.Advice.quests(ds)
check(q.lines[1].text == "Turn in (2): Raven Hill, The Hermit." and q.lines[1].tone == "good", "completed quests come first: " .. q.lines[1].text)
check(has(q, "head|Do now, by zone:") and has(q, "good|  Redridge Mountains: 3, levels 16 to 21") and has(q, "info|  Loch Modan: 1, level 15"), "doable quests are counted by zone, the current zone highlighted\n" .. texts(q))
check(has(q, "warn|Hard at level 20 (2): Solomon's Law (23), Rethban Ore (24)."), "hard quests are listed by level")
check(has(q, "info|For later (1): WANTED: Lieutenant Fangore (26)."), "very hard quests are for later")
check(has(q, "warn|Trivial now, drop or finish for completion only (2): Thelsamar Blood Sausages, Goretusk Liver Pie."), "trivial quests are named")
check(has(q, "info|3 dungeon quests: see Dungeons.") and not has(q, "Gyrodrillmatic") and not has(q, "The Deadmines:"), "dungeon quests are left to the dungeon section")

-- the client gives no relative difficulty: the level bands take over
world.noRelative = true
q = dn.Advice.quests(dn.Snapshot.take())
check(has(q, "Hard at level 20 (2): Solomon's Law (23), Rethban Ore (24).") and has(q, "For later (1): WANTED: Lieutenant Fangore (26)."), "level bands give the same triage\n" .. texts(q))
world.noRelative = nil
-- an empty log, a missing API, and no dungeons
world.quests = {}
q = dn.Advice.quests(dn.Snapshot.take())
check(has(q, "Your quest log is empty."), "an empty log is said plainly")
_G.C_QuestLog = nil
local broken = dn.Snapshot.take()
check(has(dn.Advice.quests(broken), "Unresolved: C_QuestLog missing") and has(dn.Advice.dungeons(broken), "In range at level 20:"), "a missing quest API stops only the quest section")
check(has(dn.Advice.dungeons({ level = 20, unresolved = { zones = "no group finder activities" }, dungeons = {} }), "Unresolved: no group finder activities"), "no dungeon data is unresolved")
check(has(dn.Advice.dungeons({ level = 5, unresolved = {}, dungeons = ds.dungeons, quests = {} }), "No dungeon lists your level."), "below every dungeon")

-- a long window scrolls with the wheel and stays within its height cap
world.quests = QUESTS
dn, dframe = startSession(nil)
dframe.body.GetStringHeight = function() return 900 end
dn.handleSlash("")
check(dframe.scroll.height == 440 and dframe.content.height == 900 and dframe.hint.text:find("mouse wheel", 1, true), "tall advice is capped and the hint says to scroll")
dframe.scroll.scripts.OnMouseWheel(dframe.scroll, -1)
check(dframe.scroll.vscroll == 60, "wheel down scrolls, got " .. tostring(dframe.scroll.vscroll))
for _ = 1, 20 do dframe.scroll.scripts.OnMouseWheel(dframe.scroll, -1) end
check(dframe.scroll.vscroll == 460, "scrolling stops at the end, got " .. tostring(dframe.scroll.vscroll))
dframe.scroll.scripts.OnMouseWheel(dframe.scroll, 20)
check(dframe.scroll.vscroll == 0, "and at the top")
dn.handleSlash("")
dn.handleSlash("quests chat")
dn.handleSlash("dungeons chat")
check(printed("Turn in (2): Raven Hill, The Hermit.") and printed("Deadmines (17 to 26, Westfall): a good fit, 2 quests in your log"), "/la quests and /la dungeons print to chat")

------------------------------------------------------------------
-- E. gathering
------------------------------------------------------------------
local PROFS = { { "Herbalism", 50, 75, 182 }, { "Mining", 43, 75, 186 }, { "Cooking", 1, 75, 185 } }
local function gatherWorld(extra)
	world = { level = 20, faction = "Alliance", mapID = 1433, activities = ACTIVITIES, gear = GEAR, quests = QUESTS, ranks = AT20, professions = PROFS }
	for k, v in pairs(extra or {}) do world[k] = v end
end
gatherWorld()
local gn, gframe = startSession(nil)
local gs = gn.Snapshot.take()
check(#gs.professions == 3 and gs.professions[1].skill == 50 and gs.professions[2].skillLine == 186 and gs.professions[3].name == "Cooking", "professions read across the nil gap")
local ga = gn.Advice.gathering(gs)
check(ga.lines[1].text == "Herbalism 50 of 75" and has(ga, "warn|  Train Journeyman at a trainer before you reach 75."), "herbalism header and the trainer reminder\n" .. texts(ga))
check(has(ga, "good|  Mageroyal (needs 50, almost always): Redridge Mountains, Duskwood, Loch Modan, Westfall, 3 more"), "the orange herb comes first, current zone first, other faction's zones left out")
check(has(ga, "good|  Earthroot (needs 15, usually): Redridge Mountains, Loch Modan, Westfall, Darkshore") and has(ga, "good|  Peacebloom (needs 1, usually)"), "yellow herbs follow")
check(has(ga, "info|  Next at 70: Briarthorn (Redridge Mountains, Duskwood, Hillsbrad Foothills, Loch Modan, 4 more)"), "the next herb is announced")
check(has(ga, "head|Mining 43 of 75") and has(ga, "good|  Copper Vein (needs 1, usually): Redridge Mountains, Loch Modan, Westfall, Darkshore") and has(ga, "info|  Next at 65: Tin Vein"), "mining lists copper and announces tin")
check(not has(ga, "Train Journeyman at a trainer before you reach 75.\ngood|  Copper"), "mining at 43 is not yet told to train")
check(has(ga, "head|Best zones for it now:") and has(ga, "good|  Redridge Mountains: Copper Vein, Earthroot, Mageroyal, Peacebloom, Silverleaf"), "the best zone serves both professions\n" .. texts(ga))
check(not has(ga, "The Barrens") and not has(ga, "Silverpine") and not has(ga, "Elwynn"), "zones of the other faction or the wrong level are never named\n" .. texts(ga))
check(not has(ga, "Cooking"), "a profession with no nodes is not a gathering profession")

-- capped, and a character with nothing to gather
gatherWorld({ professions = { { "Herbalism", 75, 75, 182 } } })
gn = startSession(nil)
ga = gn.Advice.gathering(gn.Snapshot.take())
check(has(ga, "bad|  Capped: train Journeyman at a trainer or no gather will raise it."), "a capped skill says so")
gatherWorld({ professions = { [3] = { "Cooking", 1, 75, 185 } } })
gn, gframe = startSession(nil)
check(gn.Advice.gathering(gn.Snapshot.take()) == nil, "no gathering profession, no section")
gn.handleSlash("")
check(not gframe.body.text:find("Where to gather", 1, true) and gframe.body.text:find("Gear to upgrade", 1, true), "and the window simply leaves it out")
gn.handleSlash("")
gn.handleSlash("gather chat")
check(printed("nothing to say about gathering for this character"), "/la gather chat says so in chat")

-- the recorder: store functions first, without events
local db = {}
gn.Gather.record(db, { node = "Tin Vein", prof = 186, skill = 58, zone = "Redridge Mountains", mapID = 1433, x = 0.3, y = 0.4, at = 100 })
gn.Gather.record(db, { node = "Tin Vein", prof = 186, skill = 61, zone = "Duskwood", at = 101 })
gn.Gather.skillUp(db, "Tin Vein", 186, 58)
gn.Gather.requirement(db, "Pyrite Deposit", 186, 90)
check(db.gather.nodes["Tin Vein"].count == 2 and db.gather.nodes["Tin Vein"].minSkill == 58 and db.gather.nodes["Tin Vein"].upAt == 58 and db.gather.nodes["Tin Vein"].zones["Duskwood"] == 1, "gathers are aggregated per node")
check(db.gather.nodes["Pyrite Deposit"].requires == 90 and #db.gather.recent == 2 and db.gather.recent[1].x == 0.3, "a requirement and the recent gathers are kept")
gn.Gather.record(db, { node = "Iron Deposit", prof = 186, skill = 130, zone = "Arathi Highlands", x = 0.5, y = 0.5, at = 150 })
gn.Gather.record(db, { node = "Iron Deposit", prof = 186, skill = 131, zone = "Arathi Highlands", x = 0.5009, y = 0.4996, at = 155 })
gn.Gather.record(db, { node = "Iron Deposit", prof = 186, skill = 131, zone = "Arathi Highlands", x = 0.6, y = 0.5, at = 190 })
check(db.gather.nodes["Iron Deposit"].count == 2 and db.gather.nodes["Iron Deposit"].strikes == 1 and db.gather.nodes["Iron Deposit"].zones["Arathi Highlands"] == 2, "a second strike a step away from the first is the same vein")
gn.Gather.record(db, { node = "Iron Deposit", prof = 186, skill = 131, zone = "Arathi Highlands", x = 0.6, y = 0.5, at = 900 })
check(db.gather.nodes["Iron Deposit"].count == 3, "the same spot ten minutes later is a respawned vein")
check(gn.Gather.record(db, { node = "", prof = 186 }) == nil and gn.Gather.record(db, { prof = 186 }) == nil, "a gather with no node name is not recorded")
for i = 1, 60 do gn.Gather.record(db, { node = "Copper Vein", prof = 186, skill = 40, zone = "Westfall", at = 200 + i }) end
check(#db.gather.recent == 50, "the recent list is capped at 50")
local function scalars(v, depth)
	local tv = type(v)
	if tv == "table" then
		for k, x in pairs(v) do
			if depth > 6 or not scalars(k, depth + 1) or not scalars(x, depth + 1) then return false end
		end
		return true
	end
	return tv == "string" or tv == "number" or tv == "boolean"
end
check(scalars(db, 0), "only scalars reach the saved table")

-- observations override the shipped table and add unknown nodes
local rows = gn.Advice.gatherNodes(186, gn.Gather.export(db))
local tin, pyrite
for _, r in ipairs(rows) do
	if r.name == "Tin Vein" then tin = r end
	if r.name == "Pyrite Deposit" then pyrite = r end
end
check(tin.req == 58 and tin.seen and tin.zones["Duskwood"], "a gather below the listed requirement lowers it (65 to 58)")
check(pyrite and pyrite.req == 90 and pyrite.new, "a node the table does not know is added from the client's own requirement")

-- the recorder through events, on the real character
gatherWorld()
gn = startSession(nil)
local spell = _G.C_Spell
local oldName = spell.GetSpellName
spell.GetSpellName = function(id)
	if id == 2575 then return "Mining" end
	if id == 2366 then return "Herb Gathering" end
	if id == 585 then return "Smite" end
	return oldName(id)
end
Stub.fire("UNIT_SPELLCAST_SENT", "player", "Copper Vein", "cast-1", 2575)
Stub.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 2575)
PROFS[2][2] = 44 -- the gather raises Mining a moment after the cast
local saved = LevelAdvisorDB.gather.nodes["Copper Vein"]
check(saved and saved.count == 1 and saved.zones["Redridge Mountains"] == 1, "a mining cast is recorded with its zone")
check(LevelAdvisorDB.gather.recent[1].x == 0.2186 and LevelAdvisorDB.gather.recent[1].mapID == 1433, "with a rounded map position")
Stub.time = Stub.time + 3
Stub.runTimers()
check(saved.upAt == 43 and saved.minSkill == 43, "and the skill point it gave at 43 is noticed two seconds later")
Stub.fire("UNIT_SPELLCAST_SENT", "player", "Bellygrub", "cast-2", 585)
Stub.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", 585)
Stub.fire("UNIT_SPELLCAST_SENT", "target", "Mageroyal", "cast-3", 2366)
Stub.fire("UNIT_SPELLCAST_SUCCEEDED", "target", "cast-3", 2366)
Stub.fire("UNIT_SPELLCAST_SENT", "player", Stub.SECRET, "cast-4", 2366)
Stub.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-4", 2366)
Stub.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-5", 2366)
local kinds = 0
for _ in pairs(LevelAdvisorDB.gather.nodes) do kinds = kinds + 1 end
check(kinds == 1 and #LevelAdvisorDB.gather.recent == 1, "other spells, other units, secret targets and unmatched casts are ignored")
world.tooltip = "Tin Vein"
Stub.fire("UI_ERROR_MESSAGE", 50, "Requires Mining 65")
Stub.fire("UI_ERROR_MESSAGE", 50, "Not enough mana")
Stub.fire("UI_ERROR_MESSAGE", 50, Stub.SECRET)
check(LevelAdvisorDB.gather.nodes["Tin Vein"].requires == 65, "a refused node records what the client says it needs")
ga = gn.Advice.gathering(gn.Snapshot.take())
check(has(ga, "Copper Vein (needs 1, usually, seen)") and has(ga, "Next at 65: Tin Vein"), "the advice marks what has been seen\n" .. texts(ga))
PROFS[2][2] = 43
spell.GetSpellName = oldName

------------------------------------------------------------------
-- F. tabs
------------------------------------------------------------------
gatherWorld()
local tn, tf = startSession(nil)
check(#tf.tabs == 7 and tf.tabs[1].text.text == "All" and tf.tabs[6].text.text == "Gather", "seven tab buttons")
tn.handleSlash("gather")
check(tf:IsShown() and tf.body.text:find("Where to gather", 1, true) and not tf.body.text:find("Gear to upgrade", 1, true), "/la gather opens the window on the gathering tab alone")
check(tf.tabs[6].bg.color[2] == 0.6 and tf.tabs[1].bg.color[2] == 0.25, "the active tab is highlighted")
check(LevelAdvisorDB.tab == "gathering", "the tab is remembered")
tn.handleSlash("gear")
check(tf:IsShown() and tf.body.text:find("Gear to upgrade", 1, true) and not tf.body.text:find("Where to gather", 1, true), "a second section command switches tabs and keeps the window open")
tf.tabs[5].scripts.OnClick(tf.tabs[5])
check(tf.body.text:find("Quest log", 1, true) and not tf.body.text:find("Gear to upgrade", 1, true), "clicking a tab shows that section")
tf.tabs[1].scripts.OnClick(tf.tabs[1])
check(tf.body.text:find("Next talent point", 1, true) and tf.body.text:find("Gear to upgrade", 1, true), "the All tab shows everything")
tn.handleSlash("")
check(not tf:IsShown(), "/la closes it")
tn.handleSlash("quests")
tn.handleSlash("")
tn.handleSlash("")
check(tf:IsShown() and tf.body.text:find("Quest log", 1, true) and not tf.body.text:find("Dungeons\n", 1, true), "/la reopens on the tab last used")
-- the remembered tab survives a restart; a stale value falls back to All
local _, tf2 = startSession({ tab = "dungeons" })
SlashCmdList["LEVELADVISOR"]("")
check(tf2.body.text:find("In range at level 20", 1, true) and not tf2.body.text:find("Quest log", 1, true), "the saved tab is restored")
startSession({ tab = "nonsense" })
SlashCmdList["LEVELADVISOR"]("")
check(_G.LevelAdvisorFrame.body.text:find("Gear to upgrade", 1, true) and _G.LevelAdvisorFrame.body.text:find("Next talent point", 1, true), "an unknown saved tab falls back to All")
-- a tab with nothing to say, on a character with no gathering profession
gatherWorld({ professions = { [3] = { "Cooking", 1, 75, 185 } } })
startSession(nil)
SlashCmdList["LEVELADVISOR"]("gather")
check(_G.LevelAdvisorFrame.body.text:find("Nothing to say about this for this character.", 1, true), "an empty tab says so")

io.write(string.format("%d passed, %d failed\n", passed, failed))
os.exit(failed == 0 and 0 or 1)
