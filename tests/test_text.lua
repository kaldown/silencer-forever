local ns = {}
loadAddonFile("Logic/Text.lua", ns)
local T = ns.Text
test("Text: exact sentences", function()
    eq(T.Login("inv"), "Silencer is ON - whispers are filtered, match word: inv. /sil off to stop.")
    eq(T.BadgeCounts(3, 12), "3 / 12")
    eq(T.TabTitle("matched", 3), "Matched 3"); eq(T.TabTitle("blocked", 0), "Blocked 0")
    eq(T.Empty("matched", false, "inv"), "Filter is OFF")
    eq(T.Empty("matched", true, "inv"), "No matching whispers yet - match word: inv")
    eq(T.WordsList({}), "No blocked words"); eq(T.BlockedClasses({}), "No classes blocked")
    eq(T.ListsCleared(), "Queue cleared")
end)
local function has(list, s) for _, l in ipairs(list) do if l == s then return true end end return false end
test("Text: tooltip lines", function()
    local p = T.BadgeTooltip("PAUSED", "inv", true)
    eq(has(p, "Paused: the game hides whispers from addons during a boss fight. They show in chat as usual."), true)
    eq(has(p, T.TabNotice()), true)
    local o = T.BadgeTooltip("ON", "inv", false)
    eq(#o, 5)
    eq(has(o, T.TabNotice()), false)
end)
test("Text: help has one line per command", function()
    local h = T.Help()
    eq(h[1], "Commands:")
    for _, want in ipairs({ "/sil - ", "/sil on ", "/sil off ", "/sil match <word>", "/sil keyword <word>",
        "/sil words add <word>", "/sil words remove <word>", "/sil words list", "/sil words clear",
        "/sil block ", "/sil status ", "/sil clear ", "/sil diag " }) do
        local found = false
        for _, l in ipairs(h) do if l:find(want, 1, true) then found = true end end
        eq(found, true, "help line for " .. want)
    end
    eq(#T.WordsHelp(), 5)
end)
test("Text: ASCII and no pipe outside PREFIX", function()
    local out = {}
    local function add(v) out[#out + 1] = v end
    local w = { "gold", "boost" }
    add(T.On("inv")); add(T.Off()); add(T.Login("inv")); add(T.TabNotice()); add(T.Invited("Bob"))
    add(T.MatchSet("inv")); add(T.MatchAlsoBlocked("inv"))
    for _, st in ipairs({ "ON", "PAUSED", "OFF" }) do
        add(T.BadgeLabel(st)); add(T.BadgeTooltip(st, "inv", true)); add(T.BadgeTooltip(st, "inv", false))
        add(T.StatusLines(st, "inv", true, w, 1, 2, 3)); add(T.StatusLines(st, "", false, {}, 0, 0, 0))
    end
    add(T.BadgeCounts(1, 2)); add(T.OPTIONS_TAB)
    for _, l in ipairs({ "matched", "silenced", "blocked" }) do
        add(T.TabTitle(l, 4)); add(T.Empty(l, true, "inv")); add(T.Empty(l, false, "inv"))
    end
    add(T.Help()); add(T.WordsHelp()); add(T.WordAdded("x")); add(T.WordRemoved("x")); add(T.WordNotFound("x"))
    add(T.WordDuplicate("x")); add(T.WordIsKeyword("x")); add(T.WordsCleared())
    add(T.WordsList(w)); add(T.WordsList({})); add(T.BlockedClasses({ "Mage", "Priest" })); add(T.BlockedClasses({}))
    add(T.ListsCleared()); add(T.NotInCombat())
    local n = 0
    local function walk(v)
        if type(v) == "table" then for _, x in ipairs(v) do walk(x) end
        else
            n = n + 1
            eq(type(v), "string")
            eq(v:find("[\128-\255]") == nil, true, "ascii: " .. v)
            eq(v:find("|", 1, true) == nil, true, "pipe: " .. v)
        end
    end
    for _, v in ipairs(out) do walk(v) end
    eq(n > 40, true)
    eq(T.PREFIX, "|cFF33CCFF[Silencer]|r ")
end)
