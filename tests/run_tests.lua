-- Run from the repo root:  lua5.1 tests/run_tests.lua
local passed, failed = 0, 0

function test(name, fn)
    local ok, err = pcall(fn)
    if ok then passed = passed + 1 else
        failed = failed + 1
        print("FAIL: " .. name .. "\n  " .. tostring(err))
    end
end

function eq(got, want, label)
    if got ~= want then
        error((label or "value") .. ": got " .. tostring(got) .. ", want " .. tostring(want), 2)
    end
end

-- Loads an addon file the way the game does: varargs are the addon name and the namespace.
function loadAddonFile(path, ns)
    local chunk = assert(loadfile(path))
    chunk("SilencerForever", ns)
    return ns
end

dofile("tests/test_signal.lua")
dofile("tests/test_names.lua")
dofile("tests/test_match.lua")
dofile("tests/test_router.lua")
dofile("tests/test_lists.lua")
dofile("tests/test_settings.lua")
dofile("tests/test_lock.lua")
dofile("tests/test_intake.lua")
dofile("tests/test_command.lua")
dofile("tests/test_text.lua")
dofile("tests/test_wiring.lua")
dofile("tests/test_diag.lua")
dofile("tests/test_badge.lua")
dofile("tests/test_window.lua")
dofile("tests/test_options.lua")
dofile("tests/test_sources.lua")

-- Every .lua path listed in the TOC exists and parses.
test("TOC: every listed Lua file exists and parses", function()
    local f = assert(io.open("SilencerForever.toc", "r"))
    local count = 0
    for line in f:lines() do
        line = line:gsub("\r$", "")
        if line:match("%.lua%s*$") and not line:match("^#") then
            local path = line:gsub("\\", "/"):gsub("%s+$", "")
            local chunk, err = loadfile(path)
            if not chunk then error("TOC entry " .. path .. ": " .. tostring(err), 0) end
            count = count + 1
        end
    end
    f:close()
    if count == 0 then error("TOC lists no Lua files", 0) end
end)

print(string.format("%d passed, %d failed", passed, failed))
if failed > 0 then os.exit(1) end
