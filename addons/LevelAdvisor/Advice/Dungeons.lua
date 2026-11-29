-- LevelAdvisor/Advice/Dungeons.lua
-- Which dungeons fit the character's level, and which of them the quest log
-- has quests for. Pure: reads only the snapshot and ns.Data.
-- Ranges are the group finder's suggested levels (confirmed in game
-- 2026-11-28: Deadmines 17 to 26, Shadowfang Keep 20 to 30).

local _, ns = ...

local EARLY, LATE = 0.25, 0.75
local SOON = 4 -- dungeons opening within this many levels are mentioned

local function key(name)
	local k = string.lower(name or "")
	k = k:gsub("^the ", "")
	return k
end

-- The dungeon a quest log header belongs to, or nil. Headers say "The
-- Deadmines" where the group finder says "Deadmines", and a dungeon with
-- wings ("Scarlet Monastery - Graveyard") has one header for all of them.
function ns.dungeonFor(header, dungeons)
	if type(header) ~= "string" then
		return nil
	end
	local h = key(header)
	for _, d in ipairs(dungeons or {}) do
		local k = key(d.name)
		if k == h or k:sub(1, #h + 3) == h .. " - " then
			return d
		end
	end
	return nil
end

-- Where the entrance is, and a warning when that zone belongs to the other
-- faction (a long or dangerous trip).
local function place(d, faction)
	local k = key(d.name):gsub(" %- .*$", ""):gsub(" %(.*$", "")
	local zone = ns.Data.dungeonZone and ns.Data.dungeonZone[k]
	if not zone then
		return nil
	end
	local side = ns.Data.zoneSide[zone]
	if side and faction and side ~= faction then
		return zone .. ", " .. side .. " territory"
	end
	return zone
end

local function describe(d, faction)
	local where = place(d, faction)
	return ("%s (%d to %d%s)"):format(d.name, d.min, d.max, where and (", " .. where) or "")
end

local function fit(d, level)
	if level > d.max then
		return "past", "outleveled"
	elseif level < d.min then
		return "ahead", "too high for now"
	end
	local p = d.max > d.min and (level - d.min) / (d.max - d.min) or 0.5
	if p < EARLY then
		return "early", "on the hard side"
	elseif p > LATE then
		return "late", "nearly outleveled"
	end
	return "prime", "a good fit"
end

function ns.Advice.dungeons(snap)
	local out = { title = "Dungeons", lines = {} }
	local function add(tone, text)
		out.lines[#out.lines + 1] = { tone = tone, text = text }
	end
	local level = snap.level
	if type(level) ~= "number" then
		add("info", "Unresolved: " .. (snap.unresolved.level or "level unknown"))
		return out
	end
	local dungeons = snap.dungeons
	if type(dungeons) ~= "table" or #dungeons == 0 then
		add("info", "Unresolved: " .. (snap.unresolved.zones or "no dungeon data"))
		return out
	end

	-- open quests in the log, counted per dungeon
	local held = {}
	for _, q in ipairs(snap.quests or {}) do
		local d = ns.dungeonFor(q.zone, dungeons)
		if d and not q.complete then
			held[d.name] = (held[d.name] or 0) + 1
		end
	end
	local function quests(d)
		local n = held[d.name]
		if not n then
			return ""
		end
		return (", %d quest%s in your log"):format(n, n == 1 and "" or "s")
	end

	local now, soon, later = {}, {}, {}
	for _, d in ipairs(dungeons) do
		local band, words = fit(d, level)
		if band == "prime" or band == "early" or band == "late" then
			now[#now + 1] = { d = d, band = band, words = words }
		elseif band == "ahead" and d.min - level <= SOON then
			soon[#soon + 1] = d
		elseif band == "ahead" and held[d.name] then
			later[#later + 1] = d
		end
	end
	local order = { prime = 1, late = 2, early = 3 }
	table.sort(now, function(a, b)
		local qa, qb = held[a.d.name] or 0, held[b.d.name] or 0
		if qa ~= qb then
			return qa > qb
		end
		if order[a.band] ~= order[b.band] then
			return order[a.band] < order[b.band]
		end
		return a.d.name < b.d.name
	end)
	local tones = { prime = "good", late = "warn", early = "info" }
	if #now == 0 then
		add("info", "No dungeon lists your level.")
	else
		add("head", ("In range at level %d:"):format(level))
		for _, e in ipairs(now) do
			add(tones[e.band], ("  %s: %s%s"):format(describe(e.d, snap.faction), e.words, quests(e.d)))
		end
	end
	local function byMin(a, b)
		if a.min ~= b.min then
			return a.min < b.min
		end
		return a.name < b.name
	end
	if #soon > 0 then
		table.sort(soon, byMin)
		add("head", "Opening soon:")
		for _, d in ipairs(soon) do
			add("info", ("  %s at level %d%s"):format(describe(d, snap.faction), d.min, quests(d)))
		end
	end
	table.sort(later, byMin)
	for _, d in ipairs(later) do
		add("info", ("You hold %d quest%s for %s: too high for now."):format(held[d.name], held[d.name] == 1 and "" or "s", describe(d, snap.faction)))
	end
	return out
end
