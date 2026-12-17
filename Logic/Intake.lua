local ADDON_NAME, ns = ...

local Intake = {}
ns.Intake = Intake

-- Answers true ("hide the whisper") only after the whisper is in a list.
-- Nothing is wrapped in pcall: if Add raises, Handle raises and `seen` stays empty for the line.
function Intake.Handle(state, text, sender, guid, lineID, classOf, now)
    local seen = state.seen
    if lineID ~= nil then
        local prior = seen:Get(lineID)
        if prior ~= nil then return prior end
    end

    local function answer(hide)
        if lineID ~= nil then seen:Set(lineID, hide) end
        return hide
    end

    if not state.db.enabled
        or type(text) ~= "string" or text == ""
        or type(sender) ~= "string" or sender == "" then
        return answer(false)
    end

    local class, classLocal
    if guid ~= nil and classOf then class, classLocal = classOf(guid) end
    local listName, info = ns.Router.Route(text, class, state.db)
    if not listName then return answer(false) end

    state.lists:Add(listName, {
        name = ns.Names.Key(sender) or sender,
        sender = sender,
        text = text,
        class = class,
        classLocal = classLocal,
        guid = guid,
        lineID = lineID,
        time = now,
        classBlocked = info.classBlocked,
        words = info.words,
        list = listName,
    })
    return answer(true)
end
