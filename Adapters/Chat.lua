local ADDON_NAME, ns = ...

local Chat = {}
ns.Chat = Chat

-- The client returns the localized class name first (GetPlayerInfoByGUID); it may return nothing.
local function classOf(guid)
    local localizedClass, englishClass = GetPlayerInfoByGUID(guid)
    return englishClass, localizedClass
end

-- The class the last lookup found, for ns.Chat.last.
local lookedUp
local function classOfNoted(guid)
    local class, classLocal = classOf(guid)
    lookedUp = class
    return class, classLocal
end

-- Change notices never run inside the filter: one timer per frame at most, so a listener's
-- error can never change the filter's answers.
local pending = false
local function fireListsChanged()
    pending = false
    ns.Fire("LISTS_CHANGED")
end

-- Called once per chat tab that shows the line. Returns Intake's answer and nothing else.
local function filter(chatFrame, event, text, sender, ...)
    local lineID, guid = select(9, ...)
    local first = lineID == nil or ns.seen:Get(lineID) == nil
    lookedUp = nil
    local now = GetServerTime()
    local hide = ns.Intake.Handle(ns.state, text, sender, guid, lineID, classOfNoted, now)
    local last = Chat.last
    if first then
        Chat.last = {
            sender = sender,
            key = ns.Names.Key(sender),
            class = lookedUp,
            lineID = lineID,
            textLength = type(text) == "string" and #text or nil,
            calls = 1,
            hide = hide,
            at = now,
        }
        if hide and not pending then
            pending = true
            C_Timer.After(0, fireListsChanged)
        end
    elseif last and last.lineID == lineID then
        last.calls = last.calls + 1
    end
    return hide
end

local registered = false

function Chat.Register()
    ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_WHISPER", filter)
    registered = true
end

function Chat.Unregister()
    ChatFrameUtil.RemoveMessageEventFilter("CHAT_MSG_WHISPER", filter)
    registered = false
end

function Chat.IsRegistered() return registered end
