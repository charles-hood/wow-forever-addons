-- LevelAdvisor/Builds/PRIEST.lua
-- One recommended leveling build for the Priest: a wand opening, then Shadow
-- all the way to Shadowform at 42 with no respec, then Discipline mana
-- talents. Ends 17/3/31.
--
-- Source: the level-by-level order in DoubleZug's Priest leveling guide on
-- Mobalytics (updated 2026-11-09, read 2026-11-28), his "wait until 42"
-- variant, which reaches Shadowform without paying for a respec.
--
-- Why this one and not the Finsemble model's Discipline route (decided
-- 2026-11-28 after reading the model page, two commissioned write-ups built
-- on it, and three human guides):
--   * The model is the only quantitative source, and it cannot separate the
--     candidates: its nearest rival plan is about 0.0 hours apart, several
--     are within 2 to 5 hours of 74.5, and its own confidence in the picks
--     from 21 to 31 is 28 to 52 percent.
--   * Its middle game assumes things the human guides contradict: it buys
--     Smite talents (Power in Light, Holy Precision) though both Mobalytics
--     guides stop casting Smite once a wand is equipped, and it starts every
--     pull without Spirit Tap, which overvalues mana talents on a character
--     that already has Spirit Tap 5/5.
--   * Its Priest page is the stalest of the nine: client build 70450,
--     exported 3 Nov 2026, before launch.
--   * Most human guides run Shadow through the middle levels (DoubleZug,
--     Forever Outpost, and by report Icy Veins, Method and Fextralife).
--   * Staying in Shadow makes the level 40 respec optional, which keeps gold
--     for the mount. The Discipline route forces it.
-- Every source agrees on the points already spent by level 20, on Shadowform
-- as the goal, and on Darkness 5/5.
--
-- Verification state:
--   talent names and maximum ranks: confirmed in game 2026-11-28 (build 71139)
--   tier gates (5 points in the tab per row): checked offline against the
--     client's node positions (tests/test_advisor.lua)
--   that wanding does not interrupt mana regeneration: stated by both
--     Mobalytics guides; Theoretical for us, not measured
--   that this order levels fastest: Theoretical. Nobody has published timed
--     runs; this is the best-supported order, not a proven one.

local _, ns = ...

ns.Data.builds = ns.Data.builds or {}

ns.Data.builds.PRIEST = {
	name = "Shadow leveling: wand opening, Shadowform at 42, no respec",
	firstLevel = 10,
	publishedTo = 60,
	source = "DoubleZug's guide (Mobalytics, 9 Nov 2026); names confirmed in game 2026-11-28",

	-- shown while the character's level is within from..to
	notes = {
		{ from = 38, to = 41, text = "Optional at 40: pay for a respec that drops Wand Specialization, to get Shadowform two levels early. Skip it if the gold is for your mount." },
	},

	-- one point per level from 10 to 60, as runs of { talent, points }
	early = {
		{ "Wand Specialization", 2 },        -- 10 to 11
		{ "Spirit Tap", 5 },                 -- 12 to 16
		{ "Improved Shadow Word: Pain", 2 }, -- 17 to 18
		{ "Shadow Focus", 3 },               -- 19 to 21
		{ "Shadow Reach", 2 },               -- 22 to 23
		{ "Mind Flay", 1 },                  -- 24 (a snare for runners; weak damage before 28)
		{ "Improved Mind Flay", 2 },         -- 25 to 26
		{ "Vampiric Embrace", 1 },           -- 27
		{ "Shadow Weaving", 3 },             -- 28 to 30
		{ "Shadow Focus", 1 },               -- 31
		{ "Silence", 1 },                    -- 32
		{ "Devouring Contagion", 2 },        -- 33 to 34
		{ "Shadow Focus", 1 },               -- 35
		{ "Improved Mind Blast", 1 },        -- 36
		{ "Darkness", 5 },                   -- 37 to 41
		{ "Shadowform", 1 },                 -- 42
		{ "Twin Disciplines", 5 },           -- 43 to 47
		{ "Mental Strength", 3 },            -- 48 to 50
		{ "Meditation", 3 },                 -- 51 to 53
		{ "Twilight Focus", 3 },             -- 54 to 56
		{ "Inner Focus", 1 },                -- 57
		{ "Mental Agility", 3 },             -- 58 to 60
	},
}
