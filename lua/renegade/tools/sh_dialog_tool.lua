-- A tool to help with testing dialogs

--- @class Renegade
local CNC = CNC_RENEGADE

--- @class DialogTool
local STATIC = CNC.CreateExport()
local isHotload = not table.IsEmpty( STATIC )
STATIC.Class = "DialogTool"

if not CLIENT then return end

--#region Exported Enums
--#endregion

--#region Imports

	--- @type PlayerTerminalClass
	local playerTerminalClass = CNC.Import( "code/combat/player-terminal.lua" )

	--- @type PlayerLib
	local playerLib = CNC.Import( "sh_players.lua" )

	--- @type ToolsLib
	local toolsLib = CNC.Import( "sh_tools.lua" )

	--- @type RenegadePlayerTerminalClass
	local renegadePlayerTerminalClass = CNC.Import( "code/commando/renegade-player-terminal.lua" )

	--- @type MenuDialogClass
	local menuDialogClass = CNC.Import( "code/wwui/menu-dialog.lua" )

	--- @type RenegadeDialogManagerClass
	local renegadeDialogManagerClass = CNC.Import( "code/commando/renegade-dialog-manager.lua" )

	--- @type DialogManagerClass
	local dialogManagerClass = CNC.Import( "code/wwui/dialog-manager.lua" )
--#endregion

--#region Imported Enums

	local playerTerminalTypeEnum = playerTerminalClass.PLAYER_TERMINAL_TYPE
--#endregion


--- @class DialogToolState
--- @field X number
--- @field Y number
--- @field Width number
--- @field Height number

--- @class DialogTool
--- @field Frame HotloadableDFrame
--- @field CategoryList DCategoryList
---
--- Dialog Table
--- @field DialogTableCategory DCollapsibleCategory
--- @field DialogTable DListView
---
--- Dialog Children Table
--- @field DialogChildrenTableCategory DCollapsibleCategory
--- @field DialogChildrenTable DListView
--- @field SelectedChildHighlighter DPanel
---
--- Control Inspector Table
--- @field ControlInspectorTableCategory DCollapsibleCategory
--- @field ControlInspectorTable DListView
---
--- Purchase Terminal Buttons
--- @field PurchaseTerminalCategory DCollapsibleCategory


function STATIC.SetupFrame()
    STATIC.Frame = vgui.Create( "HotloadableDFrame" )
    STATIC.Frame:SetTitle( "Dialog Tool " )
    STATIC.Frame:SetSize( 600, 800 )
    STATIC.Frame:SetPos( ScrW() * 1/8, ScrH() - STATIC.Frame:GetTall() - ScrH() * 1/8 )
    STATIC.Frame:SetSizable( true )
    STATIC.Frame:MakePopup()

    function STATIC.Frame:OnClose()
        if STATIC.SelectedChildHighlighter ~= nil then
            STATIC.SelectedChildHighlighter:Remove()
        end
    end

    STATIC.CategoryList = vgui.Create( "DCategoryList", STATIC.Frame )
    STATIC.CategoryList:Dock( FILL )
end

--[[ Highlighter Rect ]] do

    --- @param isVisible boolean
    function STATIC.SetHighlightVisible( isVisible )
        if STATIC.SelectedChildHighlighter == nil then
            return
        end

        STATIC.SelectedChildHighlighter:SetVisible( false )
    end

    --- @param x integer
    --- @param y integer
    --- @param width integer
    --- @param height integer
    function STATIC.HighlightRect( x, y, width, height )
        if STATIC.SelectedChildHighlighter == nil then
            STATIC.SetupHighlighterRect()
        end

        STATIC.SelectedChildHighlighter:SetPos( x, y )
        STATIC.SelectedChildHighlighter:SetSize( width, height )

        STATIC.SelectedChildHighlighter:SetVisible( true )
    end

    function STATIC.SetupHighlighterRect()
        STATIC.SelectedChildHighlighter = vgui.Create( "DPanel" )
        STATIC.SelectedChildHighlighter:SetVisible( false )
        function STATIC.SelectedChildHighlighter:Paint( width, height )

            local sinTime = math.sin( CurTime() * 5 )

            local alpha = 200 + ( ( ( sinTime + 1 ) / 2 ) * 55 )
            local thickness = 5 + ( 3 * sinTime )

            surface.SetDrawColor( Color( 255, 0, 255, alpha ) )
            surface.DrawOutlinedRect( 0, 0, width, height, thickness )
        end
    end
