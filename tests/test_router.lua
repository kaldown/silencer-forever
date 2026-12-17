local ns = {}
loadAddonFile("Logic/Match.lua", ns); loadAddonFile("Logic/Router.lua", ns)
local function S(o)
    local s = { keyword = "inv", blockedWordsEnabled = false, blockedWordsOverride = false,
        blockedWords = {}, blockedClasses = {} }
    for k, v in pairs(o or {}) do s[k] = v end
    return s
end
local Route = ns.Router.Route
test("Router: match word present goes to matched", function()
    local list, info = Route("inv please", "MAGE", S()); eq(list, "matched"); eq(info.classBlocked, false)
end)
test("Router: anything else goes to silenced", function() eq((Route("hi", "MAGE", S())), "silenced") end)
test("Router: a blocked class with the match word goes to silenced, marked", function()
    local list, info = Route("inv", "MAGE", S({ blockedClasses = { MAGE = true } }))
    eq(list, "silenced"); eq(info.classBlocked, true)
end)
test("Router: unknown class is never blocked", function()
    eq((Route("inv", nil, S({ blockedClasses = { MAGE = true } }))), "matched")
end)
test("Router: blocked word without the match word goes to blocked, with the words", function()
    local list, info = Route("gold cheap", "ROGUE", S({ blockedWordsEnabled = true, blockedWords = { "gold" } }))
    eq(list, "blocked"); eq(info.words[1], "gold")
end)
test("Router: blocked word and match word, override off, goes to matched", function()
    eq((Route("inv gold", "ROGUE", S({ blockedWordsEnabled = true, blockedWords = { "gold" } }))), "matched")
end)
test("Router: blocked word and match word, override on, goes to blocked", function()
    eq((Route("inv gold", "ROGUE", S({ blockedWordsEnabled = true, blockedWordsOverride = true,
        blockedWords = { "gold" } }))), "blocked")
end)
test("Router: blocked words switched off are ignored", function()
    eq((Route("gold", "ROGUE", S({ blockedWords = { "gold" } }))), "silenced")
end)
test("Router: no match word and blocked words off leaves the whisper alone", function()
    eq((Route("hi", "MAGE", S({ keyword = "" }))), nil)
end)
test("Router: no match word but blocked words on still silences", function()
    eq((Route("hi", "MAGE", S({ keyword = "", blockedWordsEnabled = true }))), "silenced")
end)
