-- /sil diag: the probe's lines and the copyable window, through tests/fake_game.lua.
--
-- Hidden values are game.secret() sentinels: they raise when joined, measured, compared with <,
-- indexed, called or turned into text. Lua 5.1 cannot trap `==` against a string, nor a hidden
-- value used as a table key, so these tests cannot catch those two uses; the code must not do them.
local newGame = dofile("tests/fake_game.lua")

local function started()
    local game = newGame()
    game.load()
    game.fire("ADDON_LOADED", "SilencerForever")
    return game, game.ns
end

local function has(lines, fragment)
    for _, line in ipairs(lines) do
        if line:find(fragment, 1, true) then return true end
    end
    return false
end

local function lineWith(lines, fragment)
    for _, line in ipairs(lines) do
        if line:find(fragment, 1, true) then return line end
    end
end

local function plainAscii(lines)
    for i, line in ipairs(lines) do
        if type(line) ~= "string" then error("line " .. i .. " is a " .. type(line), 2) end
        if line:find("[^ -{}~]") then error("line " .. i .. " is not plain ASCII: " .. line, 2) end
    end
end

test("diag: Lines are plain ASCII strings and name the state", function()
    local game, ns = started()
    local lines = ns.Probe.Lines()
    plainAscii(lines)
    eq(has(lines, "version: 0.1.0"), true, "version")
    eq(has(lines, '"1.60.1" "70938" "Dec 1 2026" 16001 "Version 1.60.1" "Release"'), true, "build")
    eq(has(lines, "status: OFF"), true, "status")
    eq(has(lines, "filter registered: no"), true, "registered")
    eq(has(lines, 'whisperMode: "inline"'), true, "whisperMode")
    eq(has(lines, 'loadDeprecationFallbacks: "0"'), true, "fallbacks")
    eq(has(lines, "InChatMessagingLockdown: no"), true, "lockdown")
    eq(has(lines, "restriction 1 Encounter: active=no"), true, "restriction type")
    eq(has(lines, "restriction 5 Chat: active=no"), true, "restriction type 5")
    eq(has(lines, "RegionalUniqueNamesEnabled: no"), true, "regional")
    eq(has(lines, 'UnitName player: "Testchar" nil'), true, "unit name")
    eq(has(lines, "lists: matched 0 silenced 0 blocked 0"), true, "lists")
    eq(has(lines, "last filtered whisper: none"), true, "no whisper yet")
end)

test("diag: Lines before ADDON_LOADED do not raise", function()
    local game = newGame()
    game.load()
    local lines = game.ns.Probe.Lines()
    plainAscii(lines)
    eq(has(lines, "settings: not loaded"), true)
end)

test("diag: the last filtered whisper shows sender and key in quotes", function()
    local game, ns = started()
    game.slash("on")
    game.players["Player-1"] = { "Mage", "MAGE" }
    game.whisper("inv pls", "Annabel-Lee", 101, "Player-1", 2)
    local lines = ns.Probe.Lines()
    plainAscii(lines)
    local line = lineWith(lines, '"Annabel-Lee"')
    eq(line ~= nil, true, "sender")
    eq(has(lines, '"Annabel Lee"'), true, "key")
    eq(has(lines, "class MAGE"), true, "class")
    eq(has(lines, "lineID 101"), true, "lineID")
    eq(has(lines, "textLength 7"), true, "textLength")
    eq(has(lines, "calls 2"), true, "calls")
    eq(has(lines, "hide yes"), true, "hide")
    eq(has(lines, "status: ON"), true, "status")
    eq(has(lines, "filter registered: yes"), true, "registered")
    eq(has(lines, "lists: matched 1 silenced 0 blocked 0"), true, "lists")
end)

test("diag: a sender outside plain ASCII is escaped, not dropped", function()
    local game, ns = started()
    game.slash("on")
    game.whisper("inv", "\195\133sa|x", 7, "G")
    local lines = ns.Probe.Lines()
    plainAscii(lines)
    eq(has(lines, '"\\195\\133sa\\124x"'), true)
end)