end

--[[ Dialog Table ]] do

    local dialogTableHeight = 125

    function STATIC.PopulateDialogTable()
        if STATIC.Frame == nil or STATIC.DialogTable == nil then
            return
        end

        STATIC.SetHighlightVisible( false )
        STATIC.DialogTable:Clear()

        if #dialogManagerClass.DialogList == 0 then
            local line = STATIC.DialogTable:AddLine( "(Empty)" ) --[[@as DListView_Line]]
            line:SetMouseInputEnabled( false )
        else
            for index, dialog in ipairs( dialogManagerClass.DialogList ) do

                local button = vgui.Create( "DButton" )
                button:SetText( "Close" )
                function button:DoClick()
                    dialog:EndDialog()
                    STATIC.PopulateDialogTable()
                end

                STATIC.DialogTable:AddLine( index, dialog.Class, button )
            end
        end

        STATIC.PopulateDialogChildrenTable()
    end

    function STATIC.SetupDialogTable()
        STATIC.DialogTableCategory = STATIC.CategoryList:Add( "Dialog Table" ) --[[@as DCollapsibleCategory]]
        STATIC.DialogTableCategory:SetExpanded( true )

        local panel = vgui.Create( "DPanel" )
        panel:DockPadding( 5, 5, 5, 5 )
        STATIC.DialogTableCategory:SetContents( panel )

        STATIC.DialogTable = vgui.Create( "DListView", panel )
        STATIC.DialogTable:AddColumn( "Index" )
        STATIC.DialogTable:AddColumn( "Dialog" )
        STATIC.DialogTable:AddColumn( "Actions" )
        STATIC.DialogTable:SetHeight( dialogTableHeight )
        STATIC.DialogTable:Dock( TOP )

        function STATIC.DialogTable:OnRowSelected( rowIndex, line )
            if line == nil then return end

            STATIC.PopulateDialogChildrenTable()
        end

        local refreshButton = vgui.Create( "DButton", panel )
        refreshButton:SetText( "Refresh Dialog Table" )
        refreshButton.DoClick = STATIC.PopulateDialogTable
        refreshButton:Dock( BOTTOM )

        STATIC.CategoryList:InvalidateLayout( true )
    end
end


--[[ Dialog Children Table ]] do

    local dialogChildrenTableHeight = 200

    --- @return DialogBaseInstance?
    function STATIC.GetSelectedDialog()
        local selectedIndex = STATIC.DialogTable:GetSelectedLine()
        if selectedIndex == nil or selectedIndex < 1 then
            return
        end

        return dialogManagerClass.DialogList[selectedIndex]
    end

    function STATIC.HighlightSelectedChild()
        local selectedIndex, selectedPanel = STATIC.DialogChildrenTable:GetSelectedLine()
        --- @cast selectedPanel DListView_Line
        if selectedIndex == nil or selectedPanel == nil then
            STATIC.SetHighlightVisible( false )
            return
        end

        local type = selectedPanel:GetColumnText( 1 )
        local index = selectedPanel:GetColumnText( 3 )

        local selectedDialog = STATIC.GetSelectedDialog()
        if selectedDialog == nil then
            return
        end

        if type == "Control" then
            local control = selectedDialog.ControlList[index]
            local rect = control:GetWindowRect()

            STATIC.HighlightRect( rect.Left, rect.Top, rect:Width(), rect:Height() )

            STATIC.PopulateControlInspectorTable()

        elseif type == "Dialog" then
            local dialog = selectedDialog.ChildDialogList[index]
            local rect = dialog:GetRect()

            STATIC.HighlightRect( rect.Left, rect.Top, rect:Width(), rect:Height() )
        end
    end

    function STATIC.PopulateDialogChildrenTable()
        if STATIC.Frame == nil or STATIC.DialogTable == nil or STATIC.DialogChildrenTable == nil then
            return
        end

        STATIC.SetHighlightVisible( false )
        STATIC.DialogChildrenTable:Clear()

        local selectedIndex = STATIC.DialogTable:GetSelectedLine()
        if selectedIndex == nil or selectedIndex < 1 then
            local line = STATIC.DialogChildrenTable:AddLine( "(Select a Dialog Table row)" )
            line:SetMouseInputEnabled( false )
            return
        end

        local selectedDialog = dialogManagerClass.DialogList[selectedIndex]
        if selectedDialog == nil then
            local line = STATIC.DialogChildrenTable:AddLine( "(Unable to find Dialog for selected index '", selectedIndex, "')" )
            line:SetMouseInputEnabled( false )
            return
        end

        local dialogChildren = selectedDialog.ChildDialogList
        for index, dialog in ipairs( dialogChildren ) do
            STATIC.DialogChildrenTable:AddLine( "Dialog", dialog, index )
        end

        local dialogControls = selectedDialog.ControlList
        for index, control in ipairs( dialogControls ) do
            STATIC.DialogChildrenTable:AddLine( "Control", control, index )
        end
    end

    function STATIC.SetupDialogChildrenTable()
        STATIC.DialogChildrenTableCategory = STATIC.CategoryList:Add( "Dialog Children Table" ) --[[@as DCollapsibleCategory]]
        STATIC.DialogChildrenTableCategory:SetExpanded( true )

        local panel = vgui.Create( "DPanel" )
        panel:DockPadding( 5, 5, 5, 5 )
        STATIC.DialogChildrenTableCategory:SetContents( panel )

        STATIC.DialogChildrenTable = vgui.Create( "DListView", panel )
        STATIC.DialogChildrenTable:AddColumn( "Type" )
        STATIC.DialogChildrenTable:AddColumn( "Dialog" )
        STATIC.DialogChildrenTable:AddColumn( "Index" )
        STATIC.DialogChildrenTable:SetHeight( dialogChildrenTableHeight )
        STATIC.DialogChildrenTable:Dock( TOP )

        STATIC.DialogChildrenTable.OnRowSelected = STATIC.HighlightSelectedChild

        STATIC.CategoryList:InvalidateLayout( true )
    end
