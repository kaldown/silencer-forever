local ADDON_NAME, ns = ...

-- The window: a header (the filter button, the match word), four bottom tabs, and one scrolling
-- list that shows the matched, silenced or blocked whispers. The fourth tab, Options, is filled by
-- UI/Options.lua through ns.Window.OnTab and ns.Window.GetContent. Built on first show.

local Text = ns.Text

local Window = {}
ns.Window = Window            -- from file load: UI/Options.lua calls Window.OnTab at its own load

local FRAME_NAME = "SilencerForeverFrame"
local ICON = "Interface\\Icons\\Spell_Holy_Silence"   -- the TOC's IconTexture
local LISTS = { "matched", "silenced", "blocked" }   -- tabs 1-3; tab 4 is Options
local OPTIONS_TAB = 4

-- Sizes and places. Taken from Blizzard's source where a file is named; the rest are guesses.
local WIDTH, HEIGHT = 420, 460           -- a guess, not yet seen in the game
-- The header row starts at the title's own left edge in portrait mode (TitleContainer TOPLEFT 58,
-- Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:106, .xml:597-600), at the addon list's
-- control row height (its dropdown TOPLEFT 12,-30, Blizzard_AddOnList/AddonList.xml:126-130).
local HEADER_X, HEADER_Y = 58, -30
local FILTER_W, CONTROL_H = 110, 22      -- width a guess; 22 as the addon list's search box (AddonList.xml:143)
-- The match box sits where the addon list puts its search box (TOPRIGHT -10,-31, AddonList.xml:142-145).
local BOX_X, BOX_Y, BOX_W = -10, -31, 120  -- width a guess
local LABEL_GAP = 8                      -- guess; the box's left art starts 5 px outside it (InputBoxTemplates.xml:46-50)
-- The first tab as the inspect window (a ButtonFrameTemplate) anchors its first bottom tab
-- (Blizzard_InspectUI/Camelot/Blizzard_InspectUI.xml:13-18); PanelTemplates_SetNumTabs anchors the
-- others (SharedUIPanelTemplates.lua:558-563).
local TAB_X, TAB_Y = 11, 2
-- The list inside the inset, with the scroll bar to its right, as the diagnostics window places
-- its text (UI/Diag.lua; a guess there too).
local LIST_PAD, BAR_ROOM, BAR_GAP = 6, 22, 6
local ROW_H = 28                         -- a guess, not yet seen in the game
local PAD, ICON_SIZE, NAME_W, GAP = 4, 18, 110, 6               -- guesses, not yet seen in the game
local INVITE_W, DISMISS_W, BUTTON_H, BUTTON_GAP = 56, 22, 20, 2 -- guesses, not yet seen in the game

local f                       -- the frame, built on first show
local currentTab = 1
local tabFns = {}
local hiddenByCombat = false

local function listName() return LISTS[currentTab] end

local function placeFrame()
    local p = ns.db.window
    f:ClearAllPoints()
    if p then
        f:SetPoint(p.point, UIParent, p.relPoint, p.x, p.y)
    else
        f:SetPoint("CENTER")
    end
end

local function savePlace()
    local point, _, relPoint, x, y = f:GetPoint(1)
    if point then ns.db.window = { point = point, relPoint = relPoint, x = x, y = y } end
end

-- The row's tooltip: the name in its class colour, the class, why it is here, the whole text.
local function showRowTooltip(row)
    local entry = row.entry
    if not entry then return end
    local color = entry.class and RAID_CLASS_COLORS[entry.class] or NORMAL_FONT_COLOR
    GameTooltip:SetOwner(row, "ANCHOR_CURSOR")
    GameTooltip:SetText(entry.name, color:GetRGB())
    if entry.classLocal then GameTooltip:AddLine(entry.classLocal, 1, 1, 1) end
    if entry.classBlocked then GameTooltip:AddLine("Blocked class", 1, 1, 1) end
    if entry.words and #entry.words > 0 then
        GameTooltip:AddLine("Blocked words: " .. table.concat(entry.words, ", "), 1, 1, 1, true)
    end
    GameTooltip:AddLine(entry.text, 1, 1, 1, true)
    GameTooltip:Show()
end

-- A click on a row's Invite or x within this many seconds of the row taking a different entry is
-- ignored: the second click of a double click would act on the next whisper, which slid under the
-- cursor when the first click removed its row. 0.4 s is a guess, not measured in the game.
local CLICK_GUARD = 0.4

local function justChanged(row)
    return row.changedAt ~= nil and GetTime() - row.changedAt < CLICK_GUARD
end

