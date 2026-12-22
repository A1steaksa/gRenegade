-- Based on Render2DClass within Code/ww3d2/render2d.cpp/h

--- @class Renegade
local CNC = CNC_RENEGADE

--- A 2D renderer that constructs an internal IMesh
--- @class Render2dClass
--- @field Instance Render2dInstance The metatable used by Render2dInstance
local STATIC = CNC.CreateExport()
local isHotload = not table.IsEmpty( STATIC )
STATIC.Class = "Render2dClass"

--- A 2D renderer that constructs an internal IMesh
--- @class Render2dInstance
--- @field Static Render2dClass The static table for this instance's class
local INSTANCE = robustclass.Register( "Renegade_Render2d" )
INSTANCE.Class = "Render2dInstance"
STATIC.Instance = INSTANCE
INSTANCE.Static = STATIC
INSTANCE.IsRender2d = true

--#region Exported Enums
--#endregion

--#region Imports

    --- @type RectClass
    local rectClass = CNC.Import( "code/wwmath/rect.lua" )

    --- @type WW3dClass
    local ww3dClass = CNC.Import( "code/ww3d2/ww3d.lua" )

    --- @type ShaderClass
    local shaderClass = CNC.Import( "code/ww3d2/shader.lua" )
--#endregion

--#region Imported Enums
--#endregion

--[[ Static Functions and Variables ]] do

    --- @class Render2dClass
    --- @field protected ScreenResolution RectInstance

    if CLIENT then
        --- Material used for non-texturing renderers
        STATIC.ColorMaterial = CreateMaterial( "Renegade_2dColorMaterial", "UnlitGeneric", {
            ["$basetexture"]    = "color/white",
            ["$model"]          = "1",
            ["$translucent"]    = "1",
            ["$vertexalpha"]    = "1",
            ["$vertexcolor"]    = "1"
        } )
    end


    --- Creates a new Render2d
    --- @param material IMaterial?
    --- @return Render2dInstance
    function STATIC.New( material )
        return robustclass.New( "Renegade_Render2d", material )
    end

    ---@param arg any
    ---@return boolean `true` if the passed argument is a(n) Render2dInstance, `false` otherwise
    function STATIC.IsRender2d( arg )
        if not istable( arg ) then return false end
        if getmetatable( arg ) ~= INSTANCE then return false end

        return arg.IsRender2d and true or false
    end
    typecheck.RegisterType( "Render2dInstance", STATIC.IsRender2d )

    --- @return ShaderInstance
    function STATIC.GetDefaultShader()
        local shaderInstance = shaderClass.New()

        shaderInstance:SetDepthMask( shaderClass.DEPTH_MASK.Disable )
        shaderInstance:SetDepthCompare( shaderClass.DEPTH_COMPARE.PassAlways )
        shaderInstance:SetDstBlendFunc( shaderClass.DST_BLEND_FUNC.OneMinusSrcAlpha )
        shaderInstance:SetSrcBlendFunc( shaderClass.SRC_BLEND_FUNC.SrcAlpha )
        shaderInstance:SetFogFunc( shaderClass.FOG_FUNC.Disable )
        shaderInstance:SetPrimaryGradient( shaderClass.PRIMARY_GRADIENT.Modulate )
        shaderInstance:SetTexturing( shaderClass.TEXTURING.Enable )

        return shaderInstance
    end

    --- Retrieves the screen size as a RectangleInstance
    --- @return RectInstance 
    function STATIC.GetScreenResolution()
        if not STATIC.ScreenResolution then
            STATIC.ScreenResolution = robustclass.New( "Renegade_Rect", 0, 0, ScrW(), ScrH() )
        end

        return STATIC.ScreenResolution
    end

    -- Force the screen resolution rect to be rebuilt whenever the resolution changes
    hook.Add( "OnScreenSizeChanged", "A1_Renegade_Render2d_ResolutionChanged", function()
        STATIC.ScreenResolution = nil
    end )
end

local math_remap = math.Remap

--- @class Render2dInstance

