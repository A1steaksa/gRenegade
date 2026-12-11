-- A library containing debug printing functionality

--- @class PrintLib
local LIB = {}
section = LIB -- Global variable for easy access
LIB.Class = "SectionLib"

--- @class PrintLib
--- @field private SectionStack string[]
--- @field private IndentLevelString string The string that is repeated for each indentation level
--- @field private JustEndedSection boolean `true` when the last action taken by the library was to close a section
--- @field private SectionLabelFilter string When set, the library will ignore section and print statements until a section with this label is started
--- @field private IndentLineColor Color 
--- @field private DefaultMessageColor Color 
--- @field private WarningLabelColor Color
--- @field private WarningMessageColor Color
--- @field private ErrorLabelColor Color 
--- @field private ErrorMessageColor Color 
--- @field private IsEnabled boolean

--[[ Settings ]] do

    LIB.StartEnabled = true

    --- How many total characters (spaces and, optionally, indent lines) should be used for each level of indentation?
    LIB.IndentCharCount = 3

    --- When `true`, adds a `|` to each level of indentation to make it easier to see which elements are in the same level of indentation
    LIB.IncludeIndentLines = true

    --- After reaching this number of nested sections, prevent printing.
    --- Set to `-1` to print all messages
    LIB.MaxDepth = -1
end

--[[ Colors ]] do

    --- The color of indentation indicator lines
    LIB.IndentLineColor     = Color( 125, 125, 125 )

    --- The default color of printed message text
    LIB.DefaultMessageColor = Color( 200, 200, 200 )

    --- The color of the "WARN" prefix on warning messages
    LIB.WarningLabelColor   = Color( 255, 255, 0 )

    --- The color of the message body on warning messages
    LIB.WarningMessageColor = Color( 200, 200, 100 )

    --- The color of the "ERORR" prefix on error messages
    LIB.ErrorLabelColor     = Color( 255, 0, 0 )

    --- The color of the message body on error messages
    LIB.ErrorMessageColor   = Color( 255, 100, 100 )
end

--- Resets the state of the library
function LIB.Reset()
    LIB.SectionStack = {}
    LIB.JustEndedSection = false
    LIB.SectionLabelFilter = nil
    LIB.MaxDepth = -1
    LIB.IsEnabled = LIB.StartEnabled
end

LIB.Reset()

-- Errors are likely to prevent open sections from being closed properly
hook.Add( "OnLuaError", "A1_SectionLib_ResetSections", LIB.Reset )

--- @param isEnabled boolean
function LIB.SetEnabled( isEnabled )
    if isEnabled then
        LIB.Enable()
    else
        LIB.Disable()
    end
end

function LIB.Enable()
    LIB.IsEnabled = true
end

function LIB.Disable()
    LIB.IsEnabled = false
end

--- Sets the maximum number of nested sections before printing is prevented
--- @param newMaxDepth integer Set to `-1` to allow all printing
function LIB.SetMaxDepth( newMaxDepth )
    if not isnumber( newMaxDepth ) or newMaxDepth < 0 then
        LIB.MaxDepth = -1
    else
        LIB.MaxDepth = math.floor( newMaxDepth )
    end
end

--- @return boolean
function LIB.HasHitMaxDepth()
    return LIB.MaxDepth ~= -1 and #LIB.SectionStack >= LIB.MaxDepth
end

--- @varargs any
--- @return string
function LIB.VarArgsToString( ... )
    local args = { ... }
    for k, v in ipairs( args ) do
        args[k] = tostring( v )
    end
    return table.concat( args )
end

