-- LevelAdvisor/Builds/PRIEST.lua
-- One recommended leveling build for the Priest: a wand opening to 39, a
-- full respec into Shadow at 40 for Shadowform, then Discipline mana talents.
--
-- Source: two write-ups Charles commissioned (2026-11-15, re-read 2026-11-28),
-- both built on the Finsemble Forever priest leveling model
-- (https://finsembleforever.com/lab/priest-leveling), with three changes they
-- agree on: Mind Flay at 22 instead of 36, and Mental Strength instead of Holy
-- Precision at 48 and 50. Where they differ (one point between Blackout and
-- Darkness from 40 to 56) this file takes Darkness 5/5 at the respec, as
-- Maxroll and Forever Outpost do.
--
-- Verification state:
--   talent names and maximum ranks: confirmed in game 2026-11-28 (build 71139),
--     all 22 match the client's tree
--   tier gates (5 points in the tab per row): checked offline against the
--     client's node positions (tests/test_advisor.lua)
--   that this order levels fastest: Theoretical. It is a simulation's output
--     plus untested judgment, not timed play.
-- A talent patch can move things: the adviser reports "build out of date"
-- when a name here is missing from the client's tree.

local _, ns = ...

ns.Data.builds = ns.Data.builds or {}

ns.Data.builds.PRIEST = {
	name = "Shadow leveling: wand opening, respec at 40",
	firstLevel = 10,
	publishedTo = 60,
	source = "Finsemble model (3 Nov 2026, build 70450) with three changes; names confirmed in game 2026-11-28",
	respecLevel = 40,
	respecMarker = "Shadowform", -- having it means the respec is done
	respecSummary = "all 31 points into Shadow for Shadowform",

	-- one point per level from 10 to 39, as runs of { talent, points }
	early = {
		{ "Wand Specialization", 2 },        -- 10 to 11
		{ "Spirit Tap", 5 },                 -- 12 to 16
		{ "Improved Shadow Word: Pain", 2 }, -- 17 to 18
		{ "Shadow Focus", 3 },               -- 19 to 21
		{ "Mind Flay", 1 },                  -- 22
		{ "Power in Light", 3 },             -- 23 to 25
		{ "Holy Precision", 1 },             -- 26
		{ "Mental Strength", 4 },            -- 27 to 30
		{ "Meditation", 3 },                 -- 31 to 33
		{ "Twilight Focus", 1 },             -- 34
		{ "Mental Agility", 1 },             -- 35
		{ "Inner Focus", 1 },                -- 36
		{ "Improved Mind Flay", 2 },         -- 37 to 38
		{ "Twin Disciplines", 1 },           -- 39
	},

	-- the 31 points to place at the level 40 respec, in an order that
	-- satisfies the tier gates
	respec = {
		{ "Spirit Tap", 5 },
		{ "Shadow Focus", 4 },
		{ "Blackout", 1 },
		{ "Improved Shadow Word: Pain", 2 },
		{ "Improved Mind Blast", 1 },
		{ "Mind Flay", 1 },
		{ "Improved Mind Flay", 2 },
		{ "Shadow Weaving", 3 },
		{ "Dark Inspiration", 3 },
		{ "Vampiric Embrace", 1 },
		{ "Devouring Contagion", 2 },
		{ "Darkness", 5 },
		{ "Shadowform", 1 },
	},

	-- one point per level from 41 to 60
	late = {
		{ "Wand Specialization", 1 }, -- 41
		{ "Twin Disciplines", 2 },    -- 42 to 43
		{ "Wand Specialization", 1 }, -- 44
		{ "Twin Disciplines", 1 },    -- 45
		{ "Mental Strength", 1 },     -- 46
		{ "Twin Disciplines", 1 },    -- 47
		{ "Mental Strength", 1 },     -- 48
		{ "Twin Disciplines", 1 },    -- 49
		{ "Mental Strength", 1 },     -- 50
		{ "Meditation", 3 },          -- 51 to 53
		{ "Inner Focus", 1 },         -- 54
		{ "Mental Agility", 2 },      -- 55 to 56
		{ "Blackout", 1 },            -- 57
		{ "Mental Agility", 1 },      -- 58
		{ "Dark Inspiration", 2 },    -- 59 to 60
	},
}
