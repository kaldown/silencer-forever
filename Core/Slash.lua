local ADDON_NAME, ns = ...

local Text, Settings = ns.Text, ns.Settings

local function capitalised(token) return token:sub(1, 1) .. token:sub(2):lower() end

local function settingsChanged() ns.Fire("SETTINGS_CHANGED") end

local VERBS = {
    window = function() ns.ToggleWindow() end,
    on = function()
        ns.SetEnabled(true)
        ns.ShowWindow()
    end,
    off = function() ns.SetEnabled(false) end,
    match = function(arg) ns.SetKeyword(arg) end,
    ["words-add"] = function(arg)
        local ok, why = Settings.AddWord(ns.db, arg)
        if ok then
            ns.Print(Text.WordAdded(arg))
            settingsChanged()
        elseif why == "duplicate" then
            ns.Print(Text.WordDuplicate(arg))
        elseif why == "keyword" then
            ns.Print(Text.WordIsKeyword(arg))
        else
            ns.PrintLines(Text.WordsHelp())
        end
    end,
    ["words-remove"] = function(arg)
        local removed = Settings.RemoveWord(ns.db, arg)
        if removed then
            ns.Print(Text.WordRemoved(removed))
            settingsChanged()
        else
            ns.Print(Text.WordNotFound(arg))
        end
    end,
    ["words-list"] = function() ns.Print(Text.WordsList(ns.db.blockedWords)) end,
    ["words-clear"] = function()
        Settings.ClearWords(ns.db)
        ns.Print(Text.WordsCleared())
        settingsChanged()
    end,
    block = function()
        local names = {}
        for _, class in ipairs(Settings.CLASSES) do
            if ns.db.blockedClasses[class] then names[#names + 1] = capitalised(class) end
        end
        ns.Print(Text.BlockedClasses(names))
    end,
    status = function()
        local db, lists = ns.db, ns.lists
        ns.PrintLines(Text.StatusLines(ns.Status(), db.keyword, db.blockedWordsEnabled, db.blockedWords,
            lists:Count("matched"), lists:Count("silenced"), lists:Count("blocked")))
    end,
    clear = function()
        ns.ClearLists()
        ns.Print(Text.ListsCleared())
    end,
    diag = function() ns.ShowDiag() end,
    help = function() ns.PrintLines(Text.Help()) end,
    ["words-help"] = function() ns.PrintLines(Text.WordsHelp()) end,
}

SLASH_SILENCERFOREVER1 = "/silencer"
SLASH_SILENCERFOREVER2 = "/sil"
SlashCmdList.SILENCERFOREVER = function(msg)
    local verb, arg = ns.Command.Parse(msg)
    local run = VERBS[verb] or VERBS.help
    run(arg)
end
