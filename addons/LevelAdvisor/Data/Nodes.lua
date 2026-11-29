-- LevelAdvisor/Data/Nodes.lua
-- Herb and ore nodes: the skill each needs and the zones where it is common.
--
-- Theoretical, all of it: Classic Era values written from memory, not checked
-- on Forever. Forever also added materials this table does not know (Pyrite,
-- Bauxite, Pitchblende; Marefoil, Demonsage, Death Lotus). The addon records
-- what the character really gathers (Gather.lua) and those observations
-- override and extend these rows, so the table is a starting point only.
--
-- Skill-up colours, Classic rule (Theoretical): a node gives skill almost
-- always until 25 points past its requirement, usually until 50 past, now
-- and then until 100 past, and never after that.

local _, ns = ...

ns.Data.SKILL_MINING = 186     -- confirmed in game 2026-11-28 (GetProfessionInfo)
ns.Data.SKILL_HERBALISM = 182  -- confirmed in game 2026-11-28
ns.Data.SKILL_SKINNING = 393   -- Theoretical (reported to work on Forever)

ns.Data.skillBands = { orange = 25, yellow = 50, green = 100 }

-- Rank caps and the skill at which the next rank can be trained (Theoretical).
ns.Data.professionRanks = {
	{ cap = 75, trainAt = 50, next = "Journeyman" },
	{ cap = 150, trainAt = 125, next = "Expert" },
	{ cap = 225, trainAt = 200, next = "Artisan" },
}

