-- Based on Render2dSentenceClass within Code/ww3d2/render2dsentence.h

--- @class Renegade
local CNC = CNC_RENEGADE

--- @class Render2dSentenceClass
--- @field Instance Render2dSentenceInstance The metatable used by Render2dSentenceInstance
local STATIC = CNC.CreateExport()
local isHotload = not table.IsEmpty( STATIC )
STATIC.Class = "Render2dSentenceClass"

--- @class Render2dSentenceInstance
--- @field Static Render2dSentenceClass The static table for this instance's class
local INSTANCE = robustclass.Register( "Renegade_Render2dSentence" )
INSTANCE.Class = "Render2dSentenceInstance"
STATIC.Instance = INSTANCE
INSTANCE.Static = STATIC
INSTANCE.IsRender2dSentence = true

--#region Exported Enums
--#endregion

--#region Imports

	--- @type ShaderClass
	local shaderClass = CNC.Import( "code/ww3d2/shader.lua" )

	--- @type RectClass
	local rectClass = CNC.Import( "code/wwmath/rect.lua" )

	--- @type Render2dClass
	local render2dClass = CNC.Import( "code/ww3d2/render-2d.lua" )

	--- @type Render2dTextClass
	local render2dTextClass = CNC.Import( "code/ww3d2/render-2d-text.lua" )

	--- @type StyleManagerClass
	local styleManagerClass = CNC.Import( "code/wwui/style-manager.lua" )
--#endregion

--#region Imported Enums

	local dstBlendFuncEnum = shaderClass.DST_BLEND_FUNC
	local srcBlendFuncEnum = shaderClass.SRC_BLEND_FUNC
	local primaryGradientEnum = shaderClass.PRIMARY_GRADIENT
	local secondaryGradientEnum = shaderClass.SECONDARY_GRADIENT
--#endregion

--[[ Static Functions and Variables ]] do

    --- @class Render2dSentenceClass
	
	STATIC.CHAR_TEXTURE_SIZE = 256
	STATIC.CHAR_BUFFER_LEN = 32768

    --- Creates a new Render2dSentenceInstance
    --- @return Render2dSentenceInstance
    function STATIC.New()
        return robustclass.New( "Renegade_Render2dSentence" )
    end

    --- @param arg any
    --- @return boolean `true` if the passed argument is a(n) Render2dSentenceInstance, `false` otherwise
    function STATIC.IsRender2dSentence( arg )
        if not istable( arg ) then return false end
        if getmetatable( arg ) ~= INSTANCE then return false end

        return arg.IsRender2dSentence and true or false
    end

    typecheck.RegisterType( "Render2dSentenceInstance", STATIC.IsRender2dSentence )
end


--- @param ch string
--- @return boolean
local function IS_BREAK_CHAR( ch )
	local chByte = string.byte( ch, 1, 1 )
	return ch == " " or ( chByte >= 0x3000 and chByte <= 0xdfff )
end

--- @param text string
--- @param startIndex integer
--- @return string
local function GetNextWord( text, startIndex )
	local endIndex = startIndex
	for index = startIndex, #text do
		local char = text:sub( index, index )
		local charByte = char:byte( 1, 1 )
		if charByte <= (" "):byte( 1, 1 ) or IS_BREAK_CHAR( char ) then
			endIndex = index
			break
		end
	end

	return text:sub( startIndex, endIndex )
end

--- @class SentenceDataStruct
--- @field Surface SurfaceInstance
--- @field ScreenRect RectInstance
--- @field UvRect RectInstance

--- @class Render2dSentenceInstance
--- @field SentenceData SentenceDataStruct[]
--- @field Renderer Render2dTextInstance
--- @field PreAllocatedRenderers Render2dTextInstance[]
--- @field Font Font3dInstance
--- @field BaseLocation Vector
--- @field Location Vector
--- @field Cursor Vector
--- @field TextureOffset Vector
--- @field TextureStartX integer
--- @field CurrentTextureSize integer
--- @field TextureSizeHint integer
--- @field MonoSpaced boolean
--- @field WrapWidth number
--- @field TabStop number
--- @field ClipRect RectInstance
--- @field DrawExtents RectInstance
--- @field IsClippedEnabled boolean
--- @field LockedPointer integer
--- @field LockedStride integer
--- @field CurTexture TextureInstance
--- @field Shader ShaderInstance
--- @field Text string
--- @field Color Color

