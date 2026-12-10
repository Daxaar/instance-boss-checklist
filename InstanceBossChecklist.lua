local _, addon = ...

local function nameKey(name)
    return (name or ""):lower():gsub("^the%s+", ""):gsub("[^%w]", "")
end

local byName = {}
for mapID, map in pairs(addon.maps) do
    byName[nameKey(map.name)] = mapID
    local wing = map.name:match(":%s*(.+)$")
    if wing then byName[nameKey(wing)] = mapID end
end
byName.stockades = 34
byName.stockade = 34
byName.templeofatalhakkar = 109
byName.blackmorass = 269
byName.oldhillsbradfoothills = 560
byName.hillsbradfoothills = 560
byName.sunwellplateau = 580

-- Both members of this encounter can die first. Do not mark the first death as a clear.
local groups = {
    [573] = { [24200] = true, [24201] = true },
    [574] = { [24200] = true, [24201] = true },
}

local frame = CreateFrame("Frame", "InstanceBossChecklistFrame", UIParent)
frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -34, -180)
frame:SetWidth(120)
frame:SetHeight(88)
frame:SetFrameStrata("MEDIUM")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
})

local header = CreateFrame("Frame", nil, frame)
header:SetPoint("TOPLEFT", 13, -12)
header:SetPoint("TOPRIGHT", -54, -12)
header:SetHeight(18)
header:EnableMouse(true)
header:RegisterForDrag("LeftButton")
header:SetScript("OnDragStart", function() frame:StartMoving() end)
header:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
local title = header:CreateFontString(nil, "ARTWORK", "GameFontNormal")
title:SetAllPoints()
title:SetJustifyH("LEFT")
local summary = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
summary:SetPoint("TOPLEFT", 14, -35)
summary:SetPoint("RIGHT", frame, "RIGHT", -13, 0)
summary:SetJustifyH("LEFT")

local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -2, -2)
local collapse = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
collapse:SetWidth(19)
collapse:SetHeight(19)
collapse:SetPoint("RIGHT", close, "LEFT", 0, 0)

local reset = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
reset:SetWidth(88)
reset:SetHeight(22)
reset:SetPoint("BOTTOMRIGHT", -12, 11)
reset:SetText("New Run")

local events = CreateFrame("Frame")
local rows, partial = {}, {}
local current, shownKey, registeredDBM
local combatRegistered = false
local collapsed = false

-- Measure with unconstrained font strings so a previously narrow panel cannot clip a later title.
local measureTitle = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
local measureDetail = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
measureTitle:Hide()
measureDetail:Hide()

local function textWidth(measure, text)
    measure:SetText(text)
    return measure:GetStringWidth()
end

local function runState(key)
    local saved = InstanceBossChecklistRun
    if type(saved) ~= "table" or saved.key ~= key or type(saved.killed) ~= "table" then
        saved = { key = key, killed = {} }
        InstanceBossChecklistRun = saved
    end
    return saved
end

local function instance()
    local name, kind, difficulty, difficultyName, _, dynamicDifficulty, isDynamic = GetInstanceInfo()
    if kind ~= "party" and kind ~= "raid" then return nil end
    local mapID = byName[nameKey(name)]
    if not mapID then mapID = byName[nameKey(GetRealZoneText())] end
    if not mapID and name then mapID = byName[nameKey(name:match("^([^:]+):"))] end
    local map = addon.maps[mapID]
    local mode = math.max(0, (tonumber(difficulty) or 1) - 1)
    local runMode = mode
    if kind == "raid" and isDynamic then
        runMode = mode % 2
        if mode < 2 and tonumber(dynamicDifficulty) == 1 then mode = mode + 2 end
    end
    local bosses = map and (map.modes[mode] or (isDynamic and map.modes[runMode]))
    return name or (map and map.name) or "Instance", bosses,
           tostring(mapID or nameKey(name)) .. ":" .. runMode, difficultyName
end

