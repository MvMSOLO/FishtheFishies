--!strict
-- generationId: 7165cb34-994b-4fda-b0c7-fbc2088109fd
local CSG = require(script.Dependencies.ConstructiveSolidGeometry)
local GP = require(script.Dependencies.GeometryPrimitives)
local SO = require(script.Dependencies.SmartObject)
local MU = require(script.Dependencies.MathUtils)


local StoneTurtleSellZone = {}

type Parameters = {
	Size: Vector3,
	Attributes: {
		turtleSize: number?,
		shellDetail: number?,
		glowIntensity: number?,
	},
}
local startTime = 0
local timerThread : thread = task.spawn(function()
while true do
	if not script:IsDescendantOf(game) then
		startTime = 0
		return
	end
	if startTime > 0 then
		local elapsed = tick() - startTime
		print("[ProceduralModel] " .. script:GetFullName() .. " rendering... " .. string.format("%.0f", elapsed) .. " seconds")
	end
	task.wait(3)
end
end)
script.Destroying:Connect(function()
	task.cancel(timerThread)
end)

StoneTurtleSellZone.OnGenerate = function(parameters: Parameters, targetContainer: Instance)
	-- Timer setup
	startTime = tick()

	local turtleModel = GP.model("StoneTurtleSellZone", nil)-- Fix orientation of the model
	turtleModel.WorldPivot = CFrame.identity


	-- REQUIRED Smart Dimensions
	local smartWidth = parameters.Size.X
	local smartHeight = parameters.Size.Y
	local smartDepth = parameters.Size.Z

	-- Semantic Attributes
	local turtleSize = parameters.Attributes.turtleSize or 1.0
	local shellDetail = parameters.Attributes.shellDetail or 5
	local glowIntensity = parameters.Attributes.glowIntensity or 1.0 -- We'll use this to adjust color brightness

	-- Scale factors based on smart dimensions
	local scaleX = (smartWidth / 15) * turtleSize
	local scaleY = (smartHeight / 6) * turtleSize
	local scaleZ = (smartDepth / 15) * turtleSize
	local avgScale = (scaleX + scaleY + scaleZ) / 3

	-- Colors
	local c_stone = Color3.fromRGB(120, 125, 130)
	local c_moss = Color3.fromRGB(90, 120, 80)
	local c_sand = Color3.fromRGB(210, 190, 150)
	local c_glow = Color3.fromRGB(math.clamp(200 * glowIntensity, 0, 255), 50, math.clamp(255 * glowIntensity, 0, 255))
	local c_mouthDark = Color3.fromRGB(40, 30, 40)

	-- Materials
	local matStone = "Slate"
	local matSand = "Sand"
	local matGlow = "Neon"

	-- Top Level Groupings
	local sand_base = GP.model("sand_base", turtleModel)
	local turtle_body = GP.model("turtle_body", turtleModel)
	local turtle_shell = GP.model("turtle_shell", turtleModel)
	local turtle_legs = GP.model("turtle_legs", turtleModel)
	local turtle_head = GP.model("turtle_head", turtleModel)
	local glowing_mouth = GP.model("glowing_mouth", turtleModel)

	-- ==========================================
	-- 1. Sand Base
	-- ==========================================
	local baseRadius = 8 * math.max(scaleX, scaleZ)
	local baseY = 0.5 * scaleY
	-- Create a slightly irregular sand mound
	GP.taperedCylinder("SandMoundMain", Vector3.new(0, 0, 0), Vector3.new(0, baseY, 0), baseRadius, baseRadius * 0.7, c_sand, matSand, sand_base)
	-- A few extra sand clumps
	for i = 1, 5 do
	    local angle = (i / 5) * math.pi * 2
	    local cx = math.cos(angle) * (baseRadius * 0.6)
	    local cz = math.sin(angle) * (baseRadius * 0.6)
	    GP.taperedCylinder("SandClump" .. i,
	        Vector3.new(cx, 0, cz),
	        Vector3.new(cx, baseY * 0.8, cz),
	        baseRadius * 0.4, baseRadius * 0.2,
	        c_sand, matSand, sand_base)
	end

	-- ==========================================
	-- 2. Turtle Body (Underbelly)
	-- ==========================================
	local bodyCenter = Vector3.new(0, baseY + 0.5 * scaleY, 0)
	local bodyRadius = 5.5 * avgScale
	GP.cylinder("Belly",
	    Vector3.new(0, baseY, 0),
	    bodyCenter,
	    bodyRadius, c_stone, matStone, turtle_body)

	-- ==========================================
	-- 3. Turtle Shell
	-- ==========================================
	local shellCenter = Vector3.new(0, baseY + 0.3 * scaleY, 0)
	local shellPole = shellCenter + Vector3.new(0, 3.5 * scaleY, 0)
	local shellRadius = 6.0 * avgScale

	-- Base Shell Dome
	GP.hemisphere("ShellBase", shellCenter, shellPole, c_stone, matStone, turtle_shell)

	-- Scutes (Low poly pattern)
	-- We will place regular prisms around the hemisphere
	local scuteLayers = math.clamp(math.floor(shellDetail), 2, 6)
	local scuteThickness = 0.3 * avgScale
	local scuteRadius = shellRadius * 0.4

	-- Top scute (mossy)
	GP.regularPrism("ScuteTop",
	    shellPole - Vector3.new(0, scuteThickness*0.5, 0),
	    shellPole + Vector3.new(0, scuteThickness, 0),
	    scuteRadius, 6, c_moss, matStone, turtle_shell)

	for layer = 1, scuteLayers - 1 do
	    local elevationAngle = (layer / scuteLayers) * (math.pi / 2)
	    local scuteY = shellCenter.Y + math.sin(elevationAngle) * shellRadius
	    local ringRadius = math.cos(elevationAngle) * shellRadius
	    local numScutes = math.floor(ringRadius / scuteRadius * 2.5)

	    for i = 1, numScutes do
	        local angle = (i / numScutes) * math.pi * 2
	        local cx = math.cos(angle) * ringRadius
	        local cz = math.sin(angle) * ringRadius
	        local pos = Vector3.new(cx, scuteY, cz)

	        local normal = (pos - shellCenter).Unit
	        local p1 = pos
	        local p2 = pos + normal * scuteThickness

	        -- Alternate colors for mossy look
	        local sColor = (i % 2 == 0 or layer % 2 == 1) and c_moss or c_stone

	        GP.regularPrism("Scute_"..layer.."_"..i, p1, p2, scuteRadius * 0.9, 6, sColor, matStone, turtle_shell)
	    end
	end

	-- ==========================================
	-- 4. Turtle Head & Neck
	-- ==========================================
	-- Front is -Z
	local headBaseZ = -bodyRadius * 0.8
	local headY = shellCenter.Y + 1.0 * scaleY
	local snoutZ = headBaseZ - 3.5 * scaleZ
	local headRadius = 1.8 * avgScale

	-- Neck
	GP.taperedCylinder("Neck",
	    Vector3.new(0, headY - 0.5 * scaleY, headBaseZ + 1.0 * scaleZ),
	    Vector3.new(0, headY, headBaseZ),
	    headRadius * 0.9, headRadius,
	    c_stone, matStone, turtle_head)

	-- Upper Head / Cranium
	local craniumCenter = Vector3.new(0, headY + 0.5 * scaleY, headBaseZ - 1.0 * scaleZ)
	GP.sphere("Cranium", craniumCenter, headRadius, c_stone, matStone, turtle_head)

	-- Upper Jaw (Snout)
	local upperJawTip = Vector3.new(0, headY + 0.2 * scaleY, snoutZ)
	GP.taperedCylinder("UpperJaw",
	    craniumCenter,
	    upperJawTip,
	    headRadius * 0.9, headRadius * 0.4,
	    c_moss, matStone, turtle_head)

	-- Lower Jaw (Open)
	local jawDrop = -1.2 * scaleY
	local lowerJawTip = Vector3.new(0, headY + jawDrop, snoutZ + 0.5 * scaleZ)
	local lowerJawBase = Vector3.new(0, headY - 0.5 * scaleY, headBaseZ - 0.5 * scaleZ)
	GP.taperedCylinder("LowerJaw",
	    lowerJawBase,
	    lowerJawTip,
	    headRadius * 0.8, headRadius * 0.3,
	    c_stone, matStone, turtle_head)

	-- Eyes
	local eyeX = headRadius * 0.8
	local eyeY = craniumCenter.Y + 0.2 * scaleY
	local eyeZ = craniumCenter.Z - 0.5 * scaleZ
	GP.sphere("EyeL", Vector3.new(-eyeX, eyeY, eyeZ), 0.3 * avgScale, c_glow, matGlow, turtle_head)
	GP.sphere("EyeR", Vector3.new(eyeX, eyeY, eyeZ), 0.3 * avgScale, c_glow, matGlow, turtle_head)

	-- ==========================================
	-- 5. Glowing Mouth
	-- ==========================================
	-- Place glowing element inside the open mouth
	local mouthCenter = Vector3.new(0, headY - 0.2 * scaleY, headBaseZ - 2.0 * scaleZ)

	-- Dark background throat
	GP.sphere("ThroatDark", mouthCenter + Vector3.new(0, 0, 0.5 * scaleZ), headRadius * 0.6, c_mouthDark, matStone, glowing_mouth)

	-- Bright glowing core
	GP.sphere("GlowCore", mouthCenter, headRadius * 0.45, c_glow, matGlow, glowing_mouth)

	-- ==========================================
	-- 6. Turtle Legs
	-- ==========================================
	local legRadius = 1.4 * avgScale
	local legLength = 3.5 * avgScale

	local function makeFlipper(name, xSign, zSign, isFront)
	    local lModel = GP.model(name, turtle_legs)

	    local attachX = xSign * (bodyRadius * 0.7)
	    local attachZ = zSign * (bodyRadius * 0.7)
	    if isFront then
	        attachZ = attachZ - 1.0 * scaleZ
	    end

	    local startP = Vector3.new(attachX, baseY + 1.0 * scaleY, attachZ)

	    -- Flappers point outward, downward, and slightly forward/backward
	    local endX = attachX + xSign * (legLength * 0.8)
	    local endZ = attachZ + zSign * (legLength * 0.6)
	    local endY = baseY - 0.5 * scaleY -- Buried in sand

	    local endP = Vector3.new(endX, endY, endZ)

	    -- Main flipper arm
	    GP.capsule("Arm", startP, legRadius, endP, legRadius * 0.6, c_stone, matStone, lModel)

	    -- Moss patches on legs
	    GP.sphere("MossPatch1", startP + (endP - startP)*0.3 + Vector3.new(0, legRadius*0.8, 0), legRadius*0.5, c_moss, matStone, lModel)
	    GP.sphere("MossPatch2", startP + (endP - startP)*0.6 + Vector3.new(0, legRadius*0.5, 0), legRadius*0.4, c_moss, matStone, lModel)

	    -- Claws/Toes
	    local toeDir = (endP - startP).Unit
	    local rightDir = Vector3.new(-toeDir.Z, 0, toeDir.X).Unit

	    for i = -1, 1 do
	        local toeOffset = rightDir * (i * legRadius * 0.4)
	        local tStart = endP + toeOffset
	        local tEnd = tStart + toeDir * (1.0 * avgScale) + Vector3.new(0, -0.2 * scaleY, 0)
	        GP.cone("Claw" .. i, tStart, tEnd, legRadius * 0.25, c_stone, matStone, lModel)
	    end
	end

	makeFlipper("FrontLeft", -1, -1, true)  -- Front is -Z
	makeFlipper("FrontRight", 1, -1, true)
	makeFlipper("BackLeft", -1, 1, false)
	makeFlipper("BackRight", 1, 1, false)

	turtleModel.Parent = targetContainer
	-- reposition
	for _, part in targetContainer:GetDescendants() do
		if part:IsA("BasePart") then
			part.CFrame -= Vector3.yAxis * parameters.Size.Y / 2
		end
	end
	for _, model in targetContainer:GetDescendants() do
		if model:IsA("Model") then
			model.WorldPivot -= Vector3.yAxis * parameters.Size.Y / 2
		end
	end

	-- Stop timer when generation completes
	local timeElapsed = tick() - startTime
	startTime = 0
	if timeElapsed > 3 and script:IsDescendantOf(game) then
		print("[ProceduralModel] " .. script:GetFullName() .. " rendering completed")
	end

end

return StoneTurtleSellZone
