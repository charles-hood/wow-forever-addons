-- LevelAdvisor/Builds/DRUID.lua
-- One recommended leveling build for the Druid: Improved Wrath first, then Furor and Feral talents for Cat Form from 20.
--
-- Source: the Finsemble Forever leveling model, https://finsembleforever.com/lab/druid-leveling
-- (model export 24 Nov 2026, client build 70790), read 2026-11-28 and taken
-- as published, with no changes. Unlike the Priest file, nobody has compared
-- this one against other guides.
-- The model leaves things out: solo questing only; the model scored whole orders, so per-point confidence is not known.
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

ns.Data.builds.DRUID = {
	name = "Cat Form",
	firstLevel = 10,
	publishedTo = 39,
	source = "Finsemble model, 24 Nov 2026; not yet checked in play",

	-- one point per level from 10 to 39, as runs of { talent, points }
	early = {
		{ "Improved Wrath", 5 }, -- 10 to 14
		{ "Nature's Majesty", 2 }, -- 15 to 16
		{ "Furor", 2 }, -- 17 to 18
		{ "Nature's Reach", 1 }, -- 19
		{ "Furor", 3 }, -- 20 to 22
		{ "Feral Swiftness", 2 }, -- 23 to 24
		{ "Ferocity", 3 }, -- 25 to 27
		{ "Savage Fury", 2 }, -- 28 to 29
		{ "Sharpened Claws", 2 }, -- 30 to 31
		{ "Ferocity", 2 }, -- 32 to 33
		{ "Blood Frenzy", 2 }, -- 34 to 35
		{ "Predatory Strikes", 2 }, -- 36 to 37
		{ "Leader of the Pack", 1 }, -- 38
		{ "Predatory Strikes", 1 }, -- 39
	},
}
