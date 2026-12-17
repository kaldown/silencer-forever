-- The window (UI/Window.lua), through tests/fake_game.lua. A whisper's LISTS_CHANGED notice comes
-- one frame later, so tests call game.frame() after a whisper before looking at the window.
local newGame = dofile("tests/fake_game.lua")
local FRAME, LIST = "SilencerForeverFrame", "SilencerForeverFrameList"
local BUTTON, BOX = "SilencerForeverFrameFilterButton", "SilencerForeverFrameMatchBox"

local function loggedIn(saved)
    local game = newGame()
    if saved then game.setSaved(saved) end
    game.load()
    game.fire("ADDON_LOADED", "SilencerForever")
    game.fire("PLAYER_LOGIN")
    return game, game.ns
end

-- Filter on, the window open, printed lines dropped.
local function open(saved)
    local game, ns = loggedIn(saved)
    game.slash("on")                    -- turns the filter on and shows the window
    game.printed = {}
    return game, ns
end

local function names(game)
    local out = {}
    for i, entry in ipairs(game.rows(LIST)) do out[i] = entry.name end
    return table.concat(out, ",")
end

local function frame(game) return game.defined[FRAME] end
local function tabText(game, i) return game.defined[FRAME .. "Tab" .. i]._text end
local function emptyText(game) return frame(game).Empty._text end
local function emptyShown(game) return frame(game).Empty._shown end

test("window: nothing is built before it is first shown", function()
    local game = loggedIn()
    eq(rawget(game.defined, FRAME), nil)
    eq(game.ns.Window.IsShown(), false)
end)

test("window: notices before ADDON_LOADED do not raise", function()
    local game = newGame()
    game.load()
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 2)
    game.fire("PLAYER_ENTERING_WORLD")
    game.ns.Fire("STATE_CHANGED")
    game.ns.Fire("LISTS_CHANGED")
    game.ns.Fire("SETTINGS_CHANGED")
    eq(rawget(game.defined, FRAME), nil)
end)

test("window: /sil shows it, again hides it; built from the client's templates", function()
    local game, ns = loggedIn()
    game.slash("")
    eq(game.isShown(FRAME), true, "shown")
    eq(ns.Window.IsShown(), true, "IsShown")
    local f = frame(game)
    eq(f._template, "ButtonFrameTemplate", "template")
    eq(f._parent, game.defined.UIParent, "parent")
    eq(f._last.SetTitle[1], "Silencer", "title")
    eq(f._last.SetPortraitToAsset[1], "Interface\\Icons\\Spell_Holy_Silence", "portrait")
    eq(f._last.SetDontSavePosition[1], true, "no layout-cache position")
    eq(f._last.EnableMouse[1], true, "mouse")
    eq(f._movable, true, "movable")
    eq(f._last.SetClampedToScreen[1], true, "clamped")
    eq(f._last.SetSize[1], 420, "width"); eq(f._last.SetSize[2], 460, "height")
    eq(f.onCloseCallback() == false, true, "close callback returns false")
    eq(game.isShown(FRAME), false, "close button hides it")
    game.slash("")
    eq(game.G.UISpecialFrames[1], FRAME, "ESC closes it")
    eq(game.defined[BUTTON]._template, "UIPanelButtonTemplate", "filter button")
    eq(game.defined[BOX]._template, "InputBoxTemplate", "match box")
    eq(game.defined[BOX]._last.SetAutoFocus[1], false, "no auto focus")
    eq(game.defined[LIST]._template, "WowScrollBoxList", "list")
    eq(game.textOf(FRAME)[1], "Match word:", "label")
    game.slash("")
    eq(game.isShown(FRAME), false, "hidden again")
    eq(ns.Window.IsShown(), false)
end)

