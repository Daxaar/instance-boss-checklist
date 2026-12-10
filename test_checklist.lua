local addon = {}
assert(loadfile("Encounters.lua"))("InstanceBossChecklist", addon)
local maps, encounters = 0, 0
for _, map in pairs(addon.maps) do
    maps = maps + 1
    for _, mode in pairs(map.modes) do
        for _, boss in ipairs(mode) do
            assert(boss[1] > 0 and #boss[2] > 0 and boss[3] >= 0)
            encounters = encounters + 1
        end
    end
end
assert(maps == 74 and encounters == 612)

local all, noop = {}, function() end
local function widget(name)
    local w = { events = {}, scripts = {}, shown = true }
    function w:RegisterEvent(event) self.events[event] = true end
    function w:UnregisterEvent(event) self.events[event] = nil end
    function w:SetScript(event, fn) self.scripts[event] = fn end
    function w:SetText(value) self.text = value end
    function w:GetStringWidth() return #(rawget(self, "text") or "") * 6 end
    function w:SetWidth(value) self.width = value end
    function w:SetHeight(value) self.height = value end
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:IsShown() return self.shown end
    function w:CreateFontString() return widget() end
    function w:CreateTexture() return widget() end
    if name then _G[name] = w end
    all[#all + 1] = w
    return setmetatable(w, {__index = function() return noop end})
end
function CreateFrame(_, name) return widget(name) end
UIParent = widget()
SlashCmdList = {}
StaticPopupDialogs = {}
CANCEL = "Cancel"
local dbmKill
DBM = { RegisterCallback = function(_, event, fn) assert(event == "kill"); dbmKill = fn end }

local instance = {"The Deadmines", "party", 1, "Normal"}
function GetInstanceInfo() return unpack(instance) end
function GetRealZoneText() return instance[1] end
local function fire(event, ...)
    for _, w in ipairs(all) do
        if w.events[event] then w.scripts.OnEvent(w, event, ...) end
    end
end
local function death(npc, kind)
    fire("COMBAT_LOG_EVENT_UNFILTERED", 0, "UNIT_DIED", nil, nil, 0,
         ("0xF1%s0%02X%04X000001"):format(kind or "3", 0, npc))
end
local function textVisible(text)
    for _, w in ipairs(all) do
        if rawget(w, "text") == text then return true end
    end
end
assert(loadfile("InstanceBossChecklist.lua"))("InstanceBossChecklist", addon)
fire("PLAYER_ENTERING_WORLD")
assert(InstanceBossChecklistFrame:IsShown() and textVisible("Normal  ·  0 / 7 observed"))
local panel = InstanceBossChecklistFrame
local collapseButton, resetButton
for _, w in ipairs(all) do
    if rawget(w, "text") == "−" then collapseButton = w end
    if rawget(w, "text") == "New Run" then resetButton = w end
end
assert(panel.width < 278 and panel.height == 224)
collapseButton.scripts.OnClick()
assert(panel.height == 54 and not resetButton:IsShown() and collapseButton.text == "+")
death(639, "4"); assert(not InstanceBossChecklistRun.killed.edwinvancleef)
death(643); assert(not InstanceBossChecklistRun.killed.sneed)
death(642); assert(InstanceBossChecklistRun.killed.sneed)
assert(panel.height == 54 and textVisible("Normal  ·  1 / 7 observed"))
death(639); death(639)
assert(textVisible("Normal  ·  2 / 7 observed"))
collapseButton.scripts.OnClick()
assert(panel.height == 224 and resetButton:IsShown() and collapseButton.text == "−")

instance = {"Westfall", "none", 0}
fire("ZONE_CHANGED_NEW_AREA")
assert(not InstanceBossChecklistFrame:IsShown())
death(644); assert(not InstanceBossChecklistRun.killed.rhahkzor)
instance = {"Deadmines", "party", 1, "Normal"}
fire("PLAYER_ENTERING_WORLD")
assert(InstanceBossChecklistRun.killed.edwinvancleef)
local reset = StaticPopupDialogs.INSTANCE_BOSS_CHECKLIST_NEW_RUN
reset.OnAccept({data = "unrelated"})
assert(InstanceBossChecklistRun.killed.edwinvancleef)
reset.OnAccept({data = InstanceBossChecklistRun.key})
assert(not next(InstanceBossChecklistRun.killed))

instance = {"Utgarde Keep", "party", 2, "Heroic"}
fire("PLAYER_ENTERING_WORLD")
death(24201); assert(not next(InstanceBossChecklistRun.killed))
fire("PLAYER_REGEN_ENABLED")
death(24200); assert(not next(InstanceBossChecklistRun.killed))
death(24201); assert(InstanceBossChecklistRun.killed.skarvolddalronn)

instance = {"Icecrown Citadel", "raid", 1, "10 Player", 10, 1, true}
fire("PLAYER_ENTERING_WORLD")
dbmKill("kill", { combatInfo = { name = "Icecrown Gunship Battle" } })
assert(InstanceBossChecklistRun.killed.icecrowngunshipbattle)
instance[6] = 0
fire("PLAYER_DIFFICULTY_CHANGED")
assert(InstanceBossChecklistRun.killed.icecrowngunshipbattle)
print("Instance Boss Checklist catalogue, kill, persistence and reset tests passed.")
