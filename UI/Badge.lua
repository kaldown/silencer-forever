local ADDON_NAME, ns = ...

-- The "it is on" sign: shown exactly while the filter is on, so it is never left on by mistake.
-- It stays in combat (design 5.5): a plain button with nothing protected in it.

local Text = ns.Text

local Badge = {}
ns.Badge = Badge

local BADGE_NAME = "SilencerForeverBadge"
local ICON = "Interface\\Icons\\Spell_Holy_Silence"   -- the TOC's IconTexture
-- The plan's sizes, not taken from a Blizzard frame and not yet seen in the game.
local ICON_SIZE, PAD, GAP, HEIGHT = 16, 8, 6, 24
local DEFAULT_PLACE = { point = "TOP", relPoint = "TOP", x = 0, y = -140 }

local badge, icon, label, state, counts   -- built at PLAYER_LOGIN
local hovering = false

local function showTooltip()
    GameTooltip:SetOwner(badge, "ANCHOR_BOTTOM")
    GameTooltip:SetText("Silencer")
    for _, line in ipairs(Text.BadgeTooltip(ns.Status(), ns.db.keyword, ns.TabMode())) do
        GameTooltip:AddLine(line, 1, 1, 1, true)
    end
    GameTooltip:Show()
end

local function place()
    local p = ns.db.badge or DEFAULT_PLACE
    badge:ClearAllPoints()
    badge:SetPoint(p.point, UIParent, p.relPoint, p.x, p.y)
end

local function build()
    badge = CreateFrame("Button", BADGE_NAME, UIParent, "TooltipBorderedFrameTemplate")
    -- ns.db.badge is the only store of its place: the client's layout cache must not keep a second one.
    badge:SetDontSavePosition(true)
    badge:SetFrameStrata("MEDIUM")
    badge:SetMovable(true)
    badge:EnableMouse(true)
    badge:SetClampedToScreen(true)
    badge:SetHeight(HEIGHT)
    badge:Hide()

    icon = badge:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON)
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetPoint("LEFT", badge, "LEFT", PAD, 0)

    label = badge:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    label:SetPoint("LEFT", icon, "RIGHT", GAP, 0)
    label:SetText("Silencer")

    state = badge:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    state:SetPoint("LEFT", label, "RIGHT", GAP, 0)

    counts = badge:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    counts:SetPoint("LEFT", state, "RIGHT", GAP, 0)

    badge:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    badge:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            ns.SetEnabled(false)
        else
            ns.ToggleWindow()          -- looked up now: the window replaces the stub
        end
    end)

    badge:RegisterForDrag("LeftButton")
    badge:SetScript("OnDragStart", badge.StartMoving)
    badge:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint(1)
        if point then ns.db.badge = { point = point, relPoint = relPoint, x = x, y = y } end
    end)

    badge:SetScript("OnEnter", function()
        hovering = true
        showTooltip()
    end)
    badge:SetScript("OnLeave", function()
        hovering = false
        GameTooltip:Hide()
    end)

    place()
end

-- Called on every notice; does nothing until the badge is built (notices can come before login,
-- even before the saved settings are loaded).
function Badge.Refresh()
    if not badge then return end
    if not ns.db.enabled then
        if hovering then
            hovering = false
            GameTooltip:Hide()
        end
        badge:Hide()
        return
    end
    local paused = ns.Status() == "PAUSED"
    state:SetText(paused and "PAUSED" or "ON")
    local color = paused and YELLOW_FONT_COLOR or GREEN_FONT_COLOR
    state:SetTextColor(color:GetRGB())
    counts:SetText(Text.BadgeCounts(ns.lists:Count("matched"), ns.lists:Count("silenced")))
    badge:SetWidth(PAD + ICON_SIZE + GAP + label:GetStringWidth() + GAP + state:GetStringWidth()
        + GAP + counts:GetStringWidth() + PAD)
    badge:Show()
    if hovering then showTooltip() end
end

ns.On("STATE_CHANGED", Badge.Refresh)
ns.On("LISTS_CHANGED", Badge.Refresh)
ns.On("SETTINGS_CHANGED", Badge.Refresh)

ns.RegisterEvent("PLAYER_LOGIN", function()
    build()
    Badge.Refresh()
end)