local function render()
    local count, cleared, rowWidth = 0, 0, 0
    local heading, progress
    if current and current.bosses then
        local killed = runState(current.key).killed
        count = #current.bosses
        for _, boss in ipairs(current.bosses) do
            if killed[nameKey(boss[2])] then cleared = cleared + 1 end
        end
        heading = current.name
        local mode = current.difficulty
        progress = (mode and mode ~= "" and mode .. "  ·  " or "") .. cleared .. " / " .. count .. " observed"
        reset:Enable()
    else
        heading = current and current.name or "Instance Boss Checklist"
        progress = current and "No boss list for this difficulty." or "Enter a dungeon or raid to begin."
        reset:Disable()
    end

    local visibleRows = collapsed and 0 or count
    if visibleRows > 0 then
        local killed = runState(current.key).killed
        for index, boss in ipairs(current.bosses) do
            local row = rows[index]
            if not row then
                row = CreateFrame("Frame", nil, frame)
                row:SetPoint("TOPLEFT", 14, -54 - (index - 1) * 19)
                row:SetPoint("TOPRIGHT", -14, -54 - (index - 1) * 19)
                row:SetHeight(17)
                row.tick = row:CreateTexture(nil, "ARTWORK")
                row.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
                row.tick:SetWidth(17)
                row.tick:SetHeight(17)
                row.tick:SetPoint("RIGHT")
                row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
                row.label:SetPoint("LEFT")
                row.label:SetPoint("RIGHT", row.tick, "LEFT", -6, 0)
                row.label:SetJustifyH("LEFT")
                rows[index] = row
            end
            row.label:SetText(boss[2])
            rowWidth = math.max(rowWidth, textWidth(measureDetail, boss[2]))
            if killed[nameKey(boss[2])] then
                row.tick:Show()
                row.label:SetTextColor(0.55, 0.87, 0.52)
            else
                row.tick:Hide()
                row.label:SetTextColor(0.92, 0.88, 0.79)
            end
            row:Show()
        end
    end
    for i = visibleRows + 1, #rows do rows[i]:Hide() end
    if collapsed then reset:Hide() else reset:Show() end
    collapse:SetText(collapsed and "+" or "−")
    title:SetText(heading)
    summary:SetText(progress)
    local width = math.max(textWidth(measureTitle, heading) + 70, textWidth(measureDetail, progress) + 30,
        rowWidth + 54, collapsed and 0 or 112)
    frame:SetWidth(math.ceil(width))
    frame:SetHeight(collapsed and 54 or 91 + visibleRows * 19)
end

collapse:SetScript("OnClick", function()
    collapsed = not collapsed
    render()
end)

local function updateInstance()
    local name, bosses, key, difficulty = instance()
    local previous = current
    current = key and { name = name, bosses = bosses, key = key, difficulty = difficulty } or nil
    if not previous or not current or previous.key ~= key then partial = {} end
    if bosses then
        runState(key)
        if not combatRegistered then
            events:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
            events:RegisterEvent("PLAYER_REGEN_ENABLED")
            combatRegistered = true
        end
    elseif combatRegistered then
        events:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
        events:UnregisterEvent("PLAYER_REGEN_ENABLED")
        combatRegistered = false
    end
    if not current then
        shownKey = nil
        frame:Hide()
    elseif shownKey ~= key then
        shownKey = key
        frame:Show()
    end
    if frame:IsShown() then render() end
end

local function mark(boss)
    local killed = runState(current.key).killed
    local key = nameKey(boss[2])
    if killed[key] then return end
    killed[key] = true
    if frame:IsShown() then render() end
end

local function mobDied(guid)
    if not guid or not current or not current.bosses then return end
    local kind = guid:sub(5, 5)
    if kind ~= "3" and kind ~= "5" then return end
    local npc = tonumber(guid:sub(9, 12), 16)
    if not npc or npc < 1 then return end
    for _, boss in ipairs(current.bosses) do
        local pair = groups[boss[1]]
        if pair then
            if pair[npc] then
                partial[npc] = true
                if partial[24200] and partial[24201] then mark(boss) end
            end
        elseif boss[3] == npc then
            mark(boss)
        end
    end
end

local function dbmKill(_, mod)
    if not mod or not current or not current.bosses then return end
    local info = mod.combatInfo
    local name = nameKey(info and info.name)
    local npc = mod.creatureId
    for _, boss in ipairs(current.bosses) do
        local pair = groups[boss[1]]
        if name == nameKey(boss[2]) or (npc and ((pair and pair[npc]) or (boss[3] > 0 and boss[3] == npc))) then
            mark(boss)
        end
    end
end

local function registerDBM()
    if not registeredDBM and DBM and type(DBM.RegisterCallback) == "function" then
        DBM:RegisterCallback("kill", dbmKill)
        registeredDBM = true
    end
end

StaticPopupDialogs.INSTANCE_BOSS_CHECKLIST_NEW_RUN = {
    text = "Clear the boss checklist for this run?",
    button1 = "New Run",
    button2 = CANCEL,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    OnAccept = function(self)
        if not current or self.data ~= current.key then return end
        InstanceBossChecklistRun = { key = current.key, killed = {} }
        partial = {}
        render()
    end,
}
reset:SetScript("OnClick", function()
    if current and current.bosses then
        local popup = StaticPopup_Show("INSTANCE_BOSS_CHECKLIST_NEW_RUN")
        if popup then popup.data = current.key end
    end
end)

frame:Hide()
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
pcall(events.RegisterEvent, events, "PLAYER_DIFFICULTY_CHANGED")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, _, subevent, _, _, _, destGUID)
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        if subevent == "UNIT_DIED" or subevent == "UNIT_DESTROYED" then mobDied(destGUID) end
    elseif event == "PLAYER_REGEN_ENABLED" then
        partial = {}
    elseif event == "ADDON_LOADED" then
        registerDBM()
    else
        updateInstance()
    end
end)
registerDBM()

SLASH_INSTANCEBOSSCHECKLIST1 = "/bosslist"
SlashCmdList.INSTANCEBOSSCHECKLIST = function()
    if frame:IsShown() then frame:Hide() else render(); frame:Show() end
end
