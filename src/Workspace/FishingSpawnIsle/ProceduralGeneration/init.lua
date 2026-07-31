--!strict
-- generationId: b8c80f26-cf89-41be-a64b-a70840845871
local CSG = require(script.Dependencies.ConstructiveSolidGeometry)
local GP = require(script.Dependencies.GeometryPrimitives)
local SO = require(script.Dependencies.SmartObject)
local MU = require(script.Dependencies.MathUtils)


local FishingSpawnIsle = {}

type Parameters = {
	Size: Vector3,
	Attributes: {
		islandSize: number?,
		cliffHeight: number?,
		pierLength: number?,
		treeCount: number?,
		vegetationDensity: number?,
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

FishingSpawnIsle.OnGenerate = function(parameters: Parameters, targetContainer: Instance)
	-- Timer setup
	startTime = tick()

	local topModel = GP.model("FishingSpawnIsle", nil)-- Fix orientation of the model
	topModel.WorldPivot = CFrame.identity


	-- == Attributes ==
	local smartWidth = parameters.Size.X
	local smartHeight = parameters.Size.Y
	local smartDepth = parameters.Size.Z

	local islandSize = parameters.Attributes.islandSize or 35
	local cliffHeight = parameters.Attributes.cliffHeight or 18
	local pierLength = parameters.Attributes.pierLength or 15
	local treeCount = parameters.Attributes.treeCount or 3
	local vegetationDensity = parameters.Attributes.vegetationDensity or 15

	-- Colors
	local colSand = Color3.fromRGB(245, 230, 180)
	local colGrass = Color3.fromRGB(130, 200, 80)
	local colRock = Color3.fromRGB(120, 115, 120)
	local colWood = Color3.fromRGB(130, 85, 55)
	local colTrunk = Color3.fromRGB(110, 70, 40)
	local colLeaf = Color3.fromRGB(80, 180, 60)

	local material = "SmoothPlastic"

	-- == Top Level Models ==
	local island_base = GP.model("island_base", topModel)
	local sand_beach = GP.model("sand_beach", topModel)
	local cliffs = GP.model("cliffs", topModel)
	local pier = GP.model("pier", topModel)
	local dock_platform = GP.model("dock_platform", topModel)
	local palm_trees = GP.model("palm_trees", topModel)
	local vegetation = GP.model("vegetation", topModel)
	local rocks = GP.model("rocks", topModel)

	-- == Island & Beach ==
	local beachRadius = islandSize / 2
	local grassRadius = beachRadius * 0.75
	local beachHeight = 1.5
	local grassHeight = 2.5

	-- Sand Beach
	GP.regularPrism("SandPoly",
	    Vector3.new(0, 0, 0),
	    Vector3.new(0, beachHeight, 0),
	    beachRadius, 14, colSand, material, sand_beach)

	-- Island Base (Grass)
	GP.regularPrism("GrassPoly",
	    Vector3.new(0, beachHeight - 0.1, 0),
	    Vector3.new(0, grassHeight, 0),
	    grassRadius, 12, colGrass, material, island_base)


	-- == Cliffs ==
	-- Cliffs distributed around the island for varied terrain
	local cliffBases = {
	    {offset = Vector3.new(grassRadius * 0.5, 0, grassRadius * 0.3), r = 7, h = cliffHeight * 1.0},
	    {offset = Vector3.new(-grassRadius * 0.4, 0, grassRadius * 0.5), r = 6, h = cliffHeight * 0.75},
	    {offset = Vector3.new(-grassRadius * 0.6, 0, -grassRadius * 0.3), r = 5, h = cliffHeight * 0.55},
	    {offset = Vector3.new(grassRadius * 0.3, 0, -grassRadius * 0.5), r = 6, h = cliffHeight * 0.85},
	    {offset = Vector3.new(grassRadius * 0.7, 0, -grassRadius * 0.1), r = 4, h = cliffHeight * 0.45},
	    {offset = Vector3.new(-grassRadius * 0.2, 0, -grassRadius * 0.6), r = 5, h = cliffHeight * 0.65},
	}

	for i, cl in ipairs(cliffBases) do
	    local basePos = Vector3.new(cl.offset.X, grassHeight, cl.offset.Z)
	    local topPos = basePos + Vector3.new(0, cl.h, 0)
	    -- Tapered cylinder with low sides gives a jagged rocky look
	    GP.regularPrism("CliffMain_"..i, basePos, topPos, cl.r, 6, colRock, material, cliffs)

	    -- Add a pointed top
	    local apex = topPos + Vector3.new(math.sin(i), cl.r, math.cos(i))
	    local p1 = topPos + Vector3.new(cl.r, 0, cl.r)
	    local p2 = topPos + Vector3.new(-cl.r, 0, -cl.r)
	    -- Just use a small pyramid to cap it
	    GP.pyramid("CliffTop_"..i,
	        topPos + Vector3.new(-cl.r, 0, -cl.r),
	        topPos + Vector3.new(cl.r, 0, cl.r),
	        apex, colRock, material, cliffs)
	end

	-- == Piers & Dock Platforms ==
	-- Four piers extending outwards in cardinal directions
	local pierWidth = 4
	local pierThickness = 0.4
	local pierHeight = beachHeight + 1
	local pierSupportSpacing = 4

	local function buildPier(namePrefix, startPos, dir)
	    local endPos = startPos + dir * pierLength

	    -- Pier walkboard
	    local right = dir:Cross(Vector3.yAxis).Unit
	    local p1 = startPos - right * (pierWidth/2)
	    local p2 = startPos + right * (pierWidth/2)
	    local p3 = endPos + right * (pierWidth/2)
	    local p4 = endPos - right * (pierWidth/2)

	    GP.quadFromFourPoints(namePrefix.."_Board", p1, p2, p3, p4, pierThickness, Vector3.yAxis, colWood, material, pier)

	    -- Supports
	    local supportCount = math.floor(pierLength / pierSupportSpacing)
	    for i = 0, supportCount do
	        local t = i / supportCount
	        local posAlong = MU.lerpVector3(startPos, endPos, t)

	        local sL = posAlong - right * (pierWidth/2 - 0.3)
	        local sR = posAlong + right * (pierWidth/2 - 0.3)

	        GP.regularPrism(namePrefix.."_SupL_"..i, sL - Vector3.new(0, 3, 0), sL + Vector3.new(0, 0.5, 0), 0.3, 4, colWood, material, pier)
	        GP.regularPrism(namePrefix.."_SupR_"..i, sR - Vector3.new(0, 3, 0), sR + Vector3.new(0, 0.5, 0), 0.3, 4, colWood, material, pier)
	    end

	    -- Dock Platform at the end (larger for multiple players)
	    local platLength = 8
	    local platWidth = 8
	    local platCenter = endPos + dir * (platLength/2)

	    local d1 = platCenter - right * (platWidth/2) - dir * (platLength/2)
	    local d2 = platCenter + right * (platWidth/2) - dir * (platLength/2)
	    local d3 = platCenter + right * (platWidth/2) + dir * (platLength/2)
	    local d4 = platCenter - right * (platWidth/2) + dir * (platLength/2)

	    GP.quadFromFourPoints(namePrefix.."_Plat", d1, d2, d3, d4, pierThickness, Vector3.yAxis, colWood, material, dock_platform)

	    -- Platform Supports (4 corners)
	    local corners = {
	        platCenter + right * (platWidth/2 - 0.4) + dir * (platLength/2 - 0.4),
	        platCenter - right * (platWidth/2 - 0.4) + dir * (platLength/2 - 0.4),
	        platCenter + right * (platWidth/2 - 0.4) - dir * (platLength/2 - 0.4),
	        platCenter - right * (platWidth/2 - 0.4) - dir * (platLength/2 - 0.4)
	    }
	    for i, c in ipairs(corners) do
	        GP.regularPrism(namePrefix.."_PlatSup_"..i, c - Vector3.new(0, 3, 0), c + Vector3.new(0, 0.5, 0), 0.3, 4, colWood, material, dock_platform)
	    end
	end

	-- Four piers: North, South, East, West
	buildPier("PierN", Vector3.new(0, pierHeight, -beachRadius * 0.85), Vector3.new(0, 0, -1))
	buildPier("PierS", Vector3.new(0, pierHeight, beachRadius * 0.85), Vector3.new(0, 0, 1))
	buildPier("PierE", Vector3.new(beachRadius * 0.85, pierHeight, 0), Vector3.new(1, 0, 0))
	buildPier("PierW", Vector3.new(-beachRadius * 0.85, pierHeight, 0), Vector3.new(-1, 0, 0))


	-- == Palm Trees ==
	-- Function to make a stylized palm tree
	local function makePalmTree(idx, basePos, height, curveDir)
	    local p0 = basePos
	    local p1 = p0 + Vector3.new(0, height * 0.4, 0)
	    local p2 = p0 + curveDir * (height * 0.2) + Vector3.new(0, height * 0.8, 0)
	    local p3 = p0 + curveDir * (height * 0.4) + Vector3.new(0, height, 0)

	    -- Trunk
	    local pts = MU.sampleBezierPoints(p0, p1, p2, p3, 5)
	    for i = 1, #pts - 1 do
	        local r1 = MU.lerp(0.6, 0.3, (i-1)/5)
	        local r2 = MU.lerp(0.6, 0.3, i/5)
	        GP.taperedCylinder("Trunk_"..idx.."_"..i, pts[i], pts[i+1], r1, r2, colTrunk, material, palm_trees)
	    end

	    -- Fronds
	    local topPos = pts[#pts]
	    local frondCount = 6
	    for i = 1, frondCount do
	        local angle = (i / frondCount) * math.pi * 2
	        local fDir = Vector3.new(math.cos(angle), 0.5, math.sin(angle)).Unit
	        local fEnd = topPos + fDir * 4

	        -- Simple low poly frond as a tapered cylinder or prism
	        local fMid = topPos + fDir * 2 + Vector3.new(0, 1, 0)

	        GP.taperedCylinder("Frond_"..idx.."_A"..i, topPos, fMid, 0.1, 0.6, colLeaf, material, palm_trees)
	        GP.taperedCylinder("Frond_"..idx.."_B"..i, fMid, fEnd, 0.6, 0.05, colLeaf, material, palm_trees)
	    end
	end

	-- Generate tree positions dynamically in a spiral pattern
	local goldenAngle = 2.39996
	for i = 1, treeCount do
	    local r = math.sqrt(i / treeCount) * grassRadius * 0.7
	    local theta = i * goldenAngle
	    local x = math.cos(theta) * r
	    local z = math.sin(theta) * r
	    local h = 10 + (i % 5) * 2
	    local dir = Vector3.new(math.cos(theta + 1), 0, math.sin(theta + 1)).Unit
	    makePalmTree(i, Vector3.new(x, grassHeight, z), h, dir)
	end


	-- == Vegetation ==
	local vegColors = {
	    Color3.fromRGB(100, 190, 70),  -- Light Green
	    Color3.fromRGB(60, 150, 50),   -- Dark Green
	    Color3.fromRGB(200, 50, 100),  -- Pink Flower
	    Color3.fromRGB(50, 100, 200)   -- Blue Flower
	}

	for i = 1, vegetationDensity do
	    local r = (i / vegetationDensity) * grassRadius * 0.8
	    local theta = i * 2.4 -- Golden angle roughly

	    local x = math.cos(theta) * r
	    local z = math.sin(theta) * r
	    local pos = Vector3.new(x, grassHeight, z)

	    local cType = i % 4
	    local vColor = vegColors[cType + 1]

	    if cType < 2 then
	        -- Bush (low poly sphere/prism)
	        local bSize = 0.8 + (i % 3) * 0.4
	        GP.regularPrism("Bush_"..i, pos, pos + Vector3.new(0, bSize, 0), bSize, 6, vColor, material, vegetation)
	    else
	        -- Flower/Plant
	        GP.cone("Plant_"..i, pos, pos + Vector3.new(0, 1.5, 0), 0.5, vColor, material, vegetation)
	    end
	end

	-- == Rocks ==
	local rockCount = 16
	for i = 1, rockCount do
	    local r = beachRadius * (0.8 + (i % 3) * 0.05)
	    local theta = i * (math.pi * 2 / rockCount) + 0.3

	    -- Keep away from piers roughly
	    if math.abs(math.cos(theta)) < 0.85 and math.abs(math.sin(theta)) < 0.85 then
	        local x = math.cos(theta) * r
	        local z = math.sin(theta) * r
	        local pos = Vector3.new(x, beachHeight + 0.2, z)

	        local size = 1 + (i % 4) * 0.5
	        GP.regularPrism("SmallRock_"..i, pos, pos + Vector3.new(0, size, 0), size, 5, colRock, material, rocks)
	    end
	end

	topModel.Parent = targetContainer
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

return FishingSpawnIsle
