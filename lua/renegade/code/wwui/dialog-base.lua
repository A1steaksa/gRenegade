-- Based on DialogBaseClass within Code/wwui/dialogbase.h

--- @class Renegade
local CNC = CNC_RENEGADE

--- @type ControlAdviseSinkClass
local controlAdviseSinkClass = CNC.Import( "code/wwui/control-advise-sink.lua" )

--- @type NotifierClass
local notifierClass = CNC.Import( "code/wwlib/notifier.lua" )

--- @class DialogBaseClass : ControlAdviseSinkClass, NotifierClass
--- @field Instance DialogBaseInstance The metatable used by DialogBaseInstance
local STATIC = CNC.CreateExport( controlAdviseSinkClass, notifierClass )
local isHotload = not table.IsEmpty( STATIC )
STATIC.Class = "DialogBaseClass"

--- @class DialogBaseInstance : ControlAdviseSinkInstance, NotifierInstance
--- @field Static DialogBaseClass The static table for this instance's class
local INSTANCE = robustclass.Register( "Renegade_DialogBase : Renegade_ControlAdviseSink, Renegade_Notifier" )
INSTANCE.Class = "DialogBaseInstance"
STATIC.Instance = INSTANCE
INSTANCE.Static = STATIC
INSTANCE.IsDialogBase = true

--#region Exported Enums

    --- @enum StaticStyle
    STATIC.STATIC_STYLE = {
        SS_LEFT            = 0x00000000,
        SS_CENTER          = 0x00000001,
        SS_RIGHT           = 0x00000002,
        SS_ICON            = 0x00000003,
        SS_BLACKRECT       = 0x00000004,
        SS_GRAYRECT        = 0x00000005,
        SS_WHITERECT       = 0x00000006,
        SS_BLACKFRAME      = 0x00000007,
        SS_GRAYFRAME       = 0x00000008,
        SS_WHITEFRAME      = 0x00000009,
        SS_USERITEM        = 0x0000000A,
        SS_SIMPLE          = 0x0000000B,
        SS_LEFTNOWORDWRAP  = 0x0000000C,
        SS_OWNERDRAW       = 0x0000000D,
        SS_BITMAP          = 0x0000000E,
        SS_ENHMETAFILE     = 0x0000000F,
        SS_ETCHEDHORZ      = 0x00000010,
        SS_ETCHEDVERT      = 0x00000011,
        SS_ETCHEDFRAME     = 0x00000012,
        SS_TYPEMASK        = 0x0000001F,
        SS_REALSIZECONTROL = 0x00000040,
        SS_NOPREFIX        = 0x00000080,
        SS_NOTIFY          = 0x00000100,
        SS_CENTERIMAGE     = 0x00000200,
        SS_RIGHTJUST       = 0x00000400,
        SS_REALSIZEIMAGE   = 0x00000800,
        SS_SUNKEN          = 0x00001000,
        SS_EDITCONTROL     = 0x00002000,
        SS_ENDELLIPSIS     = 0x00004000,
        SS_PATHELLIPSIS    = 0x00008000,
        SS_WORDELLIPSIS    = 0x0000C000,
        SS_ELLIPSISMASK    = -1 -- Value is set below
    }
    local staticStyleEnum = STATIC.STATIC_STYLE
    staticStyleEnum.SS_WORDELLIPSIS = staticStyleEnum.SS_WORDELLIPSIS
--#endregion

--#region Imports

    --- @type DialogManagerClass
    local dialogManagerClass = CNC.Import( "code/wwui/dialog-manager.lua" )

    --- @type DialogEventClass
    local dialogEventClass = CNC.Import( "code/wwui/dialog-event.lua" )

    --- @type DialogParserClass
    local dialogParserClass = CNC.Import( "code/wwui/dialog-parser.lua" )

    --- @type ResourceLoaderLib
    local resourceLoaderLib = CNC.Import( "sh_resource-loader.lua" )

    --- @type Render2dClass
    local render2dClass = CNC.Import( "code/ww3d2/render-2d.lua" )

    --- @type MerchandiseControlClass
    local merchandiseControlClass = CNC.Import( "code/wwui/merchandise-ctrl.lua" )

    --- @type RectClass
    local rectClass = CNC.Import( "code/wwmath/rect.lua" )

    --- @type ButtonControlClass
    local buttonControlClass = CNC.Import( "code/wwui/button-ctrl.lua" )

    --- @type ListControlClass
    local listControlClass = CNC.Import( "code/wwui/list-ctrl.lua" )

    --- @type DialogTextClass
    local dialogTextClass = CNC.Import( "code/wwui/dialog-text.lua" )

    --- @type EditControlClass
    local editControlClass = CNC.Import( "code/wwui/edit-ctrl.lua" )

    --- @type MouseManagerClass
    local mouseManagerClass = CNC.Import( "code/wwui/mouse-manager.lua" )
