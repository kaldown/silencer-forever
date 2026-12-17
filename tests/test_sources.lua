-- Static checks on the addon's source: every Lua file the TOC lists, read as text. Code checks
-- look at the code with its comments removed (strings stay); the ASCII check reads every byte.

local TOC = "SilencerForever.toc"

local function tocFiles()
    local files = {}
    for line in io.lines(TOC) do
        line = line:gsub("\r$", "")
        local path = line:match("^%s*([%w_\\/%.%-]+%.lua)%s*$")
        if path then files[#files + 1] = (path:gsub("\\", "/")) end
    end
    if #files == 0 then error("the TOC lists no Lua files", 0) end
    return files
end

local function read(path)
    local f = assert(io.open(path, "rb"))
    local text = f:read("*a")
    f:close()
    return text
end

-- The closing bracket of a long bracket opened at i ("[[" or "[==["), or nil when there is none.
local function longClose(src, i)
    local eqs = src:match("^%[(=*)%[", i)
    if not eqs then return nil end
    return "]" .. eqs .. "]", #eqs + 2
end

-- The source without its comments; strings and line breaks stay, so line numbers still hold.
local function code(src)
    local out, i, n = {}, 1, #src
    while i <= n do
        local c = src:sub(i, i)
        if src:sub(i, i + 1) == "--" then
            local close, openLen = longClose(src, i + 2)
            local stop
            if close then
                local s, e = src:find(close, i + 2 + openLen, true)
                stop = e or n
            else
                stop = (src:find("\n", i, true) or n + 1) - 1
            end
            out[#out + 1] = src:sub(i, stop):gsub("[^\n]", "")      -- keep the line breaks
            i = stop + 1
        elseif c == '"' or c == "'" then
            local j = i + 1
            while j <= n do
                local d = src:sub(j, j)
                if d == "\\" then j = j + 2
                elseif d == c or d == "\n" then break
                else j = j + 1 end
            end
            out[#out + 1] = src:sub(i, j)
            i = j + 1
        elseif c == "[" and longClose(src, i) then
            local close, openLen = longClose(src, i)
            local _, e = src:find(close, i + openLen, true)
            e = e or n
            out[#out + 1] = src:sub(i, e)
            i = e + 1
        else
            out[#out + 1] = c
            i = i + 1
        end
    end
    return table.concat(out)
end

-- "path:line: text" of the first line of `text` that matches the Lua pattern, or nil.
local function firstMatch(path, text, pattern)
    local lineNo = 0
    for line in (text .. "\n"):gmatch("([^\n]*)\n") do
        lineNo = lineNo + 1
        if line:find(pattern) then return path .. ":" .. lineNo .. ": " .. line end
    end
end

local function noneIn(files, pattern, what)
    for _, path in ipairs(files) do
        local hit = firstMatch(path, code(read(path)), pattern)
        if hit then error(what .. " found at " .. hit, 0) end
    end
end

local FILES = tocFiles()

-- The comment stripper itself.
test("sources: comments are removed, strings and line breaks stay", function()
    eq(code('a = 1 -- pcall(x)\nb = "-- kept"'), 'a = 1 \nb = "-- kept"')
    eq(code("x --[[ pcall\nf ]] y"), "x \n y")
    eq(code("s = [[ -- kept ]] t"), "s = [[ -- kept ]] t")
    eq(code("s = 'it\\'s' -- gone"), "s = 'it\\'s' ")
end)

-- Classic-era names and patterns the addon must not use (one Forever code path per feature).
-- A bare call is one not preceded by "." (C_PartyInfo.InviteUnit, C_AddOns.GetAddOnMetadata are fine).
local FORBIDDEN = {
    { "ChatFrame_AddMessageEventFilter", "ChatFrame_AddMessageEventFilter" },
    { "bare SendChatMessage(", "%f[%w_%.]SendChatMessage%s*%(" },
    { "bare InviteUnit(", "%f[%w_%.]InviteUnit%s*%(" },
    { "bare GetAddOnMetadata(", "%f[%w_%.]GetAddOnMetadata%s*%(" },
    { "FauxScrollFrame", "FauxScrollFrame" },
    { "HybridScrollFrame", "HybridScrollFrame" },
    { "UIDropDownMenu", "UIDropDownMenu" },
    { "InterfaceOptions", "InterfaceOptions" },
    { "ShowUIPanel", "ShowUIPanel" },
    { "HideUIPanel", "HideUIPanel" },
    { "LibStub", "LibStub" },
    { 'strsplit("-"', 'strsplit%(%s*"%-"' },
    { "pcall", "%f[%w_]x?pcall%f[^%w_]" },
}
for _, rule in ipairs(FORBIDDEN) do
    test("sources: no " .. rule[1] .. " in the addon's code", function()
        noneIn(FILES, rule[2], rule[1])
    end)
end

-- The patterns themselves: each finds what it is meant to find and leaves the allowed form alone.
test("sources: the bare-call patterns tell a bare call from a namespaced one", function()
    local bare = "%f[%w_%.]InviteUnit%s*%("
    eq(("InviteUnit(x)"):find(bare) ~= nil, true, "at line start")
    eq(("  InviteUnit (x)"):find(bare) ~= nil, true, "indented")
    eq(("C_PartyInfo.InviteUnit(x)"):find(bare), nil, "namespaced")
    eq(("MyInviteUnit(x)"):find(bare), nil, "longer name")
    eq(("xpcall(f)"):find("%f[%w_]x?pcall%f[^%w_]") ~= nil, true, "xpcall")
    eq(("canpcall(f)"):find("%f[%w_]x?pcall%f[^%w_]"), nil, "a longer name")
end)

-- Logic/ files load under bare lua5.1: no game call.
local GAME_CALLS = {
    { "CreateFrame", "%f[%w_]CreateFrame%f[^%w_]" },
    { "C_ namespace", "%f[%w_]C_%u" },
    { "GetTime", "%f[%w_]GetTime%f[^%w_]" },
    { "GetServerTime", "%f[%w_]GetServerTime%f[^%w_]" },
    { "GetCVar", "%f[%w_]GetCVar%f[^%w_]" },
    { "print(", "%f[%w_]print%s*%(" },
}
local LOGIC = {}
for _, path in ipairs(FILES) do
    if path:match("^Logic/") then LOGIC[#LOGIC + 1] = path end
end
test("sources: the TOC lists Logic files", function()
    eq(#LOGIC > 0, true)
end)
for _, rule in ipairs(GAME_CALLS) do
    test("sources: no " .. rule[1] .. " in Logic/", function()
        noneIn(LOGIC, rule[2], rule[1])
    end)
end

-- Every byte of the TOC and of every file it lists is ASCII.
test("sources: the TOC and its files are ASCII only", function()
    local all = { TOC }
    for _, path in ipairs(FILES) do all[#all + 1] = path end
    for _, path in ipairs(all) do
        local hit = firstMatch(path, read(path), "[\128-\255]")
        if hit then error("a non-ASCII byte at " .. hit, 0) end
    end
end)

-- Whisper values can be hidden outside the chat filter: only the filter's adapter and the probe
-- name the whisper event.
test("sources: only Adapters/Chat.lua and Adapters/Probe.lua name CHAT_MSG_WHISPER", function()
    local allowed = { ["Adapters/Chat.lua"] = true, ["Adapters/Probe.lua"] = true }
    local naming = {}
    for _, path in ipairs(FILES) do
        if firstMatch(path, code(read(path)), "%f[%w_]CHAT_MSG_WHISPER%f[^%w_]") then
            naming[path] = true
            if not allowed[path] then error(path .. " names CHAT_MSG_WHISPER", 0) end
        end
    end
    eq(naming["Adapters/Chat.lua"], true, "the filter's adapter")
    eq(naming["Adapters/Probe.lua"], true, "the probe")
end)
