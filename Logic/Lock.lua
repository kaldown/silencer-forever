local ADDON_NAME, ns = ...

local Lock = {}
ns.Lock = Lock

Lock.TYPES = { "Encounter", "ChallengeMode", "PvPMatch", "Chat" }
local LISTED = {}
for _, t in ipairs(Lock.TYPES) do LISTED[t] = true end

function Lock.New()
    local self = {}
    local on = {}
    function self:OnEvent(typeName, isOn)
        if LISTED[typeName] then on[typeName] = isOn and true or nil end
    end
    function self:Reset() on = {} end
    -- isActive(typeName) -> boolean is supplied by the caller; asked only for listed types.
    function self:IsLocked(inLockdown, isActive)
        if inLockdown then return true end
        for _, t in ipairs(Lock.TYPES) do
            if on[t] then return true end
        end
        for _, t in ipairs(Lock.TYPES) do
            if isActive and isActive(t) then return true end
        end
        return false
    end
    return self
end

function Lock.Status(enabled, locked)
    if not enabled then return "OFF" end
    return locked and "PAUSED" or "ON"
end
