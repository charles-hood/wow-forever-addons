-- ForeverProbe/Level.lua
-- "/fp level": one survey of everything a leveling adviser would read, so we
-- learn which calls answer on the launch build before building on them.
-- Sections: player, zones (C_Map.GetMapLevels for every map), talents (the
-- Classic-shaped C_SpecializationInfo grid and the Retail C_Traits path),
-- professions, gear by slot, dungeons, quest log, minimap tracking.
--
-- Every API name here is Theoretical: taken from the beta API dump (build
-- 70170), not yet seen answering on build 71139. The survey exists to settle
-- that. Only strings, numbers and booleans are stored; a secret value is
-- stored as the string "<secret>".

local _, ns = ...
local probe = ns.probe
local SRC = "LVL"

local MAX_MAPS = 700
local MAX_NODES = 400
local MAX_ACTIVITIES = 400
local MAX_LFG_ID = 3500
local MAX_LFG_HITS = 400
local MAX_QUESTS = 80

-- plain scalar or a marker; never a table, function or secret
local function plain(v)
	if ns.issecret(v) then
		return "<secret>"
	end
	local ok, t = pcall(type, v)
	if not ok then
		return nil
	end
	if t == "number" or t == "string" or t == "boolean" then
		return v
	end
	return nil
end

-- read one field of a table the client returned, without trusting the table
local function field(tbl, key)
	local ok, v = pcall(function() return tbl[key] end)
	if ok then
		return v
	end
	return nil
end

-- copy the named fields of a result table as plain scalars
local function row(tbl, keys)
	local out = {}
	if type(tbl) ~= "table" or ns.issecrettable(tbl) then
		return out
	end
	for _, k in ipairs(keys) do
		out[k] = plain(field(tbl, k))
	end
	return out
end

-- call by dotted path; returns a status word and the packed plain results
-- Returns may hold nils in the middle (GetProfessions does), so the count
-- comes from select("#"), never from the length operator.
local function gather(ok, ...)
	if ok == nil then
		return "missing", {}
	end
	if ok == false then
		return "error: " .. ns.str((...)), {}
	end
	local out = {}
	for i = 1, select("#", ...) do
		out[i] = (select(i, ...))
	end
	return "ok", out
end

local function ask(path, ...)
	return gather(ns.call(path, ...))
end

-- the plain return list of a call, for calls whose signature we do not know
local function returnsOf(path, ...)
	local status, res = ask(path, ...)
	local out = { status = status }
	for i = 1, 14 do
		local v = res[i]
		if v ~= nil then
			local p = plain(v)
			out["r" .. i] = p ~= nil and p or ("<" .. ns.describe(v) .. ">")
		end
	end
	return out
end

------------------------------------------------------------------------
-- sections
------------------------------------------------------------------------

local function surveyPlayer()
	local p = {}
	p.level = returnsOf("UnitLevel", "player").r1
	p.maxLevel = returnsOf("GetMaxPlayerLevel").r1
	local class = returnsOf("UnitClass", "player")
	p.class, p.classFile = class.r1, class.r2
	local race = returnsOf("UnitRace", "player")
	p.race, p.raceFile = race.r1, race.r2
	p.faction = returnsOf("UnitFactionGroup", "player").r1
	p.xp = returnsOf("UnitXP", "player").r1
	p.xpMax = returnsOf("UnitXPMax", "player").r1
	p.rested = returnsOf("GetXPExhaustion").r1
	p.zone = returnsOf("GetZoneText").r1
	p.realZone = returnsOf("GetRealZoneText").r1
	p.subZone = returnsOf("GetSubZoneText").r1
	local map = returnsOf("C_Map.GetBestMapForUnit", "player")
	p.mapStatus, p.mapID = map.status, map.r1
	p.gameMode = returnsOf("C_GameRules.GetCurrentGameModeRecordID").r1

	-- position matters for the gathering log: is it plain, secret or nil?
	if type(p.mapID) == "number" then
		local status, res = ask("C_Map.GetPlayerMapPosition", p.mapID, "player")
		p.positionStatus = status
		local pos = res[1]
		if pos ~= nil then
			local okXY, x, y = pcall(function() return pos:GetXY() end)
			if okXY then
				p.x, p.y = plain(x), plain(y)
			else
				p.positionStatus = "GetXY error: " .. ns.str(x)
			end
		elseif status == "ok" then
			p.positionStatus = "ok: nil"
		end
	end
	return p
end

local MAP_KEYS = { "mapID", "name", "mapType", "parentMapID", "flags" }

