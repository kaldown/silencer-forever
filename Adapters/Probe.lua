local ADDON_NAME, ns = ...

-- Read-only observations for /sil diag: the addon's state now, a log of restriction changes, and a
-- log of whispers seen by the CHAT_MSG_WHISPER event against those the chat filter answered.
-- Nothing here changes a setting, a list or a frame. The logs live in memory only.
--
-- Outside the chat filter a whisper's text, sender and guid may be hidden values
-- (CHAT_MSG_WHISPER is SecretInChatMessagingLockdown, ChatInfoDocumentation.lua:2592-2617), and so
-- may UnitName's returns (SecretWhenUnitNameIdentityRestricted, UnitDocumentation.lua:2489-2503).
-- Such a value is only ever handed to type() and canaccessvalue(); it is never compared, measured,
-- joined, formatted, stored or used as a table key. lineID is NeverSecret.

local Probe = {}
ns.Probe = Probe

local LOG_CAP = 40

local restrictionLog = {}   -- strings
local whisperLog = {}       -- { time, lineID, readable, locked, filter }

local function push(log, item)
    log[#log + 1] = item
    while #log > LOG_CAP do table.remove(log, 1) end
end

local function nameOf(enumTable, value)
    for name, v in pairs(enumTable) do
        if v == value then return name end
    end
    return tostring(value)
end

local function yesNo(v) return v and "yes" or "no" end

-- A readable value as text: a string in double quotes, anything else through tostring.
local function shown(v)
    if type(v) == "string" then return '"' .. v .. '"' end
    return tostring(v)
end

-- A value that may be hidden. type() answers for a hidden value too (Blizzard_SharedXML/Dump.lua:98
-- asks it before canaccessvalue, :113); canaccessvalue does not take nil (FrameScriptDocumentation.lua:73).
local function readable(v)
    return type(v) == "nil" or canaccessvalue(v)
end

local function shownMaybeHidden(v)
    if not readable(v) then return "<hidden>" end
    return shown(v)
end

-- Every byte outside printable ASCII, and "|" (it starts an escape code in the client's text),
-- becomes \<decimal>, so the line can be pasted back as it is.
local function plain(line)
    return (line:gsub("[^ -{}~]", function(c) return "\\" .. c:byte() end))
end

ns.RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", function(restrictionType, state)
    push(restrictionLog, date("%H:%M:%S") .. " " .. nameOf(Enum.AddOnRestrictionType, restrictionType)
        .. " " .. nameOf(Enum.AddOnRestrictionState, state))
end)

-- The event's own registration, apart from the filter. Argument 1 (text) is passed to
-- canaccessvalue and nothing else; argument 11 (lineID) is never hidden.
ns.RegisterEvent("CHAT_MSG_WHISPER", function(...)
    local text = ...
    local lineID = select(11, ...)
    local entry = {
        time = date("%H:%M:%S"),
        lineID = lineID,
        readable = readable(text),
        locked = ns.IsLocked(),
        filter = "pending",
    }
    push(whisperLog, entry)
    -- The filter runs when the chat frames handle the same event; one frame later it has answered
    -- or it never will. ns.seen keeps an answer per line, so two lines in one frame both resolve.
    C_Timer.After(0, function()
        local answered = lineID ~= nil and ns.seen ~= nil and ns.seen:Get(lineID) ~= nil
        entry.filter = answered and "called" or "not called"
    end)
end)

local function addLastWhisper(out)
    local last = ns.Chat.last
    if not last then
        out[#out + 1] = "last filtered whisper: none"
        return
    end
    -- Recorded inside the filter, where every value is readable.
    out[#out + 1] = "last filtered whisper: sender " .. shown(last.sender) .. " key " .. shown(last.key)
        .. " class " .. tostring(last.class) .. " lineID " .. tostring(last.lineID)
        .. " textLength " .. tostring(last.textLength) .. " calls " .. tostring(last.calls)
        .. " hide " .. yesNo(last.hide)
end

function Probe.Lines()
    local out = {}
    out[#out + 1] = "Silencer diagnostics"
    out[#out + 1] = "version: " .. tostring(C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version"))

    local build = { n = select("#", GetBuildInfo()), GetBuildInfo() }
    local parts = {}
    for i = 1, build.n do parts[i] = shown(build[i]) end
    out[#out + 1] = "build: " .. table.concat(parts, " ")

    local db = ns.db
    if db then
        out[#out + 1] = "status: " .. tostring(ns.Status())
        out[#out + 1] = "enabled: " .. yesNo(db.enabled)
        out[#out + 1] = "match word: " .. shown(db.keyword)
    else
        out[#out + 1] = "settings: not loaded"
    end
    out[#out + 1] = "filter registered: " .. yesNo(ns.Chat.IsRegistered())
    out[#out + 1] = "whisperMode: " .. shown(GetCVar("whisperMode"))
    out[#out + 1] = "loadDeprecationFallbacks: " .. shown(GetCVar("loadDeprecationFallbacks"))
    out[#out + 1] = "InChatMessagingLockdown: " .. yesNo(C_ChatInfo.InChatMessagingLockdown())
    for t = 0, 5 do
        out[#out + 1] = "restriction " .. t .. " " .. nameOf(Enum.AddOnRestrictionType, t) .. ": active="
            .. yesNo(C_RestrictedActions.IsAddOnRestrictionActive(t))
    end
    out[#out + 1] = "RegionalUniqueNamesEnabled: " .. yesNo(RegionalUniqueNamesEnabled())

    local name, server = UnitName("player")
    out[#out + 1] = "UnitName player: " .. shownMaybeHidden(name) .. " " .. shownMaybeHidden(server)

    local lists = ns.lists
    if lists then
        out[#out + 1] = "lists: matched " .. lists:Count("matched") .. " silenced " .. lists:Count("silenced")
            .. " blocked " .. lists:Count("blocked")
    end
    addLastWhisper(out)

    out[#out + 1] = "restriction log (" .. #restrictionLog .. ", newest last):"
    for _, line in ipairs(restrictionLog) do out[#out + 1] = line end
    out[#out + 1] = "whisper log (" .. #whisperLog .. ", newest last):"
    for _, e in ipairs(whisperLog) do
        out[#out + 1] = e.time .. " line " .. tostring(e.lineID) .. " readable=" .. yesNo(e.readable)
            .. " locked=" .. yesNo(e.locked) .. " filter=" .. e.filter
    end

    for i = 1, #out do out[i] = plain(out[i]) end
    return out
end
