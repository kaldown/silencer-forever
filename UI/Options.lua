local ADDON_NAME, ns = ...

-- The window's fourth tab: the nine class icons (click to block or allow), the two blocked-word
-- checkboxes and the blocked-word list with add and remove. Built inside the window's content area
-- the first time tab 4 is selected; shown on tab 4 only.

local Text, Settings = ns.Text, ns.Settings

local OPTIONS_TAB = 4
local NAME = "SilencerForeverOptions"

-- Sizes and places. Taken from Blizzard's source where a file is named; the rest are guesses.
local PAD = 10                           -- guess: the panel's inner margin
local CLASS_SIZE, CLASS_GAP = 24, 4      -- guesses, not yet seen in the game
local LABEL_GAP = 6                      -- guess: label to the class row
local CHECK_X, CHECK_Y = -4, -8          -- guess: the 32x32 check art has room around the box
local CHECK_STEP = 4                     -- guess: the second checkbox under the first
local CONTROL_H = 22                     -- as the window's match box (AddonList.xml:143)
-- The box's left art starts 5 px outside it (InputBoxTemplates.xml:46-50): the box moves in by that,
-- after undoing the checkbox's own offset.
local BOX_ART = 5
local BOX_X, BOX_Y, BOX_W = BOX_ART - CHECK_X, -6, 160   -- y and width guesses
local ADD_W, ADD_GAP = 60, 8             -- guesses
local LIST_Y, BAR_ROOM, BAR_GAP = -8, 22, 6   -- the window list's 22 and 6 (UI/Window.lua); LIST_Y a guess
local ROW_H = 20                         -- a guess, not yet seen in the game
local ROW_PAD, X_W, X_H = 4, 20, 18      -- a guess; the pad as the window's rows
local BLOCKED_R, BLOCKED_G, BLOCKED_B = 0.6, 0.2, 0.2   -- a guess: the colour of a blocked class

local panel                   -- built on the first selection of tab 4

local function settingsChanged() ns.Fire("SETTINGS_CHANGED") end

local function showClassTooltip(button)
    local blocked = ns.db.blockedClasses[button.class] == true
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(LOCALIZED_CLASS_NAMES_MALE[button.class] .. " - " .. (blocked and "Blocked" or "Allowed"))
    GameTooltip:AddLine("Click to toggle", 1, 1, 1)
    GameTooltip:Show()
end

local function fillClass(button)
    local blocked = ns.db.blockedClasses[button.class] == true
    button.Icon:SetDesaturated(blocked)
    if blocked then
        button.Icon:SetVertexColor(BLOCKED_R, BLOCKED_G, BLOCKED_B)
    else
        button.Icon:SetVertexColor(1, 1, 1)
    end
end

local function addWord()
    local box = panel.WordBox
    local word = (box:GetText() or ""):match("^%s*(.-)%s*$")
    local ok, why = Settings.AddWord(ns.db, word)
    if ok then
        box:SetText("")
        settingsChanged()
    elseif why == "duplicate" then
        ns.Print(Text.WordDuplicate(word))
    elseif why == "keyword" then
        ns.Print(Text.WordIsKeyword(word))
    end
end

local function fillWordRow(row, element)
    if not row.created then
        row.created = true
        row.Remove = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        row.Remove:SetSize(X_W, X_H)
        row.Remove:SetPoint("RIGHT", row, "RIGHT", -ROW_PAD, 0)
        row.Remove:SetText("x")
        row.Remove:SetScript("OnClick", function()
            if Settings.RemoveWord(ns.db, row.word) then settingsChanged() end
        end)
        row.Word = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        row.Word:SetPoint("LEFT", row, "LEFT", ROW_PAD, 0)
        row.Word:SetPoint("RIGHT", row.Remove, "LEFT", -ROW_PAD, 0)
        row.Word:SetJustifyH("LEFT")
        row.Word:SetWordWrap(false)
    end
    row.word = element.word
    row.Word:SetText(element.word)
end

