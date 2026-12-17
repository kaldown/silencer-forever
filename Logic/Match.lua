local ADDON_NAME, ns = ...

local Match = {}
ns.Match = Match

-- Plain-text search, anywhere in the text. The exact spelling is tried first (this is what
-- makes non-Latin words work, since string.lower folds ASCII only), then both lowered.
function Match.Contains(text, word)
    if type(text) ~= "string" or type(word) ~= "string" or word == "" then return false end
    if text:find(word, 1, true) then return true end
    return text:lower():find(word:lower(), 1, true) ~= nil
end

-- The words of the list found in the text, in list order; nil when none.
function Match.FindWords(text, words)
    if type(words) ~= "table" then return nil end
    local found
    for _, word in ipairs(words) do
        if Match.Contains(text, word) then
            found = found or {}
            found[#found + 1] = word
        end
    end
    return found
end
