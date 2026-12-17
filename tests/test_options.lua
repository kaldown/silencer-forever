-- The Options tab (UI/Options.lua), through tests/fake_game.lua.
local newGame = dofile("tests/fake_game.lua")
local PANEL = "SilencerForeverOptions"
local WORDS, OVERRIDE = "SilencerForeverOptionsWordsCheck", "SilencerForeverOptionsOverrideCheck"
local BOX, ADD, LIST = "SilencerForeverOptionsWordBox", "SilencerForeverOptionsAddButton", "SilencerForeverOptionsWordList"
local CLASSES = { "WARRIOR", "PALADIN", "PRIEST", "SHAMAN", "DRUID", "ROGUE", "MAGE", "WARLOCK", "HUNTER" }

local function loggedIn(saved)
    local game = newGame()
    if saved then game.setSaved(saved) end
    game.load()
    game.fire("ADDON_LOADED", "SilencerForever")
    game.fire("PLAYER_LOGIN")
    return game, game.ns
end

-- Filter on, the window open on the Options tab, printed lines dropped.
local function options(saved)
    local game, ns = loggedIn(saved)
    game.slash("on")
    ns.Window.SetTab(4)
    game.printed = {}
    return game, ns
end

local function words(game)
    local out = {}
    for i, element in ipairs(game.rows(LIST)) do out[i] = element.word end
    return table.concat(out, ",")
end

local function class(name) return "SilencerForeverOptionsClass" .. name end

test("options: nothing is built before tab 4; notices before do not raise", function()
    local game, ns = loggedIn()
    ns.Fire("SETTINGS_CHANGED")
    game.slash("")                               -- the window on tab 1
    ns.Fire("SETTINGS_CHANGED")
    eq(rawget(game.defined, PANEL), nil, "no panel on tab 1")
    ns.Window.SetTab(4)
    eq(game.isShown(PANEL), true, "built and shown on tab 4")
    eq(game.defined[PANEL]._parent, ns.Window.GetContent(), "inside the content area")
    ns.Window.SetTab(2)
    eq(game.isShown(PANEL), false, "hidden on tab 2")
    ns.Window.SetTab(4)
    eq(game.isShown(PANEL), true, "shown again")
end)

test("options: tab 4 builds nine class buttons in Blizzard's order with class icons", function()
    local game = options()
    for i, token in ipairs(CLASSES) do
        local b = game.defined[class(token)]
        eq(b ~= nil, true, token)
        eq(b._type, "Button", token .. " type")
        eq(b._last.SetSize[1], 24, "width"); eq(b._last.SetSize[2], 24, "height")
        eq(b.Icon._atlas, "classicon-" .. token, token .. " atlas")
        eq(b.Icon._desaturated, false, token .. " allowed: not desaturated")
        if i > 1 then eq(b._points[1][2], game.defined[class(CLASSES[i - 1])], token .. " after the previous") end
    end
    eq(game.textOf(PANEL)[1], "Block classes", "label")
end)

test("options: clicking MAGE blocks it; a mage's matching whisper lands in silenced", function()
    local game, ns = options()
    game.click(class("MAGE"))
    eq(ns.db.blockedClasses.MAGE, true, "blocked")
    local icon = game.defined[class("MAGE")].Icon
    eq(icon._desaturated, true, "desaturated")
    eq(icon._vertex[1], 0.6); eq(icon._vertex[2], 0.2); eq(icon._vertex[3], 0.2)
    game.players.G1 = { "Mage", "MAGE" }
    game.whisper("inv pls", "Annabel-Lee", 1, "G1")
    eq(ns.lists:Count("silenced"), 1, "silenced")
    eq(ns.lists:Count("matched"), 0, "not matched")
    eq(ns.lists:Get("silenced")[1].classBlocked, true, "class-blocked")
    game.click(class("MAGE"))
    eq(ns.db.blockedClasses.MAGE, nil, "allowed again")
    eq(icon._desaturated, false, "colour back")
    eq(icon._vertex[1], 1); eq(icon._vertex[2], 1); eq(icon._vertex[3], 1)
end)

test("options: a class button's tooltip names the class and its state", function()
    local game = options()
    game.hover(class("MAGE"))
    eq(game.tooltip.lines[1], "Mage - Allowed"); eq(game.tooltip.lines[2], "Click to toggle")
    eq(game.tooltip.shown, true)
    eq(game.tooltip.owner, game.defined[class("MAGE")])
    game.click(class("MAGE"))
    eq(game.tooltip.lines[1], "Mage - Blocked", "the open tooltip follows the click")
    game.leave(class("MAGE"))
    eq(game.tooltip.shown, false)
end)

