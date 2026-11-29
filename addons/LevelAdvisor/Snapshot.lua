-- LevelAdvisor/Snapshot.lua
-- The only file that reads the client. Produces one table of plain scalars
-- describing the character; the advisers never call the client themselves.
-- A read that fails or comes back secret leaves its field nil and adds a
-- reason to snap.unresolved; it never raises.
--
-- Every call below was confirmed in game on 2026-11-28 (build 71139) by
-- ForeverProbe's /fp level survey, unless a comment says otherwise.

local _, ns = ...

local Snapshot = {}
ns.Snapshot = Snapshot

local zoneCache, dungeonCache -- activity rows do not change during a session

-- The zone map the player is in: climb out of dungeon and micro maps.
-- UiMapType 3 is a zone. GetZoneText() gave "Lakeshire Inn" indoors, so the
-- map name is used for the zone.
local function readZone(snap)
	local map = _G.C_Map
	if type(map) ~= "table" then
		snap.unresolved.zone = "C_Map missing"
		return
	end
	local mapID = ns.one(map.GetBestMapForUnit, "player")
	if type(mapID) ~= "number" then
		snap.unresolved.zone = "no map for the player"
		return
	end
	for _ = 1, 6 do
		local info = ns.one(map.GetMapInfo, mapID)
		local mapType = ns.field(info, "mapType")
		local parent = ns.field(info, "parentMapID")
		if type(mapType) ~= "number" or mapType <= 3 or type(parent) ~= "number" or parent == 0 then
			snap.mapID = mapID
			snap.zone = ns.field(info, "name")
			break
		end
		mapID = parent
	end
	if snap.zone == nil then
		snap.unresolved.zone = "map name not readable"
	end
end

