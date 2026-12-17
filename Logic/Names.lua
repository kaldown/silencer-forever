local ADDON_NAME, ns = ...

local Names = {}
ns.Names = Names

-- One normal form of a player's name: the spaced form "Name Realm".
-- "Name-Realm" (the link form) becomes "Name Realm"; anything else is only trimmed and folded.
function Names.Key(name)
    if type(name) ~= "string" then return nil end
    local s = name:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
    if s == "" then return nil end
    if not s:find(" ", 1, true) then
        local a, b = s:match("^([^%-]+)%-([^%-]+)$")
        if a then return a .. " " .. b end
    end
    return s
end