test("window: four tabs in f.Tabs, numbered, titled, the first selected", function()
    local game = open()
    local f = frame(game)
    eq(#f.Tabs, 4, "four tabs")
    for i = 1, 4 do
        local tab = game.defined[FRAME .. "Tab" .. i]
        eq(f.Tabs[i], tab, "tab " .. i)
        eq(tab._template, "PanelTabButtonTemplate")
        eq(tab._id, i, "id")
    end
    eq(f.numTabs, 4, "SetNumTabs")
    eq(f.selectedTab, 1, "first tab")
    eq(tabText(game, 1), "Matched 0"); eq(tabText(game, 2), "Silenced 0")
    eq(tabText(game, 3), "Blocked 0"); eq(tabText(game, 4), "Options")
    local p = f.Tabs[1]._points[1]
    eq(p[1], "TOPLEFT"); eq(p[2], f); eq(p[3], "BOTTOMLEFT"); eq(p[4], 11); eq(p[5], 2)
end)

test("window: two matched rows in arrival order, tab title Matched 2", function()
    local game = open()
    game.whisper("inv pls", "Annabel-Lee", 1, "G1")
    game.whisper("inv tank", "Bran-Oakfist", 2, "G2")
    game.frame()
    eq(names(game), "Annabel Lee,Bran Oakfist")
    eq(tabText(game, 1), "Matched 2")
    eq(emptyShown(game), false, "empty text hidden")
    eq(game.rowButton(LIST, 1, "Invite")._shown, true, "invite shown on tab 1")
    eq(game.rowButton(LIST, 1, "Invite")._text, "Invite", "INVITE")
    eq(game.rowButton(LIST, 1, "Dismiss")._text, "x")
end)

test("window: a row's class icon and colour, none without a class", function()
    local game = open()
    game.players.G1 = { "Mage", "MAGE" }
    game.whisper("inv pls", "Annabel-Lee", 1, "G1")
    game.whisper("inv", "Bran-Oakfist", 2, "G2")
    game.frame()
    local row1 = game.rowButton(LIST, 1, "Icon")
    eq(row1._atlas, "classicon-MAGE", "atlas")
    eq(row1._shown, true, "icon shown")
    local name1 = game.rowButton(LIST, 1, "Name")
    eq(name1._text, "Annabel Lee")
    eq(name1._color[1], game.defined.RAID_CLASS_COLORS.MAGE.r, "class colour")
    eq(game.rowButton(LIST, 1, "Message")._text, "inv pls")
    eq(game.rowButton(LIST, 2, "Icon")._shown, false, "no class, no icon")
end)

test("window: Invite on the first row invites that sender and leaves one row", function()
    local game = open()
    game.whisper("inv pls", "Annabel-Lee", 1, "G1")
    game.whisper("inv tank", "Bran-Oakfist", 2, "G2")
    game.frame()
    game.click(game.rowButton(LIST, 1, "Invite"))
    eq(game.invited[1], "Annabel-Lee", "invited")
    eq(names(game), "Bran Oakfist", "one row left")
    eq(tabText(game, 1), "Matched 1")
    game.time = game.time + 1                       -- past the guard: row 1 now holds Bran
    game.click(game.rowButton(LIST, 1, "Dismiss"))
    eq(names(game), "", "dismissed")
    eq(#game.invited, 1, "dismiss does not invite")
end)

test("window: a double click on Invite invites one sender; later clicks act again", function()
    local game = open()
    game.whisper("inv pls", "Annabel-Lee", 1, "G1")
    game.whisper("inv tank", "Bran-Oakfist", 2, "G2")
    game.whisper("inv heal", "Cara-Dee", 3, "G3")
    game.frame()
    local invite = game.rowButton(LIST, 1, "Invite")
    game.click(invite)
    game.click(invite)                              -- the same moment: row 1 now holds Bran
    eq(table.concat(game.invited, ","), "Annabel-Lee", "one invite")
    eq(names(game), "Bran Oakfist,Cara Dee", "one row removed")
    game.time = game.time + 0.5                     -- past the guard
    game.click(invite)
    eq(table.concat(game.invited, ","), "Annabel-Lee,Bran-Oakfist", "acts again later")
end)

test("window: a double click on x removes one row; later clicks act again", function()
    local game = open()
    game.whisper("inv pls", "Annabel-Lee", 1, "G1")
    game.whisper("inv tank", "Bran-Oakfist", 2, "G2")
    game.whisper("inv heal", "Cara-Dee", 3, "G3")
    game.frame()
    local dismiss = game.rowButton(LIST, 1, "Dismiss")
    game.click(dismiss)
    game.click(dismiss)
    eq(names(game), "Bran Oakfist,Cara Dee", "one row removed")
    game.time = game.time + 0.5
    game.click(dismiss)
    eq(names(game), "Cara Dee", "acts again later")
    eq(#game.invited, 0)
end)

test("window: a new whisper does not block a click on an unchanged row", function()
    local game = open()
    game.whisper("inv pls", "Annabel-Lee", 1, "G1")
    game.frame()
    game.time = game.time + 1
    game.whisper("inv tank", "Bran-Oakfist", 2, "G2")
    game.frame()                                    -- row 1 refilled with the same entry
    game.click(game.rowButton(LIST, 1, "Invite"))
    eq(table.concat(game.invited, ","), "Annabel-Lee")
end)

test("window: the hovered row's tooltip follows its new entry after an invite", function()
    local game = open()
    game.whisper("inv pls", "Annabel-Lee", 1, "G1")
    game.whisper("inv tank", "Bran-Oakfist", 2, "G2")
    game.frame()
    local row = game.rowButton(LIST, 1)
    game.hover(row)
    eq(game.tooltip.lines[1], "Annabel Lee")
    game.click(game.rowButton(LIST, 1, "Invite"))
    eq(game.tooltip.owner, row, "still the row's")
    eq(game.tooltip.shown, true)
    eq(game.tooltip.lines[1], "Bran Oakfist", "new entry's name")
    eq(game.tooltip.lines[#game.tooltip.lines], "inv tank", "new entry's text")
end)

test("window: SetTab(2) shows the silenced rows and selects tab 2", function()
    local game, ns = open()
    game.whisper("hello", "Cara-Dee", 1, "G1")
    game.whisper("inv", "Bran-Oakfist", 2, "G2")
    game.frame()
    ns.Window.SetTab(2)
    eq(frame(game).selectedTab, 2, "selectedTab")
    eq(names(game), "Cara Dee")
    eq(game.rowButton(LIST, 1, "Invite")._shown, true, "a silenced row can be invited")
    eq(tabText(game, 2), "Silenced 1")
end)

test("window: a tab click selects it and plays the tab sound", function()
    local game = open()
    game.click(FRAME .. "Tab3")
    eq(frame(game).selectedTab, 3)
    eq(game.sounds[#game.sounds], 841, "IG_CHARACTER_INFO_TAB")
end)

test("window: blocked rows have no invite button; the tooltip names the words", function()
    local game, ns = open()
    ns.db.blockedWordsEnabled = true
    game.slash("words add gold")
    game.whisper("cheap gold here", "Spam-Mer", 1, "G1")
    game.whisper("inv pls", "Annabel-Lee", 2, "G2")
    game.frame()
    ns.Window.SetTab(3)
    eq(names(game), "Spam Mer")
    eq(game.rowButton(LIST, 1, "Invite")._shown, false, "no invite on tab 3")
    eq(game.rowButton(LIST, 1, "Dismiss")._shown, true, "dismiss stays")
    game.hover(game.rowButton(LIST, 1))
    eq(game.tooltip.anchor, "ANCHOR_CURSOR")
    local lines = game.tooltip.lines
    eq(lines[1], "Spam Mer"); eq(lines[2], "Blocked words: gold"); eq(lines[3], "cheap gold here")
    eq(game.tooltip.shown, true)
    game.leave(game.rowButton(LIST, 1))
    eq(game.tooltip.shown, false)
    local row = game.rowButton(LIST, 1)
    ns.Window.SetTab(1)
    eq(game.rowButton(LIST, 1), row, "the same pooled row")
    eq(names(game), "Annabel Lee")
    eq(game.rowButton(LIST, 1, "Invite")._shown, true, "a reused row shows invite again")
end)

test("window: tooltip with class name and blocked class", function()
    local game, ns = open()
    ns.db.blockedClasses.MAGE = true
    game.players.G1 = { "Mage", "MAGE" }
    game.whisper("inv pls", "Annabel-Lee", 1, "G1")
    game.frame()
    ns.Window.SetTab(2)
    game.hover(game.rowButton(LIST, 1))
    local lines = game.tooltip.lines
    eq(lines[1], "Annabel Lee"); eq(lines[2], "Mage"); eq(lines[3], "Blocked class"); eq(lines[4], "inv pls")
end)

test("window: empty lists say so; the filter off says Filter is OFF", function()
    local game, ns = open()
    eq(emptyShown(game), true)
    eq(emptyText(game), "No matching whispers yet - match word: inv")
    ns.Window.SetTab(2)
    eq(emptyText(game), "No silenced whispers")
    ns.Window.SetTab(1)
    game.slash("off")
    eq(emptyText(game), "Filter is OFF")
    eq(game.defined[BUTTON]._text, "Filter: OFF")
end)

test("window: the filter button reads the state and toggles the filter", function()
    local game, ns = open()
    eq(game.defined[BUTTON]._text, "Filter: ON")
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 2)       -- Encounter, active
    eq(game.defined[BUTTON]._text, "Filter: PAUSED")
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
    eq(game.defined[BUTTON]._text, "Filter: ON")
    game.click(BUTTON)
    eq(ns.db.enabled, false, "toggled off")
    eq(game.defined[BUTTON]._text, "Filter: OFF")
end)

test("window: Enter in the match box stores the word; empty or Escape restore it", function()
    local game, ns = open()
    eq(game.defined[BOX]._text, "inv", "box starts with the word")
    game.enter(BOX, "help")
    eq(ns.db.keyword, "help", "stored")
    eq(emptyText(game), "No matching whispers yet - match word: help")
    eq(game.defined[BOX]._focus, false, "focus cleared")
    game.enter(BOX, "")
    eq(ns.db.keyword, "help", "empty keeps it")
    eq(game.defined[BOX]._text, "help", "empty restores the box")
    game.defined[BOX]._text = "half typed"
    game.escape(BOX)
    eq(game.defined[BOX]._text, "help", "escape restores")
    eq(game.defined[BOX]._focus, false)
    eq(ns.db.keyword, "help")
end)

test("window: a match word set by slash shows in the box", function()
    local game = open()
    game.slash("match lfg")
    eq(game.defined[BOX]._text, "lfg")
end)

test("window: combat hides it and brings it back; no show in combat", function()
    local game, ns = open()
    game.fire("PLAYER_REGEN_DISABLED")
    game.combat = true
    eq(game.isShown(FRAME), false, "hidden in combat")
    game.slash("")
    eq(game.isShown(FRAME), false, "toggle does nothing in combat")
    ns.ShowWindow()
    eq(game.isShown(FRAME), false, "show does nothing in combat")
    game.combat = false
    game.fire("PLAYER_REGEN_ENABLED")
    eq(game.isShown(FRAME), true, "back after combat")
    game.slash("")
    game.fire("PLAYER_REGEN_DISABLED")
    game.combat = true
    game.combat = false
    game.fire("PLAYER_REGEN_ENABLED")
    eq(game.isShown(FRAME), false, "stays closed when it was closed")
end)

test("window: a refused show or toggle in combat says so; hide and the combat close do not", function()
    local game, ns = open()
    local said = ns.Text.NotInCombat()
    local function count()
        local n = 0
        for _, line in ipairs(game.printed) do if line:find(said, 1, true) then n = n + 1 end end
        return n
    end
    game.fire("PLAYER_REGEN_DISABLED")
    game.combat = true
    eq(count(), 0, "the combat close is silent")
    ns.HideWindow()
    eq(count(), 0, "hide is silent")
    game.slash("")
    eq(count(), 1, "toggle says so")
    ns.ShowWindow()
    eq(count(), 2, "show says so")
end)

test("window: in combat /sil does not build or show it", function()
    local game = loggedIn()
    game.fire("PLAYER_REGEN_DISABLED")
    game.combat = true
    game.slash("")
    eq(rawget(game.defined, FRAME), nil)
end)

test("window: scrolled up the list stays, at the end it follows", function()
    local game, ns = open()
    for i = 1, 12 do game.whisper("inv " .. i, "P" .. i .. "-R", i, "G" .. i) end
    game.frame()
    ns.Window.SetTab(2); ns.Window.SetTab(1)          -- a tab change opens at the newest row
    local atEnd = game.scrollOffset(LIST)
    eq(atEnd > 0, true, "scrolled to the end")
    game.scrollUp(LIST)
    local up = game.scrollOffset(LIST)
    game.whisper("inv 13", "P13-R", 13, "G13")
    game.frame()
    eq(game.scrollOffset(LIST), up, "scrolled up: the list stays")
    eq(#game.rows(LIST), 13)
    game.defined[LIST]:ScrollToEnd()
    local before = game.scrollOffset(LIST)
    game.whisper("inv 14", "P14-R", 14, "G14")
    game.frame()
    eq(game.scrollOffset(LIST) > before, true, "at the end: follows the newest")
end)

test("window: a short list (no scrollable extent) keeps following", function()
    local game = open()
    for i = 1, game.rowsInView do game.whisper("inv " .. i, "P" .. i .. "-R", i, "G" .. i) end
    game.frame()
    eq(game.defined[LIST]._last.SetDataProvider[2], true, "retains the position on a change")
    eq(game.scrollOffset(LIST), 0, "all rows fit")
    game.whisper("inv more", "Q-R", 99, "G99")       -- the first row that does not fit
    game.frame()
    eq(#game.rows(LIST), game.rowsInView + 1)
    eq(game.scrollOffset(LIST), 1, "follows the newest")
end)

test("window: tab 4 hides the list; OnTab gets every change", function()
    local game, ns = open()
    local seen = {}
    ns.Window.OnTab(function(i) seen[#seen + 1] = i end)
    eq(seen[1], 1, "registered after build: called at once with the current tab")
    ns.Window.SetTab(4)
    eq(seen[2], 4)
    eq(game.isShown(LIST), false, "list hidden on Options")
    eq(emptyShown(game), false, "empty text hidden on Options")
    eq(ns.Window.GetContent() ~= nil, true, "content")
    ns.Window.SetTab(1)
    eq(game.isShown(LIST), true)
end)

test("window: OnTab registered before the build is called on the first selection", function()
    local game, ns = loggedIn()
    local seen = {}
    ns.Window.OnTab(function(i) seen[#seen + 1] = i end)
    eq(#seen, 0, "not before the build")
    game.slash("")
    eq(seen[1], 1)
    ns.Window.SetTab(3)
    game.slash(""); game.slash("")
    eq(frame(game).selectedTab, 3, "keeps the last tab")
end)

test("window: a drag stop writes ns.db.window; a saved place is used", function()
    local game, ns = open()
    local p = frame(game)._points[1]
    eq(p[1], "CENTER", "default place")
    game.dragTo = { "TOPLEFT", nil, "BOTTOMLEFT", 120, 640 }
    game.drag(frame(game).DragArea)
    eq(ns.db.window.point, "TOPLEFT"); eq(ns.db.window.relPoint, "BOTTOMLEFT")
    eq(ns.db.window.x, 120); eq(ns.db.window.y, 640)

    local game2 = open({ window = { point = "TOP", relPoint = "TOP", x = 10, y = -50 } })
    local q = frame(game2)._points[1]
    eq(q[1], "TOP"); eq(q[2], game2.defined.UIParent); eq(q[3], "TOP"); eq(q[4], 10); eq(q[5], -50)
end)
