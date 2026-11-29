-- LevelAdvisor/Advice/Talents.lua
-- Which talent point to spend next, from the class's build file
-- (Builds/<CLASS>.lua supplies the order; this evaluator is the same for
-- every class). Pure: reads only the snapshot and ns.Data.

local _, ns = ...

local PREVIEW = 3 -- how many later picks to show

-- runs of { talent, points } become one step per point, with the level it
-- is due at and the rank it brings the talent to within this list
local function expand(runs, level, perLevel, steps, counts)
	for _, run in ipairs(runs) do
		for _ = 1, run[2] do
			counts[run[1]] = (counts[run[1]] or 0) + 1
			steps[#steps + 1] = { talent = run[1], rank = counts[run[1]], level = level }
			if perLevel then
				level = level + 1
			end
		end
	end
	return level
end

-- The ordered steps for the stage the character is in, and the stage name.
local function plan(build, hasMarker)
	local steps, counts = {}, {}
	if hasMarker and build.respec then
		expand(build.respec, build.respecLevel, false, steps, counts)
		expand(build.late, build.respecLevel + 1, true, steps, counts)
		return steps, counts, "late"
	end
	expand(build.early, build.firstLevel, true, steps, counts)
	return steps, counts, "early"
end

function ns.Advice.talents(snap)
	local out = { title = "Next talent point", lines = {} }
	local function add(tone, text)
		out.lines[#out.lines + 1] = { tone = tone, text = text }
	end
	local level = snap.level
	if type(level) ~= "number" then
		add("info", "Unresolved: " .. (snap.unresolved.level or "level unknown"))
		return out
	end
	local build = ns.Data.builds and ns.Data.builds[snap.classFile or ""]
	if not build then
		add("info", ("No build for %s yet."):format(snap.className or "this class"))
		return out
	end
	out.title = "Next talent point (" .. build.name .. ")"
	local talents = snap.talents
	if type(talents) ~= "table" or type(talents.byName) ~= "table" or next(talents.byName) == nil then
		add("info", "Unresolved: " .. (snap.unresolved.talents or "talents not readable"))
		return out
	end
	local byName = talents.byName
	local function rankOf(name)
		local t = byName[name]
		return t and t.rank or 0
	end

	local hasMarker = build.respecMarker ~= nil and rankOf(build.respecMarker) > 0
	local steps, targets, stage = plan(build, hasMarker)

	-- a name in the build that the client's tree does not have, or more
	-- points than the client allows in a talent: the build does not fit
	-- this client, so no advice is given from it
	local stale = {}
	for name, points in pairs(targets) do
		local t = byName[name]
		if t == nil then
			stale[#stale + 1] = name
		elseif type(t.max) == "number" and points > t.max then
			stale[#stale + 1] = ("%s (build wants %d, the tree allows %d)"):format(name, points, t.max)
		end
	end
	if #stale > 0 then
		table.sort(stale)
		add("bad", "Build out of date: not in the talent tree: " .. table.concat(stale, ", ") .. ".")
		if build.source then
			add("info", "Source: " .. build.source .. ".")
		end
		return out
	end

	-- below the first talent level the build has still been checked against
	-- the tree above, so a low character of any class validates its build
	if level < build.firstLevel then
		add("info", ("Talents start at level %d. First point: %s."):format(build.firstLevel, steps[1] and steps[1].talent or "?"))
		if build.source then
			add("info", "Source: " .. build.source .. ".")
		end
		return out
	end

	if stage == "early" and build.respecLevel and level >= build.respecLevel then
		add("warn", ("Respec at a class trainer: %s."):format(build.respecSummary))
		local parts = {}
		for _, run in ipairs(build.respec) do
			parts[#parts + 1] = ("%s %d"):format(run[1], run[2])
		end
		add("info", "In this order: " .. table.concat(parts, ", ") .. ".")
		add("info", "Lay it out in the talent window before paying; the order above passes the tier gates.")
		return out
	end

	-- steps not yet taken, in order
	local have, todo = {}, {}
	for _, step in ipairs(steps) do
		have[step.talent] = have[step.talent] or rankOf(step.talent)
		if step.rank > have[step.talent] then
			todo[#todo + 1] = step
		end
	end
	local function label(step)
		local t = byName[step.talent]
		return ("%s (to %d/%d)"):format(step.talent, step.rank, t.max or step.rank)
	end

	-- Points to spend. GetNumUnspentTalents() answered 0 on a level 21
	-- character holding an unspent point (seen in game 2026-11-28), so the
	-- count is worked out: one point per level from the first talent level,
	-- less the ranks already bought. The client's number is used only when
	-- it is larger.
	local spent = 0
	for _, t in pairs(byName) do
		spent = spent + (type(t.rank) == "number" and t.rank or 0)
	end
	local earned = level - build.firstLevel + 1
	local unspent = math.max(earned - spent, type(talents.unspent) == "number" and talents.unspent or 0, 0)
	local shown = 0
	if #todo == 0 then
		if (build.publishedTo or 60) < 60 and not build.respecLevel then
			add("info", ("This route is published to level %d only; nothing to recommend past it yet."):format(build.publishedTo))
		else
			add("good", "The build is complete.")
		end
	elseif unspent > 0 then
		for i = 1, math.min(unspent, #todo) do
			local step = todo[i]
			local ahead = step.level > level and " (ahead of the build's schedule)" or ""
			add("warn", ("Spend now: %s%s"):format(label(step), ahead))
			shown = i
		end
		local first = byName[todo[1].talent]
		if first.canBuy == false then
			add("bad", "The client says that talent cannot be bought yet; check the talent window.")
		end
	else
		add("good", "No points to spend.")
		local step = todo[1]
		if step.level <= level then
			-- every point is spent, some of them off the build's order
			add("info", ("Next on the build when you have a point: %s"):format(label(step)))
		else
			add("info", ("At level %d: %s"):format(step.level, label(step)))
		end
		shown = 1
	end
	local desc = todo[1] and byName[todo[1].talent].desc
	if type(desc) == "string" and desc ~= "" then
		add("info", "  " .. desc)
	end
	if #todo > shown then
		local parts = {}
		for i = shown + 1, math.min(shown + PREVIEW, #todo) do
			parts[#parts + 1] = ("%d %s"):format(todo[i].level, todo[i].talent)
		end
		add("info", "Then: " .. table.concat(parts, ", ") .. ".")
	end
	if stage == "early" and build.respecLevel then
		add("info", ("At level %d: respec, %s."):format(build.respecLevel, build.respecSummary))
	end
	for _, note in ipairs(build.notes or {}) do
		if level >= note.from and level <= note.to then
			add("info", note.text)
		end
	end
	if build.source then
		add("info", "Source: " .. build.source .. ".")
	end

	-- points sitting outside this stage of the build
	local off = {}
	for name, t in pairs(byName) do
		local extra = (t.rank or 0) - (targets[name] or 0)
		if extra > 0 then
			off[#off + 1] = ("%s %d"):format(name, extra)
		end
	end
	if #off > 0 then
		table.sort(off)
		add("info", "Off the build: " .. table.concat(off, ", ") .. ".")
	end
	return out
end

ns.Advice.talentPlan = plan -- for the tests