test("diag: restriction events are logged with time, type and state", function()
    local game, ns = started()
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    game.clock = "12:35:00"
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 2)
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 0)
    local lines = ns.Probe.Lines()
    plainAscii(lines)
    eq(has(lines, "12:34:56 Encounter Activating"), true, "activating")
    eq(has(lines, "12:35:00 Encounter Active"), true, "active")
    eq(has(lines, "12:35:00 Chat Inactive"), true, "inactive")
end)

test("diag: the logs keep the newest 40 lines each", function()
    local game, ns = started()
    for i = 1, 45 do
        game.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, i % 2 == 1 and 2 or 0)
        game.whisperEvent("hi", "A-B", 1000 + i, "G")
    end
    game.frame()
    local lines = ns.Probe.Lines()
    local restrictions, whispers = 0, 0
    for _, line in ipairs(lines) do
        if line:find(" Combat Active", 1, true) or line:find(" Combat Inactive", 1, true) then
            restrictions = restrictions + 1
        end
        if line:find(" line 10%d%d ") then whispers = whispers + 1 end
    end
    eq(restrictions, 40, "restriction lines")
    eq(whispers, 40, "whisper lines")
    eq(has(lines, "line 1005 "), false, "oldest dropped")
    eq(has(lines, "line 1006 "), true, "kept")
    eq(has(lines, "line 1045 "), true, "newest")
    local lastWhisper
    for i, line in ipairs(lines) do if line:find("line 1045 ", 1, true) then lastWhisper = i end end
    eq(lastWhisper, #lines, "newest last")
end)

test("diag: a whisper event the filter also saw reads filter=called one frame later", function()
    local game, ns = started()
    game.slash("on")
    game.whisperEvent("inv", "A-B", 55, "G")
    game.whisper("inv", "A-B", 55, "G")
    local before = lineWith(ns.Probe.Lines(), "line 55 ")
    eq(before ~= nil, true, "logged")
    eq(before:find("readable=yes locked=no filter=pending", 1, true) ~= nil, true, before)
    game.frame()
    local after = lineWith(ns.Probe.Lines(), "line 55 ")
    eq(after, "12:34:56 line 55 readable=yes locked=no filter=called")
end)

test("diag: a whisper event the filter never saw reads filter=not called", function()
    local game, ns = started()
    game.whisperEvent("inv", "A-B", 56, "G")
    game.frame()
    eq(lineWith(ns.Probe.Lines(), "line 56 "), "12:34:56 line 56 readable=yes locked=no filter=not called")
end)

test("diag: two lines filtered in the same frame both read filter=called", function()
    local game, ns = started()
    game.slash("on")
    game.whisperEvent("inv", "A-B", 60, "G1")
    game.whisper("inv", "A-B", 60, "G1")
    game.whisperEvent("hello", "C-D", 61, "G2")
    game.whisper("hello", "C-D", 61, "G2")
    game.frame()
    local lines = ns.Probe.Lines()
    eq(lineWith(lines, "line 60 "):find("filter=called", 1, true) ~= nil, true, "60")
    eq(lineWith(lines, "line 61 "):find("filter=called", 1, true) ~= nil, true, "61")
end)

test("diag: a whisper event with hidden text, sender and guid reads readable=no, no error", function()
    local game, ns = started()
    game.slash("on")
    game.lockdown = true
    game.whisperEvent(game.secret(), game.secret(), 70, game.secret())
    game.frame()
    local lines = ns.Probe.Lines()
    plainAscii(lines)
    eq(lineWith(lines, "line 70 "), "12:34:56 line 70 readable=no locked=yes filter=not called")
    eq(has(lines, "InChatMessagingLockdown: yes"), true, "lockdown")
    eq(has(lines, "status: PAUSED"), true, "status")
end)

test("diag: UnitName answering two hidden values prints <hidden> twice, no error", function()
    local game, ns = started()
    game.unitName = { game.secret(), game.secret() }
    local lines = ns.Probe.Lines()
    plainAscii(lines)
    eq(has(lines, "UnitName player: <hidden> <hidden>"), true)
end)