local EK_LOW = { "Elwynn Forest", "Dun Morogh", "Tirisfal Glades", "Westfall", "Loch Modan", "Silverpine Forest", "Redridge Mountains" }
local KAL_LOW = { "Teldrassil", "Durotar", "Mulgore", "Darkshore", "The Barrens" }
local function join(...)
	local out = {}
	for _, list in ipairs({ ... }) do
		for _, z in ipairs(list) do
			out[#out + 1] = z
		end
	end
	return out
end

ns.Data.nodes = {
	[182] = {
		{ "Peacebloom", 1, join(EK_LOW, KAL_LOW) },
		{ "Silverleaf", 1, join(EK_LOW, KAL_LOW) },
		{ "Earthroot", 15, join(EK_LOW, KAL_LOW) },
		{ "Mageroyal", 50, { "Westfall", "Loch Modan", "Redridge Mountains", "Silverpine Forest", "Darkshore", "The Barrens", "Duskwood", "Wetlands", "Stonetalon Mountains" } },
		{ "Briarthorn", 70, { "Loch Modan", "Redridge Mountains", "Silverpine Forest", "Darkshore", "The Barrens", "Duskwood", "Wetlands", "Stonetalon Mountains", "Ashenvale", "Hillsbrad Foothills" } },
		{ "Stranglekelp", 85, { "Westfall", "Darkshore", "The Barrens", "Wetlands", "Ashenvale", "Hillsbrad Foothills", "Stranglethorn Vale" } },
		{ "Bruiseweed", 100, { "Loch Modan", "Redridge Mountains", "The Barrens", "Duskwood", "Wetlands", "Stonetalon Mountains", "Ashenvale", "Hillsbrad Foothills", "Thousand Needles" } },
		{ "Wild Steelbloom", 115, { "Duskwood", "Wetlands", "Stonetalon Mountains", "Ashenvale", "Hillsbrad Foothills", "Arathi Highlands", "Thousand Needles", "Stranglethorn Vale", "Badlands" } },
		{ "Grave Moss", 120, { "Duskwood", "Wetlands", "Alterac Mountains", "Arathi Highlands", "Desolace" } },
		{ "Kingsblood", 125, { "Duskwood", "Wetlands", "Stonetalon Mountains", "Ashenvale", "Hillsbrad Foothills", "Arathi Highlands", "Thousand Needles", "Stranglethorn Vale", "Desolace", "Dustwallow Marsh", "Swamp of Sorrows", "Badlands", "Alterac Mountains" } },
		{ "Liferoot", 150, { "Wetlands", "Ashenvale", "Hillsbrad Foothills", "Arathi Highlands", "Stranglethorn Vale", "Desolace", "Dustwallow Marsh", "Swamp of Sorrows", "Alterac Mountains" } },
		{ "Fadeleaf", 160, { "Arathi Highlands", "Stranglethorn Vale", "Alterac Mountains", "Dustwallow Marsh", "Swamp of Sorrows", "Badlands" } },
		{ "Goldthorn", 170, { "Arathi Highlands", "Stranglethorn Vale", "Alterac Mountains", "Dustwallow Marsh", "Swamp of Sorrows", "Badlands", "Thousand Needles" } },
		{ "Khadgar's Whisker", 185, { "Arathi Highlands", "Stranglethorn Vale", "Alterac Mountains", "Dustwallow Marsh", "Swamp of Sorrows", "Badlands", "Hinterlands", "Feralas" } },
		{ "Wintersbite", 195, { "Alterac Mountains" } },
		{ "Firebloom", 205, { "Badlands", "Searing Gorge", "Tanaris", "Blasted Lands" } },
		{ "Purple Lotus", 210, { "Stranglethorn Vale", "Badlands", "Hinterlands", "Feralas", "Tanaris", "Azshara" } },
		{ "Arthas' Tears", 220, { "Western Plaguelands", "Eastern Plaguelands", "Felwood" } },
		{ "Sungrass", 230, { "Hinterlands", "Feralas", "Azshara", "Felwood", "Burning Steppes", "Un'Goro Crater", "Blasted Lands", "Silithus", "Eastern Plaguelands" } },
		{ "Blindweed", 235, { "Swamp of Sorrows", "Un'Goro Crater" } },
		{ "Ghost Mushroom", 245, { "Hinterlands", "Desolace" } },
		{ "Gromsblood", 250, { "Felwood", "Blasted Lands", "Desolace" } },
		{ "Golden Sansam", 260, { "Hinterlands", "Feralas", "Azshara", "Felwood", "Un'Goro Crater", "Burning Steppes", "Silithus", "Eastern Plaguelands" } },
		{ "Dreamfoil", 270, { "Azshara", "Felwood", "Un'Goro Crater", "Burning Steppes", "Blasted Lands", "Western Plaguelands", "Eastern Plaguelands", "Silithus" } },
		{ "Mountain Silversage", 280, { "Azshara", "Felwood", "Un'Goro Crater", "Burning Steppes", "Winterspring", "Western Plaguelands", "Eastern Plaguelands", "Silithus" } },
		{ "Plaguebloom", 285, { "Western Plaguelands", "Eastern Plaguelands", "Felwood" } },
		{ "Icecap", 290, { "Winterspring" } },
	},
	[186] = {
		{ "Copper Vein", 1, join(EK_LOW, KAL_LOW) },
		{ "Tin Vein", 65, { "Westfall", "Loch Modan", "Redridge Mountains", "Silverpine Forest", "Darkshore", "The Barrens", "Duskwood", "Wetlands", "Stonetalon Mountains", "Ashenvale", "Hillsbrad Foothills", "Thousand Needles" } },
		{ "Silver Vein", 75, { "Loch Modan", "Redridge Mountains", "Silverpine Forest", "Darkshore", "The Barrens", "Duskwood", "Wetlands", "Stonetalon Mountains", "Ashenvale", "Hillsbrad Foothills", "Thousand Needles" } },
		{ "Iron Deposit", 125, { "Wetlands", "Ashenvale", "Hillsbrad Foothills", "Arathi Highlands", "Alterac Mountains", "Stranglethorn Vale", "Desolace", "Thousand Needles", "Badlands", "Dustwallow Marsh", "Swamp of Sorrows" } },
		{ "Gold Vein", 155, { "Arathi Highlands", "Alterac Mountains", "Stranglethorn Vale", "Desolace", "Thousand Needles", "Badlands", "Dustwallow Marsh", "Swamp of Sorrows" } },
		{ "Mithril Deposit", 175, { "Arathi Highlands", "Stranglethorn Vale", "Badlands", "Tanaris", "Hinterlands", "Searing Gorge", "Feralas", "Azshara", "Blasted Lands", "Burning Steppes", "Felwood" } },
		{ "Truesilver Deposit", 230, { "Badlands", "Tanaris", "Hinterlands", "Searing Gorge", "Feralas", "Azshara", "Blasted Lands", "Burning Steppes", "Felwood" } },
		{ "Dark Iron Deposit", 230, { "Searing Gorge", "Burning Steppes" } },
		{ "Small Thorium Vein", 245, { "Hinterlands", "Searing Gorge", "Felwood", "Azshara", "Un'Goro Crater", "Burning Steppes", "Blasted Lands", "Western Plaguelands", "Eastern Plaguelands", "Silithus", "Winterspring" } },
		{ "Rich Thorium Vein", 275, { "Un'Goro Crater", "Azshara", "Burning Steppes", "Winterspring", "Western Plaguelands", "Eastern Plaguelands", "Silithus" } },
	},
}

ns.Data.gatherNames = { [182] = "Herbalism", [186] = "Mining", [393] = "Skinning" }