test("options: a class blocked by slash shows on the button", function()
    local game, ns = options()
    ns.db.blockedClasses.ROGUE = true
    ns.Fire("SETTINGS_CHANGED")
    eq(game.defined[class("ROGUE")].Icon._desaturated, true)
end)

test("options: the two checkboxes set the flags; the second waits for the first", function()
    local game, ns = options()
    local words, override = game.defined[WORDS], game.defined[OVERRIDE]
    eq(words._template, "UICheckButtonTemplate"); eq(override._template, "UICheckButtonTemplate")
    eq(words.Text._text, "Blocked words")
    eq(override.Text._text, "Blocked words win over the match word")
    eq(words:GetChecked(), false, "off at start")
    eq(override:IsEnabled(), false, "second disabled while the first is off")
    game.click(OVERRIDE)
    eq(ns.db.blockedWordsOverride, false, "a disabled box does nothing")
    game.click(WORDS)
    eq(ns.db.blockedWordsEnabled, true, "flag set")
    eq(words:GetChecked(), true)
    eq(override:IsEnabled(), true, "second enabled")
    game.click(OVERRIDE)
    eq(ns.db.blockedWordsOverride, true, "override set")
    eq(override:GetChecked(), true)
    game.click(WORDS)
    eq(ns.db.blockedWordsEnabled, false, "flag cleared")
    eq(override:IsEnabled(), false, "disabled again")
    eq(override:GetChecked(), true, "keeps its value")
end)

test("options: saved flags show on the checkboxes", function()
    local game = options({ blockedWordsEnabled = true, blockedWordsOverride = true })
    eq(game.defined[WORDS]:GetChecked(), true)
    eq(game.defined[OVERRIDE]:GetChecked(), true)
    eq(game.defined[OVERRIDE]:IsEnabled(), true)
end)

test("options: adding gold through the box shows one row; again prints the duplicate line", function()
    local game, ns = options()
    eq(game.defined[BOX]._template, "InputBoxTemplate")
    eq(game.defined[BOX]._last.SetAutoFocus[1], false, "no auto focus")
    eq(game.defined[LIST]._template, "WowScrollBoxList")
    game.enter(BOX, "gold")
    eq(ns.db.blockedWords[1], "gold", "saved")
    eq(words(game), "gold", "one row")
    eq(game.rowButton(LIST, 1, "Word")._text, "gold", "row text")
    eq(game.defined[BOX]._text, "", "box cleared")
    eq(#game.printed, 0, "nothing printed on success")
    game.enter(BOX, "Gold")
    eq(game.printed[1], ns.Text.PREFIX .. "'Gold' is already in blocked words", "duplicate line")
    eq(words(game), "gold", "still one row")
    eq(#ns.db.blockedWords, 1)
end)

test("options: adding the match word prints the keyword line; empty does nothing", function()
    local game, ns = options()
    game.enter(BOX, "inv")
    eq(game.printed[1], ns.Text.PREFIX .. "Cannot add 'inv' - it is your active match word")
    eq(#ns.db.blockedWords, 0)
    game.printed = {}
    game.enter(BOX, "   ")
    eq(#game.printed, 0, "empty prints nothing")
    eq(#ns.db.blockedWords, 0)
end)

test("options: the Add button adds the box's word", function()
    local game, ns = options()
    eq(game.defined[ADD]._template, "UIPanelButtonTemplate")
    eq(game.defined[ADD]._text, "Add")
    game.defined[BOX]._text = "boost"
    game.click(ADD)
    eq(ns.db.blockedWords[1], "boost")
    eq(words(game), "boost")
    eq(game.defined[BOX]._text, "")
end)

test("options: a row's x removes its word", function()
    local game, ns = options()
    game.enter(BOX, "gold")
    game.enter(BOX, "boost")
    eq(words(game), "gold,boost")
    local x = game.rowButton(LIST, 1, "Remove")
    eq(x._text, "x"); eq(x._last.SetSize[1], 20); eq(x._last.SetSize[2], 18)
    game.click(x)
    eq(words(game), "boost", "gold removed")
    eq(ns.db.blockedWords[1], "boost"); eq(#ns.db.blockedWords, 1)
    game.click(game.rowButton(LIST, 1, "Remove"))
    eq(words(game), "")
    eq(#ns.db.blockedWords, 0)
end)

test("options: /sil words add boost while the tab is open adds a row", function()
    local game, ns = options()
    game.slash("words add boost")
    eq(words(game), "boost")
    game.slash("words clear")
    eq(words(game), "")
end)

test("options: saved words show when the tab is first opened", function()
    local game = options({ blockedWords = { "gold", "boost" } })
    eq(words(game), "gold,boost")
end)
