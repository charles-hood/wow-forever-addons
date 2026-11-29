-- LevelAdvisor/Builds/MAGE.lua
-- One recommended leveling build for the Mage: Single-target Arcane with a wand opening, Fire talents from 40. No respec.
--
-- Source: the Finsemble Forever leveling model, https://finsembleforever.com/lab/mage-leveling
-- (model export 19 Nov 2026, client build 70790), read 2026-11-28 and taken
-- as published, with no changes. Unlike the Priest file, nobody has compared
-- this one against other guides.
-- The model leaves things out: area pulls, Frost Nova, kiting and Blink are not simulated, so most of what Frost offers is left out; this is not a verdict on Arcane against Frost.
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

ns.Data.builds.MAGE = {
	name = "Arcane, single target",
	firstLevel = 10,
	publishedTo = 60,
	source = "Finsemble model, 19 Nov 2026; not yet checked in play",

	-- one point per level from 10 to 60, as runs of { talent, points }
	early = {
		{ "Wand Specialization", 1 }, -- 10
		{ "Precision", 1 }, -- 11
		{ "Wand Specialization", 1 }, -- 12
		{ "Improved Channeling", 3 }, -- 13 to 15
		{ "Precision", 1 }, -- 16
		{ "Missile Barrage", 2 }, -- 17 to 18
		{ "Improved Channeling", 2 }, -- 19 to 20
		{ "Arcane Concentration", 5 }, -- 21 to 25
		{ "Arcane Blast", 1 }, -- 26
		{ "Arcane Wrath", 1 }, -- 27
		{ "Arcane Meditation", 1 }, -- 28
		{ "Arcane Impact", 1 }, -- 29
		{ "Arcane Meditation", 2 }, -- 30 to 31
		{ "Arcane Mind", 2 }, -- 32 to 33
		{ "Arcane Shielding", 1 }, -- 34
		{ "Arcane Mind", 3 }, -- 35 to 37
		{ "Arcane Instability", 2 }, -- 38 to 39
		{ "Accelerant", 1 }, -- 40
		{ "Arcane Instability", 1 }, -- 41
		{ "Arcane Impact", 2 }, -- 42 to 43
		{ "Incineration", 1 }, -- 44
		{ "Arcane Shielding", 1 }, -- 45
		{ "Incineration", 1 }, -- 46
		{ "Accelerant", 1 }, -- 47
		{ "Improved Frostbolt", 1 }, -- 48
		{ "Incineration", 1 }, -- 49
		{ "Accelerant", 3 }, -- 50 to 52
		{ "Arcane Resilience", 3 }, -- 53 to 55
		{ "Improved Frostbolt", 1 }, -- 56
		{ "Incineration", 2 }, -- 57 to 58
		{ "Presence of Mind", 1 }, -- 59
		{ "Arcane Subtlety", 1 }, -- 60
	},
}
