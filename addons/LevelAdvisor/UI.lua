-- LevelAdvisor/UI.lua
-- The window, the slash command and the events. All numbers are built in full
-- (snapshot, then every adviser) before anything is drawn.

local ADDON, ns = ...

local WIDTH, PAD = 440, 12
local MAX_BODY = 440 -- taller advice scrolls with the mouse wheel
local WHEEL_STEP = 60
local COLORS = { good = "66dd66", warn = "ffcc44", bad = "ff6655", info = "bbbbbb", head = "ffffff", title = "33ff99" }

-- one tab per section, plus "all"; the label is what the tab button shows
local TABS = {
	{ key = "all", label = "All" },
	{ key = "talents", label = "Talents" },
	{ key = "zones", label = "Zones" },
	{ key = "dungeons", label = "Dungeons" },
	{ key = "quests", label = "Quests" },
	{ key = "gathering", label = "Gather" },
	{ key = "gear", label = "Gear" },
}
local TAB_H, TAB_GAP = 18, 4

local frame
local tab = "all" -- the tab on show; remembered in the saved settings
local pendingLevel -- level handed in by PLAYER_LEVEL_UP until the client catches up

-- snapshot, then every section; returns the sections in display order
local function build(only)
	local current = ns.one(_G.UnitLevel, "player")
	if pendingLevel and type(current) == "number" and current >= pendingLevel then
		pendingLevel = nil -- the client has caught up
	end
	local snap = ns.Snapshot.take(pendingLevel and { level = pendingLevel } or nil)
	local sections = {}
	for _, key in ipairs(ns.SECTIONS) do
		-- a section whose file is not loaded yet (a new file needs a client
		-- restart, not /reload) is skipped, not reported as a failure
		if (only == nil or only == key) and type(ns.Advice[key]) == "function" then
			local ok, section = pcall(ns.Advice[key], snap)
			if not ok then
				section = { title = key, lines = { { tone = "bad", text = "This section failed: " .. tostring(section) } } }
			end
			-- an adviser returns nil when it has nothing to say for this character
			if section then
				sections[#sections + 1] = section
			end
		end
	end
	return sections, snap
end

local function record(sections, snap, why)
	ns.record("advice (%s) for level %s %s in %s", why, snap.level, snap.classFile, snap.zone)
	for _, section in ipairs(sections) do
		ns.record("[%s]", section.title)
		for _, line in ipairs(section.lines) do
			ns.record("  %s: %s", line.tone, line.text)
		end
	end
	for key, reason in pairs(snap.unresolved) do
		ns.record("unresolved %s: %s", key, reason)
	end
end

local function render(sections)
	local parts = {}
	for i, section in ipairs(sections) do
		if i > 1 then
			parts[#parts + 1] = " "
		end
		parts[#parts + 1] = ("|cff%s%s|r"):format(COLORS.title, section.title)
		for _, line in ipairs(section.lines) do
			parts[#parts + 1] = ("|cff%s%s|r"):format(COLORS[line.tone] or COLORS.info, line.text)
		end
	end
	return table.concat(parts, "\n")
end

local function savePosition()
	local point, _, _, x, y = frame:GetPoint()
	if point then
		ns.db.pos = { point, x, y }
	end
end

local function validPosition(pos)
	return type(pos) == "table" and type(pos[1]) == "string" and type(pos[2]) == "number" and type(pos[3]) == "number"
end

-- The default spot is the upper left, clear of the middle of the screen
-- where the player and target frames sit. A dragged position is kept.
function ns.placeWindow()
	frame:ClearAllPoints()
	if validPosition(ns.db.pos) then
		frame:SetPoint(ns.db.pos[1], UIParent, ns.db.pos[1], ns.db.pos[2], ns.db.pos[3])
	else
		frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 30, -110)
	end
end

local function buildFrame()
	frame = CreateFrame("Frame", "LevelAdvisorFrame", UIParent)
	frame:SetSize(WIDTH, 300)
	frame:SetFrameStrata("MEDIUM")
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		savePosition()
	end)
	frame.bg = frame:CreateTexture(nil, "BACKGROUND")
	frame.bg:SetAllPoints()
	frame.bg:SetColorTexture(0, 0, 0, 0.8)
	frame.header = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	frame.header:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -PAD)
	frame.hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	frame.hint:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -PAD - 2)
	frame.hint:SetText("/la or Escape closes")
	-- a row of tabs: plain buttons, no template
	frame.tabs = {}
	local x = PAD
	for _, t in ipairs(TABS) do
		local b = CreateFrame("Button", nil, frame)
		local w = #t.label * 7 + 12
		b:SetSize(w, TAB_H)
		b:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -PAD - 24)
		b.bg = b:CreateTexture(nil, "BACKGROUND")
		b.bg:SetAllPoints()
		b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
		b.text:SetText(t.label)
		b.key = t.key
		b:SetScript("OnClick", function() ns.showTab(t.key) end)
		frame.tabs[#frame.tabs + 1] = b
		x = x + w + TAB_GAP
	end
	-- the advice sits in a scroll frame: plain ScrollFrame calls, no template
	frame.scroll = CreateFrame("ScrollFrame", nil, frame)
	frame.scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -PAD - 24 - TAB_H - 8)
	frame.scroll:SetSize(WIDTH - PAD * 2, MAX_BODY)
	frame.content = CreateFrame("Frame", nil, frame.scroll)
	frame.content:SetSize(WIDTH - PAD * 2, MAX_BODY)
	frame.scroll:SetScrollChild(frame.content)
	frame.scroll:EnableMouseWheel(true)
	frame.scroll:SetScript("OnMouseWheel", function(self, delta)
		local range = math.max((frame.bodyHeight or 0) - MAX_BODY, 0)
		local to = math.min(math.max((self:GetVerticalScroll() or 0) - delta * WHEEL_STEP, 0), range)
		self:SetVerticalScroll(to)
	end)
	frame.body = frame.content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	frame.body:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 0, 0)
	frame.body:SetWidth(WIDTH - PAD * 2)
	frame.body:SetJustifyH("LEFT")
	frame.body:SetJustifyV("TOP")
	frame.body:SetWordWrap(true)
	ns.placeWindow()
	-- Escape closes it, the way Blizzard's own panels do
	if type(_G.UISpecialFrames) == "table" then
		table.insert(_G.UISpecialFrames, "LevelAdvisorFrame")
	end
	frame:Hide()