function INSTANCE:Renegade_Render2dSentence()
	self.Font = nil
	self.Location = Vector( 0.0, 0.0 )
	self.Cursor = Vector( 0.0, 0.0 )
	self.TextureOffset = Vector( 0, 0 )
	self.TextureStartX = 0
	self.CurSurface = nil
	self.CurrentTextureSize = 0
	self.MonoSpaced = false
	self.IsClippedEnabled = false
	self.ClipRect = rectClass.New( 0, 0, 0, 0 )
	self.BaseLocation = Vector( 0, 0 )
	self.LockedPointer = nil
	self.LockedStride = 0
	self.TextureSizeHint = 0
	self.WrapWidth = 0
	self.TabStop = 5.0
	self.DrawExtents = rectClass.New( 0, 0, 0, 0 )

	self.Shader = render2dClass.GetDefaultShader()
end

function INSTANCE:_Renegade_Render2dSentence()
	self:Reset()
end

function INSTANCE:Render()

	if isHotload then
		self.Renderer:Reset()
		styleManagerClass.ConfigureRenderer( self.Renderer )
		self:DrawSentence( self.Color )
	end

	-- "Build any textures that are pending"
	-- self:BuildTextures()

	if self.Renderer ~= nil then
		self.Renderer:Render()
	end
end

function INSTANCE:Reset()
	self.Cursor:SetUnpacked( 0, 0, 0 )
	self.MonoSpaced = false

	-- Omitted releaseing pending surfaces
	self:ResetSentenceData()
end

function INSTANCE:ResetPolys()
	if self.Renderer ~= nil then
		self.Renderer:Reset()
	end
end

--- @return Font3dInstance
function INSTANCE:PeekFont()
	return self.Font
end

--- @param font Font3dInstance
function INSTANCE:SetFont( font )
	self:Reset()
	self.Font = font

	if font ~= nil then
		self.Renderer = render2dTextClass.New( self.Font )
		styleManagerClass.ConfigureRenderer( self.Renderer )
	end
end

--- @param location Vector
function INSTANCE:SetLocation( location )
	self.Location = location
end

--- @param location Vector
function INSTANCE:SetBaseLocation( location )
	local diff = location - self.BaseLocation
	self.BaseLocation = location
	if self.Renderer ~= nil then
		self.Renderer:Move( diff )
	end
end

--- @param width number
function INSTANCE:SetWrappingWidth( width )
	self.WrapWidth = width
end

--- @param stop number
function INSTANCE:SetTabstop( stop )
	if stop > 0.0 then
		self.TabStop = stop
	else
		self.TabStop = 1.0
	end
end


--[[ Clipping Support ]] do

	--- @param rect RectInstance
	function INSTANCE:SetClippingRect( rect )
		self.ClipRect = rect
		self.IsClippedEnabled = true
	end

	--- @return boolean
	function INSTANCE:IsClippingEnabled()
		return self.IsClippedEnabled
	end

	--- @param onOff boolean
	function INSTANCE:EnableClipping( onOff )
		self.IsClippedEnabled = onOff
	end
end


--[[ Shader Modification Support ]] do

	function INSTANCE:MakeAdditive()
        self.Shader:SetDstBlendFunc( dstBlendFuncEnum.One )
        self.Shader:SetSrcBlendFunc( srcBlendFuncEnum.One )
        self.Shader:SetPrimaryGradient( primaryGradientEnum.Modulate )
        self.Shader:SetSecondaryGradient( secondaryGradientEnum.Disable )

        self:SetShader( self.Shader )
	end

	--- @return ShaderInstance
	function INSTANCE:GetShader()
		return self.Shader
	end

	--- @param shader ShaderInstance
	function INSTANCE:SetShader( shader )
		self.Shader = shader

		if self.Renderer ~= nil then
			self.Renderer:SetShader( self.Shader )
		end
	end
