--!strict
-- generationId: ff056196-5ea8-4842-b694-e32ac2fa88d5
local CSG = require(script.Dependencies.ConstructiveSolidGeometry)
local GP = require(script.Dependencies.GeometryPrimitives)
local SO = require(script.Dependencies.SmartObject)
local MU = require(script.Dependencies.MathUtils)


local ShipwreckBeachShop = {}

type Parameters = {
	Size: Vector3,
	Attributes: {
		shopSize: number?,
		rodSlotCount: number?,
		canopyColor: Color3?,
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

ShipwreckBeachShop.OnGenerate = function(parameters: Parameters, targetContainer: Instance)
	-- Timer setup
	startTime = tick()

	-- GP, CSG, and SO are automatically imported
	local myModel = GP.model("ShipwreckBeachShop", nil)-- Fix orientation of the model
	myModel.WorldPivot = CFrame.identity


	-- ==========================================
	-- SEMANTIC PARAMETERS
	-- ==========================================
	local smartWidth  = parameters.Size.X
	local smartHeight = parameters.Size.Y
	local smartDepth  = parameters.Size.Z

	local shopSize = parameters.Attributes.shopSize or 1.0
	local rodSlotCount = parameters.Attributes.rodSlotCount or 3
	local canopyColor = parameters.Attributes.canopyColor or Color3.fromRGB(230, 225, 210)

	-- Scale factors based on smart dimensions and overall shop size
	local scaleX = (smartWidth / 14) * shopSize
	local scaleY = (smartHeight / 12) * shopSize
	local scaleZ = (smartDepth / 8) * shopSize

	-- Colors
	local colorWoodBase = Color3.fromRGB(110, 85, 65)
	local colorWoodDark = Color3.fromRGB(80, 60, 45)
	local colorWoodLight = Color3.fromRGB(130, 105, 80)
	local colorWoodGray = Color3.fromRGB(120, 115, 110)
	local colorRust = Color3.fromRGB(100, 45, 30)
	local colorMetal = Color3.fromRGB(120, 120, 130)

	-- Materials
	local matWood = "WoodPlanks"
	local matLog = "Wood"
	local matMetal = "Metal"
	local matFabric = "Fabric"

	-- ==========================================
	-- TOP-LEVEL MODELS (Required Names)
	-- ==========================================
	local shipwreck_base = GP.model("shipwreck_base", myModel)
	local shop_counter = GP.model("shop_counter", myModel)
	local rod_display = GP.model("rod_display", myModel)
	local locked_display = GP.model("locked_display", myModel)
	local sail_canopy = GP.model("sail_canopy", myModel)
	local anchor_pillars = GP.model("anchor_pillars", myModel)

	-- ==========================================
	-- 1. SHIPWRECK BASE
	-- ==========================================
	local baseWidth = 10 * scaleX
	local baseHeight = 7 * scaleY
	local baseZ = 2 * scaleZ

	-- Back structural posts (angled outward)
	local postRadius = 0.3 * scaleX
	local postHeight = baseHeight + 1 * scaleY
	GP.cylinder("LeftPost",
	    Vector3.new(baseWidth/2 - 1*scaleX, 0, baseZ + 0.5*scaleZ),
	    Vector3.new(baseWidth/2 + 0.5*scaleX, postHeight, baseZ + 0.5*scaleZ),
	    postRadius, colorWoodDark, matLog, shipwreck_base)
	GP.cylinder("RightPost",
	    Vector3.new(-baseWidth/2 + 1*scaleX, 0, baseZ + 0.5*scaleZ),
	    Vector3.new(-baseWidth/2 - 0.5*scaleX, postHeight - 0.5*scaleY, baseZ + 0.5*scaleZ),
	    postRadius, colorWoodDark, matLog, shipwreck_base)
	GP.cylinder("CenterPost",
	    Vector3.new(0, 0, baseZ + 0.5*scaleZ),
	    Vector3.new(0, baseHeight, baseZ + 0.5*scaleZ),
	    postRadius, colorWoodDark, matLog, shipwreck_base)

	-- Horizontal Hull Planks
	local numPlanks = 8
	local plankHeight = baseHeight / numPlanks
	for i = 1, numPlanks do
	    local yCenter = (i - 0.5) * plankHeight
	    -- Outward taper
	    local currentWidth = baseWidth - (numPlanks - i) * 0.4 * scaleX
	    local plankColor = (i % 3 == 0) and colorWoodGray or ((i % 2 == 0) and colorWoodLight or colorWoodBase)

	    -- Jitter Z slightly to look messy
	    local zJitter = ((i * 1.7) % 1 - 0.5) * 0.2 * scaleZ

	    -- Break some planks
	    if i == 6 or i == 2 then
	        local gapStart = (i == 6) and 0 or (-2 * scaleX)
	        local gapEnd = gapStart + 2 * scaleX

	        -- Left piece (+X)
	        GP.axisAlignedBlockFromCorners("Plank_"..i.."_L",
	            Vector3.new(currentWidth/2, yCenter - plankHeight/2.2, baseZ - 0.2*scaleZ + zJitter),
	            Vector3.new(gapEnd, yCenter + plankHeight/2.2, baseZ + 0.2*scaleZ + zJitter),
	            plankColor, matWood, shipwreck_base)

	        -- Right piece (-X)
	        GP.axisAlignedBlockFromCorners("Plank_"..i.."_R",
	            Vector3.new(gapStart, yCenter - plankHeight/2.2, baseZ - 0.2*scaleZ + zJitter),
	            Vector3.new(-currentWidth/2, yCenter + plankHeight/2.2, baseZ + 0.2*scaleZ + zJitter),
	            plankColor, matWood, shipwreck_base)
	    else
	        GP.axisAlignedBlockFromCorners("Plank_"..i,
	            Vector3.new(currentWidth/2 + ((i*3.1)%1)*0.5*scaleX, yCenter - plankHeight/2.2, baseZ - 0.2*scaleZ + zJitter),
	            Vector3.new(-currentWidth/2 - ((i*2.4)%1)*0.5*scaleX, yCenter + plankHeight/2.2, baseZ + 0.2*scaleZ + zJitter),
	            plankColor, matWood, shipwreck_base)
	    end

	    -- Add some nail heads (viewer left and right)
	    GP.cylinder("Nail_"..i.."_L",
	        Vector3.new(currentWidth/2 - 0.5*scaleX, yCenter, baseZ - 0.2*scaleZ + zJitter - 0.05),
	        Vector3.new(currentWidth/2 - 0.5*scaleX, yCenter, baseZ - 0.2*scaleZ + zJitter),
	        0.1*scaleX, colorRust, matMetal, shipwreck_base)
	    GP.cylinder("Nail_"..i.."_R",
	        Vector3.new(-currentWidth/2 + 0.5*scaleX, yCenter, baseZ - 0.2*scaleZ + zJitter - 0.05),
	        Vector3.new(-currentWidth/2 + 0.5*scaleX, yCenter, baseZ - 0.2*scaleZ + zJitter),
	        0.1*scaleX, colorRust, matMetal, shipwreck_base)
	end

	-- ==========================================
	-- 2. SHOP COUNTER
	-- ==========================================
	local counterWidth = 7 * scaleX
	local counterHeight = 2.5 * scaleY
	local counterDepth = 2.5 * scaleZ
	local counterZ = -2.5 * scaleZ

	-- Main counter body (angled sides like a chest)
	GP.quadFromFourPoints("CounterFront",
	    Vector3.new(counterWidth/2, counterHeight, counterZ - counterDepth/2),
	    Vector3.new(-counterWidth/2, counterHeight, counterZ - counterDepth/2),
	    Vector3.new(-counterWidth/2 + 0.5*scaleX, 0, counterZ - counterDepth/2 + 0.2*scaleZ),
	    Vector3.new(counterWidth/2 - 0.5*scaleX, 0, counterZ - counterDepth/2 + 0.2*scaleZ),
	    0.2*scaleZ, Vector3.zAxis, colorWoodBase, matWood, shop_counter)

	-- Counter Top
	GP.axisAlignedBlockFromCorners("CounterTop",
	    Vector3.new(counterWidth/2 + 0.2*scaleX, counterHeight, counterZ - counterDepth/2 - 0.2*scaleZ),
	    Vector3.new(-counterWidth/2 - 0.2*scaleX, counterHeight + 0.3*scaleY, counterZ + counterDepth/2 + 0.2*scaleZ),
	    colorWoodLight, matWood, shop_counter)

	-- Counter Planks Details
	for i = 1, 3 do
	    local y = (i - 0.5) * (counterHeight / 3)
	    GP.axisAlignedBlockFromCorners("CounterPlank_"..i,
	        Vector3.new(counterWidth/2 - 0.1*scaleX, y - 0.3*scaleY, counterZ - counterDepth/2 - 0.05*scaleZ),
	        Vector3.new(-counterWidth/2 + 0.1*scaleX, y + 0.3*scaleY, counterZ - counterDepth/2 + 0.05*scaleZ),
	        (i == 2) and colorWoodDark or colorWoodBase, matWood, shop_counter)
	end

	-- Rusty Metal Fittings on Counter Corners
	local fittingW = 0.3 * scaleX
	GP.axisAlignedBlockFromCorners("FittingL",
	    Vector3.new(counterWidth/2 + 0.25*scaleX, counterHeight - 0.1*scaleY, counterZ - counterDepth/2 - 0.25*scaleZ),
	    Vector3.new(counterWidth/2 + 0.25*scaleX - fittingW, counterHeight + 0.35*scaleY, counterZ - counterDepth/2 - 0.25*scaleZ + fittingW),
	    colorRust, matMetal, shop_counter)
	GP.axisAlignedBlockFromCorners("FittingR",
	    Vector3.new(-counterWidth/2 - 0.25*scaleX, counterHeight - 0.1*scaleY, counterZ - counterDepth/2 - 0.25*scaleZ),
	    Vector3.new(-counterWidth/2 - 0.25*scaleX + fittingW, counterHeight + 0.35*scaleY, counterZ - counterDepth/2 - 0.25*scaleZ + fittingW),
	    colorRust, matMetal, shop_counter)


	-- ==========================================
	-- 3. ROD DISPLAY
	-- ==========================================
	local displayW = 5 * scaleX
	local displayH = 1.5 * scaleY
	local displayY = 4.5 * scaleY
	local displayZ = baseZ - 0.4 * scaleZ
	local displayCenterX = 1.0 * scaleX -- Offset slightly left (+X)

	-- Backing Board
	GP.axisAlignedBlockFromCorners("RodBoard",
	    Vector3.new(displayCenterX + displayW/2, displayY - displayH/2, displayZ),
	    Vector3.new(displayCenterX - displayW/2, displayY + displayH/2, displayZ + 0.2*scaleZ),
	    colorWoodLight, matWood, rod_display)

	-- Hooks and Rods
	local slotSpacing = displayW / (rodSlotCount + 1)
	for i = 1, rodSlotCount do
	    local slotX = displayCenterX + displayW/2 - i * slotSpacing

	    -- Hook (Mini Anchor Shape)
	    local hookZ = displayZ - 0.1*scaleZ
	    local hookY = displayY
	    -- Hook Stem
	    GP.cylinder("HookStem_"..i,
	        Vector3.new(slotX, hookY + 0.2*scaleY, hookZ),
	        Vector3.new(slotX, hookY - 0.3*scaleY, hookZ),
	        0.05*scaleX, colorRust, matMetal, rod_display)
	    -- Hook curve
	    GP.cylinder("HookCurve_"..i,
	        Vector3.new(slotX - 0.15*scaleX, hookY - 0.1*scaleY, hookZ),
	        Vector3.new(slotX + 0.15*scaleX, hookY - 0.1*scaleY, hookZ),
	        0.04*scaleX, colorRust, matMetal, rod_display)

	    -- Fishing Rod (Hanging on first two slots)
	    if i <= 2 then
	        local rodLen = 4 * scaleY + (i * 0.5 * scaleY)
	        local rodYTop = hookY + 0.5 * scaleY
	        local rodYBot = rodYTop - rodLen
	        local rodZ = hookZ - 0.1*scaleZ

	        -- Main pole
	        GP.cylinder("Rod_"..i,
	            Vector3.new(slotX, rodYTop, rodZ),
	            Vector3.new(slotX, rodYBot, rodZ),
	            0.06*scaleX, colorWoodDark, matWood, rod_display)
	        -- Handle
	        GP.cylinder("RodHandle_"..i,
	            Vector3.new(slotX, rodYBot - 2e-3, rodZ),
	            Vector3.new(slotX, rodYBot + 1*scaleY, rodZ),
	            0.09*scaleX, colorWoodBase, matWood, rod_display) -- zf-prevention: vector3_component
	        -- Reel
	        GP.cylinder("RodReel_"..i,
	            Vector3.new(slotX - 0.1*scaleX, rodYBot + 1.2*scaleY, rodZ),
	            Vector3.new(slotX + 0.1*scaleX, rodYBot + 1.2*scaleY, rodZ),
	            0.15*scaleX, colorMetal, matMetal, rod_display)
	    end
	end

	-- ==========================================
	-- 4. LOCKED DISPLAY
	-- ==========================================
	local lockCenterX = -2.5 * scaleX -- On the viewer's right (-X)
	local lockY = 4.0 * scaleY
	local lockZ = baseZ - 0.3 * scaleZ

	-- Vertical Planks
	GP.axisAlignedBlockFromCorners("LockPlank1",
	    Vector3.new(lockCenterX + 0.8*scaleX, lockY - 1.5*scaleY, lockZ),
	    Vector3.new(lockCenterX - 0.2*scaleX, lockY + 2.0*scaleY, lockZ + 0.2*scaleZ),
	    colorWoodGray, matWood, locked_display)
	GP.axisAlignedBlockFromCorners("LockPlank2",
	    Vector3.new(lockCenterX - 0.3*scaleX, lockY - 2.0*scaleY, lockZ - 0.05*scaleZ),
	    Vector3.new(lockCenterX - 1.0*scaleX, lockY + 1.5*scaleY, lockZ + 0.15*scaleZ),
	    colorWoodBase, matWood, locked_display)

	-- Chains (Using small intersecting tubes to simulate links)
	local chainZ = lockZ - 0.1*scaleZ
	local cTopL = Vector3.new(lockCenterX + 1.0*scaleX, lockY + 1.0*scaleY, chainZ)
	local cBotR = Vector3.new(lockCenterX - 1.2*scaleX, lockY - 0.5*scaleY, chainZ)
	local cTopR = Vector3.new(lockCenterX - 1.2*scaleX, lockY + 1.0*scaleY, chainZ)
	local cBotL = Vector3.new(lockCenterX + 1.0*scaleX, lockY - 0.5*scaleY, chainZ)

	GP.strutFromTwoPoints("Chain1", cTopL, cBotR, 0.1*scaleX, 0.1*scaleX, colorRust, matMetal, locked_display)
	GP.strutFromTwoPoints("Chain2", cTopR, cBotL, 0.1*scaleX, 0.1*scaleX, colorRust, matMetal, locked_display)

	-- Padlock
	local padW = 0.6 * scaleX
	local padH = 0.5 * scaleY
	local padThick = 0.2 * scaleZ
	GP.axisAlignedBlockFromCorners("PadlockBody",
	    Vector3.new(lockCenterX + padW/2, lockY - 0.2*scaleY, chainZ - padThick),
	    Vector3.new(lockCenterX - padW/2, lockY - 0.2*scaleY - padH, chainZ),
	    colorRust, matMetal, locked_display)
	-- Keyhole
	GP.cylinder("KeyholeTop",
	    Vector3.new(lockCenterX, lockY - 0.2*scaleY - padH/2 + 0.1*scaleY, (chainZ - padThick - 0.01) - 3e-4),
	    Vector3.new(lockCenterX, lockY - 0.2*scaleY - padH/2 + 0.1*scaleY, chainZ - padThick),
	    0.08*scaleX, Color3.new(0,0,0), matMetal, locked_display) -- zf-prevention: vector3_component
	GP.axisAlignedBlockFromCorners("KeyholeBot",
	    Vector3.new(lockCenterX + 0.04*scaleX, lockY - 0.2*scaleY - padH/2 + 0.1*scaleY, chainZ - padThick - 0.01),
	    Vector3.new(lockCenterX - 0.04*scaleX, lockY - 0.2*scaleY - padH/2 - 0.15*scaleY, chainZ - padThick),
	    Color3.new(0,0,0), matMetal, locked_display)
	-- Padlock Shackle (U-shape)
	GP.hollowCylinder("PadlockShackle",
	    Vector3.new(lockCenterX, lockY - 0.2*scaleY, chainZ - padThick/2),
	    Vector3.new(lockCenterX, lockY + 0.1*scaleY, chainZ - padThick/2),
	    padW/2 - 0.05*scaleX, 0.1*scaleX, colorMetal, matMetal, locked_display)


	-- ==========================================
	-- 5. SAIL CANOPY
	-- ==========================================
	local mastX = baseWidth/2 - 0.5*scaleX
	local mastZ = baseZ + 0.5*scaleZ
	local mastTopY = baseHeight + 4 * scaleY

	-- Mast Pole
	GP.cylinder("CanopyMast",
	    Vector3.new(mastX, 0, mastZ),
	    Vector3.new(mastX - 1*scaleX, mastTopY, mastZ),
	    0.2*scaleX, colorWoodDark, matLog, sail_canopy)

	-- Tie down points
	local sailP1 = Vector3.new(mastX - 0.8*scaleX, mastTopY - 0.5*scaleY, mastZ) -- Top Left (+X)
	local sailP2 = Vector3.new(-baseWidth/2 + 1*scaleX, baseHeight + 0.5*scaleY, baseZ + 0.5*scaleZ) -- Right Back (-X)
	local sailP3 = Vector3.new(-1*scaleX, baseHeight + 1.5*scaleY, baseZ - 4*scaleZ) -- Front Middle

	-- Sail
	GP.triangularPrismFromThreePoints("SailFabric",
	    sailP1, sailP2, sailP3, 0.1*scaleY, Vector3.new(0, 1, 0), canopyColor, matFabric, sail_canopy)

	-- Ropes
	GP.strutFromTwoPoints("Rope1", sailP1, sailP3, 0.05*scaleX, 0.05*scaleX, colorWoodBase, matFabric, sail_canopy)
	GP.strutFromTwoPoints("Rope2", sailP2, sailP3, 0.05*scaleX, 0.05*scaleX, colorWoodBase, matFabric, sail_canopy)
	GP.strutFromTwoPoints("Rope3", sailP1, sailP2, 0.05*scaleX, 0.05*scaleX, colorWoodBase, matFabric, sail_canopy)

	-- Patches
	local patchP1 = MU.lerpVector3(sailP1, sailP3, 0.3)
	local patchP2 = patchP1 + Vector3.new(-0.8*scaleX, -0.2*scaleY, 0.5*scaleZ)
	local patchP3 = patchP1 + Vector3.new(0.2*scaleX, -0.8*scaleY, 0.5*scaleZ)
	GP.triangularPrismFromThreePoints("SailPatch",
	    patchP1, patchP2, patchP3, 0.15*scaleY, Vector3.new(0, 1, 0), colorWoodLight, matFabric, sail_canopy)


	-- ==========================================
	-- 6. ANCHOR PILLARS
	-- ==========================================
	local function buildAnchor(name, parent, xPos, zPos, scaleMultiplier, rotTilt)
	    local aModel = GP.model(name, parent)
	    local aScale = 1.2 * scaleMultiplier

	    local shankYTop = 4 * aScale
	    local shankYBot = 0.5 * aScale
	    local shankRadius = 0.2 * aScale

	    -- Lean anchor slightly
	    local topPos = Vector3.new(xPos + rotTilt*1.5*aScale, shankYTop, zPos + 0.5*aScale)
	    local botPos = Vector3.new(xPos, shankYBot, zPos)

	    -- Shank
	    GP.cylinder("Shank", botPos, topPos, shankRadius, colorRust, matMetal, aModel)

	    -- Ring (Top)
	    local ringCenter = topPos + Vector3.new(rotTilt*0.4*aScale, 0.4*aScale, 0)
	    GP.hollowCylinder("Ring",
	        ringCenter + Vector3.new(0, 0, -0.1*aScale),
	        ringCenter + Vector3.new(0, 0, 0.1*aScale),
	        0.5*aScale, 0.15*aScale, colorRust, matMetal, aModel)

	    -- Stock (Crossbar near top)
	    local stockY = topPos - Vector3.new(rotTilt*0.5*aScale, 0.5*aScale, 0)
	    GP.cylinder("Stock",
	        stockY + Vector3.new(0, 0, -1.5*aScale),
	        stockY + Vector3.new(0, 0, 1.5*aScale),
	        0.15*aScale, colorRust, matMetal, aModel)

	    -- Crown/Arms (Curve at bottom)
	    local armW = 1.5 * aScale
	    local armRaise = 1.2 * aScale
	    GP.strutFromTwoPoints("ArmL", botPos, Vector3.new(xPos + armW, shankYBot + armRaise, zPos), shankRadius*1.5, shankRadius*1.5, colorRust, matMetal, aModel)
	    GP.strutFromTwoPoints("ArmR", botPos, Vector3.new(xPos - armW, shankYBot + armRaise, zPos), shankRadius*1.5, shankRadius*1.5, colorRust, matMetal, aModel)

	    -- Flukes (Triangles at ends of arms)
	    GP.triangularPrismFromThreePoints("FlukeL",
	        Vector3.new(xPos + armW + 0.5*aScale, shankYBot + armRaise + 0.5*aScale, zPos),
	        Vector3.new(xPos + armW - 0.5*aScale, shankYBot + armRaise - 0.2*aScale, zPos),
	        Vector3.new(xPos + armW - 0.2*aScale, shankYBot + armRaise + 0.8*aScale, zPos),
	        0.2*aScale, nil, colorRust, matMetal, aModel)

	    GP.triangularPrismFromThreePoints("FlukeR",
	        Vector3.new(xPos - armW - 0.5*aScale, shankYBot + armRaise + 0.5*aScale, zPos),
	        Vector3.new(xPos - armW + 0.5*aScale, shankYBot + armRaise - 0.2*aScale, zPos),
	        Vector3.new(xPos - armW + 0.2*aScale, shankYBot + armRaise + 0.8*aScale, zPos),
	        0.2*aScale, nil, colorRust, matMetal, aModel)
	end

	-- Left Anchor (+X)
	buildAnchor("AnchorLeft", anchor_pillars, baseWidth/2 + 2*scaleX, baseZ - 1*scaleZ, scaleY, 1)

	-- Right Anchor (-X)
	buildAnchor("AnchorRight", anchor_pillars, -baseWidth/2 - 2*scaleX, baseZ - 0.5*scaleZ, scaleY * 0.9, -1)

	myModel.Parent = targetContainer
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

return ShipwreckBeachShop