-- Regions are made once per pooled row; every fill only sets values.
local function createRow(row)
    row.created = true
    row:EnableMouse(true)

    row.Icon = row:CreateTexture(nil, "ARTWORK")
    row.Icon:SetSize(ICON_SIZE, ICON_SIZE)
    row.Icon:SetPoint("LEFT", row, "LEFT", PAD, 0)

    row.Name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.Name:SetPoint("LEFT", row.Icon, "RIGHT", PAD, 0)
    row.Name:SetWidth(NAME_W)
    row.Name:SetJustifyH("LEFT")
    row.Name:SetWordWrap(false)

    row.Dismiss = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    row.Dismiss:SetSize(DISMISS_W, BUTTON_H)
    row.Dismiss:SetPoint("RIGHT", row, "RIGHT", -PAD, 0)
    row.Dismiss:SetText("x")
    row.Dismiss:SetScript("OnClick", function()
        if not justChanged(row) then ns.Dismiss(row.entry) end
    end)

    row.Invite = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    row.Invite:SetSize(INVITE_W, BUTTON_H)
    row.Invite:SetPoint("RIGHT", row.Dismiss, "LEFT", -BUTTON_GAP, 0)
    row.Invite:SetText(INVITE)
    row.Invite:SetScript("OnClick", function()
        if not justChanged(row) then ns.Invite(row.entry) end
    end)

    row.Message = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.Message:SetJustifyH("LEFT")
    row.Message:SetWordWrap(false)

    row:SetScript("OnEnter", showRowTooltip)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function fillRow(row, entry)
    if not row.created then createRow(row) end
    -- Only a change from one entry to another: the same entry refilled (a new whisper arrived)
    -- keeps its buttons live, and a row that held nothing had no button to aim at.
    if row.entry ~= nil and row.entry ~= entry then row.changedAt = GetTime() end
    row.entry = entry

    if entry.class then
        row.Icon:SetAtlas(GetClassAtlas(entry.class))
        row.Icon:Show()
    else
        row.Icon:Hide()
    end

    row.Name:SetText(entry.name)
    local color = entry.class and RAID_CLASS_COLORS[entry.class] or NORMAL_FONT_COLOR
    row.Name:SetTextColor(color:GetRGB())

    local canInvite = listName() ~= "blocked"
    row.Invite:SetShown(canInvite)
    row.Message:ClearAllPoints()
    row.Message:SetPoint("LEFT", row.Name, "RIGHT", GAP, 0)
    row.Message:SetPoint("RIGHT", canInvite and row.Invite or row.Dismiss, "LEFT", -GAP, 0)
    row.Message:SetText(entry.text)
    -- An open tooltip follows the row's new entry (as Blizzard_CooldownViewer/CooldownViewer.lua:278).
    if GameTooltip:IsOwned(row) then showRowTooltip(row) end
end

local function setTabTitle(index, title)
    local tab = f.Tabs[index]
    if tab:GetText() == title then return end
    tab:SetText(title)
    PanelTemplates_TabResize(tab, 0)
end

-- The header, the tab titles and the empty text; safe on every notice.
local function refreshHeader()
    f.FilterButton:SetText("Filter: " .. ns.Status())
    if not f.MatchBox:HasFocus() then f.MatchBox:SetText(ns.db.keyword) end
    for i, name in ipairs(LISTS) do setTabTitle(i, Text.TabTitle(name, ns.lists:Count(name))) end
    setTabTitle(OPTIONS_TAB, Text.OPTIONS_TAB)
    local name = listName()
    if name and ns.lists:Count(name) == 0 then
        f.Empty:SetText(Text.Empty(name, ns.db.enabled, ns.db.keyword))
        f.Empty:Show()
    else
        f.Empty:Hide()
    end
end

-- A list's rows. newList: a tab change, which opens at the newest row; otherwise the list follows
-- the newest row only when it was at the end (or did not scroll at all) before the change.
local function fillList(newList)
    local name = listName()
    if not name then return end
    local box = f.List
    if newList then
        box:SetDataProvider(CreateDataProvider(ns.lists:Get(name)))
        box:ScrollToEnd()
        return
    end
    local follow = box:IsAtEnd() or not box:HasScrollableExtent()     -- asked before the change
    box:SetDataProvider(CreateDataProvider(ns.lists:Get(name)), ScrollBoxConstants.RetainScrollPosition)
    if follow then box:ScrollToEnd() end
end

local function selectTab(index)
    currentTab = index
    PanelTemplates_SetTab(f, index)
    local onList = listName() ~= nil
    f.List:SetShown(onList)
    f.ScrollBar:SetShown(onList)
    fillList(true)
    refreshHeader()
    for _, fn in ipairs(tabFns) do fn(index) end
end

local function buildHeader()
    local button = CreateFrame("Button", FRAME_NAME .. "FilterButton", f, "UIPanelButtonTemplate")
    button:SetSize(FILTER_W, CONTROL_H)
    button:SetPoint("TOPLEFT", f, "TOPLEFT", HEADER_X, HEADER_Y)
    button:SetScript("OnClick", function() ns.Toggle() end)
    f.FilterButton = button

    local box = CreateFrame("EditBox", FRAME_NAME .. "MatchBox", f, "InputBoxTemplate")
    box:SetSize(BOX_W, CONTROL_H)
    box:SetPoint("TOPRIGHT", f, "TOPRIGHT", BOX_X, BOX_Y)
    box:SetAutoFocus(false)
    box:SetScript("OnEnterPressed", function(self)
        local text = self:GetText()
        if text ~= "" then ns.SetKeyword(text) end
        self:SetText(ns.db.keyword)          -- the stored word, as the settings normalised it
        self:ClearFocus()
    end)
    box:SetScript("OnEscapePressed", function(self)
        self:SetText(ns.db.keyword)
        self:ClearFocus()
    end)
    f.MatchBox = box

    local label = f:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    label:SetPoint("RIGHT", box, "LEFT", -LABEL_GAP, 0)
    label:SetText("Match word:")
