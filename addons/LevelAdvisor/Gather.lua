-- LevelAdvisor/Gather.lua
-- Records what the character really gathers, so the node table in
-- Data/Nodes.lua (Classic Era values, unverified on Forever) is corrected and
-- extended by play. Observation only: nothing here changes the shipped table.
--
-- Three things are learned per node name:
--   * it was gathered at skill S, so it needs S or less
--   * a gather at skill S raised the skill, so it still gives skill at S
--   * the client refused it with "Requires <profession> N", so it needs N
-- plus the zones it was seen in and the last 50 gathers with map position.
--
-- The store functions (record, requirement, skillUp) take the saved table and
-- plain values, so they are tested without events. The listeners below only
-- capture what must be read at event time.
--
-- Confirmed in game 2026-11-28 (build 71139, Redridge): UNIT_SPELLCAST_SENT's
-- second argument is the node's name ("Copper Vein", "Earthroot",
-- "Mageroyal"); the gathering spells are named "Mining" and "Herb
-- Gathering"; the skill has risen two seconds after the cast; a vein takes
-- several strikes, each its own cast at the same map position.
-- Theoretical still: the wording of the "Requires <profession> N" error.

local ADDON, ns = ...

local Gather = {}
ns.Gather = Gather

local RECENT = 50
local SENT_TTL = 12   -- seconds a sent gather waits for its success
local SKILL_WAIT = 2  -- seconds after a gather before reading the new skill
-- Two casts on the same node name this close together, in map fractions and
-- seconds, are strikes on one vein. Seen in game 2026-11-28: the player
-- shifts a little between strikes (0.1369, 0.6267 then 0.1360, 0.6263).
local SAME_SPOT = 0.01
local SAME_SPOT_SECONDS = 120

-- gathering spell name -> skill line
local SPELLS = { ["Mining"] = 186, ["Herb Gathering"] = 182, ["Herbalism"] = 182 }

local function store(db)
	if type(db.gather) ~= "table" then
		db.gather = {}
	end
	if type(db.gather.nodes) ~= "table" then
		db.gather.nodes = {}
	end
	if type(db.gather.recent) ~= "table" then
		db.gather.recent = {}
	end
	return db.gather
end

local function nodeRow(db, name, skillLine)
	local g = store(db)
	local n = g.nodes[name]
	if type(n) ~= "table" then
		n = { prof = skillLine, count = 0, zones = {} }
		g.nodes[name] = n
	end
	if type(n.zones) ~= "table" then
		n.zones = {}
	end
	return n
end