end

--- @return RectInstance
function INSTANCE:GetDrawExtents()
	return self.DrawExtents
end

--- @param text string?
--- @return Vector
function INSTANCE:GetTextExtents( text )
	if text == nil then text = "" end

	local extent = Vector( 0, self.Font:GetCharHeight() )

	for charIndex = 1, #text do
		local char = text:sub( charIndex, charIndex )

		if char ~= "\n" then
			extent.x = extent.x + self.Font:GetCharSpacing( char )
		end
	end

	return extent
end

--- @param text string
--- @return Vector extents
--- @return integer lineCount
function INSTANCE:GetFormattedTextExtents( text )
	local maxXPos = 1
	local xPos = 1
	local yPos = self.Font:GetCharHeight()

	local rowCounter = 0

	for textIndex = 1, #text do
		local char = text:sub( textIndex, textIndex )

		local isWrapped = false

		-- "Check to see if we need to wrap on this word-break"
		if IS_BREAK_CHAR( char ) and self.WrapWidth > 0 then
			-- "Find the width of the next word"
			local wordWidth = 0
			for wordCharIndex = 0, #text - 1 do
				local wordChar = text:sub( textIndex + wordCharIndex, textIndex + wordCharIndex )

				if wordChar == "\0" or wordChar:byte() <= string.byte( " " ) or IS_BREAK_CHAR( wordChar ) then
					break
				end

				wordWidth = wordWidth + self.Font:GetCharSpacing( wordChar )
			end

			-- "Did the word extend past the wrap width?"
			if ( xPos + wordWidth ) >= self.WrapWidth then
				isWrapped = true
			end
		elseif char == "\n" then
			isWrapped = true
		end

		-- "Handle line wrapping"
		if isWrapped then
			maxXPos = math.max( maxXPos, xPos )
			xPos = 1
			yPos = yPos + self.Font:GetCharHeight()
			rowCounter = rowCounter + 1
		end

		if char ~= "\n" then
			xPos = xPos + self.Font:GetCharSpacing( char )
		end
	end

	-- "Build a [Vector] out of our extents"
	local extents = Vector(
		math.max( maxXPos, xPos ),
		yPos
	)

	return extents, rowCounter + 1
end

--- @param text string
--- @param rowIndex integer 
--- @return integer
function INSTANCE:FindRowStart( text, rowIndex  )
	if rowIndex == 0 then
		return 1
	end

	local maxXPos = 1
	local xPos = 1

	local rowCounter = 0

	for textIndex = 1, #text do
		local char = text:sub( textIndex, textIndex )

		local isWrapped = false

		-- "Check to see if we need to wrap on this word-break"
		if IS_BREAK_CHAR( char ) and self.WrapWidth > 0 then
			-- "Find the width of the next word"
			local wordWidth = 0
			for wordCharIndex = 0, #text - 1 do
				local wordChar = text:sub( textIndex + wordCharIndex, textIndex + wordCharIndex )

				if wordChar == "\0" or wordChar:byte() <= string.byte( " " ) or IS_BREAK_CHAR( wordChar ) then
					break
				end

				wordWidth = wordWidth + self.Font:GetCharSpacing( wordChar )
			end

			-- "Did the word extend past the wrap width?"
			if ( xPos + wordWidth ) >= self.WrapWidth then
				isWrapped = true
			end
		elseif char == "\n" then
			isWrapped = true
		end

		-- "Handle line wrapping"
		if isWrapped then
			maxXPos = math.max( maxXPos, xPos )
			xPos = 1
			-- Omitted unused yPos

			-- "Is this the line we're looking for?"
			rowCounter = rowCounter + 1
			if rowCounter == rowIndex then
				if char == " " or char == "\n" then
					return textIndex
				else
					return textIndex - 1
				end
			end
		end

		if char ~= "\n" then
			xPos = xPos + self.Font:GetCharSpacing( char )
		end
	end

	return #text
