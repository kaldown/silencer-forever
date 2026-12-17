local ADDON_NAME, ns = ...

local Lists = {}
ns.Lists = Lists

local NAMES = { "matched", "silenced", "blocked" }
local EMPTY = {}

-- Three capped lists of whisper entries (opaque tables, compared by identity).
function Lists.New(cap)
    cap = cap or 50
    local self = {}
    local data = {}
    local function reset() for _, n in ipairs(NAMES) do data[n] = {} end end
    reset()

    -- An unknown list name is a programming error here.
    function self:Add(listName, entry)
        local list = data[listName]
        if not list then error("unknown list: " .. tostring(listName), 2) end
        list[#list + 1] = entry
        while #list > cap do table.remove(list, 1) end
    end

    function self:Remove(listName, entry)
        local list = data[listName]
        if not list then return false end
        for i = 1, #list do
            if list[i] == entry then table.remove(list, i); return true end
        end
        return false
    end

    -- Oldest first; callers do not modify it.
    function self:Get(listName) return data[listName] or EMPTY end
    function self:Count(listName) return #(data[listName] or EMPTY) end
    function self:Clear() reset() end
    return self
end

-- lineID -> boolean answer; emptied when it holds max ids and a new id arrives.
function Lists.NewSeen(max)
    max = max or 500
    local self = {}
    local data, count = {}, 0
    function self:Get(lineID) return data[lineID] end
    function self:Set(lineID, answer)
        if data[lineID] == nil then
            if count >= max then data, count = {}, 0 end
            count = count + 1
        end
        data[lineID] = answer
    end
    return self
end
