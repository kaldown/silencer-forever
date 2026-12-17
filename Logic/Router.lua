local ADDON_NAME, ns = ...

local Router = {}
ns.Router = Router

-- Which list a whisper goes to (design 5.1).
-- Returns "matched" | "silenced" | "blocked" | nil (leave the whisper alone), and
-- info = { classBlocked = boolean, words = array|nil }.
function Router.Route(text, class, s)
    local info = { classBlocked = false, words = nil }
    local hasKeyword = type(s.keyword) == "string" and s.keyword ~= ""
    if not hasKeyword and not s.blockedWordsEnabled then return nil, info end

    local hasMatch = hasKeyword and ns.Match.Contains(text, s.keyword)

    if s.blockedWordsEnabled then
        local words = ns.Match.FindWords(text, s.blockedWords)
        if words and (s.blockedWordsOverride or not hasMatch) then
            info.words = words
            return "blocked", info
        end
    end

    if hasMatch then
        if class and s.blockedClasses and s.blockedClasses[class] then
            info.classBlocked = true
            return "silenced", info
        end
        return "matched", info
    end
    return "silenced", info
end