end


--[[ Sentence Control ]] do

	--- @param text string
	function INSTANCE:BuildSentence( text )
		if text == nil then
			return
		end

		self.Text = text
	end

	--- @param color Color? [Default: White]
	function INSTANCE:DrawSentence( color )
		if color == nil then color = Color( 255, 255, 255, 255 ) end

		local text = self.Text

		if text == nil then
			return
		end

		-- "Start fresh"
		self:ResetSentenceData()
		self.Cursor:SetUnpacked( 0, 0, 0 )
		self.Renderer.Cursor:SetUnpacked( 0, 0, 0 )

		self.Cursor:Set( self.Location )
		self.Renderer.Cursor:Set( self.Location )

		local charHeight = self.Font:GetCharHeight()

		-- self.Renderer:DrawText( text, color )

		-- "Loop over all the characters in the string"
		for charIndex = 1, #text do
			local char = text:sub( charIndex, charIndex )

			-- "Determine how much horizontal space this character requires"
			local charSpacing = self.Font:GetCharSpacing( char )

			-- Omitted texture width logic
			local encounteredBreakChar = ( IS_BREAK_CHAR( char ) or char == "\n" or char == "\0" or char == "\t" )

			-- Omitted sentence chunking logic

			if encounteredBreakChar then
				-- "Adjust the output coordinates"
				if encounteredBreakChar then
					if char == " " then
						self.Cursor.x = self.Cursor.x + charSpacing
					end

					-- "Check to see if we need to wrap on this word-break"
					if self.WrapWidth > 0 then
						-- "Find the length of the next word"
						local nextWord = GetNextWord( text, charIndex + 1 )
						local wordWidth = 0
						for wordCharIndex = 1, #nextWord do
							local wordChar = nextWord:sub( wordCharIndex, wordCharIndex )
							wordWidth = wordWidth + self.Font:GetCharSpacing( wordChar )
						end

						-- "Should we wrap the next word?"
						if ( self.Cursor.x + wordWidth ) >= self.WrapWidth then
							self.Cursor.x = 0
							self.Cursor.y = self.Cursor.y + charHeight
						end
					end
				elseif char == "\n" then
					self.Cursor.x = 0
					self.Cursor.y = self.Cursor.y + charHeight
				elseif char == "\0" then
					break
				elseif char == "\t" then
					local tabSpacing = charSpacing * self.TabStop
					local tabPos = math.floor( self.Cursor.x / tabSpacing ) * tabSpacing
					self.Cursor.x = tabPos + tabSpacing
				end

				-- Omitted texture sizing logic
			end

			if char ~= "\n" and char ~= " " and char ~= "\t" then
				-- Omitted surface locking
				-- Omitted texture size checking logic
				self.Renderer.Cursor:Set( self.Cursor )
				self.Renderer:DrawChar( char, color )
				self.Cursor.x = self.Cursor.x + charSpacing
			end
		end
	end
end


--[[ Texture Hint ]] do

	--- @param hint integer
	function INSTANCE:SetTextureSizeHint( hint )
		self.TextureSizeHint = hint
	end

	--- @return integer
	function INSTANCE:GetTextureSizeHint()
		return self.TextureSizeHint
	end

	--- @param onOff boolean
	function INSTANCE:SetMonoSpaced( onOff )
		self.MonoSpaced = onOff
	end
end

--- @param alpha number
function INSTANCE:ForceAlpha( alpha )
	if self.Renderer ~= nil then
		self.Renderer:ForceAlpha( alpha )
	end
end

function INSTANCE:ResetSentenceData()
	self.SentenceData = {}
end

function INSTANCE:BuildTextures()
	typecheck.NotImplementedError()
end

function INSTANCE:RecordSentenceChunk()
	typecheck.NotImplementedError()
end

function INSTANCE:AllocateNewSurface()
	typecheck.NotImplementedError()
end

function INSTANCE:ReleasePendingSurfaces()
	-- Intentionally ignoring this because we don't want to use Render Targets (surfaces) for text
	-- typecheck.NotImplementedError()
end



