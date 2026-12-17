local ADDON_NAME, ns = ...

-- The addon's own change notices: modules register with ns.On, a change calls ns.Fire.
local handlers = {}

function ns.On(name, fn)
    local list = handlers[name]
    if not list then
        list = {}
        handlers[name] = list
    end
    list[#list + 1] = fn
end

function ns.Fire(name, ...)
    local list = handlers[name]
    if not list then return end
    for i = 1, #list do
        list[i](...)
    end
end
