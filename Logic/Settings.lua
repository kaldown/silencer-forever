local ADDON_NAME, ns = ...

local Settings = {}
ns.Settings = Settings

-- Blizzard's Forever order (Blizzard_FrameXMLBase/Camelot/Constants.lua).
Settings.CLASSES = { "WARRIOR", "PALADIN", "PRIEST", "SHAMAN", "DRUID", "ROGUE", "MAGE", "WARLOCK", "HUNTER" }

local DEFAULT_KEYWORD = "inv"
local KNOWN = {}
for _, c in ipairs(Settings.CLASSES) do KNOWN[c] = true end

local function trim(s) return (s:match("^%s*(.-)%s*$")) end

local function validPlace(t)
    return type(t) == "table" and type(t.point) == "string" and type(t.relPoint) == "string"
        and type(t.x) == "number" and type(t.y) == "number"
end

-- Returns saved itself (repaired in place) when it is a table, else a new table.
-- Unknown extra fields are left as they are.
function Settings.Load(saved)
    local db = type(saved) == "table" and saved or {}
    db.schema = 1
    if type(db.enabled) ~= "boolean" then db.enabled = false end
    if type(db.keyword) ~= "string" or trim(db.keyword) == "" then db.keyword = DEFAULT_KEYWORD end
    if type(db.blockedWordsEnabled) ~= "boolean" then db.blockedWordsEnabled = false end
    if type(db.blockedWordsOverride) ~= "boolean" then db.blockedWordsOverride = false end

    local words = {}
    if type(db.blockedWords) == "table" then
        for _, w in ipairs(db.blockedWords) do
            if type(w) == "string" and trim(w) ~= "" then words[#words + 1] = w end
        end
    end
    db.blockedWords = words

    local classes = {}
    if type(db.blockedClasses) == "table" then
        for _, c in ipairs(Settings.CLASSES) do
            if db.blockedClasses[c] == true then classes[c] = true end
        end
    end
    db.blockedClasses = classes

    if not validPlace(db.window) then db.window = nil end
    if not validPlace(db.badge) then db.badge = nil end
    return db
end

local function inWords(db, word)
    local lower = string.lower(word)
    for i, w in ipairs(db.blockedWords) do
        if string.lower(w) == lower then return i end
    end
end

function Settings.SetKeyword(db, word)
    if type(word) ~= "string" then return false end
    word = trim(word)
    if word == "" then return false end
    db.keyword = word
    if inWords(db, word) then return true, "blocked" end
    return true
end

function Settings.AddWord(db, word)
    if type(word) ~= "string" then return false, "empty" end
    word = trim(word)
    if word == "" then return false, "empty" end
    if inWords(db, word) then return false, "duplicate" end
    if string.lower(word) == string.lower(db.keyword) then return false, "keyword" end
    db.blockedWords[#db.blockedWords + 1] = word
    return true
end

function Settings.RemoveWord(db, word)
    if type(word) ~= "string" then return nil end
    local i = inWords(db, trim(word))
    if not i then return nil end
    return table.remove(db.blockedWords, i)
end

function Settings.ClearWords(db) db.blockedWords = {} end

function Settings.ToggleClass(db, class)
    if not KNOWN[class] then return false end
    if db.blockedClasses[class] then
        db.blockedClasses[class] = nil
        return false
    end
    db.blockedClasses[class] = true
    return true
end

function Settings.SetFlag(db, name, value)
    if name == "blockedWordsEnabled" or name == "blockedWordsOverride" then
        db[name] = value == true
    end
end
