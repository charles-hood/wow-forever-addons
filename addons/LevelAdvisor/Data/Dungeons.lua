-- LevelAdvisor/Data/Dungeons.lua
-- Level ranges are NOT here: the client supplies them (group finder
-- activities, category 2; confirmed in game 2026-11-28). This file adds the
-- one thing the client's list does not say: which zone the entrance is in.
--
-- Theoretical: Classic Era geography, not checked on Forever. The new
-- Forever dungeons are left out unless their name states the zone;
-- ForeverProbe's /fp level now records dungeon entrances per map so these
-- rows can be confirmed or replaced.

local _, ns = ...

-- keyed by the dungeon's name in lower case, without a leading "the " and
-- without a wing suffix (" - Graveyard", " (East)")
ns.Data.dungeonZone = {
	["ragefire chasm"] = "Orgrimmar",
	["wailing caverns"] = "The Barrens",
	["deadmines"] = "Westfall",
	["shadowfang keep"] = "Silverpine Forest",
	["blackfathom deeps"] = "Ashenvale",
	["stormwind stockades"] = "Stormwind City",
	["gnomeregan"] = "Dun Morogh",
	["razorfen kraul"] = "The Barrens",
	["scarlet monastery"] = "Tirisfal Glades",
	["razorfen downs"] = "The Barrens",
	["uldaman"] = "Badlands",
	["zul'farrak"] = "Tanaris",
	["maraudon"] = "Desolace",
	["sunken temple"] = "Swamp of Sorrows",
	["blackrock depths"] = "Blackrock Mountain",
	["lower blackrock spire"] = "Blackrock Mountain",
	["upper blackrock spire"] = "Blackrock Mountain",
	["scholomance"] = "Western Plaguelands",
	["stratholme"] = "Eastern Plaguelands",
	["dire maul"] = "Feralas",
	["excavation site: wetlands"] = "Wetlands", -- from its name
}
