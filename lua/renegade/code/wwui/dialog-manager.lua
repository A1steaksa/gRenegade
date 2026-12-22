-- Based on DialogMgrClass within Code/wwui/dialogmgr.cpp/h

--- @class Renegade
local CNC = CNC_RENEGADE

--- @class DialogManagerClass
local STATIC = CNC.CreateExport()
STATIC.Class = "DialogManagerClass"
local isHotload = not table.IsEmpty( STATIC )


--#region Exported Enums
--#endregion


--#region Imports

    --- @type StyleManagerClass
    local styleManagerClass = CNC.Import( "code/wwui/style-manager.lua" )
--#endregion


--#region Imported Enums
--#endregion

--[[
    Note to maintainers:
    I'm pretty sure we don't need to worry about inputs down at the IME level, so I'm omitting IME logic
--]]

--- @class DialogManagerClass
--- @field DialogList DialogBaseInstance[]
--- @field TestArray DialogBaseInstance[]
--- @field TestArrayCount integer
--- @field TestArrayMaxCount integer
--- @field IsFirstRender boolean
--- @field IsInMenuMode boolean
--- @field ActiveDialog DialogBaseInstance?
--- @field InputCapture DialogControlInstance?
--- @field FocusControl DialogControlInstance?
--- @field Input RenegadeUIInputInstance
--- @field Transition DialogTransitionInstance?
--- @field PendingActiveDialog DialogBaseInstance?
--- @field TransitionDialog DialogBaseInstance?
--- @field CurrentTime integer
--- @field LastFrameTime integer
--- @field LastMousePos Vector
--- @field LastMouseButtonState boolean[]
--- @field IsFlushing boolean
--- @field MIMEMessage ToolTipInstance
--- @field MIMEMessageTime integer

STATIC.IsFirstRender = false
STATIC.IsInMenuMode = false
STATIC.CurrentTime = 0
STATIC.LastFrameTime = 0
STATIC.LastMousePos = Vector( 0, 0, 0 )
STATIC.LastMouseButtonState = {}
STATIC.IsFlushing = false
STATIC.MIMEMessageTime = 0

-- Things added because there were errors.
-- They probably shouldn't be initialized here, but I'm not sure where they should be initialized.
STATIC.GameWasInFocus = false
STATIC.TestArrayMaxCount = 0
STATIC.DialogList = STATIC.DialogList or {}


--[[ Library Management ]] do

    --- @param styleManagerIni string
    function STATIC.Initialize( styleManagerIni )
        styleManagerClass.InitializeFromIni( styleManagerIni )
        -- mouseManagerClass.Initialize()
        -- toolTipManagerClass.Initialize()
        -- menuDialogClass.Initialize()

        STATIC.TestArrayMaxCount = 0
    end

    function STATIC.Shutdown()
        -- "Remove all the dialogs from our list"
        STATIC.FlushDialogs()

        menuDialogClass.Shutdown()
        styleManagerClass.Shutdown()
        mouseManagerClass.Shutdown()
        toolTipManagerClass.Shutdown()

        STATIC.SetActiveDialog( nil )

        STATIC.TestArray = nil

        if STATIC.MIMEMessage then
            STATIC.MIMEMessage = nil
            STATIC.MIMEMessageTime = 0
        end

        -- "Release our hold on the input mechanism"
        STATIC.Input = nil
    end
end


