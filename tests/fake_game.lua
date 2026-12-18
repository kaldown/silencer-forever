-- A small stand-in for the game, only what this addon calls. Loaded by test files:
--   local newGame = dofile("tests/fake_game.lua"); local game = newGame()
--
--   game.load()                         -- every Lua file of SilencerForever.toc, in order, one shared ns
--   game.fire(event, ...)               -- every frame's OnEvent registered for the event
--   game.frame()                        -- runs the queued C_Timer.After callbacks
--   game.whisper(text, sender, lineID, guid, frames) -- every CHAT_MSG_WHISPER filter, `frames` times
--   game.slash(text)                    -- the addon's slash handler
--   game.whisperEvent(text, sender, lineID, guid) -- the CHAT_MSG_WHISPER event itself (not the filter)
--   game.secret()                       -- a hidden value: raises when compared, measured, joined...
--   game.combat                         -- what InCombatLockdown() answers
--   game.isShown(name), game.textOf(name) -- a named frame's shown state; its font strings' texts
--   game.click(name, button), game.drag(name), game.hover(name), game.leave(name) -- its scripts
--   game.dragTo                         -- where the next drag ends (point, relativeTo, relPoint, x, y)
--   (click, drag, hover, leave also take a widget itself, for unnamed frames such as list rows)
--   game.enter(name, text), game.escape(name) -- an edit box: set its text, press Enter; press Escape
--   game.rows(boxName)                  -- the entries a scrolling list drew, in order
--   game.rowButton(boxName, i, key)     -- row i of the list (key nil) or its child under that key
--   game.scrollUp(boxName), game.scrollOffset(boxName) -- the list's scroll offset, in rows
--   game.sounds                         -- every PlaySound sound kit id
--   game.printed, game.invited, game.cvars, game.lockdown, game.active, game.players, game.time,
--   game.tooltip, game.written, game.G (the addon's globals), game.ns
--
-- Three traps (the addon's allowed globals, ALLOWED_WRITES below): reading a global the fake does not define
-- raises; calling a widget method not in its type's list (game.methods, game.bases) raises;
-- writing a global the addon may not write raises, and the allowed writes are recorded in
-- game.written. Addon files run with game.G, an empty proxy over the fake's definitions
-- (game.defined), as their environment, so the test runner's own globals stay untouched. Sources for every name, Blizzard's UI source for
-- build 1.60.1.70938 (Interface/AddOns/):
--   ChatFrameUtil.Add/RemoveMessageEventFilter   Blizzard_ChatFrameBase/Shared/ChatFrameFilters.lua:202-210
--   filter call (chatFrame, event, arg1..arg14)  Blizzard_ChatFrameBase/Mainline/ChatFrameOverrides.lua:323-324
--   first result true stops the other filters    Blizzard_ChatFrameBase/Shared/ChatFrameFilters.lua:147-157
--   C_ChatInfo.InChatMessagingLockdown           Blizzard_APIDocumentationGenerated/ChatInfoDocumentation.lua:293
--   C_RestrictedActions.IsAddOnRestrictionActive Blizzard_APIDocumentationGenerated/RestrictedActionsDocumentation.lua:55
--   Enum.AddOnRestrictionType / State            Blizzard_APIDocumentationGenerated/RestrictedActionsConstantsDocumentation.lua:6-33
--   C_PartyInfo.InviteUnit(targetName)           Blizzard_APIDocumentationGenerated/PartyInfoDocumentation.lua:357
--   GetPlayerInfoByGUID -> localizedClass, englishClass, ... (may return nothing)
--                                                Blizzard_APIDocumentationGenerated/PlayerScriptDocumentation.lua:837-858
--   GetServerTime                                Blizzard_APIDocumentationGenerated/SystemTimeDocumentation.lua:30
--   GetTime (seconds, with fractions)            Blizzard_APIDocumentationGenerated/SystemTimeDocumentation.lua:57
--   GetCVar(name)                                Blizzard_SharedXMLBase/CvarUtil.lua:17
--   C_Timer.After(seconds, callback)             Blizzard_APIDocumentationGenerated/UITimerDocumentation.lua:11
--   Frame:RegisterEvent                          Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua:1019
--   ScriptRegion:SetScript                       Blizzard_APIDocumentationGenerated/SimpleScriptRegionAPIDocumentation.lua:712
--   Frame:Show / Hide                            Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua:1539, 687
--   GameTooltip:SetOwner(owner, "ANCHOR_LEFT")   Blizzard_Minimap/Mainline/AddonCompartment.lua:63
--   GameTooltip:SetText / AddLine                Blizzard_Minimap/Mainline/Minimap.lua:301, 106
--   C_AddOns.GetAddOnMetadata(name, variable)    Blizzard_APIDocumentationGenerated/AddOnsDocumentation.lua:165-178
--   GetBuildInfo -> six returns                  Blizzard_APIDocumentationGenerated/BuildDocumentation.lua:13-21
--   RegionalUniqueNamesEnabled                   Blizzard_APIDocumentationGenerated/UnitDocumentation.lua:536-542
--   UnitName(unit) -> unitName, unitServer (SecretWhenUnitNameIdentityRestricted)
--                                                Blizzard_APIDocumentationGenerated/UnitDocumentation.lua:2489-2503
--   canaccessvalue(value), value not nilable     Blizzard_APIDocumentationGenerated/FrameScriptDocumentation.lua:65-78
--   InCombatLockdown                             Blizzard_APIDocumentationGenerated/RestrictedActionsDocumentation.lua:45
--   CHAT_MSG_WHISPER payload (lineID 11th, NeverSecret)
--                                                Blizzard_APIDocumentationGenerated/ChatInfoDocumentation.lua:2592-2617
--   date(format)                                 Blizzard_FrameXMLUtil/GameTimeUtil.lua:78 (Lua's date)
--   tinsert = table.insert                       Blizzard_SharedXMLBase/Compat.lua:13
--   UISpecialFrames                              Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:21
--   ButtonFrameTemplate_HidePortrait(frame)      Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:111
--   ScrollUtil.RegisterScrollBoxWithScrollBar    Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:149
--   EventFrame (intrinsic Frame)                 Blizzard_SharedXML/Shared/Frame/EventFrame.xml:3
--   GREEN_FONT_COLOR / YELLOW_FONT_COLOR, color:GetRGB() (client-made ColorMixin objects)
--                                                Blizzard_SharedXMLBase/Color.lua:23; used as
--                                                Blizzard_Calendar/Mainline/Blizzard_Calendar.lua:2836,
--                                                Blizzard_HousingDashboard/Blizzard_HousingDashboardHouseUpgrade.lua:331
--   GameFontNormalSmall, GameFontHighlightSmall  Blizzard_Fonts_Shared/Shared/FontStyles.xml:56, 92
--   GameTooltip:SetOwner(owner, "ANCHOR_BOTTOM") Blizzard_HouseEditor/Blizzard_HouseEditorTemplates.lua:299
--   GameTooltip:AddLine(text, 1, 1, 1, true)     Blizzard_GarrisonUI/Mainline/Blizzard_GarrisonMissionUI.lua:1021
--   OnClick(self, button, down)                  Blizzard_PTRFeedback/Blizzard_PTRFeedback_Frames.lua:850
--   UI/Window.lua:
--   PanelTemplates_SetNumTabs / SetTab / TabResize Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:542, 441, 477
--     (SetTab stores frame.selectedTab :442; SetNumTabs stores frame.numTabs :543 and anchors tabs 2..n
--     TOPLEFT to the previous tab's TOPRIGHT, 3, 0 :558-563)
--   CreateDataProvider(tbl) copies tbl           Blizzard_SharedXML/DataProvider.lua:277-281, 13-20
--   CreateScrollBoxListLinearView                Blizzard_SharedXML/Shared/Scroll/ScrollBoxLinearView.lua:246
--   view:SetElementInitializer / SetElementExtent Blizzard_SharedXML/Shared/Scroll/ScrollBoxListView.lua:496, 677
--   ScrollUtil.InitScrollBoxListWithScrollBar    Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:137
--   ScrollBoxConstants.RetainScrollPosition      Blizzard_SharedXML/Shared/Scroll/ScrollBox.lua:17
--   scrollBox:SetDataProvider, ScrollToEnd, HasScrollableExtent, IsAtEnd
--                                                Blizzard_SharedXML/Shared/Scroll/ScrollBox.lua:703, 300, 374;
--                                                ScrollController.lua:164 (ScrollBoxBaseMixin, ScrollBox.lua:32)
--   RAID_CLASS_COLORS (ColorMixin per token)     Blizzard_SharedXML/ClassColors.lua:1-25
--   GetClassAtlas(className)                     Blizzard_SharedXML/SharedConstants.lua:44-46
--   PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)    Blizzard_APIDocumentationGenerated/SoundDocumentation.lua:52;
--                                                Blizzard_SharedXML/Mainline/SoundKitConstants.lua:38
--   INVITE (a global string)                     Blizzard_GroupFinder/Mainline/LFGList.lua:101
--   NORMAL_FONT_COLOR (client-made ColorMixin)   Blizzard_FrameXMLUtil/GameTimeUtil.lua:100
--   GameFontNormal, GameFontDisable              Blizzard_Fonts_Shared/Shared/FontStyles.xml:50, 86
--   UI/Options.lua:
--   LOCALIZED_CLASS_NAMES_MALE = LocalizedClassList(false)
--                                                Blizzard_FrameXMLBase/Constants.lua:37, loaded for the
--                                                mainline game types (Blizzard_FrameXMLBase.toc:18), camelot
--                                                among them (the [AllowLoadGameType mainline] shims load on
--                                                Forever, Blizzard_Deprecated/Blizzard_Deprecated.toc:6-9)
--   DISABLED_FONT_COLOR (client-made ColorMixin) Blizzard_Menu/MenuTemplates.lua:466, 995
--   GameFontHighlight                            Blizzard_Fonts_Shared/Shared/FontStyles.xml:62
--   a CheckButton's click toggles its checked state before OnClick (its OnClick reads the new state,
--   Blizzard_HousingHouseSettings/Blizzard_HousingHouseSettings.lua:288-289); a disabled button gets no OnClick

local TOC = "SilencerForever.toc"
local ADDON = "SilencerForever"

-- Globals the addon may write (the addon's allowed globals). SlashCmdList.SILENCERFOREVER is a
-- field write, and a named frame is set by CreateFrame itself.
local ALLOWED_WRITES = {
    SilencerForeverDB = true, SLASH_SILENCERFOREVER1 = true, SLASH_SILENCERFOREVER2 = true,
    SilencerForever_OnCompartmentClick = true, SilencerForever_OnCompartmentEnter = true,
    SilencerForever_OnCompartmentLeave = true,
}

-- Globals the addon may read while they are unset.
local function allowedUnset(key)
    return key == "SilencerForeverDB" or (type(key) == "string" and key:match("^SLASH_") ~= nil)
end

return function()
    local game = {
        printed = {}, invited = {}, cvars = { whisperMode = "inline" }, lockdown = false,
        active = {}, players = {}, written = {}, calls = {},
        tooltip = { owner = nil, anchor = nil, lines = {}, shown = false },
    }
    -- Widget methods the addon may call, per widget type. A type also has the methods of the
    -- types in game.bases[type]. Each name is checked in Blizzard's source (header above); a later
    -- task adds a name to the type that really has it, never to every type.
    --   ScriptRegion: SetScript, Show, Hide (SimpleScriptRegionAPIDocumentation.lua:712, 751, 357)
    --   Frame: RegisterEvent (SimpleFrameAPIDocumentation.lua:1019) - Core/Init.lua's event frame
    --   GameTooltip: SetOwner, SetText, AddLine (Blizzard_Minimap/Mainline/AddonCompartment.lua:63,
    --   Minimap.lua:301, 106) - the compartment tooltip
    --   ScriptRegion: EnableMouse, IsShown (SimpleScriptRegionAPIDocumentation.lua:73, 568);
    --   SetSize, SetPoint (SimpleScriptRegionResizingAPIDocumentation.lua:163, 135) - UI/Diag.lua
    --   Frame: SetFrameStrata, SetMovable, SetClampedToScreen, RegisterForDrag, StartMoving,
    --   StopMovingOrSizing (SimpleFrameAPIDocumentation.lua:1293, 1405, 1207, 1054, 1548, 1571)
    --   EditBox: HighlightText (SimpleEditBoxAPIDocumentation.lua:435)
    --   EventFrame: a Frame with a mixin (Blizzard_SharedXML/Shared/Frame/EventFrame.xml:3)
    --   UI/Badge.lua:
    --   ScriptRegion: ClearAllPoints, GetPoint, SetWidth, SetHeight
    --   (SimpleScriptRegionResizingAPIDocumentation.lua:22, 65, 175, 124)
    --   Frame: CreateTexture, CreateFontString (SimpleFrameAPIDocumentation.lua:131, 78);
    --   SetDontSavePosition (SimpleFrameAPIDocumentation.lua:1228)
    --   Button: RegisterForClicks (SimpleButtonAPIDocumentation.lua:271)
    --   FontString: SetText, SetTextColor, GetStringWidth (SimpleFontStringAPIDocumentation.lua:664, 675, 339)
    --   Texture: SetTexture (SimpleTextureBaseAPIDocumentation.lua:604)
    --   UI/Window.lua:
    --   ScriptRegion: HookScript, SetShown (SimpleScriptRegionAPIDocumentation.lua:365, 725);
    --   SetAllPoints (SimpleScriptRegionResizingAPIDocumentation.lua:111)
    --   Frame: SetID, GetID (SimpleFrameAPIDocumentation.lua:1352, 495)
    --   Button: SetText, GetText (SimpleButtonAPIDocumentation.lua:476, 217)
    --   EditBox: SetAutoFocus, ClearFocus, HasFocus, SetText, GetText
    --   (SimpleEditBoxAPIDocumentation.lua:616, 20, 408, 891, 335)
    --   FontString: SetWordWrap, SetJustifyH (SimpleFontStringAPIDocumentation.lua:720, 560)
    --   Texture: SetAtlas (SimpleTextureBaseAPIDocumentation.lua:368)
    --   UI/Options.lua:
    --   CheckButton: SetChecked, GetChecked (SimpleCheckboxAPIDocumentation.lua:49, 10)
    --   Button: SetEnabled, IsEnabled (SimpleButtonAPIDocumentation.lua:336, 257)
    --   GameTooltip: IsOwned (Blizzard_CooldownViewer/CooldownViewer.lua:278)
    --   Texture: SetDesaturated (SimpleTextureBaseAPIDocumentation.lua:417); SetVertexColor is a
    --   Region method (SimpleRegionAPIDocumentation.lua:191), which the fake has only on Texture
    game.methods = {
        ScriptRegion = { SetScript = true, Show = true, Hide = true, EnableMouse = true, IsShown = true,
            SetSize = true, SetPoint = true, ClearAllPoints = true, GetPoint = true, SetWidth = true,
            SetHeight = true, HookScript = true, SetShown = true, SetAllPoints = true },
        Frame = { RegisterEvent = true, SetFrameStrata = true, SetMovable = true, SetClampedToScreen = true,
            RegisterForDrag = true, StartMoving = true, StopMovingOrSizing = true, CreateTexture = true,
            CreateFontString = true, SetDontSavePosition = true, SetID = true, GetID = true },
        Button = { RegisterForClicks = true, SetText = true, GetText = true, SetEnabled = true, IsEnabled = true },
        CheckButton = { SetChecked = true, GetChecked = true },
        EditBox = { HighlightText = true, SetAutoFocus = true, ClearFocus = true, HasFocus = true,
            SetText = true, GetText = true },
        GameTooltip = { SetOwner = true, SetText = true, AddLine = true, IsOwned = true },
        FontString = { SetText = true, SetTextColor = true, GetStringWidth = true, SetWordWrap = true,
            SetJustifyH = true },
        Texture = { SetTexture = true, SetAtlas = true, SetDesaturated = true, SetVertexColor = true },
        EventFrame = {},
    }
    game.bases = {
        ScriptRegion = {},
        Frame = { "ScriptRegion" },
        Button = { "Frame" }, CheckButton = { "Button" }, EditBox = { "Frame" }, GameTooltip = { "Frame" },
        FontString = { "ScriptRegion" }, Texture = { "ScriptRegion" }, EventFrame = { "Frame" },
    }
    -- Methods a template's mixin adds, per template name; CreateFrame raises for a template not here.
    --   ButtonFrameTemplate: SetTitle (TitledPanelMixin, Blizzard_SharedXML/PortraitFrame.lua:12, by
    --   PortraitFrameMixin :32, PortraitFrameBaseTemplate, Mainline/SharedUIPanelTemplates.xml:566,
    --   ButtonFrameBaseTemplate :687, ButtonFrameTemplate :711, which also makes the Inset child :713)
    --   ScrollingEditBoxTemplate: SetText, SetFocus, GetEditBox, GetScrollBox (ScrollingEditBoxMixin,
    --   Blizzard_SharedXML/Shared/Scroll/ScrollTemplates.lua:165, 127, 123, 114); RegisterCallback
    --   (CallbackRegistryMixin, ScrollTemplates.lua:1; Blizzard_SharedXMLBase/CallbackRegistry.lua:112)
    --   MinimalScrollBar: nothing the addon calls (Blizzard_SharedXML/Shared/Scroll/MinimalScrollBar.xml:15)
    --   TooltipBorderedFrameTemplate: nothing the addon calls (TooltipBackdropTemplateMixin,
    --   Blizzard_SharedXML/SharedTooltipTemplates.xml:129, :111; a Button may inherit it, as
    --   Blizzard_GlueXML/Mainline/CharacterSelect/CharacterSelectTemplates.xml:6 does)
    --   ButtonFrameTemplate: SetPortraitToAsset (PortraitFrameMixin, Blizzard_SharedXML/PortraitFrame.lua:47)
    --   PanelTabButtonTemplate: a Button put into its parent's Tabs by the template itself
    --   (parentArray="Tabs", Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:932)
    --   TitleDragAreaTemplate: its own OnDragStart / OnDragStop move its parent
    --   (Blizzard_SharedXML/SharedBasicControls.xml:181-195)
    --   UIPanelButtonTemplate: a Button (Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:315)
    --   InputBoxTemplate: an EditBox whose own OnEscapePressed clears the focus
    --   (Blizzard_SharedXML/Shared/InputBox/InputBoxTemplates.xml:70, 4-11)
    --   WowScrollBoxList: SetDataProvider, IsAtEnd, HasScrollableExtent, ScrollToEnd (ScrollBoxListMixin,
    --   Blizzard_SharedXML/Shared/Scroll/ScrollTemplates.xml:4; ScrollBox.lua:703, ScrollController.lua:164,
    --   ScrollBox.lua:374, 300)
    --   UICheckButtonTemplate: a CheckButton with its label FontString under the parentKey Text
    --   (Blizzard_SharedXML/Shared/Button/CheckButtonTemplates.xml:50-64)
    game.templates = {
        ButtonFrameTemplate = { SetTitle = true, SetPortraitToAsset = true },
        PanelTabButtonTemplate = {}, TitleDragAreaTemplate = {}, UIPanelButtonTemplate = {}, InputBoxTemplate = {},
        WowScrollBoxList = { SetDataProvider = true, IsAtEnd = true, HasScrollableExtent = true, ScrollToEnd = true },
        ScrollingEditBoxTemplate = { SetText = true, SetFocus = true, GetEditBox = true, GetScrollBox = true,
            RegisterCallback = true },
        MinimalScrollBar = {},
        TooltipBorderedFrameTemplate = {},
        UICheckButtonTemplate = {},
    }
    -- Font objects CreateFontString may name (Blizzard_Fonts_Shared/Shared/FontStyles.xml:56, 92).
    game.fontObjects = { GameFontNormalSmall = true, GameFontHighlightSmall = true, GameFontNormal = true,
        GameFontDisable = true, GameFontHighlight = true }
    local function hasMethod(widgetType, key)
        local own = game.methods[widgetType]
        if not own then error("the fake has no widget type " .. tostring(widgetType), 3) end
        if own[key] then return true end
        for _, base in ipairs(game.bases[widgetType] or {}) do
            if hasMethod(base, key) then return true end
        end
        return false
    end

    local frames = {}          -- every frame CreateFrame made, in order
    local timers = {}          -- queued C_Timer.After callbacks
    local filters = {}         -- event -> array of filter functions

    local BEHAVIOUR = {
        RegisterEvent = function(this, event) this._events[event] = true end,
        SetScript = function(this, script, fn) this._scripts[script] = fn end,
        Show = function(this) this._shown = true end,
        Hide = function(this) this._shown = false end,
        IsShown = function(this) return this._shown end,
        RegisterCallback = function(this, event, fn, owner) this._callbacks[event] = { fn = fn, owner = owner } end,
    }

    -- The owner's widget rule (Trader/tests/fake_game.lua:346-370), with one change: a method
    -- not in the widget type's allow-list raises. A parentKey child is taken to be a Frame until a
    -- task that builds templates says otherwise.
    local newWidget
    newWidget = function(label, widgetType, template)
        hasMethod(widgetType, "")                       -- raises for a type the fake does not have
        if template ~= nil and not game.templates[template] then
            error("the fake has no template " .. tostring(template), 3)
        end
        local mixin = template and game.templates[template] or {}
        local widget = { _label = label, _type = widgetType, _events = {}, _scripts = {}, _shown = true,
            _last = {}, _callbacks = {}, _points = {}, _fontStrings = {} }
        return setmetatable(widget, {
            __index = function(self, key)
                if type(key) == "string" and key:match("^%l") then return nil end
                local value
                if type(key) == "string" and (hasMethod(widgetType, key) or mixin[key]) then
                    value = function(this, ...)
                        game.calls[#game.calls + 1] = { label, key, ... }
                        this._last[key] = { n = select("#", ...), ... }
                        local behave = BEHAVIOUR[key]
                        if behave then return behave(this, ...) end
                    end
                elseif type(key) == "string" and key:match("^%u") and not key:match("^Set")
                    and not key:match("^Get") then
                    value = newWidget(label .. "." .. key, "Frame")    -- a child by parentKey
                    -- Calling a child as a method is a method the fake does not know.
                    getmetatable(value).__call = function()
                        error("widget method " .. key .. " is not in the fake's allow-list for "
                            .. widgetType, 2)
                    end
                else
                    error("widget method " .. tostring(key) .. " is not in the fake's allow-list for "
                        .. widgetType, 2)
                end
                rawset(self, key, value)
                return value
            end,
        })
    end

    -- ScrollingEditBoxTemplate's parts: one EditBox and one scroll box per widget.
    BEHAVIOUR.GetEditBox = function(this)
        this._editBox = rawget(this, "_editBox") or newWidget(this._label .. ".EditBox", "EditBox")
        return this._editBox
    end
    BEHAVIOUR.GetScrollBox = function(this)
        this._scrollBox = rawget(this, "_scrollBox") or newWidget(this._label .. ".ScrollBox", "Frame")
        return this._scrollBox
    end

    -- Points, sizes, movement and child regions (UI/Badge.lua).
    BEHAVIOUR.SetPoint = function(this, ...) this._points[#this._points + 1] = { ... } end
    BEHAVIOUR.ClearAllPoints = function(this) this._points = {} end
    BEHAVIOUR.GetPoint = function(this, index)
        local p = this._points[index or 1]
        if p then return unpack(p, 1, 5) end
    end
    BEHAVIOUR.SetWidth = function(this, w)
        if type(w) ~= "number" then error("SetWidth(width): width must be a number", 3) end
        this._width = w
    end
    BEHAVIOUR.SetHeight = function(this, h)
        if type(h) ~= "number" then error("SetHeight(height): height must be a number", 3) end
        this._height = h
    end
    BEHAVIOUR.SetMovable = function(this, movable) this._movable = movable end
    -- The client raises on StartMoving of a frame that is not movable.
    BEHAVIOUR.StartMoving = function(this)
        if not this._movable then error("Frame " .. this._label .. " is not movable", 3) end
        this._moving = true
    end
    -- Where the next drag ends; the client re-anchors the frame there when the move stops.
    game.dragTo = { "TOPLEFT", nil, "BOTTOMLEFT", 300, 700 }
    BEHAVIOUR.StopMovingOrSizing = function(this)
        if this._moving then
            this._moving = false
            this._points = { { game.dragTo[1], game.dragTo[2] or game.defined.UIParent, game.dragTo[3], game.dragTo[4],
                game.dragTo[5] } }
        end
    end
    BEHAVIOUR.CreateTexture = function(this)
        return newWidget(this._label .. ".Texture", "Texture")
    end
    BEHAVIOUR.CreateFontString = function(this, name, layer, fontObject)
        if fontObject ~= nil and not game.fontObjects[fontObject] then
            error("the fake has no font object " .. tostring(fontObject), 3)
        end
        local fs = newWidget(this._label .. ".FontString" .. (#this._fontStrings + 1), "FontString")
        fs._font = fontObject
        this._fontStrings[#this._fontStrings + 1] = fs
        return fs
    end
    BEHAVIOUR.SetTextColor = function(this, r, g, b)
        if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
            error("SetTextColor(r, g, b)", 3)
        end
        this._color = { r, g, b }
    end
    -- UI/Window.lua: hooks run after the script already set; shown state, ids, atlases, focus, text.
    BEHAVIOUR.HookScript = function(this, which, fn)
        local before = this._scripts[which]
        this._scripts[which] = function(...)
            if before then before(...) end
            fn(...)
        end
    end
    BEHAVIOUR.SetShown = function(this, shown) this._shown = shown and true or false end
    BEHAVIOUR.SetID = function(this, id) this._id = id end
    BEHAVIOUR.GetID = function(this) return rawget(this, "_id") or 0 end
    BEHAVIOUR.SetAtlas = function(this, atlas) this._atlas = atlas end
    BEHAVIOUR.ClearFocus = function(this) this._focus = false end
    BEHAVIOUR.HasFocus = function(this) return rawget(this, "_focus") == true end
    BEHAVIOUR.GetText = function(this) return rawget(this, "_text") end
    -- UI/Options.lua: checked and enabled states; desaturation and vertex colour.
    BEHAVIOUR.SetChecked = function(this, checked) this._checked = checked and true or false end
    BEHAVIOUR.GetChecked = function(this) return rawget(this, "_checked") == true end
    BEHAVIOUR.SetEnabled = function(this, enabled) this._enabled = enabled and true or false end
    BEHAVIOUR.IsEnabled = function(this) return rawget(this, "_enabled") ~= false end
    BEHAVIOUR.SetDesaturated = function(this, desaturated) this._desaturated = desaturated and true or false end
    BEHAVIOUR.SetVertexColor = function(this, r, g, b)
        if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
            error("SetVertexColor(r, g, b)", 3)
        end
        this._vertex = { r, g, b }
    end

    -- A stand-in measure: 6 units per character.
    BEHAVIOUR.GetStringWidth = function(this) return 6 * #(this._text or "") end

    -- G holds the fake's definitions; the addon runs in game.G, an empty proxy over it (below).
    local G = {}
    game.defined = G

    -- Plain Lua (the client has these). pcall and xpcall are left out on purpose: the addon
    -- must not use them.
    for _, name in ipairs({ "string", "table", "math", "select", "type", "pairs", "ipairs", "next",
        "tostring", "tonumber", "error", "assert", "unpack", "setmetatable", "getmetatable",
        "rawget", "rawset", "rawequal" }) do
        G[name] = _G[name]
    end
    G.tinsert = table.insert
    game.clock = "12:34:56"
    G.date = function(format)
        if format ~= "%H:%M:%S" then error("the fake's date knows only %H:%M:%S", 2) end
        return game.clock
    end

    -- Hidden ("secret") values. Lua 5.1 cannot trap `==` against a string, nor a hidden value
    -- used as a table key: a test cannot catch those two, so the code must not do them at all.
    local hidden = setmetatable({}, { __mode = "k" })
    function game.secret()
        local value = newproxy(true)
        local mt = getmetatable(value)
        local function refuse(what) return function() error("a hidden value was " .. what, 2) end end
        mt.__concat = refuse("joined"); mt.__len = refuse("measured"); mt.__index = refuse("indexed")
        mt.__lt = refuse("compared"); mt.__le = refuse("compared"); mt.__tostring = refuse("turned into text")
        mt.__call = refuse("called")
        hidden[value] = true
        return value
    end
    G.canaccessvalue = function(...)
        if select("#", ...) == 0 or (...) == nil then error("canaccessvalue: value is not nilable", 2) end
        return not hidden[(...)]
    end

    G.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
        game.printed[#game.printed + 1] = table.concat(parts, " ")
    end

    G.Enum = {
        AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4, Chat = 5 },
        AddOnRestrictionState = { Inactive = 0, Activating = 1, Active = 2 },
    }
    local TYPE_NAME = {}
    for name, value in pairs(G.Enum.AddOnRestrictionType) do TYPE_NAME[value] = name end

    G.C_ChatInfo = {
        InChatMessagingLockdown = function() return game.lockdown == true end,
    }
    G.C_RestrictedActions = {
        IsAddOnRestrictionActive = function(t)
            if TYPE_NAME[t] == nil then error("IsAddOnRestrictionActive: bad type " .. tostring(t), 2) end
            return game.active[TYPE_NAME[t]] == true
        end,
    }
    G.C_PartyInfo = {
        InviteUnit = function(name)
            if type(name) ~= "string" then error("InviteUnit: targetName must be a string", 2) end
            game.invited[#game.invited + 1] = name
        end,
    }
    G.C_Timer = {
        After = function(seconds, callback)
            if type(seconds) ~= "number" or type(callback) ~= "function" then
                error("C_Timer.After(seconds, callback)", 2)
            end
            timers[#timers + 1] = callback
        end,
    }
    G.ChatFrameUtil = {
        AddMessageEventFilter = function(event, callback)
            if type(event) ~= "string" or type(callback) ~= "function" then
                error("AddMessageEventFilter(event, callback)", 2)
            end
            local list = filters[event] or {}
            filters[event] = list
            for _, f in ipairs(list) do if f == callback then return end end   -- the client dedups
            list[#list + 1] = callback
        end,
        RemoveMessageEventFilter = function(event, callback)
            local list = filters[event]
            if not list then return end
            for i, f in ipairs(list) do
                if f == callback then table.remove(list, i); return end
            end
        end,
    }
    game.filters = filters

    G.GetPlayerInfoByGUID = function(guid)
        if guid == nil then error("GetPlayerInfoByGUID: guid is not nilable", 2) end
        local p = game.players[guid]
        if not p then return end
        return unpack(p)
    end
    game.now = 1000
    G.GetServerTime = function() return game.now end
    game.time = 100.0                              -- GetTime(); a test moves it by hand
    G.GetTime = function() return game.time end
    G.GetCVar = function(name) return game.cvars[name] end
    game.cvars.loadDeprecationFallbacks = "0"
    game.combat = false
    G.InCombatLockdown = function() return game.combat == true end
    G.GetBuildInfo = function() return "1.60.1", "70938", "Dec 1 2026", 16001, "Version 1.60.1", "Release" end
    game.regionalNames = false
    G.RegionalUniqueNamesEnabled = function() return game.regionalNames == true end
    game.unitName = { "Testchar" }
    G.UnitName = function(unit)
        if unit ~= "player" then error("the fake's UnitName knows only player", 2) end
        return game.unitName[1], game.unitName[2]
    end
    G.C_AddOns = {
        GetAddOnMetadata = function(name, variable)
            if name ~= ADDON or variable ~= "Version" then error("GetAddOnMetadata: unexpected arguments", 2) end
            for line in io.lines(TOC) do
                local value = line:match("^## Version:%s*(.-)%s*$")
                if value then return value end
            end
            return ""
        end,
    }
    G.UISpecialFrames = {}
    game.portraitHidden = {}
    G.ButtonFrameTemplate_HidePortrait = function(frame) game.portraitHidden[#game.portraitHidden + 1] = frame end
    game.scrollPairs = {}
    G.ScrollUtil = {
        RegisterScrollBoxWithScrollBar = function(scrollBox, scrollBar)
            if scrollBox == nil or scrollBar == nil then error("RegisterScrollBoxWithScrollBar(box, bar)", 2) end
            game.scrollPairs[#game.scrollPairs + 1] = { scrollBox, scrollBar }
        end,
        InitScrollBoxListWithScrollBar = function(scrollBox, scrollBar, view)
            if scrollBox == nil or scrollBar == nil or view == nil then
                error("InitScrollBoxListWithScrollBar(box, bar, view)", 2)
            end
            if not view.extent then error("Failed to assign an explicit element extent", 2) end
            scrollBox._view, scrollBox._pool, scrollBox._elements, scrollBox._offset = view, {}, {}, 0
            scrollBox._drawn = {}
        end,
    }
    G.SlashCmdList = {}

    -- Tabs (SharedUIPanelTemplates.lua:441-563).
    G.PanelTemplates_SetNumTabs = function(frame, numTabs)
        local tabs = rawget(frame, "Tabs")
        if not tabs or #tabs < numTabs then error("PanelTemplates_SetNumTabs: frame has fewer tabs", 2) end
        frame.numTabs = numTabs
        for i = 2, numTabs do tabs[i]:SetPoint("TOPLEFT", tabs[i - 1], "TOPRIGHT", 3, 0) end
    end
    G.PanelTemplates_SetTab = function(frame, id)
        if type(id) ~= "number" then error("PanelTemplates_SetTab(frame, id)", 2) end
        frame.selectedTab = id
    end
    game.tabResized = {}
    G.PanelTemplates_TabResize = function(tab, padding)
        if type(tab) ~= "table" then error("PanelTemplates_TabResize(tab, padding)", 2) end
        game.tabResized[#game.tabResized + 1] = { tab, padding }
    end
    game.sounds = {}
    G.PlaySound = function(id)
        if type(id) ~= "number" then error("PlaySound(soundKitID)", 2) end
        game.sounds[#game.sounds + 1] = id
    end
    G.SOUNDKIT = { IG_CHARACTER_INFO_TAB = 841 }
    G.INVITE = "Invite"
    G.GetClassAtlas = function(className) return ("classicon-%s"):format(className) end

    -- Scrolling lists. A provider copies the table it is made from. Setting one draws every element
    -- through the view's initializer, in order, on pooled row widgets (a later draw reuses the same
    -- widgets, hides the rest). The scroll offset is counted in rows: game.rowsInView rows fit, so the
    -- offset runs from 0 to #elements - rowsInView. HasScrollableExtent is true when there is such a
    -- range; IsAtEnd only when there is one and the offset is at its end (a list that does not
    -- scroll is not "at the end", as the game's percentage need not be 1 then - the reason the window
    -- asks both). The model of the owner's fake (Trader/tests/fake_game.lua:1185-1263), simplified.
    game.rowsInView = 10
    G.CreateDataProvider = function(tbl)
        local elements = {}
        for i, v in ipairs(tbl or {}) do elements[i] = v end
        return { elements = elements, Insert = function(self, ...)
            for i = 1, select("#", ...) do self.elements[#self.elements + 1] = (select(i, ...)) end
        end }
    end
    G.CreateScrollBoxListLinearView = function()
        return {
            SetElementExtent = function(self, extent)
                if type(extent) ~= "number" then error("SetElementExtent(extent)", 2) end
                self.extent = extent
            end,
            SetElementInitializer = function(self, kind, init)
                if kind ~= "Button" and kind ~= "Frame" then error("the fake's view makes only Button or Frame rows", 2) end
                self.kind, self.init = kind, init
            end,
        }
    end
    G.ScrollBoxConstants = { RetainScrollPosition = true, DiscardScrollPosition = false }
    local function range(box) return math.max(0, #box._elements - game.rowsInView) end
    local function draw(box)
        box._offset = math.min(math.max(0, box._offset), range(box))
        local view = box._view
        for _, row in ipairs(box._pool) do row._shown = false end
        local drawn = {}
        for i, element in ipairs(box._elements) do
            local row = box._pool[i]
            if not row then
                row = newWidget(box._label .. ".row" .. i, view.kind)
                box._pool[i] = row
            end
            row._shown = true
            view.init(row, element)
            drawn[i] = element
        end
        box._drawn = drawn
    end
    BEHAVIOUR.SetDataProvider = function(this, provider, retain)
        if not rawget(this, "_view") then error("SetDataProvider before InitScrollBoxListWithScrollBar", 3) end
        this._elements = provider.elements
        if not retain then this._offset = 0 end
        draw(this)
    end
    BEHAVIOUR.ScrollToEnd = function(this)
        this._offset = range(this)
        draw(this)
    end
    BEHAVIOUR.HasScrollableExtent = function(this) return range(this) > 0 end
    BEHAVIOUR.IsAtEnd = function(this) return range(this) > 0 and this._offset >= range(this) end
    local function color(r, g, b)
        return { r = r, g = g, b = b, GetRGB = function(self) return self.r, self.g, self.b end }
    end
    G.GREEN_FONT_COLOR = color(0.1, 1, 0.1)
    G.YELLOW_FONT_COLOR = color(1, 1, 0)
    G.NORMAL_FONT_COLOR = color(1, 0.82, 0)
    G.DISABLED_FONT_COLOR = color(0.5, 0.5, 0.5)
    -- The client fills it from LocalizedClassList(false); the names are the fake's own.
    G.LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior", PALADIN = "Paladin", PRIEST = "Priest",
        SHAMAN = "Shaman", DRUID = "Druid", ROGUE = "Rogue", MAGE = "Mage", WARLOCK = "Warlock", HUNTER = "Hunter" }
    -- The client fills it from C_ClassColor (ClassColors.lua:1-25); these numbers are the fake's own.
    G.RAID_CLASS_COLORS = {}
    for token, rgb in pairs({ WARRIOR = { 0.78, 0.61, 0.43 }, MAGE = { 0.25, 0.78, 0.92 },
        ROGUE = { 1, 0.96, 0.41 }, DRUID = { 1, 0.49, 0.04 }, HUNTER = { 0.67, 0.83, 0.45 },
        SHAMAN = { 0, 0.44, 0.87 }, PRIEST = { 1, 1, 1 }, WARLOCK = { 0.53, 0.53, 0.93 },
        PALADIN = { 0.96, 0.55, 0.73 } }) do
        G.RAID_CLASS_COLORS[token] = color(rgb[1], rgb[2], rgb[3])
    end

    G.CreateFrame = function(frameType, name, parent, template)
        local frame = newWidget(name or frameType, frameType, template)
        frame._parent, frame._template = parent, template
        frames[#frames + 1] = frame
        if template == "PanelTabButtonTemplate" then           -- parentArray="Tabs"
            local tabs = rawget(parent, "Tabs") or {}
            rawset(parent, "Tabs", tabs)
            tabs[#tabs + 1] = frame
        elseif template == "TitleDragAreaTemplate" then        -- the template's own scripts
            frame._scripts.OnDragStart = function() parent.moving = true; parent:StartMoving() end
            frame._scripts.OnDragStop = function() parent.moving = nil; parent:StopMovingOrSizing() end
        elseif template == "InputBoxTemplate" then             -- EditBox_ClearFocus
            frame._scripts.OnEscapePressed = function(self) self:ClearFocus() end
        elseif template == "UICheckButtonTemplate" then        -- its label, parentKey="Text"
            local text = newWidget((name or frameType) .. ".Text", "FontString")
            frame.Text = text
            frame._fontStrings[#frame._fontStrings + 1] = text
        end
        if name then                                  -- the client sets it, not the addon's code
            if name:sub(1, #"SilencerForever") ~= "SilencerForever" then
                error("CreateFrame: global frame name " .. name .. " is not SilencerForever...", 2)
            end
            G[name] = frame
        end
        return frame
    end
    game.frames = frames

    local tooltip = newWidget("GameTooltip", "GameTooltip")
    G.GameTooltip = tooltip
    G.UIParent = newWidget("UIParent", "Frame")
    BEHAVIOUR.SetOwner = function(this, owner, anchor)
        if this == tooltip then
            game.tooltip.owner, game.tooltip.anchor, game.tooltip.lines = owner, anchor, {}
        end
    end
    BEHAVIOUR.SetText = function(this, text)
        if this == tooltip then game.tooltip.lines = { text } else this._text = text end
    end
    BEHAVIOUR.IsOwned = function(this, owner)
        return this == tooltip and game.tooltip.shown and game.tooltip.owner == owner
    end
    BEHAVIOUR.AddLine = function(this, text)
        if this == tooltip then game.tooltip.lines[#game.tooltip.lines + 1] = text end
    end
    BEHAVIOUR.Show = function(this)
        this._shown = true
        if this == tooltip then game.tooltip.shown = true end
    end
    BEHAVIOUR.Hide = function(this)
        this._shown = false
        if this == tooltip then game.tooltip.shown = false end
    end

    -- The traps on the addon's globals. game.G stays empty, so every read and every write of a
    -- global goes through these two functions: a read of a name the fake does not have raises
    -- (except the allowed-unset ones), a write of a name not in ALLOWED_WRITES raises
    -- (overwriting one of the fake's own names too), an allowed write is recorded.
    local proxy = setmetatable({}, {
        __index = function(_, key)
            local value = G[key]
            if value ~= nil or allowedUnset(key) then return value end
            error("the code reads the global " .. tostring(key) .. ", which the fake game does not have", 2)
        end,
        __newindex = function(_, key, value)
            if not ALLOWED_WRITES[key] then
                error("the code writes the global " .. tostring(key) .. ", which the addon may not write", 2)
            end
            game.written[key] = true
            G[key] = value
        end,
    })
    game.G = proxy

    -- The saved table as the client sets it before ADDON_LOADED (not an addon write).
    function game.setSaved(saved) G.SilencerForeverDB = saved end

    -- Runs Lua source in the addon's environment, with (ADDON, game.ns), as a test-only addon file.
    function game.run(source)
        local chunk = assert(loadstring(source, "=game.run"))
        setfenv(chunk, proxy)
        return chunk(ADDON, game.ns)
    end

    function game.load()
        game.ns = {}
        for line in io.lines(TOC) do
            line = line:gsub("\r$", "")
            local path = line:match("^%s*([%w_\\/%.%-]+%.lua)%s*$")
            if path then
                local chunk = assert(loadfile((path:gsub("\\", "/"))))
                setfenv(chunk, proxy)
                chunk(ADDON, game.ns)
            end
        end
        return game.ns
    end

    function game.fire(event, ...)
        for _, frame in ipairs(frames) do
            local onEvent = frame._scripts.OnEvent
            if frame._events[event] and onEvent then onEvent(frame, event, ...) end
        end
    end

    function game.frame()
        local due = timers
        timers = {}
        for _, fn in ipairs(due) do fn() end
    end
    function game.pendingTimers() return #timers end

    -- CHAT_MSG_WHISPER's 14 arguments after chatFrame, event (ChatFrameOverrides.lua:323-324):
    -- text, playerName, languageName, channelName, playerName2, specialFlags, zoneChannelID,
    -- channelIndex, channelBaseName, languageID, lineID, guid, bnSenderID, isMobile.
    -- Returns one answer per chat tab.
    function game.whisper(text, sender, lineID, guid, count)
        local answers = {}
        for i = 1, count or 1 do
            local chatFrame = { name = "ChatFrame" .. i }
            local hide = false
            local list = {}
            for k, f in ipairs(filters.CHAT_MSG_WHISPER or {}) do list[k] = f end
            for _, f in ipairs(list) do
                hide = f(chatFrame, "CHAT_MSG_WHISPER", text, sender, "Common", "", "", "", 0, 0, "",
                    7, lineID, guid, 0, false)
                if hide then break end
            end
            answers[i] = hide and true or false
        end
        return answers
    end

    function game.whisperEvent(text, sender, lineID, guid)
        game.fire("CHAT_MSG_WHISPER", text, sender, "Common", "", "", "", 0, 0, "", 7, lineID, guid, 0, false)
    end

    function game.slash(text)
        local handler = G.SlashCmdList.SILENCERFOREVER
        if not handler then error("no slash handler SILENCERFOREVER", 2) end
        handler(text, nil)
    end

    -- A named frame (G[name]), or a widget given itself; raises when there is none.
    local function named(name)
        if type(name) == "table" then return name end
        local f = rawget(G, name)
        if not f then error("no frame named " .. tostring(name), 3) end
        return f
    end
    function game.isShown(name) return named(name)._shown == true end
    -- The texts set on a frame's font strings, in the order the font strings were made.
    function game.textOf(name)
        local texts = {}
        for i, fs in ipairs(named(name)._fontStrings) do texts[i] = fs._text end
        return texts
    end
    local function script(f, which, ...)
        local fn = f._scripts[which]
        if fn then fn(f, ...) end
    end
    -- A disabled button gets no click; a check button flips its checked state before its OnClick.
    function game.click(name, button)
        local f = named(name)
        if rawget(f, "_enabled") == false then return end
        if f._type == "CheckButton" then f._checked = not (rawget(f, "_checked") == true) end
        script(f, "OnClick", button or "LeftButton", false)
    end
    function game.drag(name)
        local f = named(name)
        script(f, "OnDragStart", "LeftButton")
        script(f, "OnDragStop")
    end
    function game.hover(name) script(named(name), "OnEnter", true) end
    function game.leave(name) script(named(name), "OnLeave", true) end
    function game.enter(name, text)
        local box = named(name)
        box._text = text
        script(box, "OnEnterPressed")
    end
    function game.escape(name) script(named(name), "OnEscapePressed") end

    -- Scrolling lists (above).
    function game.rows(name) return rawget(named(name), "_drawn") or {} end
    function game.rowButton(name, index, key)
        local row = named(name)._pool[index]
        if not row then error("list " .. tostring(name) .. " has no row " .. tostring(index), 2) end
        if key == nil then return row end
        local child = rawget(row, key)
        if child == nil then error("row " .. index .. " has no " .. tostring(key), 2) end
        return child
    end
    function game.scrollOffset(name) return named(name)._offset end
    function game.scrollUp(name)
        local box = named(name)
        box._offset = math.max(0, box._offset - 1)
    end

    -- Helpers for tests.
    function game.printedHas(fragment)
        for _, line in ipairs(game.printed) do
            if line:find(fragment, 1, true) then return true end
        end
        return false
    end
    function game.filterCount(event)
        return #(filters[event or "CHAT_MSG_WHISPER"] or {})
    end

    return game
end
