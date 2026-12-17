local ADDON_NAME, ns = ...

local Command = {}
ns.Command = Command

local function trim(s) return (s:match("^%s*(.-)%s*$")) end

-- msg -> verb, arg. The verb is case-insensitive; arg keeps the typed case.
function Command.Parse(msg)
    msg = type(msg) == "string" and trim(msg) or ""
    if msg == "" then return "window" end
    local verb, rest = msg:match("^(%S+)%s*(.-)$")
    verb = verb:lower()

    if verb == "on" or verb == "off" or verb == "block" or verb == "status"
        or verb == "clear" or verb == "diag" then
        return verb
    elseif verb == "match" or verb == "keyword" then
        if rest == "" then return "help" end
        return "match", rest
    elseif verb == "words" then
        local sub, arg = rest:match("^(%S+)%s*(.-)$")
        sub = sub and sub:lower()
        if sub == "add" or sub == "remove" then
            if arg == "" then return "words-help" end
            return "words-" .. sub, arg
        elseif sub == "list" then return "words-list"
        elseif sub == "clear" then return "words-clear"
        end
        return "words-help"
    end
    return "help"
end
