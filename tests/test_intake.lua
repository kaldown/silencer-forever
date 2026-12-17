local ns = {}
for _, f in ipairs({ "Signal", "Names", "Match", "Router", "Lists", "Settings", "Intake" }) do
    loadAddonFile("Logic/" .. f .. ".lua", ns)
end
local function mk(saved)
    return { db = ns.Settings.Load(saved or { enabled = true }), lists = ns.Lists.New(), seen = ns.Lists.NewSeen() }
end
local function classOf() return "MAGE", "Mage" end
local function noClass() return nil end
test("Intake: matching whisper recorded with entry fields", function()
    local s = mk()
    eq(ns.Intake.Handle(s, "inv please", "Annabel-Lee", "G1", 1, classOf, 123), true)
    eq(s.lists:Count("matched"), 1)
    local e = s.lists:Get("matched")[1]
    eq(e.name, "Annabel Lee"); eq(e.sender, "Annabel-Lee"); eq(e.class, "MAGE")
    eq(e.classLocal, "Mage"); eq(e.time, 123); eq(e.list, "matched"); eq(e.lineID, 1); eq(e.guid, "G1")
end)
test("Intake: same lineID three times, one row", function()
    local s = mk()
    for _ = 1, 3 do eq(ns.Intake.Handle(s, "inv", "A-B", "G", 7, classOf, 1), true) end
    eq(s.lists:Count("matched"), 1)
end)
test("Intake: non-matching goes to silenced", function()
    local s = mk()
    eq(ns.Intake.Handle(s, "hello there", "A-B", "G", 2, classOf, 1), true)
    eq(s.lists:Count("silenced"), 1)
end)
test("Intake: disabled returns false, stays false", function()
    local s = mk({ enabled = false })
    eq(ns.Intake.Handle(s, "inv", "A-B", "G", 3, classOf, 1), false)
    eq(ns.Intake.Handle(s, "inv", "A-B", "G", 3, classOf, 1), false)
    eq(s.lists:Count("matched") + s.lists:Count("silenced") + s.lists:Count("blocked"), 0)
end)
test("Intake: seen answer wins even if later disabled", function()
    local s = mk()
    eq(ns.Intake.Handle(s, "inv", "A-B", "G", 4, classOf, 1), true)
    s.db.enabled = false
    eq(ns.Intake.Handle(s, "inv", "A-B", "G", 4, classOf, 1), true)
end)
test("Intake: empty keyword, no blocked words", function()
    local s = mk()
    s.db.keyword = ""; s.db.blockedWordsEnabled = false
    eq(ns.Intake.Handle(s, "inv", "A-B", "G", 5, classOf, 1), false)
    eq(s.lists:Count("matched") + s.lists:Count("silenced"), 0)
end)
test("Intake: bad sender or text", function()
    local s = mk()
    local cases = { { "inv", nil }, { "inv", "" }, { "inv", 42 }, { nil, "A-B" }, { {}, "A-B" } }
    for i, c in ipairs(cases) do
        eq(ns.Intake.Handle(s, c[1], c[2], "G", 100 + i, classOf, 1), false)
    end
    eq(s.lists:Count("matched") + s.lists:Count("silenced"), 0)
end)
test("Intake: no class still recorded", function()
    local s = mk()
    eq(ns.Intake.Handle(s, "inv", "A-B", "G", 6, noClass, 1), true)
    eq(s.lists:Get("matched")[1].class, nil)
end)
test("Intake: nil lineID skips seen", function()
    local s = mk()
    s.seen = { Get = function() error("Get") end, Set = function() error("Set") end }
    eq(ns.Intake.Handle(s, "inv", "A-B", "G", nil, classOf, 1), true)
    eq(s.lists:Count("matched"), 1)
end)
test("Intake: true only when a row exists (Add raises)", function()
    local s = mk()
    s.lists.Add = function() error("boom") end
    local ok = pcall(ns.Intake.Handle, s, "inv", "A-B", "G", 9, classOf, 1)
    eq(ok, false); eq(s.seen:Get(9), nil)
end)