--#endregion

--#region Imported Enums

    local dialogEventIdEnum = dialogEventClass.DIALOG_EVENT_ID
    local windowStyleEnum = resourceLoaderLib.WINDOW_STYLE
    local controlTypeEnum = dialogParserClass.CONTROL_TYPE
    local buttonStyleEnum = buttonControlClass.BUTTON_STYLE
    local editStyleEnum = editControlClass.EDIT_STYLE
    local cursorTypeEnum = mouseManagerClass.CURSOR_TYPE
--#endregion

--- @alias DEFAULT_DLG_CMD_HANDLER fun( dialog: DialogBaseInstance, controlId: integer, messageId: integer, param: any ): boolean

--[[ Static Functions and Variables ]] do

    STATIC.RES_SCREEN_WIDTH  = 400
    STATIC.RES_SCREEN_HEIGHT = 300

    --- @class DialogBaseClass
    --- @field DefaultCommandHandler DEFAULT_DLG_CMD_HANDLER

    --- Creates a new DialogBaseInstance
    --- @return DialogBaseInstance
    function STATIC.New()
        return robustclass.New( "Renegade_DialogBase" )
    end

    --- @param arg any
    --- @return boolean `true` if the passed argument is a(n) DialogBaseInstance, `false` otherwise
    function STATIC.IsDialogBase( arg )
        if not istable( arg ) then return false end
        if getmetatable( arg ) ~= INSTANCE then return false end

        return arg.IsDialogBase and true or false
    end

    typecheck.RegisterType( "DialogBaseInstance", STATIC.IsDialogBase )


    --[[ Default Processing Support ]] do

        --- @param pointer DEFAULT_DLG_CMD_HANDLER
        function STATIC.SetDefaultCommandHandler( pointer )
            STATIC.DefaultCommandHandler = pointer
        end

        --- @return DEFAULT_DLG_CMD_HANDLER
        function STATIC.GetDefaultCommandHandler()
            return STATIC.DefaultCommandHandler
        end
    end
end


--- @class DialogBaseInstance
--- @field Title string
--- @field Rect RectInstance
--- @field DialogResourceID integer
--- @field ControlList DialogControlInstance[]
--- @field ChildDialogList ChildDialogInstance[]
--- @field LastFocusControl DialogControlInstance
--- @field _IsVisible boolean
--- @field _AreControlsHidden boolean
--- @field _IsRunning boolean
--- @field LastMouseClickTime integer

--- @param resourceId integer
function INSTANCE:Renegade_DialogBase( resourceId )
    controlAdviseSinkClass.Instance.Renegade_ControlAdviseSink( self )
    notifierClass.Instance.Renegade_Notifier( self )

    self.DialogResourceID = resourceId
    self._AreControlsHidden = false
    self.LastFocusControl = nil
    self.LastMouseClickTime = 0
    self._IsVisible = true
    self._IsRunning = false

    self.Rect = rectClass.New()
    self.ControlList = {}
    self.ChildDialogList = {}
end

function INSTANCE:_Renegade_DialogBase()
    self:FreeControls()
end


--[[ RTTI ]] do

    --- @return MenuDialogInstance?
    function INSTANCE:AsMenuDialogClass()
        return nil
    end

    --- @return PopupDialogInstance?
    function INSTANCE:AsPopupDialogClass()
        return nil
    end

    --- @return ChildDialogInstance?
    function INSTANCE:AsChildDialogClass()
        return nil
    end
end


--- @return integer
function INSTANCE:GetDialogId()
    return self.DialogResourceID
end


--[[ Display Methods ]] do

    function INSTANCE:Render()
        -- "Render each control"
        if self._AreControlsHidden == false then
            for index = 1, #self.ControlList do
                if self.ControlList[index]:IsVisible() then
                    self.ControlList[index]:Render()
                end
            end

            -- "Render each child - dialog"
            for index = 1, #self.ChildDialogList do
                if self.ChildDialogList[index]:IsVisible() then
                    self.ChildDialogList[index]:Render()
                end
            end
        end
    end

    --- @param onOff boolean
    function INSTANCE:Show( onOff )
        self._IsVisible = onOff
    end

    --- @return boolean
    function INSTANCE:IsVisible()
        return self._IsVisible
    end

    --- @param onOff boolean? [Default: `true`]
    function INSTANCE:SetDirty( onOff )
        if onOff == nil then onOff = true end

        for index = 1, #self.ControlList do
            self.ControlList[index]:SetDirty()
        end

        -- "Render each child - dialog"
        for index = 1, #self.ChildDialogList do
            self.ChildDialogList[index]:SetDirty()
        end
    end