--[[ Per-frame processing ]] do

    function STATIC.Render()
        if not system.HasFocus() then
            STATIC.GameWasInFocus = false
            return
        end
        if not STATIC.GameWasInFocus then
            dialogManagerClass:Reset()
            STATIC.GameWasInFocus = true
        end

        -- "Enable static sorting levels"
        local enableStaticSort = wW3dClass.AreStaticSortListsEnabled()
        wW3dClass.EnableStaticSortLists( true )

        -- "Enable the 'console' mode if this is the first dialog we're rendering"
        if STATIC.IsFirstRender then
            STATIC.IsFirstRender = false
            STATIC.IsInMenuMode = true
            STATIC.Input:EnterMenuMode()
        end

        -- "Update any transitions"
        STATIC.UpdateTransition()

        -- "Render each dialog"
        for index = 1, #STATIC.DialogList do
            local render = false

            -- "Should this dialog be rendered?"
            local dialog = STATIC.DialogList[index]
            if dialog:IsVisible() then
                -- "Don't render here if its a child-dialog"
                render = ( dialog:AsChildDialogClass() == nil )
            end

            -- "Render the dialog"
            if render then
                dialog:Render()
            end
        end

        -- "Render the tooltip"
        local cursorPos = STATIC.GetMousePos()
        toolTipManagerClass.Update( Vector( cursorPos.x, cursorPos.y ) )
        toolTipManagerClass.Render()

        if ( STATIC.MIMEMessageTime > STATIC.CurrentTime ) and STATIC.MIMEMessage then
            STATIC.MIMEMessage:Render()
        end

        -- "Render the mouse cursor"
        mouseManagerClass.Render()

        -- "Update the cached mouse button states"
        STATIC.ResetInputs()

        -- "Put the static sort flag back the way we found it"
        wW3dClass.EnableStaticSortLists( enableStaticSort )
    end

    function STATIC.OnFrameUpdate()
        -- Update the timing
        local oldTime = STATIC.CurrentTime
        STATIC.CurrentTime = CurTime()
        STATIC.LastFrameTime = STATIC.CurrentTime - oldTime

        local dialogList = STATIC.DialogList

        if #dialogList > STATIC.TestArrayMaxCount then
            STATIC.TestArrayMaxCount = #dialogList
            STATIC.TestArray = {}
        end
        STATIC.TestArrayCount = #dialogList

        local testArray = STATIC.TestArray
        for i = 1, STATIC.TestArrayCount do
            testArray[i] = dialogList[i]
        end

        -- "Let each dialog think"
        for index = 1, #STATIC.DialogList do
            -- "Simple check to ensure that the DialogList hasn't changed due to this [OnFrameUpdate()] call"
            if index > STATIC.TestArrayCount or STATIC.DialogList[index] ~= STATIC.TestArray[index] then
                break
            end

            local dialog = STATIC.DialogList[index]
            assert( dialog ~= nil )

            -- Omitting adding a reference count / refcount

            if dialog:IsActive() and dialog:AsChildDialogClass() == nil then
                dialog:OnFrameUpdate()
            end

            -- "Force an '[OnPeriodic]' for dialogs that aren't in focus'
            dialog:OnPeriodic()

            -- Omitted releasing reference count / refcount
        end

        -- "Return from 'dialog' mode if the ESC key has been let up..."
        if STATIC.IsInMenuMode and #STATIC.DialogList == 0 and input.WasKeyReleased( KEY_ESCAPE ) then
            STATIC.IsInMenuMode = false
            STATIC.Input:ExitMenuMode()
        end
    end
end


--[[ Input Support ]] do

    --- @param instance RenegadeUIInputInstance
    function STATIC.InstallInput( instance )
        STATIC.Input = instance
    end
end

--[[ Keyboard Input ]] do

    --- @param index integer
    --- @return string
    function STATIC.GetVKeyState( index )
        typecheck.NotImplementedError()
    end
end

function STATIC.Reset()
    if STATIC.ActiveDialog then
        STATIC.ActiveDialog:SetDirty()
    end

    if STATIC.PendingActiveDialog then
        STATIC.PendingActiveDialog:SetDirty()
    end
end

--[[ Mouse Input ]] do

    --- "Note X,Y are screen coordinates, while the Z component is the mouse wheel position."
    --- @return Vector
    function STATIC.GetMousePos()
        return STATIC.Input:GetMousePos()
    end

    --- @param pos Vector
    function STATIC.SetMousePos( pos )
        STATIC.Input:SetMousePos( pos )
    end

    --- @return Vector
    function STATIC.GetLastMousePos()
        return STATIC.LastMousePos
    end

    --- @param pos Vector
    function STATIC.SetLastMousePos( pos )
        STATIC.LastMousePos = pos
    end
end


--[[ Mouse Button Input ]] do

    --- @param mouseButton MOUSE
    --- @return boolean
    function STATIC.IsButtonDown( mouseButton )
        return STATIC.Input:IsButtonDown( mouseButton )
    end

    --- @param mouseButton MOUSE
    --- @return boolean
    function STATIC.WasButtonDown( mouseButton )
        local returnValue = false

        if mouseButton == MOUSE_LEFT then
            returnValue = STATIC.LastMouseButtonState[MOUSE_LEFT]
        elseif mouseButton == MOUSE_MIDDLE then
            returnValue = STATIC.LastMouseButtonState[MOUSE_MIDDLE]
        elseif mouseButton == MOUSE_RIGHT then
            returnValue = STATIC.LastMouseButtonState[MOUSE_RIGHT]
        end

        return returnValue
    end

end


