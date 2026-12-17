-- A small stand-in for the game, only what this addon calls. Loaded by test files:
--   local newGame = dofile("tests/fake_game.lua"); local game = newGame()
--
--   game.load()                         -- every Lua file of SilencerForever.toc, in order, one shared ns
--   game.fire(event, ...)               -- every frame's OnEvent registered for the event
--   game.frame()                        -- runs the queued C_Timer.After callbacks
--   game.whisper(text, sender, lineID, guid, frames) -- every CHAT_MSG_WHISPER filter, `frames` times
--   game.slash(text)                    -- the addon's slash handler
--   game.printed, game.invited, game.cvars, game.lockdown, game.active, game.players,
--   game.tooltip, game.written, game.G (the addon's globals), game.ns
--
-- Three traps (see the plan's Global Constraints): reading a global the fake does not define
-- raises; calling a widget method not in its type's list (game.methods, game.bases) raises;
-- writing a global the addon may not write raises, and the allowed writes are recorded in
-- game.written. Addon files run with game.G, an empty proxy over the fake's definitions
-- (game.defined), as their environment, so the test runner's own globals stay untouched. Sources for every name, Blizzard's UI source for
-- build 1.60.1.70938 (Interface/AddOns/):
--   ChatFrameUtil.Add/RemoveMessageEventFilter   Blizzard_ChatFrameBase/Shared/ChatFrameFilters.lua:202-210
--   filter call (chatFrame, event, arg1..arg14)  Blizzard_ChatFrameBase/Mainline/ChatFrameOverrides.lua:323-324
--   first result true stops the other filters    Blizzard_ChatFrameBase/Shared/ChatFrameFilters.lua:147-157
--   C_ChatInfo.InChatMessagingLockdown           Blizzard_APIDocumentationGenerated/ChatInfoDocumentation.lua:293
--   C_RestrictedActions.IsAddOnRestrictionActive Blizzard_APIDocumentationGenerated/RestrictedActionsDocumentation.lua:55
--   Enum.AddOnRestrictionType / State            Blizzard_APIDocumentationGenerated/RestrictedActionsConstantsDocumentation.lua:6-33
--   C_PartyInfo.InviteUnit(targetName)           Blizzard_APIDocumentationGenerated/PartyInfoDocumentation.lua:357
--   GetPlayerInfoByGUID -> localizedClass, englishClass, ... (may return nothing)
--                                                Blizzard_APIDocumentationGenerated/PlayerScriptDocumentation.lua:837-858
--   GetServerTime                                Blizzard_APIDocumentationGenerated/SystemTimeDocumentation.lua:30
--   GetCVar(name)                                Blizzard_SharedXMLBase/CvarUtil.lua:17
--   C_Timer.After(seconds, callback)             Blizzard_APIDocumentationGenerated/UITimerDocumentation.lua:11
--   Frame:RegisterEvent                          Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua:1019
--   ScriptRegion:SetScript                       Blizzard_APIDocumentationGenerated/SimpleScriptRegionAPIDocumentation.lua:712
--   Frame:Show / Hide                            Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua:1539, 687
--   GameTooltip:SetOwner(owner, "ANCHOR_LEFT")   Blizzard_Minimap/Mainline/AddonCompartment.lua:63
--   GameTooltip:SetText / AddLine                Blizzard_Minimap/Mainline/Minimap.lua:301, 106

local TOC = "SilencerForever.toc"
local ADDON = "SilencerForever"

-- Globals the addon may write (the plan's Global Constraints). SlashCmdList.SILENCERFOREVER is a
-- field write, and a named frame is set by CreateFrame itself.
local ALLOWED_WRITES = {
    SilencerForeverDB = true, SLASH_SILENCERFOREVER1 = true, SLASH_SILENCERFOREVER2 = true,
    SilencerForever_OnCompartmentClick = true, SilencerForever_OnCompartmentEnter = true,
    SilencerForever_OnCompartmentLeave = true,
}

-- Globals the addon may read while they are unset.
local function allowedUnset(key)
    return key == "SilencerForeverDB" or (type(key) == "string" and key:match("^SLASH_") ~= nil)
end

return function()
    local game = {
        printed = {}, invited = {}, cvars = { whisperMode = "inline" }, lockdown = false,
        active = {}, players = {}, written = {}, calls = {},
        tooltip = { owner = nil, anchor = nil, lines = {}, shown = false },
    }
    -- Widget methods the addon may call, per widget type. A type also has the methods of the
    -- types in game.bases[type]. Each name is checked in Blizzard's source (header above); a later
    -- task adds a name to the type that really has it, never to every type.
    --   ScriptRegion: SetScript, Show, Hide (SimpleScriptRegionAPIDocumentation.lua:712, 751, 357)
    --   Frame: RegisterEvent (SimpleFrameAPIDocumentation.lua:1019) - Core/Init.lua's event frame
    --   GameTooltip: SetOwner, SetText, AddLine (Blizzard_Minimap/Mainline/AddonCompartment.lua:63,
    --   Minimap.lua:301, 106) - the compartment tooltip
    game.methods = {
        ScriptRegion = { SetScript = true, Show = true, Hide = true },
        Frame = { RegisterEvent = true },
        Button = {}, CheckButton = {}, EditBox = {}, GameTooltip = { SetOwner = true, SetText = true, AddLine = true },
        FontString = {}, Texture = {},
    }
    game.bases = {
        ScriptRegion = {},
        Frame = { "ScriptRegion" },
        Button = { "Frame" }, CheckButton = { "Button" }, EditBox = { "Frame" }, GameTooltip = { "Frame" },
        FontString = { "ScriptRegion" }, Texture = { "ScriptRegion" },
    }
    local function hasMethod(widgetType, key)
        local own = game.methods[widgetType]
        if not own then error("the fake has no widget type " .. tostring(widgetType), 3) end
        if own[key] then return true end
        for _, base in ipairs(game.bases[widgetType] or {}) do
            if hasMethod(base, key) then return true end
        end
        return false
    end

    local frames = {}          -- every frame CreateFrame made, in order
    local timers = {}          -- queued C_Timer.After callbacks
    local filters = {}         -- event -> array of filter functions

    local BEHAVIOUR = {
        RegisterEvent = function(this, event) this._events[event] = true end,
        SetScript = function(this, script, fn) this._scripts[script] = fn end,
        Show = function(this) this._shown = true end,
        Hide = function(this) this._shown = false end,
    }

    -- The owner's widget rule (Trader/tests/fake_game.lua:346-370), with one change: a method
    -- not in the widget type's allow-list raises. A parentKey child is taken to be a Frame until a
    -- task that builds templates says otherwise.
    local newWidget
    newWidget = function(label, widgetType)
        hasMethod(widgetType, "")                       -- raises for a type the fake does not have
        local widget = { _label = label, _type = widgetType, _events = {}, _scripts = {}, _shown = true, _last = {} }
        return setmetatable(widget, {
            __index = function(self, key)
                if type(key) == "string" and key:match("^%l") then return nil end
                local value
                if type(key) == "string" and hasMethod(widgetType, key) then
                    value = function(this, ...)
                        game.calls[#game.calls + 1] = { label, key, ... }
                        this._last[key] = { n = select("#", ...), ... }
                        local behave = BEHAVIOUR[key]
                        if behave then return behave(this, ...) end
                    end
                elseif type(key) == "string" and key:match("^%u") and not key:match("^Set")
                    and not key:match("^Get") then
                    value = newWidget(label .. "." .. key, "Frame")    -- a child by parentKey
                    -- Calling a child as a method is a method the fake does not know.
                    getmetatable(value).__call = function()
                        error("widget method " .. key .. " is not in the fake's allow-list for "
                            .. widgetType, 2)
                    end
                else
                    error("widget method " .. tostring(key) .. " is not in the fake's allow-list for "
                        .. widgetType, 2)
                end
                rawset(self, key, value)
                return value
            end,
        })
    end

    -- G holds the fake's definitions; the addon runs in game.G, an empty proxy over it (below).
    local G = {}
    game.defined = G

    -- Plain Lua (the client has these). pcall and xpcall are left out on purpose: the addon
    -- must not use them.
    for _, name in ipairs({ "string", "table", "math", "select", "type", "pairs", "ipairs", "next",
        "tostring", "tonumber", "error", "assert", "unpack", "setmetatable", "getmetatable",
        "rawget", "rawset", "rawequal" }) do
        G[name] = _G[name]
    end

    G.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
        game.printed[#game.printed + 1] = table.concat(parts, " ")
    end

    G.Enum = {
        AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4, Chat = 5 },
        AddOnRestrictionState = { Inactive = 0, Activating = 1, Active = 2 },
    }
    local TYPE_NAME = {}
    for name, value in pairs(G.Enum.AddOnRestrictionType) do TYPE_NAME[value] = name end

    G.C_ChatInfo = {
        InChatMessagingLockdown = function() return game.lockdown == true end,
    }
    G.C_RestrictedActions = {
        IsAddOnRestrictionActive = function(t)
            if TYPE_NAME[t] == nil then error("IsAddOnRestrictionActive: bad type " .. tostring(t), 2) end
            return game.active[TYPE_NAME[t]] == true
        end,
    }
    G.C_PartyInfo = {
        InviteUnit = function(name)
            if type(name) ~= "string" then error("InviteUnit: targetName must be a string", 2) end
            game.invited[#game.invited + 1] = name
        end,
    }
    G.C_Timer = {
        After = function(seconds, callback)
            if type(seconds) ~= "number" or type(callback) ~= "function" then
                error("C_Timer.After(seconds, callback)", 2)
            end
            timers[#timers + 1] = callback
        end,
    }
    G.ChatFrameUtil = {
        AddMessageEventFilter = function(event, callback)
            if type(event) ~= "string" or type(callback) ~= "function" then
                error("AddMessageEventFilter(event, callback)", 2)
            end
            local list = filters[event] or {}
            filters[event] = list
            for _, f in ipairs(list) do if f == callback then return end end   -- the client dedups
            list[#list + 1] = callback
        end,
        RemoveMessageEventFilter = function(event, callback)
            local list = filters[event]
            if not list then return end
            for i, f in ipairs(list) do
                if f == callback then table.remove(list, i); return end
            end
        end,
    }
    game.filters = filters

    G.GetPlayerInfoByGUID = function(guid)
        if guid == nil then error("GetPlayerInfoByGUID: guid is not nilable", 2) end
        local p = game.players[guid]
        if not p then return end
        return unpack(p)
    end
    game.now = 1000
    G.GetServerTime = function() return game.now end
    G.GetCVar = function(name) return game.cvars[name] end
    G.SlashCmdList = {}

    G.CreateFrame = function(frameType, name, parent, template)
        local frame = newWidget(name or frameType, frameType)
        frame._parent, frame._template = parent, template
        frames[#frames + 1] = frame
        if name then                                  -- the client sets it, not the addon's code
            if name:sub(1, #"SilencerForever") ~= "SilencerForever" then
                error("CreateFrame: global frame name " .. name .. " is not SilencerForever...", 2)
            end
            G[name] = frame
        end
        return frame
    end
    game.frames = frames

    local tooltip = newWidget("GameTooltip", "GameTooltip")
    G.GameTooltip = tooltip
    BEHAVIOUR.SetOwner = function(this, owner, anchor)
        if this == tooltip then
            game.tooltip.owner, game.tooltip.anchor, game.tooltip.lines = owner, anchor, {}
        end
    end
    BEHAVIOUR.SetText = function(this, text)
        if this == tooltip then game.tooltip.lines = { text } end
    end
    BEHAVIOUR.AddLine = function(this, text)
        if this == tooltip then game.tooltip.lines[#game.tooltip.lines + 1] = text end
    end
    BEHAVIOUR.Show = function(this)
        this._shown = true
        if this == tooltip then game.tooltip.shown = true end
    end
    BEHAVIOUR.Hide = function(this)
        this._shown = false
        if this == tooltip then game.tooltip.shown = false end
    end

    -- The traps on the addon's globals. game.G stays empty, so every read and every write of a
    -- global goes through these two functions: a read of a name the fake does not have raises
    -- (except the allowed-unset ones), a write of a name the Global Constraints do not allow raises
    -- (overwriting one of the fake's own names too), an allowed write is recorded.
    local proxy = setmetatable({}, {
        __index = function(_, key)
            local value = G[key]
            if value ~= nil or allowedUnset(key) then return value end
            error("the code reads the global " .. tostring(key) .. ", which the fake game does not have", 2)
        end,
        __newindex = function(_, key, value)
            if not ALLOWED_WRITES[key] then
                error("the code writes the global " .. tostring(key) .. ", which the addon may not write", 2)
            end
            game.written[key] = true
            G[key] = value
        end,
    })
    game.G = proxy

    -- The saved table as the client sets it before ADDON_LOADED (not an addon write).
    function game.setSaved(saved) G.SilencerForeverDB = saved end

    -- Runs Lua source in the addon's environment, with (ADDON, game.ns), as a test-only addon file.
    function game.run(source)
        local chunk = assert(loadstring(source, "=game.run"))
        setfenv(chunk, proxy)
        return chunk(ADDON, game.ns)
    end

    function game.load()
        game.ns = {}
        for line in io.lines(TOC) do
            line = line:gsub("\r$", "")
            local path = line:match("^%s*([%w_\\/%.%-]+%.lua)%s*$")
            if path then
                local chunk = assert(loadfile((path:gsub("\\", "/"))))
                setfenv(chunk, proxy)
                chunk(ADDON, game.ns)
            end
        end
        return game.ns
    end

    function game.fire(event, ...)
        for _, frame in ipairs(frames) do
            local onEvent = frame._scripts.OnEvent
            if frame._events[event] and onEvent then onEvent(frame, event, ...) end
        end
    end

    function game.frame()
        local due = timers
        timers = {}
        for _, fn in ipairs(due) do fn() end
    end
    function game.pendingTimers() return #timers end

    -- CHAT_MSG_WHISPER's 14 arguments after chatFrame, event (ChatFrameOverrides.lua:323-324):
    -- text, playerName, languageName, channelName, playerName2, specialFlags, zoneChannelID,
    -- channelIndex, channelBaseName, languageID, lineID, guid, bnSenderID, isMobile.
    -- Returns one answer per chat tab.
    function game.whisper(text, sender, lineID, guid, count)
        local answers = {}
        for i = 1, count or 1 do
            local chatFrame = { name = "ChatFrame" .. i }
            local hide = false
            local list = {}
            for k, f in ipairs(filters.CHAT_MSG_WHISPER or {}) do list[k] = f end
            for _, f in ipairs(list) do
                hide = f(chatFrame, "CHAT_MSG_WHISPER", text, sender, "Common", "", "", "", 0, 0, "",
                    7, lineID, guid, 0, false)
                if hide then break end
            end
            answers[i] = hide and true or false
        end
        return answers
    end

    function game.slash(text)
        local handler = G.SlashCmdList.SILENCERFOREVER
        if not handler then error("no slash handler SILENCERFOREVER", 2) end
        handler(text, nil)
    end

    -- Helpers for tests.
    function game.printedHas(fragment)
        for _, line in ipairs(game.printed) do
            if line:find(fragment, 1, true) then return true end
        end
        return false
    end
    function game.filterCount(event)
        return #(filters[event or "CHAT_MSG_WHISPER"] or {})
    end

    return game
end
