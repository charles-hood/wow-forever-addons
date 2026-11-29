-- LevelAdvisor/Advice/Gathering.lua
-- Where to gather: which herb and ore nodes still raise the character's
-- skill, in zones that fit the character's level. Pure: reads only the
-- snapshot and ns.Data. The shipped node table is unverified on Forever;
-- what the character has really gathered (snap.gathered) overrides it.

local _, ns = ...

local SHOW = 4       -- nodes listed per profession
local ZONES = 4      -- zones listed per node

-- the node rows for a profession: shipped rows merged with observations
local function nodesFor(skillLine, gathered)
	local rows, byName = {}, {}
	for _, row in ipairs(ns.Data.nodes[skillLine] or {}) do
		local r = { name = row[1], req = row[2], zones = {}, seen = false }
		for _, z in ipairs(row[3]) do
			r.zones[z] = true
		end
		rows[#rows + 1] = r
		byName[r.name] = r
	end
	for name, obs in pairs(gathered or {}) do
		if obs.prof == skillLine then
			local r = byName[name]
			if not r then
				r = { name = name, zones = {}, new = true }
				rows[#rows + 1] = r
				byName[name] = r
			end
			r.seen = true
			r.upAt = obs.upAt
			if type(obs.requires) == "number" then
				r.req = obs.requires -- the client said so
			elseif type(obs.minSkill) == "number" and (type(r.req) ~= "number" or obs.minSkill < r.req) then
				r.req = obs.minSkill -- gathered below the listed requirement
			end
			r.observed = r.observed or {}
			for zone in pairs(obs.zones or {}) do
				r.zones[zone] = true
				r.observed[zone] = true
			end
		end
	end
	return rows
end

local function colour(row, skill)
	local bands = ns.Data.skillBands
	if type(row.req) ~= "number" or skill < row.req then
		return nil
	end
	local past = skill - row.req
	if past < bands.orange then
		return "orange", "almost always"
	elseif past < bands.yellow then
		return "yellow", "usually"
	elseif past < bands.green then
		return "green", "now and then"
	end
	return "grey", "never"
end

function ns.Advice.gathering(snap)
	local profs = {}
	for _, p in ipairs(snap.professions or {}) do
		if ns.Data.nodes[p.skillLine] and type(p.skill) == "number" then
			profs[#profs + 1] = p
		end
	end
	if #profs == 0 then
		return nil -- nothing to gather: no section
	end
	local out = { title = "Where to gather", lines = {} }
	local function add(tone, text)
		out.lines[#out.lines + 1] = { tone = tone, text = text }
	end
	local level = snap.level

	-- zones that fit the level and the faction, by name
	local fits, known, continent = {}, {}, {}
	for _, z in ipairs(snap.zones or {}) do
		known[z.name] = true
		continent[z.name] = z.continent
		local side = ns.Data.zoneSide[z.name]
		if type(level) == "number" and level >= z.min and level <= z.max and not (side and snap.faction and side ~= snap.faction) then
			fits[z.name] = true
		end
	end
	-- the zone you are in first, then your continent, then by name
	local here = continent[snap.zone or ""]
	local function nearer(a, b)
		if (a == snap.zone) ~= (b == snap.zone) then
			return a == snap.zone
		end
		local na, nb = here ~= nil and continent[a] == here, here ~= nil and continent[b] == here
		if na ~= nb then
			return na
		end
		return a < b
	end
	local function places(row)
		local list = {}
		for zone in pairs(row.zones) do
			-- a zone the client's list does not name is kept only when the
			-- character has really gathered the node there
			if fits[zone] or (not known[zone] and row.observed and row.observed[zone]) then
				list[#list + 1] = zone
			end
		end
		table.sort(list, nearer)
		return list
	end
	local function placeText(list)
		if #list == 0 then
			return "no zone at your level"
		end
		local shown = {}
		for i = 1, math.min(#list, ZONES) do
			shown[i] = list[i]
		end
		if #list > ZONES then
			shown[#shown + 1] = ("%d more"):format(#list - ZONES)
		end
		return table.concat(shown, ", ")
	end

	local score = {} -- zone -> { points, nodes }
	for _, p in ipairs(profs) do
		add("head", ("%s %d of %d"):format(p.name or ns.Data.gatherNames[p.skillLine], p.skill, p.max or 0))
		for _, rank in ipairs(ns.Data.professionRanks) do
			if p.max == rank.cap then
				if p.skill >= rank.cap then
					add("bad", ("  Capped: train %s at a trainer or no gather will raise it."):format(rank.next))
				elseif p.skill >= rank.trainAt then
					add("warn", ("  Train %s at a trainer before you reach %d."):format(rank.next, rank.cap))
				end
			end
		end

		local rows = nodesFor(p.skillLine, snap.gathered)
		local useful, greens, nextRow = {}, {}, nil
		for _, row in ipairs(rows) do
			local c, how = colour(row, p.skill)
			row.colour, row.how = c, how
			if c == "orange" or c == "yellow" then
				useful[#useful + 1] = row
			elseif c == "green" then
				greens[#greens + 1] = row
			elseif c == nil and type(row.req) == "number" and (not nextRow or row.req < nextRow.req) then
				nextRow = row
			end
		end
		local byReq = function(a, b)
			if a.req ~= b.req then
				return a.req > b.req
			end
			return a.name < b.name
		end
		table.sort(useful, byReq)
		table.sort(greens, byReq)
		if #useful < 2 then
			for _, row in ipairs(greens) do
				useful[#useful + 1] = row
			end
		end
		if #useful == 0 then
			add("info", "  Nothing known raises it at this skill.")
		end
		for i = 1, math.min(#useful, SHOW) do
			local row = useful[i]
			local list = places(row)
			local tag = row.seen and ", seen" or ""
			add(row.colour == "green" and "info" or "good", ("  %s (needs %d, %s%s): %s"):format(row.name, row.req, row.how, tag, placeText(list)))
			local points = row.colour == "orange" and 3 or (row.colour == "yellow" and 2 or 1)
			for _, zone in ipairs(list) do
				local s = score[zone]
				if not s then
					s = { zone = zone, points = 0, nodes = {} }
					score[zone] = s
				end
				s.points = s.points + points
				s.nodes[#s.nodes + 1] = row.name
			end
		end
		if nextRow then
			add("info", ("  Next at %d: %s (%s)"):format(nextRow.req, nextRow.name, placeText(places(nextRow))))
		end
	end

	-- the zones that serve the most of it at once
	local ranked = {}
	for _, s in pairs(score) do
		ranked[#ranked + 1] = s
	end
	table.sort(ranked, function(a, b)
		if a.points ~= b.points then
			return a.points > b.points
		end
		return nearer(a.zone, b.zone)
	end)
	if #ranked > 0 then
		add("head", "Best zones for it now:")
		for i = 1, math.min(#ranked, 3) do
			table.sort(ranked[i].nodes)
			add(ranked[i].zone == snap.zone and "good" or "info", ("  %s: %s"):format(ranked[i].zone, table.concat(ranked[i].nodes, ", ")))
		end
	end
	add("info", "Node skills and zones are Classic Era values, unchecked on Forever; your own gathers correct them (marked seen).")
	return out
end

ns.Advice.gatherNodes = nodesFor -- for the tests