-- A successful gather. obs: node, prof (skill line), skill, zone, mapID, x, y, at.
function Gather.record(db, obs)
	if type(obs.node) ~= "string" or obs.node == "" or type(obs.prof) ~= "number" then
		return nil
	end
	local n = nodeRow(db, obs.node, obs.prof)
	if type(obs.skill) == "number" and (type(n.minSkill) ~= "number" or obs.skill < n.minSkill) then
		n.minSkill = obs.skill
	end
	-- a second strike on the same vein is the same node, not a new one
	local recentList = store(db).recent
	local last = recentList[#recentList]
	if last and last.node == obs.node and type(obs.x) == "number" and type(obs.y) == "number"
		and type(last.x) == "number" and type(last.y) == "number"
		and math.abs(last.x - obs.x) < SAME_SPOT and math.abs(last.y - obs.y) < SAME_SPOT
		and (type(obs.at) ~= "number" or type(last.at) ~= "number" or obs.at - last.at < SAME_SPOT_SECONDS) then
		n.strikes = (n.strikes or 0) + 1
		return n
	end
	n.count = (n.count or 0) + 1
	if type(obs.zone) == "string" then
		n.zones[obs.zone] = (n.zones[obs.zone] or 0) + 1
	end
	local recent = store(db).recent
	recent[#recent + 1] = { node = obs.node, prof = obs.prof, skill = obs.skill, zone = obs.zone, mapID = obs.mapID, x = obs.x, y = obs.y, at = obs.at }
	while #recent > RECENT do
		table.remove(recent, 1)
	end
	return n
end

-- The gather at skill `skill` raised the skill.
function Gather.skillUp(db, node, skillLine, skill)
	if type(node) ~= "string" or type(skill) ~= "number" then
		return
	end
	local n = nodeRow(db, node, skillLine)
	if type(n.upAt) ~= "number" or skill > n.upAt then
		n.upAt = skill
	end
end

-- The client said the node needs `needs`.
function Gather.requirement(db, node, skillLine, needs)
	if type(node) ~= "string" or node == "" or type(needs) ~= "number" then
		return
	end
	nodeRow(db, node, skillLine).requires = needs
end

-- A plain copy for the snapshot, so the adviser never touches saved data.
function Gather.export(db)
	local out = {}
	local g = type(db) == "table" and db.gather
	for name, n in pairs(type(g) == "table" and type(g.nodes) == "table" and g.nodes or {}) do
		if type(n) == "table" then
			local zones = {}
			for zone, count in pairs(type(n.zones) == "table" and n.zones or {}) do
				zones[zone] = count
			end
			out[name] = { prof = n.prof, count = n.count, minSkill = n.minSkill, upAt = n.upAt, requires = n.requires, zones = zones }
		end
	end
	return out
end

------------------------------------------------------------------------
-- listeners
------------------------------------------------------------------------

local function skillOf(skillLine)
	for _, p in ipairs(ns.Snapshot.professions()) do
		if p.skillLine == skillLine then
			return p.skill
		end
	end
	return nil
end

local function gatherLine(spellID)
	if type(spellID) ~= "number" or ns.issecret(spellID) then
		return nil
	end
	local name = _G.C_Spell and ns.one(_G.C_Spell.GetSpellName, spellID)
	return type(name) == "string" and SPELLS[name] or nil
end

local sent -- the gather in flight: { node, prof, at }

local function onSent(unit, target, _, spellID)
	if unit ~= "player" then
		return
	end
	local prof = gatherLine(spellID)
	if not prof then
		return
	end
	-- the target name can be secret in combat; then the gather is not attributed
	if ns.issecret(target) or type(target) ~= "string" or target == "" then
		sent = nil
		return
	end
	sent = { node = target, prof = prof, at = GetTime() }
end

local function onSucceeded(unit, _, spellID)
	if unit ~= "player" or not sent or not ns.db then
		return
	end
	if gatherLine(spellID) ~= sent.prof or GetTime() - sent.at > SENT_TTL then
		return
	end
	local node, prof = sent.node, sent.prof
	sent = nil
	local where = ns.Snapshot.place()
	local before = skillOf(prof)
	Gather.record(ns.db, { node = node, prof = prof, skill = before, zone = where.zone, mapID = where.mapID, x = where.x, y = where.y, at = (GetServerTime and GetServerTime()) or 0 })
	ns.record("gathered %s (%s) at skill %s in %s", node, ns.Data.gatherNames[prof] or prof, tostring(before), tostring(where.zone))
	-- the skill changes a moment after the cast; compare then
	C_Timer.After(SKILL_WAIT, function()
		local after = skillOf(prof)
		if type(before) == "number" and type(after) == "number" and after > before then
			Gather.skillUp(ns.db, node, prof, before)
			ns.record("%s gave a skill point at %s", node, before)
		end
	end)
end

-- "Requires Mining 65": the node's name is whatever the tooltip shows
local function onError(_, message)
	if ns.issecret(message) or type(message) ~= "string" or not ns.db then
		return
	end
	for skillLine, profName in pairs(ns.Data.gatherNames) do
		local needs = message:match("Requires " .. profName .. " (%d+)")
		if needs then
			local line = _G.GameTooltipTextLeft1
			local node = line and ns.one(line.GetText, line)
			if type(node) == "string" and node ~= "" then
				Gather.requirement(ns.db, node, skillLine, tonumber(needs))
				ns.record("%s requires %s %s", node, profName, needs)
			end
			return
		end
	end
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_SUCCEEDED", "UI_ERROR_MESSAGE" }) do
	pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, ...)
	local ok, err
	if event == "UNIT_SPELLCAST_SENT" then
		ok, err = pcall(onSent, ...)
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		ok, err = pcall(onSucceeded, ...)
	else
		ok, err = pcall(onError, ...)
	end
	if not ok then
		ns.record("gather capture failed on %s: %s", event, tostring(err))
	end
end)
Gather.addon = ADDON
