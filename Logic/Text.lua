local ADDON_NAME, ns = ...

-- Chat and window texts. Plain ASCII; no "|" anywhere except PREFIX (it starts an escape code).
local Text = {}
ns.Text = Text

Text.PREFIX = "|cFF33CCFF[Silencer]|r "
Text.OPTIONS_TAB = "Options"

function Text.On(keyword) return "Filter ON - match word: " .. keyword end
function Text.Off() return "Filter OFF - all whispers flowing normally" end
function Text.Login(keyword)
    return "Silencer is ON - whispers are filtered, match word: " .. keyword .. ". /sil off to stop."
end
function Text.TabNotice()
    return "New whispers open in a tab on this character (Options > Social > New Whispers). Silenced whispers will still open an empty tab; set it to In-line while the filter is on."
end
function Text.Invited(name) return "Invited " .. name end
function Text.MatchSet(word) return "Match word set to: " .. word end
function Text.MatchAlsoBlocked(word)
    return "Warning: '" .. word .. "' is also a blocked word - the blocked word filter will not catch it while it is the match word"
end

function Text.BadgeLabel(status)
    if status == "PAUSED" then return "Silencer PAUSED" end
    if status == "ON" then return "Silencer ON" end
    return "Silencer OFF"
end
function Text.BadgeCounts(matched, silenced) return matched .. " / " .. silenced end
function Text.BadgeTooltip(status, keyword, tabMode)
    local lines = {
        "Match word: " .. keyword,
        "Numbers: matched / silenced, waiting now",
        "Left click: window",
        "Right click: turn the filter off",
        "Drag: move",
    }
    if status == "PAUSED" then
        lines[#lines + 1] = "Paused: the game hides whispers from addons during a boss fight. They show in chat as usual."
    end
    if tabMode then lines[#lines + 1] = Text.TabNotice() end
    return lines
end

local TITLES = { matched = "Matched", silenced = "Silenced", blocked = "Blocked" }
function Text.TabTitle(listName, count) return (TITLES[listName] or listName) .. " " .. count end
function Text.Empty(listName, enabled, keyword)
    if not enabled then return "Filter is OFF" end
    if listName == "matched" then return "No matching whispers yet - match word: " .. keyword end
    if listName == "silenced" then return "No silenced whispers" end
    return "No blocked-word whispers"
end

function Text.Help()
    return {
        "Commands:",
        "  /sil - Toggle window",
        "  /sil on - Enable filter",
        "  /sil off - Disable filter",
        "  /sil match <word> - Set match word",
        "  /sil keyword <word> - Set match word (alias)",
        "  /sil words add <word> - Add a blocked word",
        "  /sil words remove <word> - Remove a blocked word",
        "  /sil words list - Show blocked words",
        "  /sil words clear - Clear blocked words",
        "  /sil block - Show blocked classes",
        "  /sil status - Show status",
        "  /sil clear - Clear queues",
        "  /sil diag - Show diagnostics",
    }
end

function Text.WordsHelp()
    return {
        "Words commands:",
        "  /sil words add <word>",
        "  /sil words remove <word>",
        "  /sil words list",
        "  /sil words clear",
    }
end

function Text.WordAdded(w) return "Added blocked word: " .. w end
function Text.WordRemoved(w) return "Removed blocked word: " .. w end
function Text.WordNotFound(w) return "'" .. w .. "' not found in blocked words" end
function Text.WordDuplicate(w) return "'" .. w .. "' is already in blocked words" end
function Text.WordIsKeyword(w) return "Cannot add '" .. w .. "' - it is your active match word" end
function Text.WordsCleared() return "Blocked words cleared" end
function Text.WordsList(words)
    if not words or #words == 0 then return "No blocked words" end
    return "Blocked words: " .. table.concat(words, ", ")
end
function Text.BlockedClasses(names)
    if not names or #names == 0 then return "No classes blocked" end
    return "Blocked classes: " .. table.concat(names, ", ")
end
function Text.StatusLines(status, keyword, wordsEnabled, words, matched, silenced, blocked)
    local lines = {
        "Status: " .. status,
        "Match word: " .. ((keyword and keyword ~= "") and keyword or "(none)"),
    }
    if words and #words > 0 then
        lines[#lines + 1] = "Blocked words (" .. (wordsEnabled and "ON" or "OFF") .. "): " .. table.concat(words, ", ")
    end
    lines[#lines + 1] = "Queue: " .. matched .. " matched / " .. silenced .. " silenced / " .. blocked .. " blocked-word"
    return lines
end
function Text.ListsCleared() return "Queue cleared" end
function Text.NotInCombat() return "Not available in combat" end