local function surveyZones(mapID)
	local z = { maps = {}, entrances = {} }
	if type(mapID) ~= "number" then
		z.status = "no player map"
		return z
	end
	-- climb to the top of the map tree
	local top, hops = mapID, 0
	while hops < 10 do
		local status, res = ask("C_Map.GetMapInfo", top)
		if status ~= "ok" then
			z.status = "GetMapInfo " .. status
			return z
		end
		local parent = plain(field(res[1], "parentMapID"))
		if type(parent) ~= "number" or parent == 0 then
			break
		end
		top = parent
		hops = hops + 1
	end
	z.topMapID = top
	local status, res = ask("C_Map.GetMapChildrenInfo", top, nil, true)
	z.status = status
	local children = res[1]
	if type(children) ~= "table" then
		return z
	end
	local withLevels = 0
	for i, info in ipairs(children) do
		if i > MAX_MAPS then
			z.truncated = true
			break
		end
		local m = row(info, MAP_KEYS)
		if type(m.mapID) == "number" then
			local lv = returnsOf("C_Map.GetMapLevels", m.mapID)
			m.levelStatus = lv.status ~= "ok" and lv.status or nil
			m.min, m.max, m.petMin, m.petMax = lv.r1, lv.r2, lv.r3, lv.r4
			if type(m.min) == "number" and m.min > 0 then
				withLevels = withLevels + 1
			end
			-- where the dungeon entrances are: Theoretical, in the API dump only
			local okE, eres = ask("C_EncounterJournal.GetDungeonEntrancesForMap", m.mapID)
			z.entranceStatus = z.entranceStatus or okE
			if type(eres[1]) == "table" then
				for _, e in ipairs(eres[1]) do
					local entrance = row(e, { "name", "description", "journalInstanceID", "areaPoiID", "atlasName" })
					local pos = field(e, "position")
					local okXY, x, y = pcall(function() return pos:GetXY() end)
					if okXY then
						entrance.x, entrance.y = plain(x), plain(y)
					end
					entrance.mapID, entrance.mapName = m.mapID, m.name
					z.entrances[#z.entrances + 1] = entrance
				end
			end
		end
		z.maps[#z.maps + 1] = m
	end
	z.count = #z.maps
	z.withLevels = withLevels
	return z
end

local TALENT_KEYS = { "talentID", "name", "tier", "column", "rank", "maxRank", "meetsPrereq", "known", "spellID", "selected", "available", "previewRank", "isExceptional" }

-- The query table shape is a guess, so several shapes are tried per cell.
local TALENT_QUERIES = {
	{ name = "tierColumn", build = function(s, t, c) return { specializationIndex = s, tier = t, column = c } end },
	{ name = "tierColumnGroup", build = function(s, t, c) return { specializationIndex = s, tier = t, column = c, groupIndex = 1, isInspect = false, isPet = false, target = "player" } end },
	{ name = "tabAsGroup", build = function(s, t, c) return { tier = t, column = c, groupIndex = s } end },
}

local function surveyTalentGrid()
	local g = { shapes = {} }
	for _, q in ipairs(TALENT_QUERIES) do
		local shape = { hits = 0, talents = {} }
		for s = 1, 4 do
			for t = 1, 11 do
				for c = 1, 4 do
					local status, res = ask("C_SpecializationInfo.GetTalentInfo", q.build(s, t, c))
					if status ~= "ok" then
						shape.firstError = shape.firstError or status
					elseif type(res[1]) == "table" then
						local tr = row(res[1], TALENT_KEYS)
						if tr.name ~= nil or tr.talentID ~= nil then
							tr.spec = s
							tr.qTier, tr.qColumn = t, c
							shape.hits = shape.hits + 1
							shape.talents[#shape.talents + 1] = tr
						end
					end
				end
			end
			if shape.firstError == "missing" then
				break
			end
		end
		g.shapes[q.name] = shape
	end
	return g
end

local NODE_KEYS = { "ID", "posX", "posY", "type", "maxRanks", "activeRank", "currentRank", "ranksPurchased", "isAvailable", "isVisible", "meetsEdgeRequirements", "canPurchaseRank" }

local function surveyTraits()
	local tr = { nodes = {} }
	local cfg = returnsOf("C_ClassTalents.GetActiveConfigID")
	tr.configStatus, tr.configID = cfg.status, cfg.r1
	local unspent = returnsOf("C_ClassTalents.HasUnspentTalentPoints")
	tr.hasUnspent, tr.classPoints, tr.specPoints = unspent.r1, unspent.r2, unspent.r3
	if type(tr.configID) ~= "number" then
		return tr
	end
	local status, res = ask("C_Traits.GetConfigInfo", tr.configID)
	tr.configInfoStatus = status
	local treeIDs = field(res[1], "treeIDs")
	if type(treeIDs) ~= "table" then
		return tr
	end
	tr.trees = 0
	tr.currency = {}
	for _, treeID in ipairs(treeIDs) do
		tr.trees = tr.trees + 1
		-- how the client counts points to spend: Theoretical, from Retail
		local _, cres = ask("C_Traits.GetTreeCurrencyInfo", tr.configID, treeID, false)
		if type(cres[1]) == "table" then
			for _, c in ipairs(cres[1]) do
				local cr = row(c, { "traitCurrencyID", "quantity", "maxQuantity", "spent" })
				cr.treeID = plain(treeID)
				tr.currency[#tr.currency + 1] = cr
			end
		end
		local okN, nodes = ask("C_Traits.GetTreeNodes", treeID)
		tr.treeNodesStatus = okN
		if type(nodes[1]) == "table" then
			for _, nodeID in ipairs(nodes[1]) do
				if #tr.nodes >= MAX_NODES then
					tr.truncated = true
					break
				end
				local _, nres = ask("C_Traits.GetNodeInfo", tr.configID, nodeID)
				local info = nres[1]
				local n = row(info, NODE_KEYS)
				n.treeID = plain(treeID)
				local entry = field(info, "activeEntry")
				local entryID = plain(field(entry, "entryID"))
				if entryID == nil then
					local ids = field(info, "entryIDs")
					entryID = plain(field(ids, 1))
				end
				n.entryID = entryID
				if type(entryID) == "number" then
					local _, eres = ask("C_Traits.GetEntryInfo", tr.configID, entryID)
					local defID = plain(field(eres[1], "definitionID"))
					n.definitionID = defID
					if type(defID) == "number" then
						local _, dres = ask("C_Traits.GetDefinitionInfo", defID)
						n.spellID = plain(field(dres[1], "spellID"))
						n.overrideName = plain(field(dres[1], "overrideName"))
						if type(n.spellID) == "number" then
							n.name = returnsOf("C_Spell.GetSpellName", n.spellID).r1
						end
					end
				end
				tr.nodes[#tr.nodes + 1] = n
			end
		end
	end
	tr.count = #tr.nodes
	return tr
end

local function surveyTalents()
	local t = {}
	t.unspent = returnsOf("GetNumUnspentTalents")
	t.earnedPoint = returnsOf("C_SpecializationInfo.HasPlayerEarnedATalentPoint")
	t.canUseUI = returnsOf("C_SpecializationInfo.CanPlayerUseTalentUI")
	t.currentSpec = returnsOf("C_SpecializationInfo.GetSpecialization")
	t.specs = {}
	for i = 1, 4 do
		t.specs[i] = returnsOf("C_SpecializationInfo.GetSpecializationInfo", i)
	end
	t.grid = surveyTalentGrid()
	t.traits = surveyTraits()
	return t
end

local SKILL_KEYS = { "skillID", "name", "isHeader", "isExpanded", "rank", "maxRank", "modifier", "minLevel", "skillType" }

local function surveyProfessions()
	local p = { slots = {}, lines = {} }
	local profs = returnsOf("GetProfessions")
	p.getProfessions = profs
	for i = 1, 6 do
		local index = profs["r" .. i]
		if type(index) == "number" then
			local info = returnsOf("GetProfessionInfo", index)
			-- Theoretical order: name, icon, skill, maxSkill, numAbilities, spellOffset, skillLine, modifier
			p.slots[#p.slots + 1] = { slot = i, index = index, status = info.status, name = info.r1, skill = info.r3, maxSkill = info.r4, skillLine = info.r7, modifier = info.r8 }
		end
	end
	local n = returnsOf("C_SkillInfo.GetNumSkillLines")
	p.numSkillLines = n
	if type(n.r1) == "number" then
		for i = 1, math.min(n.r1, 80) do
			local _, res = ask("C_SkillInfo.GetSkillLineInfo", i)
			local line = row(res[1], SKILL_KEYS)
			line.index = i
			p.lines[#p.lines + 1] = line
		end
	end
	return p
end

local SLOT_NAMES = { [0] = "Ammo", "Head", "Neck", "Shoulder", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrist", "Hands", "Finger1", "Finger2", "Trinket1", "Trinket2", "Back", "MainHand", "OffHand", "Ranged", "Tabard" }

local function surveyGear()
	local g = { slots = {} }
	g.average = returnsOf("GetAverageItemLevel")
	for slot = 0, 19 do
		local s = { slot = slot, slotName = SLOT_NAMES[slot] }
		local link = returnsOf("GetInventoryItemLink", "player", slot)
		s.linkStatus = link.status ~= "ok" and link.status or nil
		s.link = link.r1
		s.itemID = returnsOf("GetInventoryItemID", "player", slot).r1
		s.quality = returnsOf("GetInventoryItemQuality", "player", slot).r1
		if type(s.link) == "string" and s.link ~= "<secret>" then
			-- Theoretical order: name, link, quality, itemLevel, minLevel, type, subType, stack, equipLoc
			local info = returnsOf("C_Item.GetItemInfo", s.link)
			s.infoStatus = info.status ~= "ok" and info.status or nil
			s.name, s.itemLevel, s.minLevel, s.itemType, s.subType, s.equipLoc = info.r1, info.r4, info.r5, info.r6, info.r7, info.r9
			s.detailedLevel = returnsOf("C_Item.GetDetailedItemLevelInfo", s.link).r1
		end
		g.slots[#g.slots + 1] = s
	end
	return g
end

local ACTIVITY_KEYS = { "fullName", "shortName", "categoryID", "groupFinderActivityGroupID", "minLevel", "minLevelSuggestion", "maxLevelSuggestion", "ilvlSuggestion", "maxNumPlayers", "mapID", "difficultyID", "isHeroicActivity", "isMythicPlusActivity" }

local function surveyDungeons(level)
	local d = { activities = {}, lfg = {} }
	if type(level) == "number" then
		local up = returnsOf("C_LFGInfo.GetLevelUpInstances", level, false)
		d.levelUpStatus = up.status
		local unlocked = returnsOf("C_PlayerInfo.GetInstancesUnlockedAtLevel", level, false)
		d.unlockedStatus = unlocked.status
	end
	d.canUseLFD = returnsOf("C_LFGInfo.CanPlayerUseLFD")

	local status, res = ask("C_LFGList.GetAvailableActivities")
	d.activitiesStatus = status
	if type(res[1]) == "table" then
		for i, id in ipairs(res[1]) do
			if i > MAX_ACTIVITIES then
				d.activitiesTruncated = true
				break
			end
			local _, ares = ask("C_LFGList.GetActivityInfoTable", id)
			local a = row(ares[1], ACTIVITY_KEYS)
			a.activityID = plain(id)
			d.activities[#d.activities + 1] = a
		end
	end

	-- Theoretical order (Classic client): name, typeID, subtypeID, minLevel,
	-- maxLevel, recLevel, minRecLevel, maxRecLevel, expansionLevel
	if ns.resolve("GetLFGDungeonInfo") == nil then
		d.lfgStatus = "missing"
	else
		d.lfgStatus = "ok"
		for id = 1, MAX_LFG_ID do
			local info = returnsOf("GetLFGDungeonInfo", id)
			if info.status == "ok" and type(info.r1) == "string" and info.r1 ~= "" then
				d.lfg[#d.lfg + 1] = { id = id, name = info.r1, typeID = info.r2, subtypeID = info.r3, minLevel = info.r4, maxLevel = info.r5, recLevel = info.r6, minRecLevel = info.r7, maxRecLevel = info.r8, expansion = info.r9 }
				if #d.lfg >= MAX_LFG_HITS then
					d.lfgTruncated = true
					break
				end
			elseif info.status ~= "ok" then
				d.lfgFirstError = d.lfgFirstError or info.status
			end
		end
	end
	return d
end

local QUEST_KEYS = { "title", "questID", "level", "difficultyLevel", "suggestedGroup", "isHeader", "isHidden", "isTask", "isOnMap", "frequency", "campaignID", "questClassification", "isStory" }
local LINE_KEYS = { "questLineName", "questLineID", "questID", "isCampaign", "inProgress", "isHidden", "startMapID", "x", "y" }

local function surveyQuests()
	local q = { log = {} }
	local n = returnsOf("C_QuestLog.GetNumQuestLogEntries")
	q.entries, q.numQuests, q.countStatus = n.r1, n.r2, n.status
	q.trivialRange = returnsOf("UnitQuestTrivialLevelRange", "player").r1
	if type(q.entries) == "number" then
		for i = 1, math.min(q.entries, MAX_QUESTS) do
			local _, res = ask("C_QuestLog.GetInfo", i)
			local e = row(res[1], QUEST_KEYS)
			if type(e.questID) == "number" and e.isHeader ~= true then
				e.difficulty = returnsOf("C_QuestLog.GetQuestDifficultyLevel", e.questID).r1
				e.trivial = returnsOf("C_QuestLog.IsQuestTrivial", e.questID).r1
				e.complete = returnsOf("C_QuestLog.IsComplete", e.questID).r1
				e.relative = returnsOf("C_PlayerInfo.GetContentDifficultyQuestForPlayer", e.questID).r1
			end
			q.log[#q.log + 1] = e
		end
	end
	local status, res = ask("C_QuestLog.GetAllCompletedQuestIDs")
	q.completedStatus = status
	if type(res[1]) == "table" then
		q.completedCount = #res[1]
	end
	return q
end

-- quest lines answer only after a request round trip, so this runs later
local function surveyQuestLines(level, mapID)
	local lines = { rows = {} }
	local status, res = ask("C_QuestLine.GetAvailableQuestLines", mapID)
	lines.status = status
	if type(res[1]) == "table" then
		for i, info in ipairs(res[1]) do
			if i > 60 then
				break
			end
			lines.rows[#lines.rows + 1] = row(info, LINE_KEYS)
		end
	end
	local onMap = { rows = {} }
	local okM, mres = ask("C_QuestLog.GetQuestsOnMap", mapID)
	onMap.status = okM
	if type(mres[1]) == "table" then
		for i, info in ipairs(mres[1]) do
			if i > 60 then
				break
			end
			onMap.rows[#onMap.rows + 1] = row(info, { "questID", "x", "y", "type", "isMapIndicatorQuest" })
		end
	end
	level.questLines = lines
	level.questsOnMap = onMap
	ns.info(SRC, "quest lines on map %s: %s (%s rows); quests on map: %s (%s rows)", mapID, lines.status, #lines.rows, onMap.status, #onMap.rows)
end

local function surveyTracking()
	local t = { rows = {} }
	local n = returnsOf("C_Minimap.GetNumTrackingTypes")
	t.status, t.count = n.status, n.r1
	if type(n.r1) == "number" then
		for i = 1, math.min(n.r1, 40) do
			local _, res = ask("C_Minimap.GetTrackingInfo", i)
			if type(res[1]) == "table" then
				t.rows[#t.rows + 1] = row(res[1], { "name", "active", "type", "subType", "spellID" })
			else
				-- older shape: name, texture, active, category
				t.rows[#t.rows + 1] = { name = plain(res[1]), active = plain(res[3]), type = plain(res[4]) }
			end
		end
	end
	return t
end

------------------------------------------------------------------------
-- the survey
------------------------------------------------------------------------

local function guarded(name, fn, ...)
	local ok, result = pcall(fn, ...)
	if ok then
		return result
	end
	ns.warn(SRC, "section %s failed: %s", name, result)
	return { failed = ns.str(result) }
end

local function countHits(shapes)
	local best, bestName = 0, "none"
	for name, shape in pairs(shapes or {}) do
		if (shape.hits or 0) > best then
			best, bestName = shape.hits, name
		end
	end
	return best, bestName
end

function probe.levelSurvey()
	local d = _G.ForeverProbeDB
	if type(d) ~= "table" then
		ns.print("no database yet; try again after login")
		return nil
	end
	if type(d.report) ~= "table" then
		d.report = {}
	end
	local level = { at = (GetServerTime and GetServerTime()) or 0 }
	level.build = returnsOf("GetBuildInfo").r2
	level.player = guarded("player", surveyPlayer)
	level.zones = guarded("zones", surveyZones, level.player.mapID)
	level.talents = guarded("talents", surveyTalents)
	level.professions = guarded("professions", surveyProfessions)
	level.gear = guarded("gear", surveyGear)
	level.dungeons = guarded("dungeons", surveyDungeons, level.player.level)
	level.quests = guarded("quests", surveyQuests)
	level.tracking = guarded("tracking", surveyTracking)
	d.report.level = level
	-- also kept per character, so surveying a second character does not
	-- replace the first (scripts/export-tree.py reads these)
	if type(_G.ForeverProbeCharDB) == "table" then
		_G.ForeverProbeCharDB.level = level
	end

	local p, z, t = level.player, level.zones, level.talents
	ns.info(SRC, "player: level %s %s %s, zone %s (map %s), position %s", p.level, p.race, p.class, p.zone, p.mapID, p.positionStatus or "not asked")
	ns.info(SRC, "zones: %s (%s maps, %s with a level range)", z.status, z.count or 0, z.withLevels or 0)
	if t.grid then
		local hits, shape = countHits(t.grid.shapes)
		ns.info(SRC, "talents: grid best shape %s with %s talents; traits config %s with %s nodes; unspent %s", shape, hits, t.traits and t.traits.configID, t.traits and t.traits.count or 0, t.unspent and t.unspent.r1)
	end
	local pr = level.professions
	ns.info(SRC, "professions: GetProfessions %s (%s slots), skill lines %s (%s rows)", pr.getProfessions and pr.getProfessions.status, pr.slots and #pr.slots or 0, pr.numSkillLines and pr.numSkillLines.status, pr.lines and #pr.lines or 0)
	local filled = 0
	for _, s in ipairs(level.gear.slots or {}) do
		if s.link ~= nil then
			filled = filled + 1
		end
	end
	ns.info(SRC, "gear: %s of 20 slots filled", filled)
	local dg = level.dungeons
	ns.info(SRC, "dungeons: activities %s (%s rows), GetLFGDungeonInfo %s (%s rows)", dg.activitiesStatus, dg.activities and #dg.activities or 0, dg.lfgStatus, dg.lfg and #dg.lfg or 0)
	ns.info(SRC, "quests: %s log entries (%s), %s completed", level.quests.entries, level.quests.countStatus, level.quests.completedCount)

	-- quest lines need a request first; read them two seconds later
	local mapID = p.mapID
	if type(mapID) == "number" then
		ns.call("C_QuestLine.RequestQuestLinesForMap", mapID)
		local timer = ns.resolve("C_Timer.After")
		if timer then
			pcall(timer, 2, function()
				local ok, err = pcall(surveyQuestLines, level, mapID)
				if not ok then
					ns.warn(SRC, "quest line read failed: %s", err)
				end
			end)
		end
	end
	ns.print("level survey stored; /reload or log out to write it, then scripts/read-probe.py --level")
	return level
end

------------------------------------------------------------------------
-- which Edit Mode layout is active
------------------------------------------------------------------------
-- On 2026-11-28 the active layout went from Modern to Classic with no
-- addon involved and nothing in the client's files to show why. This logs
-- the active layout and the Forever experience preset at every login and
-- whenever the client says the layouts changed, so the next time there is a
-- record of when it flipped and on which character.
-- Theoretical: C_EditMode.GetLayouts() returning { activeLayout = index,
-- layouts = { custom ones } }, with presets numbered first (Retail: 1 Modern,
-- 2 Classic), and the EDIT_MODE_LAYOUTS_UPDATED event.
local lastLayout
local function noteLayout(why)
	local status, res = ask("C_EditMode.GetLayouts")
	local active = plain(field(res[1], "activeLayout"))
	local custom = field(res[1], "layouts")
	local customCount = type(custom) == "table" and #custom or nil
	local preset = returnsOf("C_GameRules.GetForeverExperiencePreset").r1
	local text = ns.fmt("edit mode (%s): GetLayouts %s, active layout %s, %s custom layouts, experience preset %s, character %s",
		why, status, active, customCount, preset, returnsOf("UnitName", "player").r1)
	local key = ns.str(active) .. "/" .. ns.str(preset)
	if lastLayout ~= nil and lastLayout ~= key then
		ns.warn(SRC, "%s (CHANGED from %s)", text, lastLayout)
	else
		ns.info(SRC, "%s", text)
	end
	lastLayout = key
	local d = _G.ForeverProbeDB
	if type(d) == "table" then
		-- survives the session, so a change between characters shows up too
		if d.lastLayout ~= nil and d.lastLayout ~= key and why == "login" then
			ns.warn(SRC, "active layout or preset differs from the last session: was %s, now %s", d.lastLayout, key)
		end
		d.lastLayout = key
	end
end
probe.noteLayout = noteLayout

local layoutFrame = CreateFrame("Frame")
ns.safeRegister(layoutFrame, "PLAYER_ENTERING_WORLD", SRC)
ns.safeRegister(layoutFrame, "EDIT_MODE_LAYOUTS_UPDATED", SRC)
layoutFrame:SetScript("OnEvent", function(_, event)
	local ok, err = pcall(noteLayout, event == "PLAYER_ENTERING_WORLD" and "login" or "layouts updated")
	if not ok then
		ns.warn(SRC, "layout note failed: %s", err)
	end
end)
