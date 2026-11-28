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
	return snap
end

function Snapshot.forget()
	zoneCache, dungeonCache = nil, nil
end
