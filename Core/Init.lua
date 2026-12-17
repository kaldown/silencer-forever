local ADDON_NAME, ns = ...

local Text = ns.Text

-- One hidden frame dispatches game events. Arguments pass through untouched and are never read
-- here: some events (CHAT_MSG_WHISPER) may carry values hidden from addons.
local eventFrame = CreateFrame("Frame")
local handlers = {}

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do list[i](...) end
end)

function ns.RegisterEvent(event, fn)
    local list = handlers[event]
    if not list then
        list = {}
        handlers[event] = list
        eventFrame:RegisterEvent(event)
    end
    list[#list + 1] = fn
end

-- Made at load, not at ADDON_LOADED: it needs no saved settings, and a restriction event that
-- arrived first must not find it missing.
ns.lock = ns.Lock.New()

function ns.Print(text) print(Text.PREFIX .. text) end

local function printLines(lines)
    for _, line in ipairs(lines) do ns.Print(line) end
end
ns.PrintLines = printLines

-- Replaced by UI/Window.lua and UI/Diag.lua when they load; callers look them up on ns.
function ns.ShowWindow() end
function ns.ToggleWindow() end
function ns.ShowDiag() end

function ns.TabMode() return GetCVar("whisperMode") ~= "inline" end

function ns.IsLocked()
    return ns.lock:IsLocked(C_ChatInfo.InChatMessagingLockdown(), function(name)
        return C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType[name])
    end)
end

function ns.Status() return ns.Lock.Status(ns.db.enabled, ns.IsLocked()) end

function ns.SetEnabled(on, silent)
    on = on and true or false
    if ns.db.enabled == on then return end
    ns.db.enabled = on
    if on then
        ns.Chat.Register()
        if not silent then
            ns.Print(Text.On(ns.db.keyword))
            if ns.TabMode() then ns.Print(Text.TabNotice()) end
        end
        ns.Fire("STATE_CHANGED")
    else
        ns.Chat.Unregister()
        ns.lists:Clear()
        ns.Print(Text.Off())
        ns.Fire("STATE_CHANGED")
        ns.Fire("LISTS_CHANGED")
    end
end

function ns.Toggle() ns.SetEnabled(not ns.db.enabled) end

-- A row that already left its list (the cap dropped it, the filter was turned off) does nothing.
function ns.Invite(entry)
    if not ns.lists:Remove(entry.list, entry) then return end
    C_PartyInfo.InviteUnit(entry.sender)
    ns.Print(Text.Invited(entry.name))
    ns.Fire("LISTS_CHANGED")
end

function ns.Dismiss(entry)
    if ns.lists:Remove(entry.list, entry) then ns.Fire("LISTS_CHANGED") end
end

function ns.ClearLists()
    ns.lists:Clear()
    ns.Fire("LISTS_CHANGED")
end

function ns.SetKeyword(word)
    local ok, warning = ns.Settings.SetKeyword(ns.db, word)
    if not ok then return false end
    ns.Print(Text.MatchSet(ns.db.keyword))
    if warning == "blocked" then ns.Print(Text.MatchAlsoBlocked(ns.db.keyword)) end
    ns.Fire("SETTINGS_CHANGED")
    return true
end

ns.RegisterEvent("ADDON_LOADED", function(name)
    if name ~= ADDON_NAME then return end
    SilencerForeverDB = ns.Settings.Load(SilencerForeverDB)
    ns.db = SilencerForeverDB
    ns.lists = ns.Lists.New()
    ns.seen = ns.Lists.NewSeen()
    ns.state = { db = ns.db, lists = ns.lists, seen = ns.seen }
    -- Not SetEnabled: it compares with db.enabled and would do nothing. No print before login.
    if ns.db.enabled then ns.Chat.Register() end
end)

ns.RegisterEvent("PLAYER_LOGIN", function()
    if ns.db.enabled then ns.Print(Text.Login(ns.db.keyword)) end
end)

ns.RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", function(restrictionType, state)
    for name, value in pairs(Enum.AddOnRestrictionType) do
        if value == restrictionType then
            ns.lock:OnEvent(name, state ~= Enum.AddOnRestrictionState.Inactive)
        end
    end
    ns.Fire("STATE_CHANGED")
end)

ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
    ns.lock:Reset()
    -- Seed the event-tracked states from the client: the polled answer is false during any later
    -- ADDON_RESTRICTION_STATE_CHANGED (RestrictedActionsDocumentation.lua:58), and this event is not
    -- inside that dispatch.
    for _, name in ipairs(ns.Lock.TYPES) do
        ns.lock:OnEvent(name, C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType[name]))
    end
    ns.Fire("STATE_CHANGED")
end)

-- The addon compartment (TOC AddonCompartmentFunc*; Blizzard_Minimap/Mainline/AddonCompartment.lua).
function SilencerForever_OnCompartmentClick(addonName, buttonName)
    if buttonName == "RightButton" then ns.Toggle() else ns.ToggleWindow() end
end

function SilencerForever_OnCompartmentEnter(addonName, menuButton)
    GameTooltip:SetOwner(menuButton, "ANCHOR_LEFT")
    GameTooltip:SetText("Silencer")
    GameTooltip:AddLine(Text.BadgeLabel(ns.Status()))
    GameTooltip:AddLine("Match word: " .. ns.db.keyword)
    GameTooltip:AddLine("Left click: window")
    GameTooltip:AddLine("Right click: filter on / off")
    GameTooltip:Show()
end

function SilencerForever_OnCompartmentLeave()
    GameTooltip:Hide()
end
