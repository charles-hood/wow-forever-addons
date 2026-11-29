-- LevelAdvisor/Advice/Quests.lua
-- Triage of the quest log: turn in, do now, hard, later, drop. Pure: reads
-- only the snapshot. This is advice from the log and the level; it knows
-- nothing about quests you have not picked up.
--
-- Difficulty is the client's own 0 to 4 scale (confirmed in game 2026-11-28
-- at level 20: quests of level 10 to 12 gave 0, 15 to 17 gave 1, 18 to 22
-- gave 2, 23 to 24 gave 3, 25 and up gave 4). When the client does not
-- answer, the same bands are applied to the level difference.

local _, ns = ...

local LIST = 8 -- titles listed per group before "and N more"

local function difficulty(q, level)
	if q.trivial then
		return 0
	end
	if type(q.relative) == "number" then
		return q.relative
	end
	if type(q.level) ~= "number" then
		return 2
	end
	local delta = q.level - level
	if delta <= -8 then
		return 0
	elseif delta <= -3 then
		return 1
	elseif delta <= 2 then
		return 2
	elseif delta <= 4 then
		return 3
	end
	return 4
end

local function titles(list, withLevel)
	local parts = {}
	for i = 1, math.min(#list, LIST) do
		local q = list[i]
		parts[#parts + 1] = withLevel and ("%s (%s)"):format(q.title, tostring(q.level or "?")) or q.title
	end
	if #list > LIST then
		parts[#parts + 1] = ("and %d more"):format(#list - LIST)
	end
	return table.concat(parts, ", ")
end

function ns.Advice.quests(snap)
	local out = { title = "Quest log", lines = {} }
	local function add(tone, text)
		out.lines[#out.lines + 1] = { tone = tone, text = text }
	end
	local level = snap.level
	if type(level) ~= "number" then
		add("info", "Unresolved: " .. (snap.unresolved.level or "level unknown"))
		return out
	end
	if type(snap.quests) ~= "table" or snap.unresolved.quests then
		add("info", "Unresolved: " .. (snap.unresolved.quests or "quest log not readable"))
		return out
	end
	if #snap.quests == 0 then
		add("info", "Your quest log is empty.")
		return out
	end

	local done, drop, hard, later = {}, {}, {}, {}
	local zones, zoneOrder, dungeonOpen = {}, {}, 0
	for _, q in ipairs(snap.quests) do
		local d = difficulty(q, level)
		if q.complete then
			done[#done + 1] = q
		elseif d == 0 then
			drop[#drop + 1] = q
		elseif ns.dungeonFor(q.zone, snap.dungeons) or q.tag == "Dungeon" or q.tag == "Raid" then
			dungeonOpen = dungeonOpen + 1 -- the dungeon section speaks for these
		elseif d >= 4 then
			later[#later + 1] = q
		elseif d == 3 then
			hard[#hard + 1] = q
		else
			local name = q.zone or "Other"
			local z = zones[name]
			if not z then
				z = { name = name, count = 0, group = 0 }
				zones[name] = z
				zoneOrder[#zoneOrder + 1] = z
			end
			z.count = z.count + 1
			if type(q.level) == "number" then
				z.min = math.min(z.min or q.level, q.level)
				z.max = math.max(z.max or q.level, q.level)
			end
			if type(q.group) == "number" and q.group > 1 then
				z.group = z.group + 1
			end
		end
	end

	if #done > 0 then
		add("good", ("Turn in (%d): %s."):format(#done, titles(done)))
	end
	if #zoneOrder > 0 then
		table.sort(zoneOrder, function(a, b)
			if a.count ~= b.count then
				return a.count > b.count
			end
			return a.name < b.name
		end)
		add("head", "Do now, by zone:")
		for _, z in ipairs(zoneOrder) do
			local range = z.min and (z.min == z.max and (", level %d"):format(z.min) or (", levels %d to %d"):format(z.min, z.max)) or ""
			local group = z.group > 0 and (", %d need a group"):format(z.group) or ""
			add(z.name == snap.zone and "good" or "info", ("  %s: %d%s%s"):format(z.name, z.count, range, group))
		end
	end
	local byLevel = function(a, b)
		if (a.level or 0) ~= (b.level or 0) then
			return (a.level or 0) < (b.level or 0)
		end
		return a.title < b.title
	end
	if #hard > 0 then
		table.sort(hard, byLevel)
		add("warn", ("Hard at level %d (%d): %s."):format(level, #hard, titles(hard, true)))
	end
	if #later > 0 then
		table.sort(later, byLevel)
		add("info", ("For later (%d): %s."):format(#later, titles(later, true)))
	end
	if #drop > 0 then
		add("warn", ("Trivial now, drop or finish for completion only (%d): %s."):format(#drop, titles(drop)))
	end
	if dungeonOpen > 0 then
		add("info", ("%d dungeon quest%s: see Dungeons."):format(dungeonOpen, dungeonOpen == 1 and "" or "s"))
	end
	if #done + #zoneOrder + #hard + #later + #drop + dungeonOpen == 0 then
		add("info", "Nothing to say about this log.")
	end
	return out
end
