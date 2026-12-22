-- Based on GameInitMgrClass within Code/Commando/gameinitmgr.cpp/h

--- @class Renegade
local CNC = CNC_RENEGADE

--- @class GameInitManagerClass
local STATIC = CNC.CreateExport()
STATIC.Class = "GameInitManagerClass"
local isHotload = not table.IsEmpty( STATIC )


--#region Exported Enums

    --- @type EnumBuilderClass
    local enumBuilderClass = CNC.Import( "sh_enum-builder.lua" )

    local enumBuilder = enumBuilderClass.New()

    --- @enum ModeEnum
    STATIC.MODE = {
        Unknown  = enumBuilder:Set( 0 ),
        SP       = enumBuilder:Next(),
        Skirmish = enumBuilder:Next(),
        Lan      = enumBuilder:Next(),
        Wol      = enumBuilder:Next(),
    }
    local modeEnum = STATIC.MODE

--#endregion


--#region Imports

	--- @type GameDataSinglePlayerClass
	local gameDataSinglePlayerClass = CNC.Import( "code/commando/game-data-single-player.lua" )

	--- @type GameDataClass
	local gameDataClass = CNC.Import( "code/commando/game-data.lua" )

	--- @type GameModeManagerClass
	local gameModeManagerClass = CNC.Import( "code/commando/game-mode-manager.lua" )

	--- @type NetworkClass
	local networkClass = CNC.Import( "code/commando/network.lua" )
--#endregion


--#region Imported Enums
--#endregion


--- @class GameInitManagerClass
--- @field IsClientRequired boolean
--- @field IsServerRequired boolean
--- @field RestoreSfx boolean
--- @field RestoreMusic boolean
--- @field Mode ModeEnum
--- @field WolReturnDialog Location
--- @field NeedsGameExit boolean
--- @field NeedsGameExitAll boolean 

--[[ Level Init ]] do

    --- @param mapName string
    --- @param teamChoice integer
    --- @param clanId integer
    function STATIC.StartGame( mapName, teamChoice, clanId )
        -- "NOTE: Multi-player does not need this fix because it does not sound page swap."
        -- Omitted sound effect fix

        local combat = gameModeManagerClass.Find( "Combat" )
        if not combat then
            section.Error( "Failed to find Combat gamemode" )
        end
        --- @cast combat CombatGameModeInstance

        -- "Kill off any old suspended game"
        if combat:IsSuspended() then
            STATIC.EndGame()
            gameModeManagerClass.SafelyDeactivate()
        end

        -- "Set the map name"
        gameDataClass.TheGame():SetMapName( mapName )

        -- modPackageManagerClass.LoadCurrentMod()

        -- "Reload the subsystems that may be affected by a mod"
        -- STATIC.ReloadGameConfigurationFiles()

        -- "Reset Data Safe stafe"
        -- genericDataSafeClass.Reset()

        -- "Reset packet optimizer bandwidth stats"
        -- packetManagerClass.ResetStats()

        -- "Start either the client or server (or both) depending on which mode we are in."
        STATIC.StartClientServer()

        -- "Deactivate the menu system"
        gameModeManagerClass.Find( "Menu" ):Deactivate()

        -- "Active the combat system"
        combat:Activate()

        -- "Load the level"
        combat:LoadLevel()

        -- "Let the LAN or WOL interface know we are starting a game"
        -- Omitted alerting LAN or WOL interface

        -- "Reset some rendering data"
        -- physicsSceneClass.GetInstance():ReleaseProjectorResources()

        -- "Prevent the first couple frames from rendering, so that all textures get cached."
        gameModeManagerClass.HideRenderedFrames( 2 )

        -- "Send team/player information to the server (if necessary)"
        -- STATIC.TransmitPlayerData( teamChoice, clanId )

        -- "Set the auto restart flag if required"
        -- Omitted auto restart flag setup

        -- "Listen for server control messages"
        -- gameSideServerControlClass.Init()
    end


    function STATIC.EndGame()
        typecheck.NotImplementedError()
    end


    function STATIC.ContinueGame()
        typecheck.NotImplementedError()
    end


    function STATIC.DisplayEndGameMenu()
    typecheck.NotImplementedError()
    end


    --- @return boolean
    function STATIC.IsGameInProgress()
        typecheck.NotImplementedError()
    end
