-- Based on MenuGameModeClass2 within Code/Commando/gamemenu.h

--- @class Renegade
local CNC = CNC_RENEGADE

--- @type GameModeClass
local gameModeClass = CNC.Import( "code/commando/game-mode.lua" )

--- @class MenuGameModeClass2Class : GameModeClass
--- @field Instance MenuGameModeClass2Instance The metatable used by MenuGameModeClass2Instance
local STATIC = CNC.CreateExport( gameModeClass )
local isHotload = not table.IsEmpty( STATIC )
STATIC.Class = "MenuGameModeClass2Class"

--- @class MenuGameModeClass2Instance : GameModeInstance
--- @field Static MenuGameModeClass2Class The static table for this instance's class
local INSTANCE = robustclass.Register( "Renegade_MenuGameModeClass2 : Renegade_GameMode" )
INSTANCE.Class = "MenuGameModeClass2Instance"
STATIC.Instance = INSTANCE
INSTANCE.Static = STATIC
INSTANCE.IsMenuGameModeClass2 = true

--#region Exported Enums
--#endregion

--#region Imports

	--- @type GameModeClass
	local gameModeClass = CNC.Import( "code/commando/game-mode.lua" )

	--- @type WWAudioClass
	local wWAudioClass = CNC.Import( "code/wwaudio/ww-audio.lua" )

	--- @type MenuDialogClass
	local menuDialogClass = CNC.Import( "code/wwui/menu-dialog.lua" )

	--- @type AudibleSoundClass
	local audibleSoundClass = CNC.Import( "code/wwaudio/audible-sound.lua" )

	--- @type GameTypeClass
	local gameTypeClass = CNC.Import( "code/combat/game-type.lua" )

	--- @type CombatManagerClass
	local combatManagerClass = CNC.Import( "code/combat/combat-manager.lua" )

	--- @type CommandoCameraClass
	local commandoCameraClass = CNC.Import( "code/combat/commando-camera.lua" )

	--- @type DialogManagerClass
	local dialogManagerClass = CNC.Import( "code/wwui/dialog-manager.lua" )

	--- @type GameInitManagerClass
	local gameInitManagerClass = CNC.Import( "code/commando/game-init-manager.lua" )
--#endregion

--#region Imported Enums

	local soundTypeEnum = audibleSoundClass.SOUND_TYPE
	local soundPageEnum = wWAudioClass.SOUND_PAGE
--#endregion

--[[ Static Functions and Variables ]] do

    --- @class MenuGameModeClass2Class

    --- Creates a new MenuGameModeClass2Instance
    --- @return MenuGameModeClass2Instance
    function STATIC.New()
        return robustclass.New( "Renegade_MenuGameModeClass2" )
    end

    --- @param arg any
    --- @return boolean `true` if the passed argument is a(n) MenuGameModeClass2Instance, `false` otherwise
    function STATIC.IsMenuGameModeClass2( arg )
        if not istable( arg ) then return false end
        if getmetatable( arg ) ~= INSTANCE then return false end

        return arg.IsMenuGameModeClass2 and true or false
    end

    typecheck.RegisterType( "MenuGameModeClass2Instance", STATIC.IsMenuGameModeClass2 )
end


--- @class MenuGameModeClass2Instance
--- @field MenuMusic AudibleSoundInstance?

function INSTANCE:Renegade_MenuGameModeClass2()
    gameModeClass.Instance.Renegade_GameMode( self )

    self.MenuMusic = nil
end

--- @return string
function INSTANCE:Name()
    return "Menu"
end

function INSTANCE:Init()
    STATIC.MENU_MUSIC_FILENAME = "menu.mp3"

    -- "Create the background music"
    self.MenuMusic = wWAudioClass.GetInstance():CreateSoundEffect( STATIC.MENU_MUSIC_FILENAME )
    if self.MenuMusic ~= nil then
        self.MenuMusic:SetType( soundTypeEnum.TYPE_MUSIC )
        self.MenuMusic:SetPriority( 1.0 )
        self.MenuMusic:SetLoopCount( 0 )
        self.MenuMusic:SetVolume( 1.0 )
    end

    if menuDialogClass.GetBackDrop() and menuDialogClass.GetBackDrop():PeekModel() == nil then
        menuDialogClass.GetBackDrop():SetModel( "IF_BACK01" )
        menuDialogClass.GetBackDrop():SetAnimation( "IF_BACK01.IF_BACK01" )
    end
end

function INSTANCE:Shutdown()
    if self.MenuMusic ~= nil then
        self.MenuMusic:Stop()
        self.MenuMusic = nil
    end
end

function INSTANCE:Think()
    if self.MenuMusic ~= nil then
        -- "Start playing the music where necessary and stop the music where necessary"
        if self:IsActive() and self.MenuMusic:IsPlaying() == false then
            if gameTypeClass.IsSoloplay() or gameInitManagerClass.IsGameInProgress() == false then
                self.MenuMusic:Stop()
                self.MenuMusic:Play()
            end

        elseif self:IsActive() == false and self.MenuMusic:IsPlaying() then
            self.MenuMusic:Stop()
        end
    end

    if self:IsActive() and dialogManagerClass.GetDialogCount() == 0 then
        self:Deactivate()
    end
end

function INSTANCE:Render()
    -- Empty in the original code
end

function INSTANCE:Activate()
    gameModeClass.instance.Activate( self )

    -- "Pause game sounds and activate menu sounds"
    if gameTypeClass.IsSoloplay() and wWAudioClass.GetInstance() ~= nil then
        -- wWAudioClass.GetInstance():SetActiveSoundPage( soundPageEnum.PAGE_SECONDARY )
        -- Omitted changing sound pages for the menu game mode class
    end

    if combatManagerClass.GetCamera() ~= nil then
        combatManagerClass.GetCamera():SetSnapshotMode( false )
    end
end

function INSTANCE:Deactivate()
    -- "Resume game sounds as necessary"
    if wWAudioClass.GetInstance() ~= nil then
        -- wWAudioClass.GetInstance():FlushPlaylist( soundPageEnum.PAGE_SECONDARY )
        -- wWAudioClass.GetInstance():SetActiveSoundPage( soundPageEnum.PAGE_PRIMARY )
        -- Omitted reverting sound pages
    end
end
