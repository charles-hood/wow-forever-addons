-- LevelAdvisor/Advice/Zones.lua
-- Which zones fit the character's level. Pure: reads only the snapshot and
-- ns.Data. Returns { title = ..., lines = { { tone = ..., text = ... } } }.
-- Tones: "good", "warn", "bad", "info", "head".

local _, ns = ...

-- The client's ranges are wide (Redridge is 13 to 30), so where the level
-- falls inside the range matters more than whether it does.
local EARLY, LATE = 0.25, 0.7
local SOON = 3 -- zones opening within this many levels are mentioned

local function position(zone, level)
	if zone.max <= zone.min then
		return 0.5
	end
	return (level - zone.min) / (zone.max - zone.min)
end

local function band(zone, level)
	if level > zone.max then
		return "past"
	elseif level < zone.min then
		return "ahead"
	end
	local p = position(zone, level)
	if p < EARLY then
		return "early"
	elseif p > LATE then
		return "late"
	end
	return "prime"
end

local function describe(zone)
	local where = ns.Data.continents[zone.continent]
	return ("%s (%d to %d%s)"):format(zone.name, zone.min, zone.max, where and (", " .. where) or "")
end

local VERDICT = {
	prime = { "good", "a good fit for your level" },
	early = { "warn", "on the hard side: most of it is above you" },
	late = { "warn", "nearly outleveled: finish what is worth finishing" },
	past = { "bad", "outleveled: move on" },
	ahead = { "bad", "too high for now" },
}

function ns.Advice.zones(snap)
	local out = { title = "Where to quest", lines = {} }
	local function add(tone, text)
		out.lines[#out.lines + 1] = { tone = tone, text = text }
	end
	local level = snap.level
	if type(level) ~= "number" then
		add("info", "Unresolved: " .. (snap.unresolved.level or "level unknown"))
		return out
	end
	if type(snap.zones) ~= "table" or #snap.zones == 0 then
		add("info", "Unresolved: " .. (snap.unresolved.zones or "no zone data"))
		return out
	end

	local side = snap.faction
	local groups = { prime = {}, early = {}, late = {}, soon = {} }
	local hidden = 0
	local here
	for _, zone in ipairs(snap.zones) do
		if zone.name == snap.zone then
			here = zone
		end
		local zoneSide = ns.Data.zoneSide[zone.name]
		if zoneSide and side and zoneSide ~= side then
			if level >= zone.min and level <= zone.max then
				hidden = hidden + 1
			end
		else
			local b = band(zone, level)
			if groups[b] then
				groups[b][#groups[b] + 1] = zone
			elseif b == "ahead" and zone.min - level <= SOON then
				groups.soon[#groups.soon + 1] = zone
			end
		end
	end

	if here then
		local v = VERDICT[band(here, level)]
		add(v[1], ("You are in %s: %s."):format(describe(here), v[2]))
	elseif snap.zone then
		add("info", ("You are in %s, which has no level range (a city or an instance)."):format(snap.zone))
	end

	-- closest to the middle of its range first
	local function byFit(a, b)
		local da, db = math.abs(position(a, level) - 0.45), math.abs(position(b, level) - 0.45)
		if da ~= db then
			return da < db
		end
		return a.name < b.name
	end
	local function list(tone, heading, zones)
		if #zones == 0 then
			return
		end
		table.sort(zones, byFit)
		add("head", heading)
		for _, zone in ipairs(zones) do
			add(tone, "  " .. describe(zone))
		end
	end
	list("good", ("Best at level %d:"):format(level), groups.prime)
	list("warn", "Finish up (mostly below you):", groups.late)
	list("info", "Growing into (mostly above you):", groups.early)
	table.sort(groups.soon, function(a, b)
		if a.min ~= b.min then
			return a.min < b.min
		end
		return a.name < b.name
	end)
	if #groups.soon > 0 then
		add("head", "Opening soon:")
		for _, zone in ipairs(groups.soon) do
			add("info", ("  %s at level %d"):format(describe(zone), zone.min))
		end
	end
	if #groups.prime + #groups.late + #groups.early == 0 then
		add("info", "No zone lists your level.")
	end
	if hidden > 0 then
		add("info", ("(%d zone%s of the other faction left out.)"):format(hidden, hidden == 1 and "" or "s"))
	end
	return out
end
