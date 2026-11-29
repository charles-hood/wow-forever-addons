-- LevelAdvisor/Core.lua
-- Leveling advice for whoever is logged in. Three layers:
--   Snapshot.lua   the only code that reads the client; one table of plain scalars
--   Advice/*.lua   pure functions: snapshot and data in, advice lines out
--   UI.lua         the window, the slash command, the events
-- This file holds the shared helpers and the saved settings.

local ADDON, ns = ...

ns.name = ADDON
ns.Data = {}
ns.Advice = {}
ns.SECTIONS = { "talents", "zones", "dungeons", "quests", "gathering", "gear" } -- display order; each is a key in ns.Advice

local issecret = _G.issecretvalue or function() return false end
local issecrettable = _G.issecrettable or function() return false end
ns.issecret = issecret

-- First return of fn(...), or nil when the call fails or the value is secret.
function ns.one(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local ok, r = pcall(fn, ...)
	if not ok or issecret(r) then
		return nil
	end
	return r
end

local function collect(ok, ...)
	if not ok then
		return nil
	end
	local out = { n = select("#", ...) }
	for i = 1, out.n do
		local v = (select(i, ...))
		if not issecret(v) then
			out[i] = v
		end
	end
	return out
end

-- Every return of fn(...) as a table with n (returns can hold nils in the
-- middle), secrets dropped; nil when the call fails.
function ns.all(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	return collect(pcall(fn, ...))
end

-- One field of a table the client returned, as a plain scalar or nil.
function ns.field(tbl, key)
	if type(tbl) ~= "table" or issecrettable(tbl) then
		return nil
	end
	local ok, v = pcall(function() return tbl[key] end)
	if not ok or issecret(v) then
		return nil
	end
	local t = type(v)
	if t == "number" or t == "string" or t == "boolean" then
		return v
	end
	return nil
end

function ns.say(msg)
	print("|cff33ff99LA|r: " .. tostring(msg))
end

-- Everything the addon concludes is also written to ForeverProbe's log when
-- that addon is loaded, so a session can be checked from disk afterwards.
function ns.record(fmt, ...)
	local fp = _G.ForeverProbe
	if fp and type(fp.debug) == "function" then
		pcall(fp.debug, "LA", fmt, ...)
	end
end

local DEFAULTS = {
	pos = nil,    -- { point, x, y }
	tab = nil,    -- the window tab last shown
	gather = nil, -- what the character has gathered; see Gather.lua
}

function ns.initDb()
	if type(_G.LevelAdvisorDB) ~= "table" then
		_G.LevelAdvisorDB = {}
	end
	local db = _G.LevelAdvisorDB
	for k, v in pairs(DEFAULTS) do
		if db[k] == nil then
			db[k] = v
		end
	end
	ns.db = db
	return db
end
