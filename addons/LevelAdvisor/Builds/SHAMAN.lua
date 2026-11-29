-- LevelAdvisor/Builds/SHAMAN.lua
-- One recommended leveling build for the Shaman: Enhancement to 39, then Restoration mana talents and Elemental; Flurry last. No respec.
--
-- Source: the Finsemble Forever leveling model, https://finsembleforever.com/lab/shaman-leveling
-- (model export 12 Nov 2026, client build 70790), read 2026-11-28 and taken
-- as published, with no changes. Unlike the Priest file, nobody has compared
-- this one against other guides.
-- The model leaves things out: the model scored whole orders, so per-point confidence is not known; burst damage and back-to-back pulls are not simulated.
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

ns.Data.builds.SHAMAN = {
	name = "Enhancement, then mana talents",
	firstLevel = 10,
	publishedTo = 60,
	source = "Finsemble model, 12 Nov 2026; not yet checked in play",

	-- one point per level from 10 to 60, as runs of { talent, points }
	early = {
		{ "Thundering Strikes", 5 }, -- 10 to 14
		{ "Mental Dexterity", 3 }, -- 15 to 17
		{ "Improved Lightning Shield", 2 }, -- 18 to 19
		{ "Shamanistic Focus", 1 }, -- 20
		{ "Anticipation", 3 }, -- 21 to 23
		{ "Elemental Weapons", 1 }, -- 24
		{ "Stormstrike", 1 }, -- 25
		{ "Improved Ghost Wolf", 2 }, -- 26 to 27
		{ "Elemental Weapons", 2 }, -- 28 to 29
		{ "Improved Stormstrike", 2 }, -- 30 to 31
		{ "Mental Quickness", 2 }, -- 32 to 33
		{ "Tidal Focus", 2 }, -- 34 to 35
		{ "Convection", 1 }, -- 36
		{ "Spirit Weapons", 1 }, -- 37
		{ "Tidal Focus", 2 }, -- 38 to 39
		{ "Tidal Focus", 1 }, -- 40
		{ "Mindfulness", 2 }, -- 41 to 42
		{ "Concussion", 1 }, -- 43
		{ "Mindfulness", 1 }, -- 44
		{ "Convection", 3 }, -- 45 to 47
		{ "Reverberation", 1 }, -- 48
		{ "Elemental Alacrity", 3 }, -- 49 to 51
		{ "Reverberation", 1 }, -- 52
		{ "Elemental Focus", 1 }, -- 53
		{ "Convection", 1 }, -- 54
		{ "Flurry", 5 }, -- 55 to 59
		{ "Ancestral Knowledge", 1 }, -- 60
	},
}