test("diag: the fake's hidden value raises where the client would", function()
    local game = newGame()
    local s = game.secret()
    eq(pcall(function() return "x" .. s end), false, "join")
    eq(pcall(function() return #s end), false, "length")
    eq(pcall(function() return s < s end), false, "compare")
    eq(pcall(tostring, s), false, "tostring")
    eq(pcall(function() return s.x end), false, "index")
    eq(game.G.canaccessvalue(s), false, "canaccessvalue")
    eq(game.G.canaccessvalue("x"), true, "canaccessvalue plain")
    eq(pcall(game.G.canaccessvalue, nil), false, "nil is not allowed")
end)

test("diag: /sil diag in combat prints the not-in-combat line and builds nothing", function()
    local game, ns = started()
    game.fire("PLAYER_REGEN_DISABLED")
    game.combat = true
    local framesBefore = #game.frames
    game.slash("diag")
    eq(game.printedHas(ns.Text.NotInCombat()), true, "printed")
    eq(#game.frames, framesBefore, "no frame")
    eq(rawget(game.defined, "SilencerForeverDiagFrame"), nil, "no window")
end)

test("diag: /sil diag opens one reused window with the probe's text, selected", function()
    local game, ns = started()
    game.slash("diag")
    local f = game.defined.SilencerForeverDiagFrame
    eq(f ~= nil, true, "window")
    eq(f._template, "ButtonFrameTemplate", "template")
    eq(f._shown, true, "shown")
    eq(f._last.SetTitle[1], "Silencer diagnostics", "title")
    eq(game.G.UISpecialFrames[1], "SilencerForeverDiagFrame", "ESC")
    eq(#game.portraitHidden, 1, "portrait hidden")
    eq(#game.scrollPairs, 1, "scroll bar joined")
    eq(f.onCloseCallback(), false, "close button does not go on to the panel manager")
    eq(f._shown, false, "close button hides")
    game.slash("diag")
    eq(f._shown, true, "shown again")
    local edit = f.Edit
    eq(edit._text, table.concat(ns.Probe.Lines(), "\n"), "text")
    eq(edit._editBox._last.HighlightText ~= nil, true, "selected")
    local frames = #game.frames
    game.slash("diag")
    eq(#game.frames, frames, "reused")
    eq(#game.G.UISpecialFrames, 1, "ESC entry once")
    -- ESC while the text has the keyboard closes the window.
    local cb = edit._callbacks.OnEscapePressed
    cb.fn(cb.owner)
    eq(f._shown, false, "ESC in the edit box")
end)

test("diag: the window keeps no place in the client's layout cache", function()
    local game = started()
    game.slash("diag")
    local f = game.defined.SilencerForeverDiagFrame
    eq(f._last.SetDontSavePosition ~= nil, true, "called")
    eq(f._last.SetDontSavePosition[1], true, "no layout-cache position")
end)

test("diag: ShowText shows any title and lines", function()
    local game, ns = started()
    ns.ShowText("Other", { "a", "b" })
    local f = game.defined.SilencerForeverDiagFrame
    eq(f._last.SetTitle[1], "Other")
    eq(f.Edit._text, "a\nb")
end)

test("diag: combat hides the open window and the fight's end brings it back", function()
    local game = started()
    game.slash("diag")
    local f = game.defined.SilencerForeverDiagFrame
    game.fire("PLAYER_REGEN_DISABLED")
    game.combat = true
    eq(f._shown, false, "hidden in combat")
    game.combat = false
    game.fire("PLAYER_REGEN_ENABLED")
    eq(f._shown, true, "back after")
    -- Closed before the fight: stays closed.
    f.onCloseCallback()
    game.fire("PLAYER_REGEN_DISABLED")
    game.combat = true
    game.combat = false
    game.fire("PLAYER_REGEN_ENABLED")
    eq(f._shown, false, "stays closed")
end)

test("diag: combat events before the window exists do nothing", function()
    local game = started()
    game.fire("PLAYER_REGEN_DISABLED")
    game.fire("PLAYER_REGEN_ENABLED")
    eq(rawget(game.defined, "SilencerForeverDiagFrame"), nil)
end)
