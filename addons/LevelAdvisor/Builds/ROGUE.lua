-- LevelAdvisor/Builds/ROGUE.lua
-- One recommended leveling build for the Rogue: Sword Combat: dodge and parry early, Blade Flurry at 30, Adrenaline Rush at 40, Malice from 41. No respec.
--
-- Source: the Finsemble Forever leveling model, https://finsembleforever.com/lab/rogue-leveling
-- (model export 18 Nov 2026, client build 70790), read 2026-11-28 and taken
-- as published, with no changes. Unlike the Priest file, nobody has compared
-- this one against other guides.
-- The model leaves things out: swords only (no daggers or mixed pairs); utility talents get no credit; Backstab only on stunned mobs.
--
-- Verification state: everything here is Theoretical.
--   talent names and maximum ranks: NOT yet checked against this client. The
--     adviser checks them on a character of this class at run time and
--     reports "build out of date" on any mismatch; run /fp level on one to
--     record its tree.
--   tier gates: NOT checked (needs that class's tree).
--   that this order levels fastest: a simulation's output, not timed play.

local _, ns = ...

ns.Data.builds = ns.Data.builds or {}

ns.Data.builds.ROGUE = {
	name = "Combat with swords",
	firstLevel = 10,
	publishedTo = 60,
	source = "Finsemble model, 18 Nov 2026; not yet checked in play",

	-- one point per level from 10 to 60, as runs of { talent, points }
	early = {
		{ "Efficient Strikes", 2 }, -- 10 to 11
		{ "Lightning Reflexes", 3 }, -- 12 to 14
		{ "Deflection", 3 }, -- 15 to 17
		{ "Precision", 2 }, -- 18 to 19
		{ "Lightning Reflexes", 1 }, -- 20
		{ "Riposte", 1 }, -- 21
		{ "Coup de Grace", 2 }, -- 22 to 23
		{ "Precision", 1 }, -- 24
		{ "Flawless Execution", 1 }, -- 25
		{ "Weapon Expertise", 2 }, -- 26 to 27
		{ "Aggression", 2 }, -- 28 to 29
		{ "Blade Flurry", 1 }, -- 30
		{ "Dual Wield Specialization", 1 }, -- 31
		{ "Endurance", 2 }, -- 32 to 33
		{ "Dual Wield Specialization", 1 }, -- 34
		{ "Aggression", 1 }, -- 35
		{ "Flash of Steel", 2 }, -- 36 to 37
		{ "Composure", 1 }, -- 38
		{ "Flash of Steel", 1 }, -- 39
		{ "Adrenaline Rush", 1 }, -- 40
		{ "Malice", 1 }, -- 41
		{ "Flash of Steel", 1 }, -- 42
		{ "Coup de Grace", 1 }, -- 43
		{ "Malice", 4 }, -- 44 to 47
		{ "Hack and Slash", 2 }, -- 48 to 49
		{ "Flash of Steel", 1 }, -- 50
		{ "Hack and Slash", 1 }, -- 51
		{ "Setup", 2 }, -- 52 to 53
		{ "Hack and Slash", 2 }, -- 54 to 55
		{ "Setup", 1 }, -- 56
		{ "Composure", 1 }, -- 57
		{ "Lightning Reflexes", 1 }, -- 58
		{ "Opportunity", 1 }, -- 59
		{ "Improved Slice and Dice", 1 }, -- 60
	},
}