end


--[[ Control Inspector ]] do

    local controlInspectorTableHeight = 350

    --- @return DialogControlInstance?
    function STATIC.GetSelectedControl()
        local selectedDialog = STATIC.GetSelectedDialog()
        if selectedDialog == nil then
            return
        end

        local selectedChildIndex, selectedChildRow = STATIC.DialogChildrenTable:GetSelectedLine()
        --- @cast selectedChildRow DListView_Line
        if selectedChildRow == nil then
            return
        end

        local type = selectedChildRow:GetColumnText( 1 )
        if type ~= "Control" then
            return
        end

        local controlIndex = selectedChildRow:GetColumnText( 3 )

        return selectedDialog.ControlList[controlIndex]
    end

    function STATIC.PopulateControlInspectorTable()
        if STATIC.Frame == nil or STATIC.DialogTable == nil or STATIC.DialogChildrenTable == nil or STATIC.ControlInspectorTable == nil then
            return
        end

        STATIC.ControlInspectorTable:Clear()

        local controlToInspect = STATIC.GetSelectedControl()
        if controlToInspect == nil then
            local line = STATIC.ControlInspectorTable:AddLine( "(Select a control)" )
            line:SetMouseInputEnabled( false )
            return
        end

        local keys = table.GetKeys( controlToInspect )
        for keyIndex = 1, #keys do
            local key = keys[keyIndex]
            local value = controlToInspect[key]

            STATIC.ControlInspectorTable:AddLine( key, value )
        end
    end

    function STATIC.SetupControlInspectorTable()
        STATIC.ControlInspectorTableCategory = STATIC.CategoryList:Add( "Control Inspector" ) --[[@as DCollapsibleCategory]]
        STATIC.ControlInspectorTableCategory:SetExpanded( true )

        local panel = vgui.Create( "DPanel" )
        panel:DockPadding( 5, 5, 5, 5 )
        STATIC.ControlInspectorTableCategory:SetContents( panel )

        STATIC.ControlInspectorTable = vgui.Create( "DListView", panel )
        STATIC.ControlInspectorTable:AddColumn( "Key" )
        STATIC.ControlInspectorTable:AddColumn( "Value" )
        STATIC.ControlInspectorTable:SetHeight( controlInspectorTableHeight )
        STATIC.ControlInspectorTable:Dock( TOP )

        function STATIC.ControlInspectorTable:OnRowSelected( rowIndex, line )
            --- @cast line DListView_Line
            local controlToInspect = STATIC.GetSelectedControl()
            if line == nil or controlToInspect == nil then
                return
            end

            local key = line:GetColumnText( 1 )
            local value = controlToInspect[key]

            if typecheck.IsOfType( value, "RectInstance" ) then
                --- @cast value RectInstance

                STATIC.HighlightRect( value.Left, value.Top, value:Width(), value:Height() )
                return
            elseif typecheck.IsOfType( value, "Render2dSentenceInstance" ) then
                --- @cast value Render2dSentenceInstance
                local rect = value.DrawExtents

                STATIC.HighlightRect( rect.Left, rect.Top, rect:Width(), rect:Height() )
                return
            end

            -- If none of our highlightable field types was selected, go back to highlighting the dialog child
            STATIC.HighlightSelectedChild()
        end

        STATIC.CategoryList:InvalidateLayout( true )
    end
