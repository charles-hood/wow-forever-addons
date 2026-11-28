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

local FILES = { "Core.lua", "Data/Zones.lua", "Data/Gear.lua", "Snapshot.lua", "Advice/Zones.lua", "Advice/Gear.lua", "UI.lua" }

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
world = { level = 20, faction = "Alliance", mapID = 9001, activities = ACTIVITIES, gear = GEAR }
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
check(frame.body.text:find("Where to quest", 1, true) and frame.body.text:find("Gear to upgrade", 1, true), "both sections drawn")
check(frame.height > 300, "window height follows the text")
ns.handleSlash("")
check(not frame:IsShown(), "/la again closes it")
ns.handleSlash("gear")
check(printed("Gear to upgrade") and printed("Waist: Calico Belt"), "/la gear prints to chat")
ns.handleSlash("nonsense")
check(printed("/la zones"), "an unknown command prints help")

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
local _, frame2 = startSession({ pos = { "TOPLEFT", 40, -60 } })
check(frame2.points[1][1] == "TOPLEFT" and frame2.points[1][4] == 40, "position restored")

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
ns.handleSlash("zones")
check(#logged > 5 and logged[1]:find("LA advice (chat zones) for level 20 PRIEST in Redridge Mountains", 1, true), "advice recorded through ForeverProbe: " .. tostring(logged[1]))
_G.ForeverProbe = nil

io.write(string.format("%d passed, %d failed\n", passed, failed))
os.exit(failed == 0 and 0 or 1)