end


--[[ Client/Server Control ]] do

    --- @param isRequired boolean
    function STATIC.SetIsClientRequired( isRequired )
        STATIC.IsClientRequired = isRequired
    end

    --- @param isRequired boolean
    function STATIC.SetIsServerRequired( isRequired )
        STATIC.IsServerRequired = isRequired
    end
end

--[[ Interface Type Init ]] do

    -- "LAN = Local Area Network"
    -- "WOL = Westwood Online"
    -- "SP = Single Player"

    function STATIC.InitializeLan()
        typecheck.NotImplementedError()
    end

    function STATIC.InitializeWol()
        typecheck.NotImplementedError()
    end

    function STATIC.InitializeSP()
        if STATIC.Mode ~= modeEnum.Unknown then
            -- STATIC.Shutdown()
        end

        -- Omitting lots of stuff here

        gameDataClass._TheGameData = gameDataSinglePlayerClass.New()

        -- Omitting more stuff here

    end

    function STATIC.InitializeSkirmish()
        typecheck.NotImplementedError()
    end

    --- @return boolean
    function STATIC.IsLanInitialized()
        return STATIC.Mode == modeEnum.Lan
    end

    --- @return boolean
    function STATIC.IsWolInitialized()
        return STATIC.Mode == modeEnum.Wol
    end

    --- @return boolean
    function STATIC.IsSPInitialized()
        return STATIC.Mode == modeEnum.SP
    end

    --- @return boolean
    function STATIC.IsSkirmishInitialized()
        return STATIC.Mode == modeEnum.Skirmish
    end

    function STATIC.Shutdown()
        typecheck.NotImplementedError()
    end

    function STATIC.ShutdownLan()
        typecheck.NotImplementedError()
    end

    function STATIC.ShutdownWol()
        typecheck.NotImplementedError()
    end

    function STATIC.ShutdownSP()
        typecheck.NotImplementedError()
    end

    function STATIC.ShutdownSkirmish()
        typecheck.NotImplementedError()
    end
end

function STATIC.EndClientServer()
    typecheck.NotImplementedError()
end

-- "Thinking support (for safely triggering game ends)"
function STATIC.Think()
    -- "Safely exit the game and return to the menu (as necessary)"
    if STATIC.NeedsGameExit then
        STATIC.EndGame()
        STATIC.DisplayEndGameMenu()
        STATIC.NeedsGameExit = false
    end

    if STATIC.NeedsGameExitAll then
        STATIC.EndGame()
        assert( false, "GameInitManagerClass tried to exit to desktop, which is crazy" )
    end
end

--- @param needsExit boolean
function STATIC.SetNeedsGameExit( needsExit )
    STATIC.NeedsGameExit = needsExit
end

--- @param needsExit boolean
function STATIC.SetNeedsGameExitAll( needsExit )
    STATIC.NeedsGameExitAll = needsExit
end

--- "WOL specific"
--- @param location Location
function STATIC.SetWolReturnDialog( location )
    STATIC.WolReturnDialog = location
end

--- @private
function STATIC.StartClientServer()
    -- Omitted setting ports

    -- "Start the server (if necessary)"
    if STATIC.IsServerRequired and not networkClass.IAmServer() then
        networkClass.InitServer()
        -- packetManagerClass.SetIsServer( true )
    end

end

--- @param teamChoice integer
--- @param clanId integer
function STATIC.TransmitPlayerData( teamChoice, clanId )
    typecheck.NotImplementedError()
end