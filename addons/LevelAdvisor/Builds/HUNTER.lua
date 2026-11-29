-- LevelAdvisor/Builds/HUNTER.lua
-- One recommended leveling build for the Hunter: Single-target questing with the pet, mainly Marksmanship. No respec.
--
-- Source: the Finsemble Forever leveling model, https://finsembleforever.com/lab/hunter-leveling
-- (model export 22 Nov 2026, client build 70790), read 2026-11-28 and taken
-- as published, with no changes. Unlike the Priest file, nobody has compared
-- this one against other guides.
-- The model leaves things out: the pet is a generic stand-in creature, not a measured Hunter pet; utility talents get no credit; no packs or area damage.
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

ns.Data.builds.HUNTER = {
	name = "Marksmanship with a pet",
	firstLevel = 10,
	publishedTo = 60,
	source = "Finsemble model, 22 Nov 2026; not yet checked in play",

	-- one point per level from 10 to 60, as runs of { talent, points }
	early = {
		{ "Deadly Aspects", 2 }, -- 10 to 11
		{ "Lethal Attacks", 5 }, -- 12 to 16
		{ "Careful Aim", 3 }, -- 17 to 19
		{ "Efficiency", 5 }, -- 20 to 24
		{ "Careful Aim", 2 }, -- 25 to 26
		{ "Trueshot Aura", 1 }, -- 27
		{ "Deadly Aspects", 3 }, -- 28 to 30
		{ "Focused Fire", 2 }, -- 31 to 32
		{ "Improved Tracking", 5 }, -- 33 to 37
		{ "Rapid Killing", 2 }, -- 38 to 39
		{ "Improved Stings", 2 }, -- 40 to 41
		{ "Barrage", 3 }, -- 42 to 44
		{ "Improved Stings", 1 }, -- 45
		{ "Mortal Shots", 1 }, -- 46
		{ "Ranged Weapon Specialization", 5 }, -- 47 to 51
		{ "Mortal Shots", 4 }, -- 52 to 55
		{ "Improved Arcane Shot", 4 }, -- 56 to 59
		{ "Rapid Recuperation", 1 }, -- 60
	},
}