end

local function refresh(why)
	local sections, snap = build(tab ~= "all" and tab or nil)
	frame.header:SetText(("Level %s %s"):format(tostring(snap.level or "?"), snap.className or ""))
	if #sections == 0 then
		sections = { { title = "Nothing here", lines = { { tone = "info", text = "Nothing to say about this for this character." } } } }
	end
	frame.body:SetText(render(sections))
	for _, b in ipairs(frame.tabs) do
		if b.key == tab then
			b.bg:SetColorTexture(0.2, 0.6, 0.4, 0.9)
		else
			b.bg:SetColorTexture(0.25, 0.25, 0.25, 0.8)
		end
	end
	local height = ns.one(frame.body.GetStringHeight, frame.body)
	height = (type(height) == "number" and height > 0) and height or 240
	frame.bodyHeight = height
	local shown = math.min(height, MAX_BODY)
	frame.content:SetHeight(height)
	frame.scroll:SetHeight(shown)
	frame.scroll:SetVerticalScroll(0)
	frame:SetHeight(PAD * 2 + 30 + TAB_H + 6 + shown)
	frame.hint:SetText(height > MAX_BODY and "mouse wheel scrolls; /la or Escape closes" or "/la or Escape closes")
	-- only what the player asked for is written to the probe log; refreshes
	-- driven by events would flood it
	if why == "window" then
		record(sections, snap, "window " .. tab)
	end
end

-- Open the window on one tab (or switch to it when already open).
function ns.showTab(key)
	tab = key
	ns.db.tab = key
	refresh("window")
	frame:Show()
end

local function toggle()
	if frame:IsShown() then
		frame:Hide()
	else
		ns.showTab(tab)
	end
end

local function printSection(key)
	local sections, snap = build(key)
	if #sections == 0 then
		ns.say("nothing to say about " .. key .. " for this character")
	end
	for _, section in ipairs(sections) do
		ns.say(section.title)
		for _, line in ipairs(section.lines) do
			print(("  |cff%s%s|r"):format(COLORS[line.tone] or COLORS.info, line.text))
		end
	end
	record(sections, snap, "chat " .. key)
end

