local ADDON_NAME, ns = ...

-- A window whose text can be selected and copied (chat text cannot be copied out of the client).
-- Read-only: showing it is the only change it makes. /sil diag fills it with ns.Probe.Lines().

local Text = ns.Text

local WINDOW_NAME = "SilencerForeverDiagFrame"
local window          -- built on first use, then reused
local hiddenByCombat = false

local function buildWindow()
    local f = CreateFrame("Frame", WINDOW_NAME, UIParent, "ButtonFrameTemplate")
    -- Opened centred every time: the client's layout cache must not keep a place for it.
    f:SetDontSavePosition(true)
    f:SetSize(640, 480)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    -- The template leaves the mouse to whoever uses it: without this a click on the title bar or
    -- the border goes through to the world behind the window.
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    ButtonFrameTemplate_HidePortrait(f)
    -- Unless this returns false the stock close button goes on to the panel manager's hide
    -- (UIPanelCloseButton_OnClick, SharedUIPanelTemplates.lua:152-160), which refuses addon code
    -- in combat.
    f.onCloseCallback = function()
        f:Hide()
        return false
    end
    tinsert(UISpecialFrames, WINDOW_NAME)   -- ESC closes it

    local edit = CreateFrame("Frame", nil, f.Inset, "ScrollingEditBoxTemplate")
    edit:SetPoint("TOPLEFT", 6, -6)
    edit:SetPoint("BOTTOMRIGHT", -22, 6)

    local bar = CreateFrame("EventFrame", nil, f.Inset, "MinimalScrollBar")
    bar:SetPoint("TOPLEFT", edit, "TOPRIGHT", 6, 0)
    bar:SetPoint("BOTTOMLEFT", edit, "BOTTOMRIGHT", 6, 0)
    ScrollUtil.RegisterScrollBoxWithScrollBar(edit:GetScrollBox(), bar)
    -- While the text has the keyboard, ESC reaches the edit box, whose own handling only drops the
    -- focus; close the window in the same press.
    edit:RegisterCallback("OnEscapePressed", function() f:Hide() end, f)

    f.Edit = edit
    return f
end

-- lines: an array of plain ASCII strings.
function ns.ShowText(title, lines)
    if InCombatLockdown() then
        ns.Print(Text.NotInCombat())
        return
    end
    window = window or buildWindow()
    hiddenByCombat = false
    window:SetTitle(title)
    window:Show()                                   -- first, so the scroll box has its size
    window.Edit:SetText(table.concat(lines, "\n"))
    window.Edit:SetFocus()
    window.Edit:GetEditBox():HighlightText()        -- ready for Ctrl+C
end

function ns.ShowDiag()
    ns.ShowText("Silencer diagnostics", ns.Probe.Lines())
end

-- The window closes around combat and comes back after it if combat closed it. The client fires
-- both events outside lockdown.
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
    if window and window:IsShown() then
        hiddenByCombat = true
        window:Hide()
    end
end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if window and hiddenByCombat then
        hiddenByCombat = false
        window:Show()
    end
end)