--- Constructs a new Render2DInstance object
--- @param material IMaterial?
function INSTANCE:Renegade_Render2d( material )
    self.CoordinateScale = Vector( 1, 1 )
    self.CoordinateOffset = Vector( 0, 0 )
    self.ZValue = 0
    self.IsHidden = false
    self.UsePointFiltering = false

    self.Vertices = {}
    self.Uvs = {}
    self.Colors = {}
    self.ShouldRebuildMesh = false

    self:SetMaterial( material )
    self.Shader = STATIC.GetDefaultShader()

    self:UpdateBias()
end

--- Deletes the Mesh contents of this renderer
function INSTANCE:Reset()

    if self.Mesh then
        self.Mesh:Destroy()
        self.Mesh = nil
    end

    self.Vertices = {}
    self.Uvs = {}
    self.Colors = {}
    self.ShouldRebuildMesh = true

    self:UpdateBias()
end

function INSTANCE:SetDirty()
    self.ShouldRebuildMesh = true
end

function INSTANCE:Render()
    if self.IsHidden then
        return
    end

    -- Don't bother if we don't have anything to draw
    if #self.Vertices == 0 then
        return
    end

    -- Build the mesh if it's out of date
    if self.ShouldRebuildMesh then

        -- Sanity check
        if #self.Vertices ~= #self.Uvs or #self.Uvs ~= #self.Colors then
            typecheck.Error( INSTANCE.Class, "Render", string.format( "Render2d:Render has mismatch in list counts: Vertices (%d), UVs (%d), Colors (%d)", #self.Vertices, #self.Uvs, #self.Colors ) )
        end

        local triCount = #self.Vertices / 3

        -- Can't have partial triangles
        if triCount ~= math.floor( triCount ) then
            typecheck.Error( INSTANCE.Class, "Render", string.format(  "Render2d:Render count of Vertices (%d) must be divisible by 3", #self.Vertices ) )
        end

        if self.Mesh then
            self.Mesh:Destroy()
        end

        self.Mesh = Mesh()

        local screenSize = STATIC.GetScreenResolution()
        local screenWidth = screenSize:Width()
        local screenHeight = screenSize:Height()

        mesh.Begin( self.Mesh, MATERIAL_TRIANGLES, triCount )

        local vertex = Vector()

        for i = 1, #self.Vertices do
            vertex:Set( self.Vertices[i] )
            local uv     = self.Uvs[i]
            local color  = self.Colors[i]

            -- Convert from the (-1,1),(1,-1) coordinate space the Renegade renderer uses to Garry's Mod's screen pixel coordinate space
            vertex.x = math_remap( vertex.x, -1, 1, 0, screenWidth )
            vertex.y = math_remap( vertex.y, 1, -1, 0, screenHeight )

            mesh.Position( vertex )
            mesh.TexCoord( 0, uv.x, uv.y )
            mesh.Color( color.r, color.g, color.b, color.a )
            mesh.AdvanceVertex()
        end

        mesh.End()

        self.ShouldRebuildMesh = false
    end

    if self.Mesh then
        local material = self.Material

        if material ~= nil then
            render.SetMaterial( material )
        else
            render.SetMaterial( STATIC.ColorMaterial )
        end

        cam.Start2D()

        if self.UsePointFiltering then
            render.PushFilterMin( TEXFILTER.POINT )
            render.PushFilterMag( TEXFILTER.POINT )
        else
            render.PushFilterMin( TEXFILTER.ANISOTROPIC )
            render.PushFilterMag( TEXFILTER.ANISOTROPIC )
        end

        self.Shader:Apply()
        self.Mesh:Draw()
        self.Shader:Unapply()

        render.PopFilterMag()
        render.PopFilterMin()

        cam.End2D()
    end
end

--- > *"default range is (-1,1)-(1,-1)" -Code/ww3d2/render2d.cpp#170*
--- @param range RectInstance
function INSTANCE:SetCoordinateRange( range )
    self.CoordinateScale.x =  2 / range:Width()
    self.CoordinateScale.y = -2 / range:Height()
    self.CoordinateOffset.x = -( self.CoordinateScale.x * range.Left ) - 1
    self.CoordinateOffset.y = -( self.CoordinateScale.y * range.Top  ) + 1

    -- self.CoordinateScale.x = range:Width()
    -- self.CoordinateScale.y = range:Height()
    -- self.CoordinateOffset.x = 0
    -- self.CoordinateOffset.y = 0

    self:UpdateBias()
end

--- Sets the IMaterial that this renderer will use
--- Originally called `Set_Texture`
--- @param material IMaterial?
function INSTANCE:SetMaterial( material )
    self.Material = material
end

--- @param texture TextureInstance?
function INSTANCE:SetTexture( texture )
    if texture == nil then
        self.Texture = nil
        self.Material = nil
    else
        self.Texture = texture
        self:SetMaterial( texture.SourceMaterial )
    end
end

--- @returns TextureInstance
function INSTANCE:PeekTexture()
    return self.Texture
end

--- @returns IMaterial
function INSTANCE:PeekMaterial()
    return self.Material
end

--- @param hasAlpha boolean
function INSTANCE:EnableAlpha( hasAlpha )
    if hasAlpha then
        self.Shader:SetDstBlendFunc( shaderClass.DST_BLEND_FUNC.OneMinusSrcAlpha )
        self.Shader:SetSrcBlendFunc( shaderClass.SRC_BLEND_FUNC.SrcAlpha )
    else
        self.Shader:SetSrcBlendFunc( shaderClass.DST_BLEND_FUNC.One )
        self.Shader:SetDstBlendFunc( shaderClass.SRC_BLEND_FUNC.Zero )
    end
end

--- @param isAdditive boolean
function INSTANCE:EnableAdditive( isAdditive )
    if isAdditive then
        self.Shader:SetDstBlendFunc( shaderClass.DST_BLEND_FUNC.One )
        self.Shader:SetSrcBlendFunc( shaderClass.SRC_BLEND_FUNC.One )
    else
        self.Shader:SetSrcBlendFunc( shaderClass.DST_BLEND_FUNC.One )
        self.Shader:SetDstBlendFunc( shaderClass.SRC_BLEND_FUNC.Zero )
    end
end

--- @param onOff boolean
function INSTANCE:EnableTexturing( onOff )
    if onOff then
        self.Shader:SetTexturing( shaderClass.TEXTURING.Enable )
    else
        self.Shader:SetTexturing( shaderClass.TEXTURING.Disable )
    end
end

--- @param shader ShaderInstance
function INSTANCE:SetShader( shader )
    self.Shader = shader
end

--- @return ShaderInstance
function INSTANCE:GetShader()
    return self.Shader
end

--- Adds a Quad to this renderer
--- @param ... any
--- @overload fun( self: Render2dInstance,  vertex0: Vector,     vertex1: Vector,    vertex2: Vector,    vertex3: Vector,    uvs: RectInstance,  color: Color?   ) Adds a UV'd Quad to this renderer by individually defining its points
--- @overload fun( self: Render2dInstance,  vertex0: Vector,     vertex1: Vector,    vertex2: Vector,    vertex3: Vector,    color: Color?                       ) Adds an un-UV'd Quad to this renderer by individually defining its points
--- @overload fun( self: Render2dInstance,  rect: RectInstance,  uvs: RectInstance,  color: Color?                                                               ) Adds a UV'd Quad to this renderer using Rects
--- @overload fun( self: Render2dInstance,  rect: RectInstance,  color: Color?                                                                                   ) Adds an un-UV'd Quad to this renderer using a Rect
function INSTANCE:AddQuad( ... )
    local args = { ... }

    local firstArg  = args[1]
    local secondArg = args[2]
    local thirdArg  = args[3]
    local fourthArg = args[4]
    local fifthArg  = args[5]
    local sixthArg  = args[6]

    --- For individually defined vertices
    --- @type Vector, Vector, Vector, Vector
    local vertex0, vertex1, vertex2, vertex3

    --- For collectively defined vertices
    --- @type RectInstance
    local _rect

    local uvs = rectClass.New( 0, 0, 1, 1 )
    local color = Color( 255, 255, 255, 255 )

    typecheck.AssertArgType( INSTANCE.Class, 1, firstArg, { "Vector", "RectInstance" } )

    -- ( vertex0: Vector, vertex1: Vector, vertex2: Vector, vertex3: Vector, ... )
    if isvector( firstArg ) then
        --- @cast firstArg Vector

        typecheck.AssertArgType( INSTANCE.Class, 2, secondArg, "Vector" )
        typecheck.AssertArgType( INSTANCE.Class, 3, thirdArg, "Vector" )
        typecheck.AssertArgType( INSTANCE.Class, 4, fourthArg, "Vector" )

        vertex0 = firstArg
        vertex1 = secondArg
        vertex2 = thirdArg
        vertex3 = fourthArg

        -- ( vertex0: Vector, vertex1: Vector, vertex2: Vector, vertex3: Vector, uvs: RectInstance, color: Color? )
        if rectClass.IsRect( fifthArg ) then
            --- @cast fifthArg RectInstance
            uvs = fifthArg

            -- Sixth arg must be Color
            if sixthArg then
                typecheck.AssertArgType( INSTANCE.Class, 6, sixthArg, "Color" )

                --- @cast sixthArg Color
                color = sixthArg
            end

        -- ( vertex0: Vector, vertex1: Vector, vertex2: Vector, vertex3: Vector, color: Color? )
        else
            -- Fifth arg must be Color
            if fifthArg then
                typecheck.AssertArgType( INSTANCE.Class, 5, fifthArg, "Color" )

                --- @cast fifthArg Color
                color = fifthArg
            end
        end

    -- ( rect: RectInstance, ... )
    else
        --- @cast firstArg RectInstance

        -- ( rect: RectInstance, uvs: RectInstance, color: Color? )
        if rectClass.IsRect( secondArg ) then
            --- @cast secondArg RectInstance

            _rect = firstArg
            uvs = secondArg

            -- Third arg must be Color
            if thirdArg then
                typecheck.AssertArgType( INSTANCE.Class, 3, thirdArg, "Color" )
                --- @cast thirdArg Color
                color = thirdArg
            end

        -- ( rect: RectInstance, color: Color? )
        else
            _rect  = firstArg

            if secondArg ~= nil then
                typecheck.AssertArgType( INSTANCE.Class, 2, secondArg, "Color" )
                --- @cast secondArg Color
                color = secondArg
            end
        end
    end

    -- One final sanity check
    local hasVertices = ( _rect or ( vertex0 and vertex1 and vertex2 and vertex3 ) )
    if not hasVertices or not uvs or not color then
        typecheck.Error( INSTANCE.Class, "AddQuad", "an unknown error occurred" )
    end

    if _rect ~= nil then
        self:InternalAddQuadVertices( _rect, false )
    else
        self:InternalAddQuadVertices( vertex0, vertex1, vertex2, vertex3, false )
    end

    self:InternalAddQuadUvs( uvs )
    self:InternalAddQuadColors( color )

    self.ShouldRebuildMesh = true
end

--- @param vertex0 Vector
--- @param vertex1 Vector
--- @param vertex2 Vector
--- @param vertex3 Vector
--- @param uv RectInstance
--- @param color Color? [Default: White]
function INSTANCE:AddQuadBackfaced( vertex0, vertex1, vertex2, vertex3, uv, color )
    if not color then color = Color( 255, 255, 255, 255 ) end

    self:InternalAddQuadVertices( vertex0, vertex1, vertex2, vertex3, true )
    self:InternalAddQuadUvs( uv, true )
    self:InternalAddQuadColors( color )
end

--- @param screen RectInstance
--- @param topColor Color
--- @param bottomColor Color
function INSTANCE:AddQuadVerticalGradient( screen, topColor, bottomColor )
    self:InternalAddQuadVertices( screen )
    self:InternalAddQuadUvs( rectClass.New( 0, 0, 1, 1 ) )
    self:InternalAddQuadVerticalColors( topColor, bottomColor )
end

---@param screen RectInstance
---@param leftColor Color
---@param rightColor Color
function INSTANCE:AddQuadHorizontalGradient( screen, leftColor, rightColor )
    self:InternalAddQuadVertices( screen )
    self:InternalAddQuadUvs( rectClass.New( 0, 0, 1, 1 ) )
    self:InternalAddQuadHorizontalColors( leftColor, rightColor )
end

--- @param vertex0 Vector
--- @param vertex1 Vector
--- @param vertex2 Vector
--- @param uv0 Vector
--- @param uv1 Vector
--- @param uv2 Vector
--- @param color Color? [Default: White]
function INSTANCE:AddTri( vertex0, vertex1, vertex2, uv0, uv1, uv2, color )
    -- Vertices
    self.Vertices[#self.Vertices + 1] = self:ConvertVert( vertex0 )
    self.Vertices[#self.Vertices + 1] = self:ConvertVert( vertex1 )
    self.Vertices[#self.Vertices + 1] = self:ConvertVert( vertex2 )

    -- UVs
    self.Uvs[#self.Uvs + 1] = uv0
    self.Uvs[#self.Uvs + 1] = uv1
    self.Uvs[#self.Uvs + 1] = uv2

    -- Colors
    self.Colors[#self.Colors + 1] = color
    self.Colors[#self.Colors + 1] = color
    self.Colors[#self.Colors + 1] = color
end

--- @overload fun( self: Render2dInstance, startPos: Vector, endPos: Vector, width: number, color: Color )
--- @overload fun( self: Render2dInstance, startPos: Vector, endPos: Vector, width: number, uv: RectInstance, color: Color )
function INSTANCE:AddLine( ... )
    local args = { ... }
    local argCount = select( "#", ... )

    typecheck.AssertArgCount( INSTANCE.Class, argCount, { 4, 5 } )

    local startPos
    local endPos
    local width
    local uv
    local color

    -- ( startPos: Vector, endPos: Vector, width: number, color: Color )
    if argCount == 4 then
        typecheck.AssertArgType( INSTANCE.Class, 1, args[1], "Vector" )
        typecheck.AssertArgType( INSTANCE.Class, 2, args[2], "Vector" )
        typecheck.AssertArgType( INSTANCE.Class, 3, args[3], "number" )
        typecheck.AssertArgType( INSTANCE.Class, 4, args[4], "Color"  )

        startPos = args[1] --[[@as Vector]]
        endPos   = args[2] --[[@as Vector]]
        width    = args[3] --[[@as number]]
        uv       = rectClass.New( 0, 0, 1, 1 ) --[[@as RectInstance]]
        color    = args[4] --[[@as Color]]
    end

    -- ( startPos: Vector, endPos: Vector, width: number, uv: RectInstance, color: Color )
    if argCount == 5 then
        typecheck.AssertArgType( INSTANCE.Class, 1, args[1], "Vector"       )
        typecheck.AssertArgType( INSTANCE.Class, 2, args[2], "Vector"       )
        typecheck.AssertArgType( INSTANCE.Class, 3, args[3], "number"       )
        typecheck.AssertArgType( INSTANCE.Class, 4, args[4], "RectInstance" )
        typecheck.AssertArgType( INSTANCE.Class, 5, args[5], "Color"        )

        startPos = args[1] --[[@as Vector]]
        endPos   = args[2] --[[@as Vector]]
        width    = args[3] --[[@as number]]
        uv       = args[4] --[[@as RectInstance]]
        color    = args[5] --[[@as Color]]
    end

    local cornerOffset = startPos - endPos -- "Get line relative to endPos"
    local temp = cornerOffset.x -- "Rotate 90"
    cornerOffset.x = cornerOffset.y
    cornerOffset.y = -temp
    cornerOffset:Normalize()
    cornerOffset = cornerOffset * width / 2

    self:AddQuad( startPos - cornerOffset, startPos + cornerOffset, endPos - cornerOffset, endPos + cornerOffset, uv, color )
end

--- @overload fun( self, rect: RectInstance, width: number?, color: Color? )
--- @overload fun( self, rect: RectInstance, width: number, uv: RectInstance, color: Color? )
function INSTANCE:AddOutline( ... )
    local args = { ... }
    local argCount = select( "#", ... )

    local rect  = args[1] --[[@as RectInstance]]
    local width = args[2] --[[@as number]] or 1.0

    local arg3 = args[3]

    -- ( rect: RectInstance, width: number?, color: Color? )
    if arg3 == nil or IsColor( arg3 ) then
        local color = arg3 --[[@as Color]] or Color( 255, 255, 255, 255 )

        self:AddOutline( rect, width, rectClass.New( 0, 0, 1, 1 ), color )

    -- ( rect: RectInstance, width: number, uv: RectInstance, color: Color? )
    else
        typecheck.AssertArgType( INSTANCE.Class, 3, arg3, "RectInstance" )

        local uv = arg3 --[[@as RectInstance]]
        local color = args[4] --[[@as Color]] or Color( 255, 255, 255, 255 )

        -- "Pretty straight forward, simply add the four side of the rectangle as lines."
        self:AddLine( Vector( rect.Left,  rect.Bottom ), Vector( rect.Left,     rect.Top - 1 ), width, uv, color )
        self:AddLine( Vector( rect.Left,  rect.Top    ), Vector( rect.Right,    rect.Top     ), width, uv, color )
        self:AddLine( Vector( rect.Right, rect.Top    ), Vector( rect.Right,    rect.Bottom  ), width, uv, color )
        self:AddLine( Vector( rect.Right, rect.Bottom ), Vector( rect.Left - 1, rect.Bottom  ), width, uv, color )
    end
end

--- @param rect RectInstance
--- @param borderWidth number
--- @param borderColor Color? [Default: Red]
--- @param fillColor Color? [Default: White]
function INSTANCE:AddRect( rect, borderWidth, borderColor, fillColor )
    typecheck.NotImplementedError( "AddRect" )
end

---@param isHidden boolean
function INSTANCE:SetHidden( isHidden )
    self.IsHidden = isHidden
end

--- > *"this is usefull for playing tricks with the z-buffer" -Code/ww3d2/render2d.h#142*
--- @param zValue number
function INSTANCE:SetZValue( zValue )
    self.ZValue = zValue
end

--- Moves/translates all vertices
--- @param translation Vector
function INSTANCE:Move( translation )
    typecheck.NotImplementedError( "Move" )
end

--- @param alpha number
function INSTANCE:ForceAlpha( alpha )
    typecheck.NotImplementedError( "ForceAlpha" )
end

--- @param color Color
function INSTANCE:ForceColor( color )
    typecheck.NotImplementedError( "ForceColor" )
end

--- @return Color[]
function INSTANCE:GetColorArray()
    return self.Colors
end

--[[ Protected ]]

--- @class Render2dInstance
--- @field protected CoordinateScale Vector
--- @field protected CoordinateOffset Vector
--- @field protected BiasedCoordinateOffset Vector
--- @field protected Material IMaterial? The material to be drawn on this renderer's faces
--- @field protected Texture TextureInstance?
--- @field protected Shader ShaderInstance
--- @field protected Vertices Vector[]
--- @field protected Uvs Vector[]
--- @field protected ShouldRebuildMesh boolean
--- @field protected Colors Color[]
--- @field protected IsHidden boolean
--- @field protected ZValue number The depth value used when rendering vertices
--- @field protected Mesh IMesh The mesh that this renderer wraps
--- @field protected UsePointFiltering boolean Should this renderer use pixelated point texture filtering instead of smooth filtering?

--- Adjusts a given Vector based on the Screen UV Bias
--- @param ... unknown
--- @overload fun( self: Render2dInstance, vector: Vector ): Vector
--- @overload fun( self: Render2dInstance, x: number, y: number ): Vector
function INSTANCE:ConvertVert( ... )
    local args = { ... }
    local argCount = select( "#", ... )

    local firstArg  = args[1]
    local secondArg = args[2]

    --- @type integer, integer
    local x, y

    if argCount == 1 then
        typecheck.AssertArgType( INSTANCE.Class, 1, firstArg, "Vector" )
        --- @cast firstArg Vector

        x = firstArg.x
        y = firstArg.y
    elseif argCount == 2 then
        typecheck.AssertArgType( INSTANCE.Class, 1, firstArg,  "number" )
        typecheck.AssertArgType( INSTANCE.Class, 2, secondArg, "number" )

        x = firstArg  --[[@as number]]
        y = secondArg --[[@as number]]
    else
        typecheck.AssertArgCount( INSTANCE.Class, argCount )
    end

    return Vector(
        x * self.CoordinateScale.x + self.BiasedCoordinateOffset.x,
        y * self.CoordinateScale.y + self.BiasedCoordinateOffset.y
    )
end

--- Adds the Vertices of a Quad to the internal list of Vertices
--- @overload fun( self: Render2dInstance, vertex0: Vector, vertex1: Vector, vertex2: Vector, vertex3: Vector, isBackfaced: boolean )
--- @overload fun( self: Render2dInstance, rect: RectInstance, isBackfaced: boolean )
--- @protected
function INSTANCE:InternalAddQuadVertices( ... )
    local args = { ... }
    local argCount = select( "#", ... )

    typecheck.AssertArgCount( INSTANCE.Class, argCount, { 1, 2, 4, 5 } )

    local firstArg  = args[1]
    local secondArg = args[2]
    local thirdArg  = args[3]
    local fourthArg = args[4]
    local fifthArg  = args[5]

    --- @type Vector, Vector, Vector, Vector, boolean
    local vertex0, vertex1, vertex2, vertex3, isBackfaced

    -- InternalAddQuadVertices( rect: RectInstance )
    if argCount == 1 or argCount == 2 then
        local rect = firstArg --[[@as RectInstance]]
        isBackfaced = ( secondArg and secondArg or false ) --[[@as boolean]]

        typecheck.AssertArgType( INSTANCE.Class, 1, firstArg, "RectInstance" )
        typecheck.AssertArgType( INSTANCE.Class, 2, isBackfaced, "boolean" )

        vertex0 = Vector( rect.Left,    rect.Top    )
        vertex1 = Vector( rect.Left,    rect.Bottom )
        vertex2 = Vector( rect.Right,   rect.Top    )
        vertex3 = Vector( rect.Right,   rect.Bottom )

    -- InternalAddQuadVertices( vertex0: Vector, vertex1: Vector, vertex2: Vector, vertex3: Vector )
    elseif argCount == 4 or argCount == 5 then
        vertex0 = firstArg  --[[@as Vector]]
        vertex1 = secondArg --[[@as Vector]]
        vertex2 = thirdArg  --[[@as Vector]]
        vertex3 = fourthArg --[[@as Vector]]
        isBackfaced = ( fifthArg and fifthArg or false ) --[[@as boolean]]

        typecheck.AssertArgType( INSTANCE.Class, 1, firstArg,  "Vector"  )
        typecheck.AssertArgType( INSTANCE.Class, 2, secondArg, "Vector"  )
        typecheck.AssertArgType( INSTANCE.Class, 3, thirdArg,  "Vector"  )
        typecheck.AssertArgType( INSTANCE.Class, 4, fourthArg, "Vector"  )
        typecheck.AssertArgType( INSTANCE.Class, 5, isBackfaced,  "boolean" )
    end

    local convertedVertex0 = self:ConvertVert( vertex0 )
    local convertedVertex1 = self:ConvertVert( vertex1 )
    local convertedVertex2 = self:ConvertVert( vertex2 )
    local convertedVertex3 = self:ConvertVert( vertex3 )

    if isBackfaced then
        -- First triangle
        self.Vertices[#self.Vertices + 1] = Vector( convertedVertex1 )
        self.Vertices[#self.Vertices + 1] = Vector( convertedVertex0 )
        self.Vertices[#self.Vertices + 1] = Vector( convertedVertex2 )

        -- Second triangle
        self.Vertices[#self.Vertices + 1] = Vector( convertedVertex1 )
        self.Vertices[#self.Vertices + 1] = Vector( convertedVertex2 )
        self.Vertices[#self.Vertices + 1] = Vector( convertedVertex3 )
    else
        -- First triangle
        self.Vertices[#self.Vertices + 1] = Vector( convertedVertex0 )
        self.Vertices[#self.Vertices + 1] = Vector( convertedVertex1 )
        self.Vertices[#self.Vertices + 1] = Vector( convertedVertex2 )

        -- Second triangle
        self.Vertices[#self.Vertices + 1] = Vector( convertedVertex2 )
        self.Vertices[#self.Vertices + 1] = Vector( convertedVertex1 )
        self.Vertices[#self.Vertices + 1] = Vector( convertedVertex3 )
    end
end

--- Adds the UVs of a Quad to the internal list of UVs
--- @param uv RectInstance
--- @param isBackfaced boolean? [Default: false]
--- @protected
function INSTANCE:InternalAddQuadUvs( uv, isBackfaced )

    if isBackfaced then
        -- First triangle
        self.Uvs[#self.Uvs + 1] = Vector( uv.Left,  uv.Bottom ) -- Vertex 1
        self.Uvs[#self.Uvs + 1] = Vector( uv.Left,  uv.Top    ) -- Vertex 0
        self.Uvs[#self.Uvs + 1] = Vector( uv.Right, uv.Top    ) -- Vertex 2

        -- Second triangle
        self.Uvs[#self.Uvs + 1] = Vector( uv.Left,  uv.Bottom ) -- Vertex 1
        self.Uvs[#self.Uvs + 1] = Vector( uv.Right, uv.Top    ) -- Vertex 2
        self.Uvs[#self.Uvs + 1] = Vector( uv.Right, uv.Bottom ) -- Vertex 3
    else
        -- First triangle
        self.Uvs[#self.Uvs + 1] = Vector( uv.Left,  uv.Top    ) -- Vertex 0
        self.Uvs[#self.Uvs + 1] = Vector( uv.Left,  uv.Bottom ) -- Vertex 1
        self.Uvs[#self.Uvs + 1] = Vector( uv.Right, uv.Top    ) -- Vertex 2

        -- Second triangle
        self.Uvs[#self.Uvs + 1] = Vector( uv.Right, uv.Top    ) -- Vertex 2
        self.Uvs[#self.Uvs + 1] = Vector( uv.Left,  uv.Bottom ) -- Vertex 1
        self.Uvs[#self.Uvs + 1] = Vector( uv.Right, uv.Bottom ) -- Vertex 3
    end

end

--- Adds a given color to a Quad in the internal list of Colors
--- @param color Color
--- @protected
function INSTANCE:InternalAddQuadColors( color )

    -- First Triangle
    self.Colors[#self.Colors + 1] = color
    self.Colors[#self.Colors + 1] = color
    self.Colors[#self.Colors + 1] = color

    -- Second Triangle
    self.Colors[#self.Colors + 1] = color
    self.Colors[#self.Colors + 1] = color
    self.Colors[#self.Colors + 1] = color
end

--- Adds a pair of colors to add a vertical gradient to a quad
--- @param topColor Color 
--- @param bottomColor Color
--- @protected
function INSTANCE:InternalAddQuadVerticalColors( topColor, bottomColor )
    -- First Triangle
    self.Colors[#self.Colors + 1] = bottomColor
    self.Colors[#self.Colors + 1] = topColor
    self.Colors[#self.Colors + 1] = topColor

    -- Second Triangle
    self.Colors[#self.Colors + 1] = bottomColor
    self.Colors[#self.Colors + 1] = topColor
    self.Colors[#self.Colors + 1] = bottomColor
end

--- Adds a pair of colors to add a horizontal gradient to a quad
--- @param leftColor Color 
--- @param rightColor Color
--- @protected
function INSTANCE:InternalAddQuadHorizontalColors( leftColor, rightColor )
    -- First Triangle
    self.Colors[#self.Colors + 1] = leftColor
    self.Colors[#self.Colors + 1] = leftColor
    self.Colors[#self.Colors + 1] = rightColor

    -- Second Triangle
    self.Colors[#self.Colors + 1] = rightColor
    self.Colors[#self.Colors + 1] = leftColor
    self.Colors[#self.Colors + 1] = rightColor
end

--- Updates the biased coordinate offsets based on if ScreenUvBias is enabled
--- @protected
function INSTANCE:UpdateBias()
    self.BiasedCoordinateOffset = self.CoordinateOffset

    if ww3dClass.IsScreenUvBiased() then
        local biasAdd = Vector( -0.5, -0.5 )
        local screenResolution = STATIC.GetScreenResolution()
        biasAdd.x = biasAdd.x / ( screenResolution:Width()  *  0.5 )
        biasAdd.y = biasAdd.y / ( screenResolution:Height() * -0.5 )

        self.BiasedCoordinateOffset = self.BiasedCoordinateOffset + biasAdd
    end
end
