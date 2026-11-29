-- LevelAdvisor/Builds/WARRIOR.lua
-- One recommended leveling build for the Warrior: Arms questing with a two-hander, Improved Rend first; no tanking talents before 40.
--
-- Source: the Finsemble Forever leveling model, https://finsembleforever.com/lab/warrior-leveling
-- (model export 7 Nov 2026, client build 70790), read 2026-11-28 and taken
-- as published, with no changes. Unlike the Priest file, nobody has compared
-- this one against other guides.
-- The model leaves things out: scored with an axe; tank threat is counted low (no taunts, no bonus threat).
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

ns.Data.builds.WARRIOR = {
	name = "Arms with a two-hander",
	firstLevel = 10,
	publishedTo = 39,
	source = "Finsemble model, 7 Nov 2026; not yet checked in play",

	-- one point per level from 10 to 39, as runs of { talent, points }
	early = {
		{ "Improved Rend", 3 }, -- 10 to 12
		{ "Deflection", 5 }, -- 13 to 17
		{ "Improved Overpower", 2 }, -- 18 to 19
		{ "Deep Wounds", 3 }, -- 20 to 22
		{ "Improved Charge", 2 }, -- 23 to 24
		{ "Spearing Strike", 1 }, -- 25
		{ "Two-Handed Weapon Specialization", 3 }, -- 26 to 28
		{ "Impale", 1 }, -- 29
		{ "Sweeping Strikes", 1 }, -- 30
		{ "Bloodthrill", 2 }, -- 31 to 32
		{ "Weaponmaster", 2 }, -- 33 to 34
		{ "Improved Slam", 2 }, -- 35 to 36
		{ "Weaponmaster", 3 }, -- 37 to 39
	},
}