end

local function buildTabs()
    for i = 1, OPTIONS_TAB do
        -- The template puts each tab into f.Tabs itself (parentArray="Tabs").
        local tab = CreateFrame("Button", FRAME_NAME .. "Tab" .. i, f, "PanelTabButtonTemplate")
        tab:SetID(i)
        tab:SetScript("OnClick", function(self)
            PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
            Window.SetTab(self:GetID())
        end)
    end
    f.Tabs[1]:SetPoint("TOPLEFT", f, "BOTTOMLEFT", TAB_X, TAB_Y)
    PanelTemplates_SetNumTabs(f, OPTIONS_TAB)
end

local function buildList()
    local content = CreateFrame("Frame", nil, f.Inset)
    content:SetAllPoints(f.Inset)
    f.Content = content

    local box = CreateFrame("Frame", FRAME_NAME .. "List", content, "WowScrollBoxList")
    box:SetPoint("TOPLEFT", content, "TOPLEFT", LIST_PAD, -LIST_PAD)
    box:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -BAR_ROOM, LIST_PAD)
    local bar = CreateFrame("EventFrame", nil, content, "MinimalScrollBar")
    bar:SetPoint("TOPLEFT", box, "TOPRIGHT", BAR_GAP, 0)
    bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", BAR_GAP, 0)
    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(ROW_H)
    view:SetElementInitializer("Button", fillRow)
    ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
    f.List, f.ScrollBar = box, bar

    local empty = content:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    empty:SetPoint("CENTER", content, "CENTER", 0, 0)
    f.Empty = empty
end

local function build()
    f = CreateFrame("Frame", FRAME_NAME, UIParent, "ButtonFrameTemplate")
    -- ns.db.window is the only store of its place: the client's layout cache must not keep a second one.
    f:SetDontSavePosition(true)
    f:Hide()
    f:SetSize(WIDTH, HEIGHT)
    placeFrame()
    f:SetTitle("Silencer")
    f:SetPortraitToAsset(ICON)
    -- The portrait templates leave the mouse alone: without this a click goes through the window.
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    local drag = CreateFrame("Frame", nil, f, "TitleDragAreaTemplate")
    drag:SetPoint("TOPLEFT", f.TitleContainer)
    drag:SetPoint("BOTTOMRIGHT", f.TitleContainer)
    drag:HookScript("OnDragStop", savePlace)          -- after the template's own StopMovingOrSizing
    f.DragArea = drag
    -- Unless this returns false the stock close button goes on to the panel manager's hide
    -- (UIPanelCloseButton_OnClick, SharedUIPanelTemplates.lua:152-160), which refuses addon code
    -- in combat.
    f.onCloseCallback = function()
        ns.HideWindow()
        return false
    end
    tinsert(UISpecialFrames, FRAME_NAME)   -- ESC closes it

    buildHeader()
    buildTabs()
    buildList()
    selectTab(currentTab)
end

-- Every notice: nothing until the window is built (notices can come before ADDON_LOADED).
local function refresh()
    if not f then return end
    fillList(false)
    refreshHeader()
end

function Window.IsShown() return f ~= nil and f:IsShown() end

function Window.SetTab(index)
    if type(index) ~= "number" or index < 1 or index > OPTIONS_TAB then return end
    if not f then
        currentTab = index
        return
    end
    selectTab(index)
end

-- The area inside the inset; the window is built if it was not yet.
function Window.GetContent()
    if not f then build() end
    return f.Content
end

function Window.OnTab(fn)
    tabFns[#tabFns + 1] = fn
    if f then fn(currentTab) end
end

-- A show refused in combat says so (a badge click mid-fight must not look broken); a hide stays
-- silent.
local function refusedInCombat()
    if not InCombatLockdown() then return false end
    ns.Print(Text.NotInCombat())
    return true
end

function ns.ShowWindow()
    if refusedInCombat() then return end
    if not f then build() end
    hiddenByCombat = false
    f:Show()
end

function ns.HideWindow()
    if InCombatLockdown() then return end
    hiddenByCombat = false
    if f then f:Hide() end
end

function ns.ToggleWindow()
    if refusedInCombat() then return end
    if Window.IsShown() then ns.HideWindow() else ns.ShowWindow() end
end

ns.On("STATE_CHANGED", refresh)
ns.On("SETTINGS_CHANGED", refresh)
ns.On("LISTS_CHANGED", refresh)

-- The window closes around combat and comes back after it if combat closed it. The client fires
-- both events outside lockdown.
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
    if f and f:IsShown() then
        hiddenByCombat = true
        f:Hide()
    end
end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if f and hiddenByCombat then
        hiddenByCombat = false
        f:Show()
    end
end)