end


--[[ Position Control ]] do

    --- @return RectInstance
    function INSTANCE:GetRect()
        return self.Rect
    end

    --- @param rect RectInstance
    function INSTANCE:SetRect( rect )
        if rect == self.Rect then
            return
        end

        local offset = rect:UpperLeft() - self.Rect:UpperLeft()

        -- "Move all the controls"
        for index = 1, #self.ControlList do
            -- "Offset this control"
            if self.ControlList[index]:IsEmbedded() == false then
                local oldPos = self.ControlList[index]:GetWindowPos()
                self.ControlList[index]:SetWindowPos( oldPos + offset )
            end
        end

        -- "Move all the child dialogs"
        for index = 1, #self.ChildDialogList do
            -- "Offset this dialog"
            local rect= self.ChildDialogList[index]:GetRect()
            rect.Left 	= rect.Left 	+ offset.x
            rect.Right 	= rect.Right 	+ offset.x
            rect.Top 	= rect.Top 		+ offset.y
            rect.Bottom = rect.Bottom 	+ offset.y
            self.ChildDialogList[index]:SetRect( rect )
        end

        self.Rect = rect
    end
end


--[[ Flow Control ]] do

    function INSTANCE:StartDialog()
        local dialogWidth, dialogHeight, dialogTitle
        --- @type ControlDefinitionStruct[]
        local controlList = {}

        -- "Get all the information about the dialog that we'll need to create the dialog and its controls."
        dialogWidth, dialogHeight, dialogTitle = dialogParserClass.ParseTemplate( self.DialogResourceID, controlList )
        assert( dialogWidth ~= nil )
        assert( dialogHeight ~= nil )

        -- "Convert the dialog's width and height from dialog units to screen units"
        local screenRect = render2dClass.GetScreenResolution()
        local dialogScreenWidth = ( dialogWidth / STATIC.RES_SCREEN_WIDTH ) * screenRect:Width()
        local dialogScreenHeight = ( dialogHeight / STATIC.RES_SCREEN_HEIGHT ) * screenRect:Height()

        -- "Center the dialog on the screen"
        self.Rect.Left = screenRect:Center().x - ( dialogScreenWidth * 0.5 )
        self.Rect.Top  = screenRect:Center().y - ( dialogScreenHeight * 0.5 )
        self.Rect.Right  = self.Rect.Left + dialogScreenWidth
        self.Rect.Bottom = self.Rect.Top  + dialogScreenHeight

        -- "Now create the controls"
        for controlIndex = 1, #controlList do
            local info = controlList[controlIndex]

            local control
            if info.Type == controlTypeEnum.BUTTON then
                if bit.band( info.Style, 0xF ) == buttonStyleEnum.BS_CHECKBOX or bit.band( info.Style, 0xF ) == buttonStyleEnum.BS_AUTOCHECKBOX then
                    typecheck.NotImplementedError()
                    -- control = checkBoxControlClass.New()
                elseif tobool( bit.band( info.Style, buttonStyleEnum.BS_FLAT ) ) then
                    typecheck.NotImplementedError()
                    -- control = menuEntryControlClass.New()
                else
                    control = buttonControlClass.New()
                end
            elseif info.Type == controlTypeEnum.STATIC then
                if tobool( bit.band( info.Style, 0xF ) == staticStyleEnum.SS_BITMAP ) then
                    typecheck.NotImplementedError()
                    -- control = imageControlClass.New()
                else
                    control = dialogTextClass.New()
                end
            elseif info.Type == controlTypeEnum.EDIT then

                if tobool( bit.band( info.Style, editStyleEnum.ES_MULTILINE ) ) then
                    if tobool( bit.band( info.Style, editStyleEnum.ES_AUTOVSCROLL ) ) then
                        -- control = textMarqueeControlClass.New()
                        typecheck.NotImplementedError()
                    else
                        -- control = multiLineTextControlClass.New()
                        typecheck.NotImplementedError()
                    end
                else
                    control = editControlClass.New()
                end
            elseif info.Type == controlTypeEnum.COMBOBOX then
                typecheck.NotImplementedError()
            elseif info.Type == controlTypeEnum.SLIDER then
                typecheck.NotImplementedError()
            elseif info.Type == controlTypeEnum.SCROLL_BAR then
                typecheck.NotImplementedError()
            elseif info.Type == controlTypeEnum.TAB then
                typecheck.NotImplementedError()
            elseif info.Type == controlTypeEnum.LIST_CTRL then
                control = listControlClass.New()
            elseif info.Type == controlTypeEnum.TREE_CTRL then
                typecheck.NotImplementedError()
            elseif info.Type == controlTypeEnum.MAP then
                typecheck.NotImplementedError()
            elseif info.Type == controlTypeEnum.VIEWER then
                typecheck.NotImplementedError()
            elseif info.Type == controlTypeEnum.HOTKEY then
                typecheck.NotImplementedError()
            elseif info.Type == controlTypeEnum.SHORTCUT_BAR then
                typecheck.NotImplementedError()
            elseif info.Type == controlTypeEnum.MERCHANDISE_CTRL then
                control = merchandiseControlClass.New()
            elseif info.Type == controlTypeEnum.PROGRESS_BAR then
                typecheck.NotImplementedError()
            elseif info.Type == controlTypeEnum.HEALTH_BAR then
                typecheck.NotImplementedError()
            end

            -- "Add the control to the list (if necessary)"
            if control ~= nil then
                -- "Set the generic control information"
                control:SetParent( self )
                control:SetText( info.Title )
                control:SetStyle( info.Style )
                control:SetId( info.Id )

                local controlWidth = ( ( info.Width / STATIC.RES_SCREEN_WIDTH ) * screenRect:Width() )
                local controlHeight = ( ( info.Height / STATIC.RES_SCREEN_HEIGHT ) * screenRect:Height() )

                -- "Calculate the screen position of the control"
                local rect = rectClass.New()
                rect.Left = self.Rect.Left + ( ( info.X / STATIC.RES_SCREEN_WIDTH ) * screenRect:Width() )
                rect.Top = self.Rect.Top + ( ( info.Y / STATIC.RES_SCREEN_HEIGHT ) * screenRect:Height() )
                rect.Right = rect.Left + controlWidth
                rect.Bottom = rect.Top + controlHeight
                control:SetWindowRect( rect )

                -- "Let the control know its been created"
                control:OnCreate()
                self.ControlList[#self.ControlList + 1] = control

                -- "Apply the disabled style (if necessary)"
                if tobool( bit.band( info.Style, windowStyleEnum.WS_DISABLED ) ) then
                    control:Enable( false )
                end
            end
        end

        dialogManagerClass.RegisterDialog( self )
        self._IsRunning = true

        local dialogEvent = dialogEventClass.New( dialogEventIdEnum.STARTED, self )
        self:NotifyObservers( dialogEvent )

        -- "Allow derived classes to hook into this call"
        self:OnInitDialog()
    end

    function INSTANCE:EndDialog()
        local dialogEvent = dialogEventClass.New( dialogEventIdEnum.DESTROYED, self )
        self:NotifyObservers( dialogEvent )

        self:OnDestroy()

        -- "Notify all controls"
        for index = 1, #self.ControlList do
            self.ControlList[index]:OnDestroy()
        end

        -- "Release all child dialogs"
        for index = 1, #self.ChildDialogList do
            self.ChildDialogList[index]:EndDialog()
            self.ChildDialogList[index]:SetParentDialog( nil )
        end

        self._IsRunning = false
        dialogManagerClass.UnRegisterDialog( self )
    end

    --- @return boolean
    function INSTANCE:IsRunning()
        return self._IsRunning
    end
end


--[[ Control Access ]] do

    --- @param id integer
    --- @return DialogControlInstance?
    function INSTANCE:GetDialogItem( id )
        local returnValue

        -- "Simply loop over all the controls in our list until we find one with the matching ID."
        for index = 1, #self.ControlList do
            if id == self.ControlList[index]:GetId() then
                returnValue = self.ControlList[index]
                break
            end
        end

        return returnValue
    end

    --- @param mousePos Vector
    --- @return DialogControlInstance
    function INSTANCE:FindControl( mousePos )
        local returnValue

        -- "Build a complete list of controls"
        --- @type DialogControlInstance[]
        local controlList = {}
        self:BuildControlList( controlList )

        -- "Loop over all the controls"
        for index = #controlList, 1, -1 do
            -- "Is the mouse over this control?"
            local rect = controlList[index]:GetWindowRect()
            if rect:Contains( mousePos ) then
                -- "Return the contorl to the caller"
                returnValue = controlList[index]
                break
            end
        end

        return returnValue
    end

    --- @param control DialogControlInstance
    function INSTANCE:AddControl( control )
        -- "Simply add the control to the list"
        if table.KeyFromValue( self.ControlList, control ) == nil then
            self.ControlList[#self.ControlList+1] = control
            control:SetParent( self )
            control:OnAddToDialog()
        end
    end

    --- @param control DialogControlInstance
    function INSTANCE:RemoveControl( control )
        -- "Simply remove the control from the list"
        local index = table.KeyFromValue( self.ControlList, control )
        if index ~= nil then
            control:OnRemoveFromDialog()
            control:SetParent( nil )

            -- "Remove the control from the list (Note: its possible the index might of changed since we last checked)"
            index = table.KeyFromValue( self.ControlList, control )
            if index ~= nil then
                table.remove( self.ControlList, index )
            end

            -- "Remove the capture if we just removed the control"
            if control == dialogManagerClass.GetCapture() then
                dialogManagerClass.ReleaseCapture()
            end
        end
    end

    --- @param control DialogControlInstance?
    --- @param direction integer? [Default: `1`]
    function INSTANCE:FindNextControl( control, direction )
        if direction == nil then direction = 1 end

        local returnValue

        -- "Build a complete list of controls"
        --- @type DialogControlInstance[]
        local controlList = {}
        self:BuildControlList( controlList )

        -- "Find the index of the control"
        local focusIndex = ( table.KeyFromValue( controlList, control ) or 1 )
        local newFocusIndex = -1
        local increment = ( ( direction < 0 ) and -1 or 1 )

        -- "Find the next control in the sequence"
        local count = #controlList
        for index = focusIndex, 1, increment do
            if index >= count then break end

            -- "Bound the index"
            newFocusIndex = index + increment
            if newFocusIndex >= count then
                newFocusIndex = 1
            elseif newFocusIndex < 1 then
                newFocusIndex = count
            end

            -- "Does this control want the focus?"
            if controlList[newFocusIndex]:WantsFocus() and controlList[newFocusIndex]:IsEnabled() then
                break
            end
        end

        if newFocusIndex >= 1 then
            returnValue = controlList[newFocusIndex]
        end

        return returnValue
    end

    --- @param control DialogControlInstance?
    --- @param direction integer? [Default: `1`]
    function INSTANCE:FindNextGroupControl( control, direction )
        if direction == nil then direction = 1 end

        -- "Build a complete list of controls"
        --- @type DialogControlInstance[]
        local controlList = {}
        self:BuildControlList( controlList )

        -- "Find the index of the control"
        local currentIndex = ( table.KeyFromValue( controlList, control ) or 1 )
        local newIndex = -1

        if direction < 0 then
            if tobool( bit.band( controlList[currentIndex]:GetStyle(), windowStylesEnum.WS_GROUP ) ) or currentIndex == 1 then
                -- "Wrap around to the last control in the group"
                for index = currentIndex + 1, #controlList do
                    -- "Is this the start of the next group?"
                    if tobool( bit.band( controlList[index]:GetStyle(), windowStylesEnum.WS_GROUP ) ) then
                        break
                    end

                    newIndex = index
                end
            else
                -- "Simply move to the previous control (its in the group)"
                newIndex = currentIndex - 1
            end
        else
            if currentIndex == #controlList or tobool( bit.band( controlList[currentIndex + 1]:GetStyle(), windowStylesEnum.WS_GROUP ) ) then
                -- "Wrap around to the first control in the group"
                for index = currentIndex, 1, -1 do
                    newIndex = index

                    -- "Is this the first control in the group?"
                    if tobool( bit.band( controlList[index]:GetStyle(), windowStylesEnum.WS_GROUP ) ) then
                        break
                    end
                end
            else
                -- "Simply move to the next control (its in the group)"
                newIndex = currentIndex + 1
            end
        end

        -- "Index into the list and return the pointer to the caller"
        local returnValue = nil
        if newIndex >= 1 then
            returnValue = controlList[newIndex]
        end

        return returnValue
    end

    --- @return integer
    function INSTANCE:GetControlCount()
        return #self.ControlList
    end

    --- @param index integer?
    --- @return DialogControlInstance?
    function INSTANCE:GetControl( index )
        return self.ControlList[index]
    end
end


--[[ Control Enable State Access ]] do

    function INSTANCE:EnableDialogItem()
        typecheck.NotImplementedError()
    end

    function INSTANCE:IsDialogItemEnabled()
        typecheck.NotImplementedError()
    end
end


--[[ Control Text Access ]] do

    --- @param id integer
    --- @return string?
    function INSTANCE:GetDialogItemText( id )
        local returnValue

        -- "Find the control"
        local control = self:GetDialogItem( id )
        if control ~= nil then
            -- "Return the control's text to the caller"
            returnValue = control:GetText()
        end

        return returnValue
    end

    --- @param id integer
    --- @param text string
    function INSTANCE:SetDialogItemText( id, text )
        -- "Find the control"
        local control = self:GetDialogItem( id )
        if control ~= nil then
            -- "Set the text of this control"
            control:SetText( text )
        end
    end

    --- @param id integer
    --- @return integer
    function INSTANCE:GetDialogItemInt( id )
        local returnValue = 0

        -- "Find the control"
        local control = self:GetDialogItem( id )
        if control ~= nil then
            -- "Get the text from the control"
            local text = control:GetText()

            local asNumber = tonumber( text )
            if asNumber == nil then
                -- _wtoi returns 0 when input is unparsable
                -- Credit: https://learn.microsoft.com/en-us/cpp/c-runtime-library/reference/atoi-atoi-l-wtoi-wtoi-l?view=msvc-170#return-value
                return 0
            end

            -- "Convert the text to an integer"
            returnValue = math.floor( asNumber )
        end

        return returnValue
    end

    --- @param id integer
    --- @param value integer
    function INSTANCE:SetDialogItemInt( id, value )
        -- "Find the control"
        local control = self:GetDialogItem( id )
        if control ~= nil then
            -- "Convert the text to a string"
            local text = tostring( value )

            -- "Set the text of this control"
            control:SetText( text )
        end
    end

    function INSTANCE:GetDialogItemFloat()
        typecheck.NotImplementedError()
    end

    function INSTANCE:SetDialogItemFloat()
        typecheck.NotImplementedError()
    end
end


--[[ Control "Check" Access ]] do

    function INSTANCE:CheckDialogButton()
        typecheck.NotImplementedError()
    end

    function INSTANCE:IsDialogButtonChecked()
        typecheck.NotImplementedError()
    end
end


--[[ Child Dialog Access ]] do

    --- @param child ChildDialogInstance
    function INSTANCE:AddChildDialog( child )
        -- "Simply add the dialog to our list"
        if table.KeyFromValue( self.ChildDialogList, child ) == nil then
            self.ChildDialogList[#self.ChildDialogList + 1] = child
            child:SetParentDialog( self )
        end
    end

    --- @param child ChildDialogInstance
    function INSTANCE:RemoveChildDialog( child )
        local resetFocus = false

        -- "Simply remove the control from the list"
        local index = table.KeyFromValue( self.ChildDialogList, child )
        if index ~= nil then
            -- "Check to see if the current focus control belongs to this dialog"
            if dialogManagerClass.GetFocus() ~= nil and dialogManagerClass.GetFocus():PeekParent() == child then
                dialogManagerClass.SetFocus( nil )
                resetFocus = true
            end

            -- "Remove the control from the list"
            child:SetParentDialog( nil )
            table.remove( self.ControlList, index )
        end

        -- "Reset the focus to the first control we find that wants it"
        if resetFocus then
            dialogManagerClass.SetFocus( self:FindNextControl( nil ) )
        end
    end
end


--[[ Title Access ]] do

    --- @return string
    function INSTANCE:GetTitle()
        return self.Title
    end

    --- @param title string
    function INSTANCE:SetTitle( title )
        self.Title = title
    end
end


--[[ Activation Access ]] do

    --- @return boolean
    function INSTANCE:IsActive()
        return ( dialogManagerClass.GetActiveDialog() == self )
    end

    --- @return boolean
    function INSTANCE:WantsActivation()
        return true
    end
end


--[[ Transition Control ]] do

    --- @param previousDialog DialogBaseInstance
    --- @return DialogTransitionInstance?
    function INSTANCE:GetTransitionIn( previousDialog )
        return nil
    end

    --- @param previousDialog DialogBaseInstance
    --- @return DialogTransitionInstance?
    function INSTANCE:GetTransitionOut( previousDialog )
        return nil
    end

    --- @param onOff boolean
    function INSTANCE:SetControlsHidden( onOff )
        self._AreControlsHidden = onOff
    end

    --- @return boolean
    function INSTANCE:AreControlsHidden()
        return self._AreControlsHidden
    end
end


--[[ Notifications ]] do

    --- @param controlId integer
    --- @param messageId integer
    --- @param param integer
    function INSTANCE:OnCommand( controlId, messageId, param )
        -- "Allow the default handler to process this command"
        if STATIC.DefaultCommandHandler ~= nil then
            STATIC.DefaultCommandHandler( self, controlId, messageId, param )
        end
    end
end


function INSTANCE:OnInitDialog()
    if dialogManagerClass.GetFocus() == nil then
        self:SetDefaultFocus()
    end
end

function INSTANCE:OnDestroy()
    -- Empty in the original code
end

--- @param onOff boolean
function INSTANCE:OnActivate( onOff )
    if onOff == false then
        -- "Cache the current focus control between dialogs (if possible)"
        for index = 1, #self.ControlList do
            if self.ControlList[index] == dialogManagerClass.GetFocus() then
                self.LastFocusControl = self.ControlList[index]
                break
            end
        end

        -- "Let go of the currently focus'd control"
        dialogManagerClass.SetFocus( nil )

        local dialogEvent = dialogEventClass.New( dialogEventIdEnum.DEACTIVATED, self )
        self:NotifyObservers( dialogEvent )
    else
        if self.LastFocusControl ~= nil then
            dialogManagerClass.SetFocus( self.LastFocusControl )
        else
            self:SetDefaultFocus()
        end

        local dialogEvent = dialogEventClass.New( dialogEventIdEnum.ACTIVATED, self )
        self:NotifyObservers( dialogEvent )
    end
end

function INSTANCE:OnKeyDown()
    typecheck.NotImplementedError()
end

function INSTANCE:OnUnicodeChar()
    typecheck.NotImplementedError()
end

--- @param direction integer
function INSTANCE:OnMouseWheel( direction )
    if dialogManagerClass.GetFocus() ~= nil then
        dialogManagerClass.GetFocus():OnMouseWheel( direction )
    end
end

function INSTANCE:OnKeyUp()
    typecheck.NotImplementedError()
end

function INSTANCE:OnFrameUpdate()
    if self._AreControlsHidden == false then
        -- "Only take input from the mouse or keyboard if this is the currently active dialog."

        if self:IsActive() then
            self:UpdateMouseState()
        end

        -- "Let each control 'think'"
        for index = 1, #self.ControlList do
            self.ControlList[index]:OnFrameUpdate()
        end

        -- "Let each control 'think'"
        for index = 1, #self.ChildDialogList do
            self.ChildDialogList[index]:OnFrameUpdate()
        end
    end
end

function INSTANCE:OnPeriodic()
    -- Empty in the original code
end

function INSTANCE:FreeControls()
    typecheck.NotImplementedError()
end

function INSTANCE:UpdateMouseState()

    -- Try to stop conflicts between VGUI and Renegade's dialogs
    local hoveredVguiPanel = vgui.GetHoveredPanel()
    if hoveredVguiPanel ~= nil then
        if hoveredVguiPanel ~= vgui.GetWorldPanel() then
            return
        end
    end

    -- Don't process input if the main menu or console are open
    if gui.IsGameUIVisible() or gui.IsConsoleVisible() then
        return
    end

    -- "Get the cursor's position"
    local cursorPos = dialogManagerClass.GetMousePos()
    local screenPos = Vector( cursorPos.x, cursorPos.y )

    --- @type DialogControlInstance
    local currentControl

    -- "Build a complete list of controls"
    --- @type DialogControlInstance[]
    local controlList = {}
    self:BuildControlList( controlList )

    -- "Loop over all the controls on the dialog"
    local mouseOverControl = false
    for index = #controlList, 1, -1 do
        local rect = controlList[index]:GetWindowRect()

        -- "Is the mouse point inside this control?"
        if rect:Contains( screenPos ) then
            -- "Check for 'focus' change"
            if dialogManagerClass.IsButtonDown( MOUSE_LEFT ) ~= dialogManagerClass.WasButtonDown( MOUSE_LEFT ) then
                if dialogManagerClass.IsButtonDown( MOUSE_LEFT ) then
                    -- "Handle the focus change (if necessary)"
                    if controlList[index]:WantsFocus() and controlList[index]:IsEnabled() then
                        dialogManagerClass.SetFocus( controlList[index] )
                    end
                end
            end

            currentControl = controlList[index]
            mouseOverControl = true
            break
        end
    end

    local inputCapture = dialogManagerClass.GetCapture()
    local control = ( ( inputCapture ~= nil ) and inputCapture or currentControl )
    if control ~= nil and control:IsEnabled() and control:IsVisible() then
        -- "Send mouse input to the control"
        self:SendMouseInput( control, screenPos )
    else
        -- "Reset the mouse cursor to an arrow if no control changed it"
        mouseManagerClass.SetCursor( cursorTypeEnum.CURSOR_ARROW )

        -- "If the user clicked in empty space, then [nil] out the focus'd control"
        if dialogManagerClass.IsButtonDown( MOUSE_LEFT ) and dialogManagerClass.WasButtonDown( MOUSE_LEFT ) then
            dialogManagerClass.SetFocus( nil )
        end
    end

    -- "Check for mouse wheel activity"
    local lastMousePos = dialogManagerClass.GetLastMousePos()
    if lastMousePos.z ~= cursorPos.z and dialogManagerClass.GetFocus() ~= nil then
        dialogManagerClass.GetFocus():OnMouseWheel( lastMousePos.z - cursorPos.z )
    end

    -- "Store our cached button states"
    dialogManagerClass.SetLastMousePos( cursorPos )
end

--- @return integer index
function INSTANCE:FindFocusControl()
    local focusIndex = -1

    -- "Loop over all the controls in the list"
    for index = 1, #self.ControlList do
        if dialogManagerClass.GetFocus() == self.ControlList[index] then
            focusIndex = index
            break
        end
    end

    return focusIndex
end

--- @param control DialogControlInstance
--- @return integer?
function INSTANCE:FindControlIndex( control )
    return table.KeyFromValue( self.ControlList, control )
end

--- @param control DialogControlInstance
--- @param mousePos Vector
function INSTANCE:SendMouseInput( control, mousePos )
    -- "Check to see if the mouse is moving or not"
    local lastMousePos = dialogManagerClass.GetLastMousePos()
    if lastMousePos.x ~= mousePos.x or lastMousePos.y ~= mousePos.y then
        control:OnMouseMove( mousePos )
    end

    -- "Let the control change the mouse cursor"
    control:OnSetCursor( mousePos )

    -- "Notify the control on button down or up"
    if dialogManagerClass.IsButtonDown( MOUSE_LEFT ) ~= dialogManagerClass.WasButtonDown( MOUSE_LEFT ) then
        if dialogManagerClass.IsButtonDown( MOUSE_LEFT ) then
            local currTime = ( CurTime() * 1000 )

            -- "Did we just get a double-click?"
            if ( currTime - self.LastMouseClickTime ) < 300 then
                control:OnLButtonDoubleClick( mousePos )
            else
                control:OnLButtonDown( mousePos )
            end

            self.LastMouseClickTime = currTime
        else
            -- "Notify the control"
            control:OnLButtonUp( mousePos )
        end
    end

    -- "Notify the control on button down or up"
    if dialogManagerClass.IsButtonDown( MOUSE_RIGHT ) ~= dialogManagerClass.WasButtonDown( MOUSE_RIGHT ) then
        if dialogManagerClass.IsButtonDown( MOUSE_RIGHT ) then
            control:OnRButtonDown( mousePos )
        else
            control:OnRButtonUp( mousePos )
        end
    end

    -- "Notify the control on button down or up"
    if dialogManagerClass.IsButtonDown( MOUSE_MIDDLE ) ~= dialogManagerClass.WasButtonDown( MOUSE_MIDDLE ) then
        if dialogManagerClass.IsButtonDown( MOUSE_MIDDLE ) then
            control:OnMButtonDown( mousePos )
        else
            control:OnMButtonUp( mousePos )
        end
    end
end

--- @param list DialogControlInstance[]
function INSTANCE:BuildControlList( list )
    -- "First off add all the controls on this dialog to the list"
    for index = 1, #self.ControlList do
        if self.ControlList[index]:IsEnabled() then
            list[#list+1] = self.ControlList[index]
        end
    end

    -- "Next, add in the control from each dialog"
    for index = 1, #self.ChildDialogList do
        if self.ChildDialogList[index]:IsVisible() then
            self.ChildDialogList[index]:BuildControlList( list )
        end
    end
end

function INSTANCE:SetDefaultFocus()
    -- "Build a complete list of controls"
    local controlList = {}
    self:BuildControlList( controlList )

    -- "Set the focus to the first control that wants it"
    for index = 1, #controlList do
        if controlList[index]:WantsFocus() and controlList[index]:IsEnabled() then
            dialogManagerClass.SetFocus( controlList[index] )
            break
        end
    end
end