--[[ Dialog Registration ]] do

    --- @param dialog DialogBaseInstance
    function STATIC.RegisterDialog( dialog )
         -- "Check to see if this dialog is already in our list"
         if table.KeyFromValue( STATIC.DialogList, dialog ) == nil then
            STATIC.ResetInputs()

            -- "  
            -- Add the dialog to our list.  
            -- Note: We keep popup dialogs as the topmost windows in our z order.  
            -- Z order is determined by the order in the list.
            -- "
            local isTopLevel = true
            if dialog:AsPopupDialogClass() == nil then
                -- Find the highest non-popup index we can insert into
                local newIndex = #STATIC.DialogList
                while newIndex >= 1 do
                    if STATIC.DialogList[newIndex]:AsPopupDialogClass() == nil then
                        break
                    end
                    isTopLevel = false

                    newIndex = newIndex - 1
                end
                table.insert( STATIC.DialogList, newIndex, dialog )
            else
                STATIC.DialogList[#STATIC.DialogList+1] = dialog
            end

            -- "Make this the active dialog"
            if isTopLevel and dialog:WantsActivation() then
                STATIC.SetActiveDialog( dialog )
            end

            -- "Update the framework"
            STATIC.OnDialogAdded()

            -- "Handle the first dialog..."
            if #STATIC.DialogList == 1 then
                mouseManagerClass.ShowCursor( true )
                STATIC.IsFirstRender = true
            end
         end
    end

    --- @param dialog DialogBaseInstance
    function STATIC.UnRegisterDialog( dialog )
        -- "Is this dialog in our list?"
        local index = table.KeyFromValue( STATIC.DialogList, dialog )

        if index ~= nil then
            STATIC.ResetInputs()

            -- "Remove the dialog from our list"
            table.remove( STATIC.DialogList, index )

            -- "Update the framework"
            STATIC.OnDialogRemoved()
        end
    end

    function STATIC.FlushDialogs()
        section.Start( "DialogManagerClass: Flushing dialogs" )
        STATIC.IsFlushing = true

        STATIC.SetActiveDialog( nil )

        -- "Remove all the dialogs from our list"
        for index = #STATIC.DialogList, 1, -1 do
            STATIC.DialogList[index]:EndDialog()
            STATIC.DialogList[index] = nil
        end

        STATIC.SetFocus( nil )

        -- "Reset our transition variables"
        STATIC.TransitionDialog = nil
        STATIC.PendingActiveDialog = nil
        STATIC.Transition = nil

        -- "Reset the list"
        STATIC.DialogList = {}

        STATIC.IsFlushing = false

        section.End( "DialogManagerClass: Flush Complete" )
    end

    --- @return boolean
    function STATIC.IsFlushingDialogs()
        return STATIC.IsFlushing
    end
end


--[[ Timing Support ]] do

    function STATIC.GetTime()
        return STATIC.CurrentTime
    end

    function STATIC.GetFrameTime()
        return STATIC.LastFrameTime
    end
end


--[[ Active Dialog Support ]] do

    --- @param dialogId integer
    function STATIC.FindDialog( dialogId )
        typecheck.NotImplementedError()
    end

    --- @param dialog DialogBaseInstance?
    function STATIC.SetActiveDialog( dialog )
        if STATIC.ActiveDialog == dialog then
            return
        end

        if STATIC.Transition ~= nil then
            STATIC.PendingActiveDialog = dialog
            return
        end

        -- "Check to see if we should play an outro-transition for the currently active dialog"
        if STATIC.ActiveDialog ~= nil then
            STATIC.Transition = STATIC.ActiveDialog:GetTransitionOut( dialog )
            if STATIC.Transition ~= nil then
                STATIC.PendingActiveDialog = dialog
                STATIC.TransitionDialog = STATIC.ActiveDialog
            end
        end

        -- "Check to see if we should play an intro-transition for the new active dialog"
        if dialog ~= nil and STATIC.Transition == nil then
            STATIC.Transition = dialog:GetTransitionIn( STATIC.ActiveDialog )
            if STATIC.Transition ~= nil then
                STATIC.PendingActiveDialog = dialog
                STATIC.TransitionDialog = dialog
            end
        end

        -- "Check to see if we should play an intro-transition for the new active dialog"
        if dialog ~= nil and STATIC.Transition == nil then
            STATIC.Transition = dialog:GetTransitionIn( STATIC.ActiveDialog )
            if STATIC.Transition ~= nil then
                STATIC.PendingActiveDialog = dialog
                STATIC.TransitionDialog = dialog
            end
        end

        -- "If we don't have any transition to play, then simply set the active dialog"
        if STATIC.Transition == nil then
            STATIC.InternalSetActiveDialog( dialog )
        end
    end

    --- @return DialogBaseInstance
    function STATIC.GetActiveDialog()
        return STATIC.ActiveDialog
    end
end


--[[ Control Support ]] do

    --- @param mousePos Vector
    --- @return DialogControlInstance?
    function STATIC.FindControl( mousePos )
        local returnValue

        -- "Get this information from the active dialog"
        if STATIC.ActiveDialog ~= nil then
            returnValue = STATIC.ActiveDialog:FindControl( mousePos )
        end

        return returnValue
    end
end


--[[ Input Capture ]] do

    --- @param control DialogControlInstance
    function STATIC.SetCapture( control )
        STATIC.InputCapture = control
    end

    function STATIC.ReleaseCapture()
        STATIC.InputCapture = nil
    end

    --- @return DialogControlInstance
    function STATIC.GetCapture()
        return STATIC.InputCapture
    end
end


--[[ Focus Support ]] do

    --- @param control DialogControlInstance?
    function STATIC.SetFocus( control )
        if STATIC.FocusControl == control then
            return
        end

        -- "Change the focus"
        local oldFocusControl = STATIC.FocusControl
        STATIC.FocusControl = control

        -- "Let go of the currently focus'd control"
        if oldFocusControl ~= nil then
            oldFocusControl:OnKillFocus( control )
        end

        -- "Reset the focus"
        if STATIC.FocusControl ~= nil then
            STATIC.FocusControl:OnSetFocus()
        end

        -- "Remove the input capture"
        STATIC.ReleaseCapture()
    end

    --- @return DialogControlInstance?
    function STATIC.GetFocus()
        return STATIC.FocusControl
    end
end

--[[ Transition Support ]] do

    --- @return DialogBaseInstance
    function STATIC.PeekTransitioningDialog()
        return STATIC.TransitionDialog
    end
end

--[[ Statistics ]] do

    --- @return integer
    function STATIC.GetDialogCount()
        return #STATIC.DialogList
    end
end


--[[ Private Methods ]] do

    function STATIC.OnDialogAdded()
        -- (Effectively) Empty in the original code.
    end

    function STATIC.OnDialogRemoved()
        -- "Are there any dialogs left?"
        if #STATIC.DialogList == 0 then
            -- "Revert from 'dialog' mode."
            mouseManagerClass.ShowCursor( false )
            STATIC.SetActiveDialog( nil )
        elseif STATIC.IsFlushing == false then
            -- "Force 'focus' to go to the most recent dialog"
            for index = #STATIC.DialogList, 1, -1 do
                if STATIC.DialogList[index]:WantsActivation() then
                    STATIC.SetActiveDialog( STATIC.DialogList[index] )
                    break
                end
            end
        end
    end

    function STATIC.UpdateTransition()
        if STATIC.Transition ~= nil then
            -- "Allow the transition to think"
            STATIC.Transition:OnFrameUpdate()
            STATIC.Transition:Render()

            -- "Did the transition finish?"
            if STATIC.Transition:IsComplete() then
                -- "Let the dialog controls be displayed (as necessary)"
                if STATIC.TransitionDialog ~= nil then
                    STATIC.TransitionDialog:SetControlsHidden( false )
                end

                if STATIC.PendingActiveDialog ~= nil then
                    STATIC.PendingActiveDialog:SetControlsHidden( false )
                end

                -- "Now make the pending dialog active"
                STATIC.InternalSetActiveDialog( STATIC.PendingActiveDialog )
                STATIC.PendingActiveDialog = nil
                STATIC.TransitionDialog = nil

                -- "Release our hold on the transition"
                STATIC.Transition = nil
            end
        end
    end

    function STATIC.ResetInputs()
        -- "Update the cached mouse button states"
        STATIC.LastMouseButtonState[MOUSE_LEFT]   = STATIC.Input:IsButtonDown( MOUSE_LEFT )
        STATIC.LastMouseButtonState[MOUSE_MIDDLE] = STATIC.Input:IsButtonDown( MOUSE_MIDDLE )
        STATIC.LastMouseButtonState[MOUSE_RIGHT]  = STATIC.Input:IsButtonDown( MOUSE_RIGHT )
    end

    --- @param dialog DialogBaseInstance
    function STATIC.InternalSetActiveDialog( dialog )
        -- "Get rid of the input capture and focus"
        STATIC.ReleaseCapture()

        -- "Switch the active dialog"
        local oldDialog = STATIC.ActiveDialog
        STATIC.ActiveDialog = dialog

        -- "Notify the old dialog"
        if oldDialog ~= nil then
            oldDialog:OnActivate( false )
        end

        STATIC.SetFocus( nil  )

        -- "Notify the new dialog (if necessary)"
        if STATIC.ActiveDialog ~= nil then
            STATIC.ActiveDialog:OnActivate( true )
        end

        -- "Remove any tooltips"
        toolTipManagerClass.Reset()
    end

end
