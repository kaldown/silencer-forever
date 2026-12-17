-- Start-up, the chat filter and the slash commands, through tests/fake_game.lua.
local newGame = dofile("tests/fake_game.lua")

local function started(saved)
    local game = newGame()
    if saved then game.setSaved(saved) end
    game.load()
    game.fire("ADDON_LOADED", "SilencerForever")
    return game, game.ns
end

local function on(game)
    game.slash("on")
    game.printed = {}
    return game
end

local function count(t) local n = 0; for _ in pairs(t) do n = n + 1 end; return n end

test("wiring: first start, no saved table: off, no filter, nothing printed", function()
    local game = started()
    eq(game.G.SilencerForeverDB.enabled, false, "enabled")
    eq(game.filterCount(), 0, "filters")
    eq(#game.printed, 0, "printed")
end)

test("wiring: ADDON_LOADED for another addon does nothing", function()
    local game = newGame()
    game.load()
    game.fire("ADDON_LOADED", "SomeOtherAddon")
    eq(game.ns.db, nil, "db")
end)

test("wiring: /sil on registers one filter, prints one line, a whisper is held", function()
    local game, ns = started()
    game.slash("on")
    eq(game.filterCount(), 1, "filters")
    eq(#game.printed, 1, "printed")
    eq(game.printedHas("Filter ON - match word: inv"), true, "on line")
    game.players["Player-1"] = { "Mage", "MAGE" }
    local answers = game.whisper("inv pls", "Annabel-Lee", 101, "Player-1")
    eq(answers[1], true, "answer")
    eq(ns.lists:Count("matched"), 1, "matched")
    local e = ns.lists:Get("matched")[1]
    eq(e.class, "MAGE", "class"); eq(e.classLocal, "Mage", "classLocal")
    eq(e.name, "Annabel Lee", "name"); eq(e.sender, "Annabel-Lee", "sender")
    eq(e.time, 1000, "time")
end)

test("wiring: unknown guid gives no class and still holds the whisper", function()
    local game, ns = started()
    on(game)
    eq(game.whisper("inv", "A-B", 5, "Player-unknown")[1], true)
    eq(ns.lists:Get("matched")[1].class, nil)
end)

test("wiring: LISTS_CHANGED fires after the frame, once for two whispers", function()
    local game, ns = started()
    on(game)
    local fired = 0
    ns.On("LISTS_CHANGED", function() fired = fired + 1 end)
    game.whisper("inv", "A-B", 1, "G1")
    game.whisper("hello", "C-D", 2, "G2")
    eq(fired, 0, "during the filter")
    eq(game.pendingTimers(), 1, "one coalesced timer")
    game.frame()
    eq(fired, 1, "after the frame")
    game.whisper("inv again", "E-F", 3, "G3")
    game.frame()
    eq(fired, 2, "next frame")
end)

test("wiring: a repeat call of the same line schedules nothing", function()
    local game, ns = started()
    on(game)
    game.whisper("inv", "A-B", 1, "G1")
    game.frame()
    game.whisper("inv", "A-B", 1, "G1")
    eq(game.pendingTimers(), 0)
end)

test("wiring: a listener that raises does not change the filter's answers", function()
    local game, ns = started()
    on(game)
    ns.On("LISTS_CHANGED", function() error("listener broke") end)
    local answers = game.whisper("inv", "A-B", 1, "G1", 3)
    eq(answers[1], true); eq(answers[2], true); eq(answers[3], true)
    local ok = pcall(game.frame)
    eq(ok, false, "the listener's error surfaces in the timer, not the filter")
    answers = game.whisper("inv 2", "A-B", 2, "G1", 2)
    eq(answers[1], true); eq(answers[2], true)
    eq(game.pendingTimers(), 1, "a new timer after the failed one")
end)

test("wiring: one whisper in three tabs is one row, three answers, calls == 3", function()
    local game, ns = started()
    on(game)
    local answers = game.whisper("inv", "Annabel-Lee", 7, "G1", 3)
    eq(#answers, 3)
    for i = 1, 3 do eq(answers[i], true, "answer " .. i) end
    eq(ns.lists:Count("matched"), 1, "rows")
    eq(ns.Chat.last.calls, 3, "calls")
    eq(ns.Chat.last.lineID, 7, "lineID")
    eq(ns.Chat.last.key, "Annabel Lee", "key")
    eq(ns.Chat.last.sender, "Annabel-Lee", "sender")
    eq(ns.Chat.last.textLength, 3, "textLength")
    eq(ns.Chat.last.hide, true, "hide")
    eq(ns.Chat.last.at, 1000, "at")
end)

test("wiring: a sender that is not a string is shown and recorded nowhere", function()
    local game, ns = started()
    on(game)
    eq(game.whisper(nil, nil, 9, nil)[1], false)
    eq(ns.lists:Count("matched") + ns.lists:Count("silenced"), 0)
    eq(ns.Chat.last.textLength, nil)
    eq(game.pendingTimers(), 0)
end)

test("wiring: /sil off unregisters, empties the lists, prints OFF", function()
    local game, ns = started()
    on(game)
    game.whisper("inv", "A-B", 1, "G1")
    game.slash("off")
    eq(game.filterCount(), 0, "filters")
    eq(ns.lists:Count("matched"), 0, "matched")
    eq(game.printedHas("Filter OFF - all whispers flowing normally"), true, "off line")
    eq(game.G.SilencerForeverDB.enabled, false, "saved")
    eq(game.whisper("inv", "A-B", 2, "G1")[1], false, "no filter")
    eq(ns.lists:Count("matched"), 0, "nothing recorded")
end)

test("wiring: /sil on twice does nothing the second time", function()
    local game = started()
    game.slash("on")
    local n = #game.printed
    game.slash("on")
    eq(#game.printed, n)
    eq(game.filterCount(), 1)
end)

test("wiring: saved enabled: filter registered, silent until PLAYER_LOGIN", function()
    for _, mode in ipairs({ "inline", "popout" }) do
        local game = newGame()
        game.cvars.whisperMode = mode
        game.setSaved({ enabled = true })
        game.load()
        game.fire("ADDON_LOADED", "SilencerForever")
        eq(game.filterCount(), 1, mode .. " filters")
        eq(#game.printed, 0, mode .. " printed before login")
        game.fire("PLAYER_LOGIN")
        eq(#game.printed, 1, mode .. " one line at login")
        eq(game.printedHas("Silencer is ON - whispers are filtered, match word: inv. /sil off to stop."), true)
        eq(game.whisper("inv", "A-B", 1, "G1")[1], true, mode .. " filtering")
    end
end)

test("wiring: PLAYER_LOGIN while off prints nothing", function()
    local game = started()
    game.fire("PLAYER_LOGIN")
    eq(#game.printed, 0)
end)

test("wiring: tab notice only when whisperMode is not inline", function()
    local game, ns = started()
    game.cvars.whisperMode = "popout"
    eq(ns.TabMode(), true)
    game.slash("on")
    eq(#game.printed, 2)
    eq(game.printedHas("New whispers open in a tab"), true)

    game = started()
    game.cvars.whisperMode = "inline"
    game.slash("on")
    eq(#game.printed, 1)
    eq(game.printedHas("New whispers open in a tab"), false)
end)

test("wiring: Invite a held row, then again with the same entry", function()
    local game, ns = started()
    on(game)
    game.whisper("inv", "Annabel-Lee", 1, "G1")
    local entry = ns.lists:Get("matched")[1]
    local changed = 0
    ns.On("LISTS_CHANGED", function() changed = changed + 1 end)
    ns.Invite(entry)
    eq(game.invited[1], "Annabel-Lee", "invited raw sender")
    eq(ns.lists:Count("matched"), 0, "row gone")
    eq(game.printedHas("Invited Annabel Lee"), true, "printed")
    eq(changed, 1, "LISTS_CHANGED")
    game.printed = {}
    ns.Invite(entry)
    eq(#game.invited, 1, "nobody invited again")
    eq(#game.printed, 0, "nothing printed")
    eq(changed, 1, "no notice")
end)

test("wiring: Invite after /sil off invites nobody", function()
    local game, ns = started()
    on(game)
    game.whisper("inv", "Annabel-Lee", 1, "G1")
    local entry = ns.lists:Get("matched")[1]
    game.slash("off")
    game.printed = {}
    ns.Invite(entry)
    eq(#game.invited, 0)
    eq(#game.printed, 0)
end)

test("wiring: Dismiss removes once and fires once", function()
    local game, ns = started()
    on(game)
    game.whisper("hello", "A-B", 1, "G1")
    local entry = ns.lists:Get("silenced")[1]
    local changed = 0
    ns.On("LISTS_CHANGED", function() changed = changed + 1 end)
    ns.Dismiss(entry)
    eq(ns.lists:Count("silenced"), 0)
    ns.Dismiss(entry)
    eq(changed, 1)
end)

test("wiring: restriction events pause and resume", function()
    local game, ns = started()
    on(game)
    eq(ns.Status(), "ON")
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    eq(ns.Status(), "PAUSED", "encounter activating")
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
    eq(ns.Status(), "ON", "encounter inactive")
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 4, 2)
    eq(ns.Status(), "ON", "map")
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 2)
    eq(ns.Status(), "ON", "combat")
    game.lockdown = true
    eq(ns.Status(), "PAUSED", "lockdown")
    game.lockdown = false
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 2)
    eq(ns.Status(), "PAUSED", "chat")
    game.fire("PLAYER_ENTERING_WORLD")
    eq(ns.Status(), "ON", "reset on entering world")
    game.active.Encounter = true
    eq(ns.Status(), "PAUSED", "asked of the client")
    game.slash("off")
    eq(ns.Status(), "OFF")
end)

test("wiring: entering the world during a boss fight stays paused through a restriction event", function()
    local game, ns = started()
    on(game)
    game.active.Encounter = true                   -- a /reload inside a boss fight
    game.fire("PLAYER_ENTERING_WORLD")
    eq(ns.Status(), "PAUSED", "after entering the world")
    -- The client answers false during dispatch of ADDON_RESTRICTION_STATE_CHANGED
    -- (RestrictedActionsDocumentation.lua:58).
    game.active.Encounter = false
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 2)   -- Combat, at a pull
    eq(ns.Status(), "PAUSED", "still paused")
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)   -- the encounter ends
    eq(ns.Status(), "ON", "on after the encounter")
end)

test("wiring: STATE_CHANGED on restriction and enable", function()
    local game, ns = started()
    local fired = 0
    ns.On("STATE_CHANGED", function() fired = fired + 1 end)
    game.slash("on")
    eq(fired, 1)
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    eq(fired, 2)
    game.fire("PLAYER_ENTERING_WORLD")
    eq(fired, 3)
end)

test("wiring: match, words, clear", function()
    local game, ns = started()
    on(game)
    local settings = 0
    ns.On("SETTINGS_CHANGED", function() settings = settings + 1 end)
    game.slash("match Help")
    eq(ns.db.keyword, "Help")
    eq(game.printedHas("Match word set to: Help"), true)
    eq(settings, 1)
    game.slash("words add gold")
    eq(game.printedHas("Added blocked word: gold"), true)
    eq(settings, 2)
    game.printed = {}
    game.slash("words list")
    eq(#game.printed, 1)
    eq(game.printedHas("gold"), true)
    game.slash("words add gold")
    eq(game.printedHas("'gold' is already in blocked words"), true)
    game.slash("words add help")
    eq(game.printedHas("Cannot add 'help' - it is your active match word"), true)
    game.slash("match gold")
    eq(game.printedHas("Warning: 'gold' is also a blocked word"), true)
    game.slash("words remove nope")
    eq(game.printedHas("'nope' not found in blocked words"), true)
    game.slash("words remove GOLD")
    eq(game.printedHas("Removed blocked word: gold"), true)
    game.slash("words add a")
    game.slash("words clear")
    eq(#ns.db.blockedWords, 0)
    eq(game.printedHas("Blocked words cleared"), true)

    game.whisper("hello", "A-B", 1, "G1")
    game.printed = {}
    game.slash("clear")
    eq(ns.lists:Count("silenced"), 0, "lists empty")
    eq(game.filterCount(), 1, "filter still registered")
    eq(game.printedHas("Queue cleared"), true)
end)

test("wiring: block, status, help, words help, diag, window", function()
    local game, ns = started()
    ns.db.blockedClasses.MAGE = true
    ns.db.blockedClasses.WARRIOR = true
    game.slash("block")
    eq(game.printedHas("Blocked classes: Warrior, Mage"), true)
    game.printed = {}
    game.slash("status")
    eq(game.printed[1]:find("Status: OFF", 1, true) ~= nil, true)
    eq(game.printedHas("Queue: 0 matched / 0 silenced / 0 blocked-word"), true)
    game.printed = {}
    game.slash("help")
    eq(#game.printed, #ns.Text.Help())
    game.printed = {}
    game.slash("words")
    eq(#game.printed, #ns.Text.WordsHelp())
    local diag, window, shown = 0, 0, 0
    ns.ShowDiag = function() diag = diag + 1 end
    ns.ToggleWindow = function() window = window + 1 end
    ns.ShowWindow = function() shown = shown + 1 end
    game.slash("diag")
    game.slash("")
    game.slash("on")
    eq(diag, 1, "diag"); eq(window, 1, "window"); eq(shown, 1, "shown on /sil on")
end)

test("wiring: compartment click, enter, leave", function()
    local game, ns = started()
    game.G.SilencerForever_OnCompartmentClick("SilencerForever", "RightButton")
    eq(ns.db.enabled, true, "right click on")
    eq(game.filterCount(), 1)
    local window = 0
    ns.ToggleWindow = function() window = window + 1 end
    game.G.SilencerForever_OnCompartmentClick("SilencerForever", "LeftButton")
    eq(window, 1, "left click")
    local btn = {}
    game.G.SilencerForever_OnCompartmentEnter("SilencerForever", btn)
    eq(game.tooltip.owner, btn, "owner")
    eq(game.tooltip.anchor, "ANCHOR_LEFT", "anchor")
    local lines = game.tooltip.lines
    eq(#lines, 5, "five lines")
    eq(lines[1], "Silencer"); eq(lines[2], "Silencer ON"); eq(lines[3], "Match word: inv")
    eq(lines[4], "Left click: window"); eq(lines[5], "Right click: filter on / off")
    eq(game.tooltip.shown, true)
    game.G.SilencerForever_OnCompartmentLeave()
    eq(game.tooltip.shown, false)
    game.G.SilencerForever_OnCompartmentClick("SilencerForever", "RightButton")
    eq(ns.db.enabled, false, "right click off")
    eq(game.filterCount(), 0)
end)

test("wiring: the globals the addon writes are only the allowed ones", function()
    local game = started()
    local allowed = {
        SilencerForeverDB = true, SLASH_SILENCERFOREVER1 = true, SLASH_SILENCERFOREVER2 = true,
        SilencerForever_OnCompartmentClick = true, SilencerForever_OnCompartmentEnter = true,
        SilencerForever_OnCompartmentLeave = true,
    }
    for name in pairs(game.written) do
        if not allowed[name] and not name:match("^SilencerForever") then
            error("the addon writes the global " .. name, 0)
        end
    end
    for name in pairs(allowed) do eq(game.written[name], true, name) end
    eq(game.G.SLASH_SILENCERFOREVER1, "/silencer")
    eq(game.G.SLASH_SILENCERFOREVER2, "/sil")
    eq(type(game.G.SlashCmdList.SILENCERFOREVER), "function")
    eq(count(game.G.SlashCmdList), 1)
end)

test("wiring: the fake's traps raise", function()
    local game = newGame()
    eq(pcall(function() return game.G.NoSuchApi end), false, "unknown global")
    eq(game.G.SilencerForeverDB, nil, "allowed unset")
    eq(game.G.SLASH_ANY1, nil, "allowed unset slash")
    local frame = game.G.CreateFrame("Frame")
    eq(pcall(function() frame:SetAlpha(1) end), false, "Set* not in any list")
    eq(pcall(function() frame:SetTitle("x") end), false, "a template's method without the template")
    eq(pcall(function() frame:HighlightText() end), false, "an EditBox method on a Frame")
    eq(pcall(game.G.CreateFrame, "Frame", nil, nil, "NoSuchTemplate"), false, "unknown template")
    eq(pcall(function() game.G.pcall(print) end), false, "no pcall for the addon")
    eq(pcall(game.G.CreateFrame, "NoSuchType"), false, "unknown widget type")
    eq(pcall(game.G.CreateFrame, "Frame", "OtherAddonFrame"), false, "frame name outside the addon")
end)

test("wiring: a method of another widget type raises on a Frame", function()
    local game = newGame()
    local frame = game.G.CreateFrame("Frame")
    local ok, err = pcall(function() frame:SetText("x") end)
    eq(ok, false, "SetText on a Frame")
    eq(tostring(err):find("allow-list for Frame", 1, true) ~= nil, true, "message: " .. tostring(err))
    eq(pcall(function() frame:AddLine("x") end), false, "AddLine on a Frame")
    eq(pcall(function() frame:SetOwner(frame, "ANCHOR_LEFT") end), false, "SetOwner on a Frame")
    -- The same methods on the tooltip, and the base methods on a Frame, are fine.
    game.G.GameTooltip:SetOwner(frame, "ANCHOR_LEFT")
    game.G.GameTooltip:SetText("x")
    frame:Show(); frame:Hide(); frame:RegisterEvent("PLAYER_LOGIN"); frame:SetScript("OnEvent", nil)
end)

test("wiring: writing a global the addon may not write raises", function()
    -- At load: an addon file that writes an unknown global.
    local game = newGame()
    game.load()
    local ok, err = pcall(game.run, "oops = 1")
    eq(ok, false, "unknown write at load")
    eq(tostring(err):find("writes the global oops", 1, true) ~= nil, true, "message: " .. tostring(err))
    eq(game.written.oops, nil, "not recorded")

    -- At run time, through a slash verb: a function made in the addon's environment.
    game.fire("ADDON_LOADED", "SilencerForever")
    game.run("local _, ns = ...; ns.ShowDiag = function() leaked = true end")
    eq(pcall(game.slash, "diag"), false, "unknown write through /sil diag")

    -- Overwriting one of the fake's own names.
    eq(pcall(game.run, "print = function() end"), false, "print")
    eq(pcall(game.run, "GetCVar = nil"), false, "GetCVar")
    eq(pcall(game.run, "SlashCmdList = {}"), false, "SlashCmdList")
    eq(game.defined.print ~= nil, true, "print kept")

    -- An allowed write is recorded even when the client set the name first.
    game = newGame()
    game.setSaved({ enabled = true })
    game.load()
    game.fire("ADDON_LOADED", "SilencerForever")
    eq(game.written.SilencerForeverDB, true, "saved table write recorded")
    eq(game.G.SilencerForeverDB.enabled, true)
end)

test("wiring: a restriction event before ADDON_LOADED does not raise", function()
    local game = newGame()
    game.load()
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    game.fire("ADDON_LOADED", "SilencerForever")
    game.slash("on")
    eq(game.ns.Status(), "PAUSED")
end)