end


--[[ Purchase Terminal Buttons ]] do

    --- @param team PlayerTerminalType
    function STATIC.OpenPurchaseTerminal( team )
        if renegadePlayerTerminalClass.TheInstance == nil then
            renegadePlayerTerminalClass.New()
        end

        local player = playerLib.GetPlayerSoldier( LocalPlayer() )
        assert( player ~= nil )

        renegadePlayerTerminalClass.TheInstance:DisplayTerminal( player, team )

        STATIC.PopulateDialogTable()
    end

    function STATIC.SetupPurchaseTerminalButtons()
        STATIC.PurchaseTerminalCategory = STATIC.CategoryList:Add( "Purchase Terminals" ) --[[@as DCollapsibleCategory]]
        STATIC.PurchaseTerminalCategory:SetHeight( 100 )
        STATIC.PurchaseTerminalCategory:SetExpanded( true )

        local panel = vgui.Create( "DPanel" )
        panel:DockPadding( 5, 5, 5, 5 )
        STATIC.PurchaseTerminalCategory:SetContents( panel )

        -- Open GDI Purchase Terminal Button
        local openGdiPurchaseTerminalButton = vgui.Create( "DButton", panel )
        openGdiPurchaseTerminalButton:Dock( TOP )
        openGdiPurchaseTerminalButton:SetText( "Open GDI Purchase Terminal" )
        function openGdiPurchaseTerminalButton:DoClick()
            STATIC.OpenPurchaseTerminal( playerTerminalTypeEnum.TYPE_GDI )
        end

        -- Open Nod Purchase Terminal Button
        local openNodPurchaseTerminalButton = vgui.Create( "DButton", panel )
        openNodPurchaseTerminalButton:Dock( TOP )
        openNodPurchaseTerminalButton:SetText( "Open NOD Purchase Terminal" )
        function openNodPurchaseTerminalButton:DoClick()
            STATIC.OpenPurchaseTerminal( playerTerminalTypeEnum.TYPE_NOD )
        end

        STATIC.CategoryList:InvalidateLayout( true )
    end
end

function STATIC.SetupMenuModeButtons()
    -- Enter Menu Mode Button
    local enterMenuModeButton = vgui.Create( "DButton", STATIC.Frame )
    enterMenuModeButton:Dock( BOTTOM )
    enterMenuModeButton:SetText( "Enter Menu Mode" )
    function enterMenuModeButton:DoClick()
        renegadeDialogManagerClass.TheWWUIInput:EnterMenuMode()
    end

    -- Exit Menu Mode Button
    local exitMenuModeButton = vgui.Create( "DButton", STATIC.Frame )
    exitMenuModeButton:Dock( BOTTOM )
    exitMenuModeButton:SetText( "Exit Menu Mode" )
    function exitMenuModeButton:DoClick()
        renegadeDialogManagerClass.TheWWUIInput:ExitMenuMode()
    end
end

--- @param previousState DialogToolState
--- @return HotloadableDFrame
function STATIC.OpenTool( previousState )
    STATIC.SetupFrame()
    STATIC.SetupHighlighterRect()
    STATIC.SetupDialogTable()
    STATIC.SetupDialogChildrenTable()
    STATIC.SetupControlInspectorTable()
    STATIC.SetupPurchaseTerminalButtons()

    STATIC.PopulateDialogTable()
    STATIC.PopulateDialogChildrenTable()
    STATIC.PopulateControlInspectorTable()

    if previousState ~= nil then
        STATIC.Frame:SetPos( previousState.X, previousState.Y )
        STATIC.Frame:SetSize( previousState.Width, previousState.Height )
    end

    --- @return TextureToolState
    function STATIC.Frame:ExportState()
        return {
            X = self:GetX(),
            Y = self:GetY(),
            Width = self:GetWide(),
            Height = self:GetTall()
        }
    end

    return STATIC.Frame
end

toolsLib.RegisterTool( "ren_dialog_tool", STATIC.OpenTool )