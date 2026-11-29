-- LevelAdvisor/Builds/WARLOCK.lua
-- One recommended leveling build for the Warlock: Affliction first with Wrack at 40, Demonology from 42, Bane last. No respec.
--
-- Source: the Finsemble Forever leveling model, https://finsembleforever.com/lab/warlock-leveling
-- (model export 6 Nov 2026, client build 70790), read 2026-11-28 and taken
-- as published, with no changes. Unlike the Priest file, nobody has compared
-- this one against other guides.
-- The model leaves things out: soul shards, Fear, Death Coil, Health Funnel and most Destruction talents are not simulated; the demon's damage is an estimate.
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

ns.Data.builds.WARLOCK = {
	name = "Affliction, then Demonology from 42",
	firstLevel = 10,
	publishedTo = 60,
	source = "Finsemble model, 6 Nov 2026; not yet checked in play",

	-- one point per level from 10 to 60, as runs of { talent, points }
	early = {
		{ "Improved Corruption", 2 }, -- 10 to 11
		{ "Suppression", 3 }, -- 12 to 14
		{ "Improved Drains", 3 }, -- 15 to 17
		{ "Soul Harvest", 1 }, -- 18
		{ "Suppression", 1 }, -- 19
		{ "Amplify Curse", 1 }, -- 20
		{ "Improved Bane of Agony", 2 }, -- 21 to 22
		{ "Pandemic", 1 }, -- 23
		{ "Soul Harvest", 1 }, -- 24
		{ "Pandemic", 2 }, -- 25 to 26
		{ "Malevolence", 3 }, -- 27 to 29
		{ "Soul Siphon", 3 }, -- 30 to 32
		{ "Siphon Life", 1 }, -- 33
		{ "Malevolence", 1 }, -- 34
		{ "Shadow Mastery", 5 }, -- 35 to 39
		{ "Wrack", 1 }, -- 40
		{ "Malevolence", 1 }, -- 41
		{ "Unholy Power", 5 }, -- 42 to 46
		{ "Demonic Aegis", 2 }, -- 47 to 48
		{ "Fel Vitality", 3 }, -- 49 to 51
		{ "Master Summoner", 2 }, -- 52 to 53
		{ "Improved Corruption", 3 }, -- 54 to 56
		{ "Suppression", 1 }, -- 57
		{ "Bane", 3 }, -- 58 to 60
	},
}
