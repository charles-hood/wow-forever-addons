-- LevelAdvisor/Advice/Gear.lua
-- Which equipment slots most need an upgrade. Pure: reads only the snapshot
-- and ns.Data. Same return shape as the other advisers.

local _, ns = ...

local QUALITY = { [0] = "poor", [1] = "common" }

function ns.Advice.gear(snap)
	local out = { title = "Gear to upgrade", lines = {} }
	local function add(tone, text)
		out.lines[#out.lines + 1] = { tone = tone, text = text }
	end
	local level = snap.level
	if type(level) ~= "number" then
		add("info", "Unresolved: " .. (snap.unresolved.level or "level unknown"))
		return out
	end
	local gear = snap.gear or {}
	local target = level + ns.Data.ilvlOffset

	local empty, rare, behind, unknown, fine = {}, {}, {}, {}, 0
	local main = gear[16]
	local twoHanded = main and main.equipLoc == "INVTYPE_2HWEAPON"
	for _, slot in ipairs(ns.Data.gearSlots) do
		local g = gear[slot.id]
		if g == nil then
			local from = ns.Data.slotCommonFrom[slot.id]
			-- a two-handed weapon fills the off hand: nothing to say about it
			if not (slot.id == 17 and twoHanded) then
				if from and level < from then
					rare[#rare + 1] = ("%s (common from about %d)"):format(slot.name, from)
				else
					empty[#empty + 1] = slot.name
				end
			end
		elseif type(g.itemLevel) ~= "number" then
			unknown[#unknown + 1] = slot.name
		else
			local gap = target - g.itemLevel
			local quality = QUALITY[g.quality]
			if gap >= ns.Data.ilvlBehind or quality then
				behind[#behind + 1] = { slot = slot.name, name = g.name, itemLevel = g.itemLevel, gap = gap, quality = quality }
			else
				fine = fine + 1
			end
		end
	end

	for _, name in ipairs(empty) do
		add("bad", ("%s: empty"):format(name))
	end
	table.sort(behind, function(a, b)
		if a.gap ~= b.gap then
			return a.gap > b.gap
		end
		return a.slot < b.slot
	end)
	for _, b in ipairs(behind) do
		local note = b.quality and (", " .. b.quality .. " quality") or ""
		add("warn", ("%s: %s (item level %d%s), %d behind"):format(b.slot, b.name or "item", b.itemLevel, note, math.max(b.gap, 0)))
	end
	if #empty + #behind == 0 then
		add("good", "Nothing stands out: every slot is close to your level.")
	end
	if fine > 0 then
		add("good", ("%d slot%s fine for level %d (item level %d or better)."):format(fine, fine == 1 and " is" or "s are", level, target - ns.Data.ilvlBehind + 1))
	end
	if #rare > 0 then
		add("info", "Empty, but normal at this level: " .. table.concat(rare, ", ") .. ".")
	end
	if #unknown > 0 then
		add("info", "Unresolved (item details not loaded yet, try again): " .. table.concat(unknown, ", ") .. ".")
	end
	return out
end