local function buildClasses()
    local label = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -PAD)
    label:SetText("Block classes")

    panel.ClassButtons = {}
    local previous
    for _, class in ipairs(Settings.CLASSES) do
        local button = CreateFrame("Button", NAME .. "Class" .. class, panel)
        button:SetSize(CLASS_SIZE, CLASS_SIZE)
        if previous then
            button:SetPoint("LEFT", previous, "RIGHT", CLASS_GAP, 0)
        else
            button:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -LABEL_GAP)
        end
        button.class = class
        button.Icon = button:CreateTexture(nil, "ARTWORK")
        button.Icon:SetAllPoints(button)
        button.Icon:SetAtlas(GetClassAtlas(class))
        button:SetScript("OnClick", function()
            Settings.ToggleClass(ns.db, class)
            settingsChanged()
        end)
        button:SetScript("OnEnter", showClassTooltip)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        panel.ClassButtons[#panel.ClassButtons + 1] = button
        previous = button
    end
    return panel.ClassButtons[1]
end

local function buildChecks(above)
    local words = CreateFrame("CheckButton", NAME .. "WordsCheck", panel, "UICheckButtonTemplate")
    words:SetPoint("TOPLEFT", above, "BOTTOMLEFT", CHECK_X, CHECK_Y)
    words.Text:SetText("Blocked words")
    words:SetScript("OnClick", function(self)
        Settings.SetFlag(ns.db, "blockedWordsEnabled", self:GetChecked())
        settingsChanged()
    end)
    panel.WordsCheck = words

    local override = CreateFrame("CheckButton", NAME .. "OverrideCheck", panel, "UICheckButtonTemplate")
    override:SetPoint("TOPLEFT", words, "BOTTOMLEFT", 0, CHECK_STEP)
    override.Text:SetText("Blocked words win over the match word")
    override:SetScript("OnClick", function(self)
        Settings.SetFlag(ns.db, "blockedWordsOverride", self:GetChecked())
        settingsChanged()
    end)
    panel.OverrideCheck = override
    return override
end

local function buildWords(above)
    local box = CreateFrame("EditBox", NAME .. "WordBox", panel, "InputBoxTemplate")
    box:SetSize(BOX_W, CONTROL_H)
    box:SetPoint("TOPLEFT", above, "BOTTOMLEFT", BOX_X, BOX_Y)
    box:SetAutoFocus(false)
    box:SetScript("OnEnterPressed", function(self)
        addWord()
        self:ClearFocus()
    end)
    panel.WordBox = box

    local add = CreateFrame("Button", NAME .. "AddButton", panel, "UIPanelButtonTemplate")
    add:SetSize(ADD_W, CONTROL_H)
    add:SetPoint("LEFT", box, "RIGHT", ADD_GAP, 0)
    add:SetText("Add")
    add:SetScript("OnClick", addWord)

    local list = CreateFrame("Frame", NAME .. "WordList", panel, "WowScrollBoxList")
    list:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -BOX_ART, LIST_Y)   -- left with the box's art
    list:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -BAR_ROOM, PAD)
    local bar = CreateFrame("EventFrame", nil, panel, "MinimalScrollBar")
    bar:SetPoint("TOPLEFT", list, "TOPRIGHT", BAR_GAP, 0)
    bar:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", BAR_GAP, 0)
    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(ROW_H)
    view:SetElementInitializer("Frame", fillWordRow)
    ScrollUtil.InitScrollBoxListWithScrollBar(list, bar, view)
    panel.WordList = list
end

-- Classes, checkboxes, words; safe on every notice once built.
local function refresh()
    if not panel then return end
    for _, button in ipairs(panel.ClassButtons) do
        fillClass(button)
        -- An open tooltip follows a click (as Blizzard_CooldownViewer/CooldownViewer.lua:278 does).
        if GameTooltip:IsOwned(button) then showClassTooltip(button) end
    end
    panel.WordsCheck:SetChecked(ns.db.blockedWordsEnabled)
    panel.OverrideCheck:SetChecked(ns.db.blockedWordsOverride)
    panel.OverrideCheck:SetEnabled(ns.db.blockedWordsEnabled)
    local color = ns.db.blockedWordsEnabled and NORMAL_FONT_COLOR or DISABLED_FONT_COLOR
    panel.OverrideCheck.Text:SetTextColor(color:GetRGB())
    -- Elements are new tables: the provider never holds the saved array itself.
    local elements = {}
    for i, word in ipairs(ns.db.blockedWords) do elements[i] = { word = word } end
    panel.WordList:SetDataProvider(CreateDataProvider(elements), ScrollBoxConstants.RetainScrollPosition)
end

local function build()
    local content = ns.Window.GetContent()
    panel = CreateFrame("Frame", NAME, content)
    panel:SetAllPoints(content)
    local classRow = buildClasses()
    local lastCheck = buildChecks(classRow)
    buildWords(lastCheck)
    refresh()
end

ns.Window.OnTab(function(index)
    if index == OPTIONS_TAB and not panel then build() end
    if panel then panel:SetShown(index == OPTIONS_TAB) end
end)

ns.On("SETTINGS_CHANGED", refresh)