local function readActivities(snap)
	if zoneCache and #zoneCache > 0 then
		snap.zones, snap.dungeons = zoneCache, dungeonCache
		return
	end
	local zones, dungeons = {}, {}
	snap.zones, snap.dungeons = zones, dungeons
	local lfg = _G.C_LFGList
	if type(lfg) ~= "table" then
		snap.unresolved.zones = "C_LFGList missing"
		return
	end
	local ids = ns.one(lfg.GetAvailableActivities)
	if type(ids) ~= "table" then
		snap.unresolved.zones = "no group finder activities"
		return
	end
	for _, id in ipairs(ids) do
		local info = ns.one(lfg.GetActivityInfoTable, id)
		local name = ns.field(info, "fullName")
		local min = ns.field(info, "minLevelSuggestion")
		local max = ns.field(info, "maxLevelSuggestion")
		local category = ns.field(info, "categoryID")
		if type(name) == "string" and type(min) == "number" and type(max) == "number" and max > 0 then
			local row = { name = name, min = min, max = max, continent = ns.field(info, "mapID"), players = ns.field(info, "maxNumPlayers") }
			if category == ns.Data.CATEGORY_ZONE then
				zones[#zones + 1] = row
			elseif category == ns.Data.CATEGORY_DUNGEON then
				dungeons[#dungeons + 1] = row
			end
		end
	end
	if #zones == 0 then
		snap.unresolved.zones = "the group finder listed no zones"
	else
		zoneCache, dungeonCache = zones, dungeons
	end
end

local function readGear(snap)
	snap.gear = {}
	local item = _G.C_Item
	for _, slot in ipairs(ns.Data.gearSlots) do
		local link = ns.one(_G.GetInventoryItemLink, "player", slot.id)
		if type(link) == "string" then
			local g = { quality = ns.one(_G.GetInventoryItemQuality, "player", slot.id) }
			-- returns: name, link, quality, itemLevel, minLevel, type, subType, stack, equipLoc
			local info = item and ns.all(item.GetItemInfo, link)
			if info and type(info[1]) == "string" then
				g.name, g.itemLevel, g.minLevel, g.subType, g.equipLoc = info[1], info[4], info[5], info[7], info[9]
				if type(g.quality) ~= "number" then
					g.quality = info[3]
				end
			else
				-- equipped but not described yet: name it from the link
				g.name = link:match("%[(.-)%]") or "item"
				snap.unresolved["slot" .. slot.id] = "item details not loaded yet"
			end
			snap.gear[slot.id] = g
		end
	end
end

-- Talents live on the Retail traits path on this client (the Classic talent
-- calls are gone, and the spec grid call returned nothing). One tree holds
-- all three tabs. Names come from node, then entry, then definition, then spell.
local talentNames = {} -- nodeID -> { name, spellID }; these do not change in a session

local function readTalents(snap)
	local t = { byName = {} }
	snap.talents = t
	local classTalents, traits = _G.C_ClassTalents, _G.C_Traits
	if type(classTalents) ~= "table" or type(traits) ~= "table" then
		snap.unresolved.talents = "C_ClassTalents or C_Traits missing"
		return
	end
	t.unspent = ns.one(_G.GetNumUnspentTalents)
	local configID = ns.one(classTalents.GetActiveConfigID)
	if type(configID) ~= "number" then
		snap.unresolved.talents = "no active talent config"
		return
	end
	local config = ns.one(traits.GetConfigInfo, configID)
	local okT, treeIDs = pcall(function() return config.treeIDs end)
	if not okT or type(treeIDs) ~= "table" then
		snap.unresolved.talents = "talent config has no trees"
		return
	end
	local spell = _G.C_Spell
	for _, treeID in ipairs(treeIDs) do
		local nodeIDs = ns.one(traits.GetTreeNodes, treeID)
		for _, nodeID in ipairs(type(nodeIDs) == "table" and nodeIDs or {}) do
			local node = ns.one(traits.GetNodeInfo, configID, nodeID)
			local y = ns.field(node, "posY")
			-- one node sits far off the grid (y 21300, a second "Holy
			-- Specialization"); Theoretical: a placeholder, so it is skipped
			if type(y) == "number" and y < 10000 then
				local known = talentNames[nodeID]
				if not known then
					local okE, entryID = pcall(function() return (node.activeEntry and node.activeEntry.entryID) or node.entryIDs[1] end)
					local entry = okE and ns.one(traits.GetEntryInfo, configID, entryID)
					local def = ns.one(traits.GetDefinitionInfo, ns.field(entry, "definitionID"))
					local spellID = ns.field(def, "spellID")
					local name = spell and type(spellID) == "number" and ns.one(spell.GetSpellName, spellID)
					if type(name) == "string" then
						known = { name = name, spellID = spellID }
						talentNames[nodeID] = known
					end
				end
				if known then
					local desc = spell and ns.one(spell.GetSpellDescription, known.spellID)
					t.byName[known.name] = {
						rank = ns.field(node, "currentRank") or 0,
						max = ns.field(node, "maxRanks"),
						canBuy = ns.field(node, "canPurchaseRank"),
						x = ns.field(node, "posX"),
						y = y,
						desc = type(desc) == "string" and desc or nil,
					}
				end
			end
		end
	end
	if next(t.byName) == nil then
		snap.unresolved.talents = "the talent tree has no readable nodes"
	end
end

-- The quest log, one row per quest, with the zone header it sits under.
local function readQuests(snap)
	snap.quests = {}
	local log = _G.C_QuestLog
	if type(log) ~= "table" then
		snap.unresolved.quests = "C_QuestLog missing"
		return
	end
	local n = ns.one(log.GetNumQuestLogEntries)
	if type(n) ~= "number" then
		snap.unresolved.quests = "quest log size not readable"
		return
	end
	local playerInfo = _G.C_PlayerInfo
	local header
	for i = 1, n do
		local info = ns.one(log.GetInfo, i)
		if ns.field(info, "isHeader") == true then
			header = ns.field(info, "title")
		else
			local id = ns.field(info, "questID")
			local title = ns.field(info, "title")
			if type(id) == "number" and type(title) == "string" and ns.field(info, "isHidden") ~= true then
				-- Theoretical: GetQuestTagInfo is in the API dump but was not in the
				-- survey; the dungeon's own log header is the measured signal
				local tag = ns.one(log.GetQuestTagInfo, id)
				snap.quests[#snap.quests + 1] = {
					id = id,
					title = title,
					level = ns.field(info, "level"),
					group = ns.field(info, "suggestedGroup"),
					zone = header,
					complete = ns.one(log.IsComplete, id) == true,
					trivial = ns.one(log.IsQuestTrivial, id) == true,
					relative = playerInfo and ns.one(playerInfo.GetContentDifficultyQuestForPlayer, id) or nil,
					tag = ns.field(tag, "tagName"),
				}
			end
		end
	end
end

-- Professions: GetProfessions returns indices with nil gaps (slots 1, 2 and
-- 5 on the test character), so every return is walked.
function Snapshot.professions()
	local out = {}
	local indices = ns.all(_G.GetProfessions)
	if not indices then
		return out
	end
	for i = 1, indices.n do
		local index = indices[i]
		if type(index) == "number" then
			-- returns: name, icon, skill, max, abilities, offset, skill line
			local info = ns.all(_G.GetProfessionInfo, index)
			if info and type(info[1]) == "string" then
				out[#out + 1] = { name = info[1], skill = info[3], max = info[4], skillLine = info[7] }
			end
		end
	end
	return out
end

-- Where the player is right now: zone name, map and position. Position was
-- plain out of combat (confirmed in game 2026-11-28).
function Snapshot.place()
	local snap = { unresolved = {} }
	readZone(snap)
	local where = { zone = snap.zone, mapID = snap.mapID }
	local map = _G.C_Map
	if type(map) == "table" and type(where.mapID) == "number" then
		local pos = ns.one(map.GetPlayerMapPosition, where.mapID, "player")
		if pos ~= nil then
			local ok, x, y = pcall(function() return pos:GetXY() end)
			if ok and not ns.issecret(x) and not ns.issecret(y) and type(x) == "number" and type(y) == "number" then
				where.x, where.y = math.floor(x * 10000 + 0.5) / 10000, math.floor(y * 10000 + 0.5) / 10000
			end
		end
	end
	return where
end

-- overrides lets an event hand in what it knows before the client catches up
-- (PLAYER_LEVEL_UP fires before UnitLevel changes).
function Snapshot.take(overrides)
	local snap = { unresolved = {} }
	snap.level = ns.one(_G.UnitLevel, "player")
	if overrides and type(overrides.level) == "number" then
		snap.level = overrides.level
	end
	if type(snap.level) ~= "number" then
		snap.level = nil
		snap.unresolved.level = "level not readable"
	end
	local class = ns.all(_G.UnitClass, "player")
	snap.className, snap.classFile = class and class[1], class and class[2]
	snap.faction = ns.one(_G.UnitFactionGroup, "player")
	readZone(snap)
	readActivities(snap)
	readGear(snap)
	readTalents(snap)
	readQuests(snap)
	snap.professions = Snapshot.professions()
	snap.gathered = ns.Gather.export(ns.db)
	return snap
end

function Snapshot.forget()
	zoneCache, dungeonCache = nil, nil
	talentNames = {}
end
