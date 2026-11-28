-- LevelAdvisor/Data/Gear.lua
-- Slot facts the gear adviser needs.

local _, ns = ...

-- Inventory slots worth advising on, in display order. Shirt, tabard and the
-- ammo slot are left out.
ns.Data.gearSlots = {
	{ id = 16, name = "Main hand" },
	{ id = 17, name = "Off hand" },
	{ id = 18, name = "Ranged" },
	{ id = 1, name = "Head" },
	{ id = 2, name = "Neck" },
	{ id = 3, name = "Shoulders" },
	{ id = 15, name = "Back" },
	{ id = 5, name = "Chest" },
	{ id = 9, name = "Wrist" },
	{ id = 10, name = "Hands" },
	{ id = 6, name = "Waist" },
	{ id = 7, name = "Legs" },
	{ id = 8, name = "Feet" },
	{ id = 11, name = "Ring 1" },
	{ id = 12, name = "Ring 2" },
	{ id = 13, name = "Trinket 1" },
	{ id = 14, name = "Trinket 2" },
}

-- Below this character level an empty slot is normal, because few items for
-- it exist yet. Theoretical: rough Classic Era experience, not measured on
-- Forever. Correct these from play.
ns.Data.slotCommonFrom = {
	[1] = 22,  -- Head
	[2] = 20,  -- Neck
	[3] = 15,  -- Shoulders
	[13] = 30, -- Trinket 1
	[14] = 30, -- Trinket 2
}

-- An item is "behind" when its item level trails (character level + offset)
-- by at least this much. Item level, not required level, because many quest
-- rewards have required level 0 (confirmed in game 2026-11-28).
ns.Data.ilvlOffset = 2
ns.Data.ilvlBehind = 5