-- A line across the middle of the screen for a few seconds: the raid
-- warning banner when the client has it, the red error line otherwise.
-- Theoretical until seen in game: both are Blizzard UI globals in the API
-- list, called here the way Retail addons call them.
local function flash(text)
	local notice, warning = _G.RaidNotice_AddMessage, _G.RaidWarningFrame
	local color = type(_G.ChatTypeInfo) == "table" and _G.ChatTypeInfo["RAID_WARNING"] or nil
	if type(notice) == "function" and warning and color and pcall(notice, warning, text, color) then
		return "banner"
	end
	local errors = _G.UIErrorsFrame
	if errors and type(errors.AddMessage) == "function" and pcall(errors.AddMessage, errors, text, 1, 0.82, 0) then
		return "error line"
	end
	return nil
end

-- Announce the talent point to spend. On level up it speaks only when there
-- is one; asked for by hand (/la flash) it always shows the first line.
function ns.announceTalent(always)
	local section = build("talents")[1]
	local first = section and section.lines[1]
	if not first then
		return nil
	end
	if first.text:find("^Spend now") then
		local text = first.text:gsub("^Spend now", "Talent point")
		ns.say(first.text .. "  (/la for more)")
		ns.record("announced: %s via %s", text, tostring(flash(text)))
		return text
	elseif always then
		ns.record("announced: %s via %s", first.text, tostring(flash(first.text)))
		return first.text
	end
	return nil
end

local function help()
	ns.say("leveling advice for this character")
	print("  /la            open or close the window (click a tab for one section)")
	print("  /la all        the window with every section")
	print("  /la talents    the window on the next talent point")
	print("  /la zones      the window on where to quest at your level")
	print("  /la dungeons   the window on dungeons for your level")
	print("  /la quests     the window on quest log triage")
	print("  /la gather     the window on where your gathering skills still go up")
	print("  /la gear       the window on which slots need an upgrade")
	print("  add \"chat\" to print a section in chat instead: /la gear chat")
	print("  /la reset      put the window back in the upper left (drag it to move it)")
	print("  /la flash      show the talent line across the middle of the screen, as on level up")
end

local function handle(msg)
	local cmd, how = string.match(string.lower(msg or ""), "^%s*(%S*)%s*(%S*)")
	if cmd == "gather" then
		cmd = "gathering"
	end
	local isTab = false
	for _, t in ipairs(TABS) do
		isTab = isTab or t.key == cmd
	end
	if cmd == "" then
		toggle()
	elseif cmd == "flash" then
		ns.announceTalent(true)
	elseif cmd == "reset" then
		ns.db.pos = nil
		ns.placeWindow()
		ns.say("window back in the upper left")
	elseif not isTab then
		help()
	elseif how == "chat" and cmd ~= "all" then
		printSection(cmd)
	else
		ns.showTab(cmd)
	end
end

SLASH_LEVELADVISOR1 = "/la"
SLASH_LEVELADVISOR2 = "/leveladvisor"
SlashCmdList["LEVELADVISOR"] = handle
ns.handleSlash = handle

------------------------------------------------------------------------
-- events: capture what must be read now, redraw a moment later
------------------------------------------------------------------------

local pending = false
local function scheduleRefresh(why)
	if pending or not frame or not frame:IsShown() then
		return
	end
	pending = true
	C_Timer.After(0.5, function()
		pending = false
		if frame:IsShown() then
			refresh(why)
		end
	end)
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "ADDON_LOADED", "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "ZONE_CHANGED_NEW_AREA", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED" }) do
	pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 == ADDON then
			ns.initDb()
			for _, t in ipairs(TABS) do
				if t.key == ns.db.tab then
					tab = t.key -- reopen on the tab last used
				end
			end
			buildFrame()
		end
	elseif event == "PLAYER_LEVEL_UP" then
		-- UnitLevel still answers the old level here; the event carries the new one
		if type(arg1) == "number" and not ns.issecret(arg1) then
			pendingLevel = arg1
		end
		scheduleRefresh("level up")
		-- the point to spend, in chat and across the middle of the screen
		C_Timer.After(2, function()
			local ok, err = pcall(ns.announceTalent, false)
			if not ok then
				ns.record("level-up reminder failed: %s", tostring(err))
			end
		end)
	else
		scheduleRefresh(event)
	end
end)
