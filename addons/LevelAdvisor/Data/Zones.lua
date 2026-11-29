-- LevelAdvisor/Data/Zones.lua
-- Level ranges are NOT here: the client supplies them (group finder activities,
-- category 116; confirmed in game 2026-11-28, build 71139). This file only adds
-- what the client does not say.

local _, ns = ...

-- Which side a zone belongs to, so the other side's leveling zones are not
-- recommended. Zones not listed are treated as open to both.
-- Theoretical: Classic Era knowledge; not checked against Forever, which
-- changed some quests. New Forever zones are unlisted on purpose.
ns.Data.zoneSide = {
	["Elwynn Forest"] = "Alliance",
	["Dun Morogh"] = "Alliance",
	["Teldrassil"] = "Alliance",
	["Westfall"] = "Alliance",
	["Loch Modan"] = "Alliance",
	["Darkshore"] = "Alliance",
	["Redridge Mountains"] = "Alliance",
	["Duskwood"] = "Alliance",
	["Wetlands"] = "Alliance",
	["Durotar"] = "Horde",
	["Mulgore"] = "Horde",
	["Tirisfal Glades"] = "Horde",
	["Silverpine Forest"] = "Horde",
	["The Barrens"] = "Horde",
}

-- The activity table's mapID field for a zone is its continent
-- (confirmed in game 2026-11-28).
ns.Data.continents = {
	[0] = "Eastern Kingdoms",
	[1] = "Kalimdor",
}

-- Group finder categories (confirmed in game 2026-11-28).
ns.Data.CATEGORY_DUNGEON = 2
ns.Data.CATEGORY_ZONE = 116