--- Prints the label and increases the indentation of all following prints
--- @varargs any
function LIB.Start( ... )
    if not LIB.IsEnabled then return end

    local label = LIB.VarArgsToString( ... )

    if LIB.SectionLabelFilter then
        local hasFilterPassed = #LIB.SectionStack ~= 0
        if not hasFilterPassed then
            -- This is a section we're filtering out
            if LIB.SectionLabelFilter ~= label then
                return
            end
        end
    end

    if not LIB.HasHitMaxDepth() then
        -- Include an empty line between the end of sections and further print statements
        if LIB.JustEndedSection then
            LIB.Print()
        end

        LIB.PrivatePrint( ... )
    end

    LIB.SectionStack[#LIB.SectionStack + 1] = label

    LIB.JustEndedSection = false
end

--- Prints a closing message and reduces the indentation of all following prints
--- @varargs any
function LIB.End( ... )
    if not LIB.IsEnabled then return end

    if LIB.SectionLabelFilter then
        if #LIB.SectionStack == 0 then
            return
        end
    end

    local closureMessage = LIB.VarArgsToString( ... )

    local message
    if closureMessage and closureMessage:len() ~= 0 then
        message = "Done - " .. tostring( closureMessage )
    else
        message = "Done."
    end

    LIB.SectionStack[#LIB.SectionStack] = nil

    if not LIB.HasHitMaxDepth() then
        LIB.PrivatePrint( message )
    end

    LIB.JustEndedSection = true
end

--- Wraps a given function in a section
--- @param label any
--- @param func fun()
function LIB.Section( label, func )
    if not LIB.IsEnabled then return end

    LIB.Start( label )
    func()
    LIB.End()
end

--- Builds the string that is repeated for each level of indentation
function LIB.UpdateIndentLevelString()
    local indentLevelString
    if LIB.IncludeIndentLines then
        indentLevelString = "|" .. string.rep( " ", LIB.IndentCharCount - 1 )
    else
        indentLevelString = string.rep( " ", LIB.IndentCharCount )
    end

    LIB.IndentLevelString = indentLevelString
end

--- When set, all print and section statements are ignored until a section with this label is started
--- @param label string
function LIB.SetSectionFilter( label )
    LIB.SectionLabelFilter = label
end

--- Unblocks print and section statements
function LIB.ClearSectionFilter()
    LIB.SectionLabelFilter = nil
end

--- Sets how many total characters should be used to print each level of indentation.  
--- **Note:** This includes spaces and, if enabled, indent lines.
--- @param charCount integer
function LIB.SetIndentCharCount( charCount )
    LIB.IndentCharCount = charCount
    LIB.UpdateIndentLevelString()
end

--- Sets whether a vertical pipe (`|`) should be included in each layer of indentation.  
--- This can make it easier to keep track of which statements are at the same level of indentation.
--- @param shouldPrintIndentLines boolean
function LIB.SetIncludeIndentLines( shouldPrintIndentLines )
    LIB.IncludeIndentLines = ( shouldPrintIndentLines and true or false )
    LIB.UpdateIndentLevelString()
end

function LIB.Error( ... )
    local message = LIB.VarArgsToString( ... )
    LIB.PrivatePrint( LIB.ErrorLabelColor, "ERROR: ", LIB.ErrorMessageColor, message )
    error( "", 4 )
end

function LIB.Warn( ... )
    LIB.Print( LIB.WarningLabelColor, "[WARNING] ", LIB.WarningMessageColor, ... )
end

--- Prints provided arguments with indentation and Colors applied without checking whether or not it should print
--- @private
--- @vararg any
function LIB.PrivatePrint( ... )
    if not LIB.IndentLevelString then
        LIB.UpdateIndentLevelString()
    end

    -- Print the indentation
    MsgC( LIB.IndentLineColor, string.rep( LIB.IndentLevelString, #LIB.SectionStack ) )

    local currentColor = LIB.DefaultMessageColor

    local string
    for _, arg in pairs( {...} ) do

        -- Let's try not hiding nils
        if arg == nil then
            string = "nil"

        -- Colors aren't printed
        elseif IsColor( arg ) then
            currentColor = arg
            continue

        -- Custom tostring for Vectors
        elseif isvector( arg ) then
            --- @cast arg Vector
            string = "(" .. math.Round( arg.x, 2 ) .. " " .. math.Round( arg.y, 2 ) .. " " .. math.Round( arg.z, 2 ) .. ")"

        -- Everything else
        else
            string = tostring( arg )
        end

        MsgC( currentColor, string )
    end

    Msg( "\n" )

    LIB.JustEndedSection = false
end

--- @param condition boolean
--- @vararg any
function LIB.PrintWhen( condition, ... )
    if not LIB.IsEnabled then return end
    if LIB.HasHitMaxDepth() then return end
    if LIB.SectionLabelFilter then
        if #LIB.SectionStack == 0 then
            return
        end
    end
    if not tobool( condition ) then return end

    LIB.PrivatePrint( ... )
end

--- @vararg any
function LIB.Print( ... )
    if not LIB.IsEnabled then return end
    if LIB.HasHitMaxDepth() then return end
    if LIB.SectionLabelFilter then
        if #LIB.SectionStack == 0 then
            return
        end
    end

    LIB.PrivatePrint( ... )
end

--- @param tbl table
--- @param layersToPrint integer? [Default: `3`]
function LIB.PrintTable( tbl, layersToPrint )
    local isFirstLayer = false
    if layersToPrint == nil then
        layersToPrint = 3
        isFirstLayer = true
    end

    if not LIB.IsEnabled then return end
    if LIB.HasHitMaxDepth() then return end
    if LIB.SectionLabelFilter then
        if #LIB.SectionStack == 0 then
            return
        end
    end

    local keys = table.GetKeys( tbl )
    table.sort( keys )

    local longestKeyLength = 0
    for _, key in pairs( keys ) do
        longestKeyLength = math.max( longestKeyLength, tostring( key ):len() )
    end

    if isFirstLayer then
        LIB.PrivatePrint( table, " = {" )
        LIB.SectionStack[#LIB.SectionStack + 1] = ( "table " .. layersToPrint )
    end

    for _, key in ipairs( keys ) do
        local value = tbl[key]

        local spaceCountAfterKey = ( longestKeyLength - tostring( key ):len() )
        local spacesAfterKey = string.rep( " ", spaceCountAfterKey )

        if istable( value ) and layersToPrint > 0 then
            -- Empty tables don't need to take up more than one line
            if table.Count( value ) == 0 then
                LIB.PrivatePrint( "[", key, "]", spacesAfterKey, " = ", tostring( value ) ," {}" )
            else
                LIB.PrivatePrint( "[", key, "]", spacesAfterKey, " = ", tostring( value ) ," {" )
                LIB.SectionStack[#LIB.SectionStack + 1] = ( "table " .. layersToPrint )

                LIB.PrintTable( value, layersToPrint - 1 )

                LIB.SectionStack[#LIB.SectionStack] = nil
                LIB.PrivatePrint( "}" )
            end
        else
            local valueToPrint = value

            -- Surround strings with quotes
            if isstring( value ) then
                valueToPrint = "\"" .. valueToPrint .. "\""
            end

            LIB.PrivatePrint( "[", key, "]", spacesAfterKey ," = ", valueToPrint )
        end
    end

    if isFirstLayer then
        LIB.SectionStack[#LIB.SectionStack] = nil
        LIB.PrivatePrint( "}" )
    end
end
