-- The badge (UI/Badge.lua), through tests/fake_game.lua. A whisper's LISTS_CHANGED notice comes
-- one frame later, so tests call game.frame() after a whisper before looking at the badge.
local newGame = dofile("tests/fake_game.lua")
local BADGE = "SilencerForeverBadge"

local function loggedIn(saved)
    local game = newGame()
    if saved then game.setSaved(saved) end
    game.load()
    game.fire("ADDON_LOADED", "SilencerForever")
    game.fire("PLAYER_LOGIN")
    return game, game.ns
end

local function texts(game)
    local t = game.textOf(BADGE)
    return table.concat({ tostring(t[1]), tostring(t[2]), tostring(t[3]) }, "|")
end

local function stateString(game) return game.defined[BADGE]._fontStrings[2] end

test("badge: built at login from the tooltip border, hidden while the filter is off", function()
    local game = loggedIn()
    local f = game.defined[BADGE]
    eq(f ~= nil, true, "built")
    eq(f._type, "Button", "type")
    eq(f._template, "TooltipBorderedFrameTemplate", "template")
    eq(f._parent, game.defined.UIParent, "parent")
    eq(f._last.SetFrameStrata[1], "MEDIUM", "strata")
    eq(f._movable, true, "movable")
    eq(f._last.EnableMouse[1], true, "mouse")
    eq(f._last.SetClampedToScreen[1], true, "clamped")
    eq(f._last.SetDontSavePosition[1], true, "no layout-cache position")
    eq(f._last.RegisterForClicks[1], "LeftButtonUp", "left")
    eq(f._last.RegisterForClicks[2], "RightButtonUp", "right")
    eq(f._last.RegisterForDrag[1], "LeftButton", "drag")
    eq(f._height, 24, "height")
    eq(#f._fontStrings, 3, "three font strings")
    eq(f._fontStrings[1]._font, "GameFontNormalSmall", "label font")
    eq(f._fontStrings[2]._font, "GameFontNormalSmall", "state font")
    eq(f._fontStrings[3]._font, "GameFontHighlightSmall", "counts font")
    eq(game.isShown(BADGE), false, "hidden")
end)

test("badge: nothing is built before PLAYER_LOGIN", function()
    local game = newGame()
    game.load()
    game.fire("ADDON_LOADED", "SilencerForever")
    eq(rawget(game.defined, BADGE), nil)
end)

test("badge: notices before ADDON_LOADED do not raise", function()
    local game = newGame()
    game.load()
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    game.fire("PLAYER_ENTERING_WORLD")
    game.ns.Fire("STATE_CHANGED")
    game.ns.Fire("LISTS_CHANGED")
    game.ns.Fire("SETTINGS_CHANGED")
    game.ns.Badge.Refresh()
    eq(rawget(game.defined, BADGE), nil)
end)

test("badge: /sil on shows Silencer ON 0 / 0, green, sized from the texts", function()
    local game = loggedIn()
    game.slash("on")
    eq(game.isShown(BADGE), true, "shown")
    eq(texts(game), "Silencer|ON|0 / 0")
    local c = stateString(game)._color
    eq(c[1], 0.1, "r"); eq(c[2], 1, "g"); eq(c[3], 0.1, "b")
    -- 8 + 16 + 6 + 48 ("Silencer") + 6 + 12 ("ON") + 6 + 30 ("0 / 0") + 8
    eq(game.defined[BADGE]._width, 140, "width")
end)

test("badge: whispers change the counts one frame later; an invite lowers matched", function()
    local game, ns = loggedIn()
    game.slash("on")
    game.whisper("inv pls", "A-B", 1, "G1")
    game.whisper("hello", "C-D", 2, "G2")
    game.frame()
    eq(game.textOf(BADGE)[3], "1 / 1", "counts")
    ns.Invite(ns.lists:Get("matched")[1])
    eq(game.textOf(BADGE)[3], "0 / 1", "after invite")
end)

test("badge: a boss fight shows yellow PAUSED, its end shows ON again", function()
    local game = loggedIn()
    game.slash("on")
    game.active.Encounter = true
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    eq(game.textOf(BADGE)[2], "PAUSED", "paused")
    local c = stateString(game)._color
    eq(c[1], 1, "r"); eq(c[2], 1, "g"); eq(c[3], 0, "b")
    eq(game.isShown(BADGE), true, "still shown")
    game.active.Encounter = false
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
    eq(game.textOf(BADGE)[2], "ON", "on again")
    eq(stateString(game)._color[1], 0.1, "green again")
end)

test("badge: combat does not hide it", function()
    local game = loggedIn()
    game.slash("on")
    game.combat = true
    game.fire("PLAYER_REGEN_DISABLED")
    eq(game.isShown(BADGE), true)
end)

test("badge: right click turns the filter off, hides the badge, prints the OFF line", function()
    local game, ns = loggedIn()
    game.slash("on")
    game.printed = {}
    game.click(BADGE, "RightButton")
    eq(ns.db.enabled, false, "off")
    eq(game.isShown(BADGE), false, "hidden")
    eq(game.printedHas(ns.Text.Off()), true, "OFF line")
    eq(#game.printed, 1, "one line")
end)

test("badge: left click calls ns.ToggleWindow, looked up at call time", function()
    local game, ns = loggedIn()
    game.slash("on")
    local calls = 0
    ns.ToggleWindow = function() calls = calls + 1 end
    game.click(BADGE, "LeftButton")
    eq(calls, 1, "toggled")
    eq(ns.db.enabled, true, "still on")
end)

test("badge: default place, then a saved place, then a drag writes one", function()
    local game, ns = loggedIn()
    local p = game.defined[BADGE]._points
    eq(#p, 1, "one point")
    eq(p[1][1], "TOP"); eq(p[1][2], game.defined.UIParent); eq(p[1][3], "TOP")
    eq(p[1][4], 0); eq(p[1][5], -140)

    game, ns = loggedIn({ enabled = true, badge = { point = "LEFT", relPoint = "LEFT", x = 12, y = 34 } })
    p = game.defined[BADGE]._points
    eq(#p, 1, "one saved point")
    eq(p[1][1], "LEFT"); eq(p[1][2], game.defined.UIParent); eq(p[1][3], "LEFT")
    eq(p[1][4], 12); eq(p[1][5], 34)
    eq(game.isShown(BADGE), true, "saved on: shown at login")

    game.dragTo = { "BOTTOMLEFT", nil, "BOTTOMLEFT", 300, 200 }
    game.drag(BADGE)
    local b = ns.db.badge
    eq(b.point, "BOTTOMLEFT"); eq(b.relPoint, "BOTTOMLEFT"); eq(b.x, 300); eq(b.y, 200)
end)

test("badge: hover shows the title and the tooltip lines; the paused line only while paused", function()
    local game, ns = loggedIn()
    game.slash("on")
    game.hover(BADGE)
    eq(game.tooltip.owner, game.defined[BADGE], "owner")
    eq(game.tooltip.anchor, "ANCHOR_BOTTOM", "anchor")
    eq(game.tooltip.shown, true, "shown")
    local want = ns.Text.BadgeTooltip("ON", ns.db.keyword, false)
    eq(game.tooltip.lines[1], "Silencer", "title")
    eq(#game.tooltip.lines, #want + 1, "line count")
    for i, line in ipairs(want) do eq(game.tooltip.lines[i + 1], line, "line " .. i) end
    eq(game.G.GameTooltip._last.AddLine[2], 1, "white r")
    eq(game.G.GameTooltip._last.AddLine[5], true, "wrap")
    game.leave(BADGE)
    eq(game.tooltip.shown, false, "hidden on leave")

    game.active.Encounter = true
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 2)
    game.hover(BADGE)
    local paused = ns.Text.BadgeTooltip("PAUSED", ns.db.keyword, false)
    eq(#game.tooltip.lines, #paused + 1, "paused line count")
    eq(game.tooltip.lines[#game.tooltip.lines], paused[#paused], "paused line")
end)

test("badge: the tooltip follows a change while hovered and goes away when the badge hides", function()
    local game, ns = loggedIn()
    game.slash("on")
    game.hover(BADGE)
    local before = #game.tooltip.lines
    game.active.Encounter = true
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 2)
    eq(#game.tooltip.lines, before + 1, "paused line added")
    game.click(BADGE, "RightButton")
    eq(game.tooltip.shown, false, "tooltip hidden with the badge")
end)

test("badge: a match word change refreshes an open tooltip", function()
    local game, ns = loggedIn()
    game.slash("on")
    game.hover(BADGE)
    game.slash("match lfg")
    eq(game.tooltip.lines[2], "Match word: lfg")
end)

test("badge: the fake's new traps raise", function()
    local game = newGame()
    game.load()
    eq(pcall(game.run, 'CreateFrame("Frame", "SilencerForeverT1"):StartMoving()'), false, "not movable")
    eq(pcall(game.run, 'CreateFrame("Frame", "SilencerForeverT2"):CreateFontString(nil, "ARTWORK", "NoSuchFont")'),
        false, "unknown font object")
    eq(pcall(game.run, 'CreateFrame("Frame", "SilencerForeverT3"):RegisterForClicks("LeftButtonUp")'), false,
        "RegisterForClicks is a Button method")
    eq(pcall(game.run, 'CreateFrame("Frame", "SilencerForeverT4"):CreateTexture():SetText("x")'), false,
        "SetText is not a Texture method")
    eq(pcall(game.run, 'CreateFrame("Frame", "SilencerForeverT5"):SetWidth("wide")'), false, "width number")
end)
