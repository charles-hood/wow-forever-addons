-- LevelAdvisor/Builds/PALADIN.lua
-- One recommended leveling build for the Paladin: Retribution with a two-hander, Deflection first; no Holy or Protection point before 40.
--
-- Source: the Finsemble Forever leveling model, https://finsembleforever.com/lab/paladin-leveling
-- (model export 8 Nov 2026, client build 70790), read 2026-11-28 and taken
-- as published, with no changes. Unlike the Priest file, nobody has compared
-- this one against other guides.
-- The model leaves things out: taunts, opening aggro and burst damage are not simulated; many points are marked swap freely.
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

ns.Data.builds.PALADIN = {
	name = "Retribution",
	firstLevel = 10,
	publishedTo = 39,
	source = "Finsemble model, 8 Nov 2026; not yet checked in play",

	-- one point per level from 10 to 39, as runs of { talent, points }
	early = {
		{ "Deflection", 5 }, -- 10 to 14
		{ "Conviction", 1 }, -- 15
		{ "Improved Judgement", 1 }, -- 16
		{ "Conviction", 2 }, -- 17 to 18
		{ "Improved Judgement", 1 }, -- 19
		{ "Seal of Command", 1 }, -- 20
		{ "Pursuit of Justice", 2 }, -- 21 to 22
		{ "Sanctified Judgement", 2 }, -- 23 to 24
		{ "Two-Handed Weapon Specialization", 2 }, -- 25 to 26
		{ "Sanctified Judgement", 1 }, -- 27
		{ "Sacred Arbiter", 1 }, -- 28
		{ "Two-Handed Weapon Specialization", 1 }, -- 29
		{ "Vengeance", 3 }, -- 30 to 32
		{ "Benediction", 2 }, -- 33 to 34
		{ "Champion of the Light", 5 }, -- 35 to 39
	},
}
