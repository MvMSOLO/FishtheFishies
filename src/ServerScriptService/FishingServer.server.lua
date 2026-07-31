-- FishingServer Script (Complete v2 - Production Ready)
-- Server-side fishing system: data management, fish catching, selling, rod shop
-- Integrates with FishingUI_Complete_System (client-side UI module)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

-- ============================================
-- MODULE REQUIRES
-- ============================================

local FishData = require(ReplicatedStorage:WaitForChild("FishData"))
local RodData = require(ReplicatedStorage:WaitForChild("RodData"))
local PlayerDataManager = require(ServerScriptService:WaitForChild("PlayerDataManager"))

-- ============================================
-- REMOTE EVENTS / FUNCTIONS (Auto-created if missing)
-- ============================================

local remotes = ReplicatedStorage:FindFirstChild("FishingRemotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "FishingRemotes"
	remotes.Parent = ReplicatedStorage
	warn("[FishingServer] 'FishingRemotes' papkasi yaratildi.")
end

local function getOrCreateRemote(name, className)
	className = className or "RemoteEvent"
	local existing = remotes:FindFirstChild(name)
	if not existing then
		existing = Instance.new(className)
		existing.Name = name
		existing.Parent = remotes
		print("[FishingServer] Created missing remote: " .. name .. " (" .. className .. ")")
	end
	return existing
end

local CastRod           = getOrCreateRemote("CastRod", "RemoteEvent")
local StartMinigame     = getOrCreateRemote("StartMinigame", "RemoteEvent")
local MinigameResult    = getOrCreateRemote("MinigameResult", "RemoteEvent")
local SellFish          = getOrCreateRemote("SellFish", "RemoteEvent")
local BuyRod            = getOrCreateRemote("BuyRod", "RemoteEvent")
local EquipRod          = getOrCreateRemote("EquipRod", "RemoteEvent")
local SyncData          = getOrCreateRemote("SyncData", "RemoteEvent")
local GetPlayerData     = getOrCreateRemote("GetPlayerData", "RemoteFunction")
local NotifyClient      = getOrCreateRemote("NotifyClient", "RemoteEvent")
local GetFishDexData    = getOrCreateRemote("GetFishDexData", "RemoteFunction")
local GetShopData       = getOrCreateRemote("GetShopData", "RemoteFunction")
local GetInventoryData  = getOrCreateRemote("GetInventoryData", "RemoteFunction")
local GetLeaderboardData = getOrCreateRemote("GetLeaderboardData", "RemoteFunction")
local OpenFishDex       = getOrCreateRemote("OpenFishDex", "RemoteEvent")
local OpenShop          = getOrCreateRemote("OpenShop", "RemoteEvent")
local OpenInventory     = getOrCreateRemote("OpenInventory", "RemoteEvent")
local OpenSettings      = getOrCreateRemote("OpenSettings", "RemoteEvent")

-- ============================================
-- SECURITY CONFIGURATION
-- ============================================

local SECURITY = {
	-- Cooldown durations (seconds)
	COOLDOWNS = {
		CastRod = 1.5,
		SellFish = 2.0,
		BuyRod = 1.0,
		EquipRod = 0.5,
		MinigameResult = 0.5,
	},
	-- Maximum fish weight sanity check
	MAX_FISH_WEIGHT = 500,
	-- Maximum fish value sanity check
	MAX_FISH_VALUE = 100000,
	-- Sell zone max distance
	SELL_DISTANCE = 40,
	-- Shop zone max distance
	SHOP_DISTANCE = 40,
	-- Water detection
	WATER_MAX_HEIGHT = 35,
	WATER_MAX_DISTANCE = 1050,
	-- Minigame duration bounds
	MIN_DURATION = 3,
	MAX_DURATION = 25,
}

-- ============================================
-- STATE TRACKING
-- ============================================

local fishingPlayers = {}
local cooldowns = {}
local actionCounts = {} -- For rate limiting tracking

-- ============================================
-- UTILITY / SECURITY FUNCTIONS
-- ============================================

local function isOnCooldown(player, action)
	local uid = player.UserId
	if not cooldowns[uid] then
		cooldowns[uid] = {}
	end
	local lastTime = cooldowns[uid][action]
	if not lastTime then return false end
	local cooldownDuration = SECURITY.COOLDOWNS[action] or 1.0
	return (tick() - lastTime) < cooldownDuration
end

local function setCooldown(player, action)
	local uid = player.UserId
	if not cooldowns[uid] then
		cooldowns[uid] = {}
	end
	cooldowns[uid][action] = tick()
end

local function clearPlayerCooldowns(player)
	cooldowns[player.UserId] = nil
	actionCounts[player.UserId] = nil
end

local function isPlayerAlive(player)
	if not player or not player.Parent then return false end
	local character = player.Character
	if not character then return false end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.Health > 0
end

local function isNearWater(character)
	if not character then return false end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end

	local pos = hrp.Position
	if pos.Y > SECURITY.WATER_MAX_HEIGHT then return false end

	-- Look for Ocean
	local ocean = workspace:FindFirstChild("Ocean")
	if ocean then
		local dist = (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(ocean.Position.X, 0, ocean.Position.Z)).Magnitude
		return dist < SECURITY.WATER_MAX_DISTANCE
	end

	-- Look for any water-like parts
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("BasePart") then
			local nameLower = obj.Name:lower()
			if nameLower:find("water") or nameLower:find("ocean") or nameLower:find("lake") or nameLower:find("sea") then
				local dist = (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(obj.Position.X, 0, obj.Position.Z)).Magnitude
				if dist < (math.max(obj.Size.X, obj.Size.Z) / 2 + 100) then
					return true
				end
			end
		end
	end

	-- PRODUCTION: Return false if no water found
	-- For testing only, you can uncomment the line below:
	-- return true
	return false
end

local function validateString(value, maxLength)
	if typeof(value) ~= "string" then return false end
	if #value == 0 then return false end
	if maxLength and #value > maxLength then return false end
	-- Prevent injection-like characters
	if value:find("[%z%c]") then return false end
	return true
end

local function validateNumber(value, min, max)
	if typeof(value) ~= "number" then return false end
	if value ~= value then return false end -- NaN check
	if min and value < min then return false end
	if max and value > max then return false end
	return true
end

local function validateBoolean(value)
	return typeof(value) == "boolean"
end

-- ============================================
-- SYNC & DATA HELPERS
-- ============================================

local function syncData(player)
	local data = PlayerDataManager.getData(player)
	if data then
		local success, err = pcall(function()
			SyncData:FireClient(player, {
				coins = data.coins or 0,
				inventory = data.inventory or {},
				equippedRod = data.equippedRod or "StarterRod",
				ownedRods = data.ownedRods or {"StarterRod"},
				stats = data.stats or {
					totalCaught = 0,
					bestFish = nil,
					totalValue = 0,
				},
			})
		end)
		if not success then
			warn("[FishingServer] SyncData failed for " .. tostring(player) .. ": " .. tostring(err))
		end
	end
end

local function notify(player, title, message, color, duration)
	if not player or not player.Parent then return end
	local success, err = pcall(function()
		NotifyClient:FireClient(player, {
			title = title or "",
			message = message or "",
			color = color or Color3.fromRGB(255, 255, 255),
			duration = duration or 3,
		})
	end)
	if not success then
		warn("[FishingServer] NotifyClient failed for " .. tostring(player) .. ": " .. tostring(err))
	end
end

-- ============================================
-- EXCLAMATION MARK INDICATOR
-- ============================================

local function showExclamation(player, rarity, fishName, weight)
	local character = player.Character
	if not character then return end
	local head = character:FindFirstChild("Head")
	if not head then return end

	-- Remove existing
	local existing = head:FindFirstChild("FishExclamation")
	if existing then existing:Destroy() end

	local exclaimColor
	if FishData.getExclaimColor then
		exclaimColor = FishData.getExclaimColor(rarity)
	else
		exclaimColor = Color3.fromRGB(255, 255, 255)
	end

	local isSecret = rarity == "Secret"
	local isLegendary = rarity == "Legendary" or rarity == "Mythic"

	local bbGui = Instance.new("BillboardGui")
	bbGui.Name = "FishExclamation"
	bbGui.Size = UDim2.new(0, 120, 0, 70)
	bbGui.StudsOffset = Vector3.new(0, 2, 0)
	bbGui.AlwaysOnTop = true
	bbGui.Parent = head

	local exclaimLabel = Instance.new("TextLabel")
	exclaimLabel.Size = UDim2.new(1, 0, 0, 45)
	exclaimLabel.BackgroundTransparency = 1
	exclaimLabel.Text = "!"
	exclaimLabel.TextColor3 = exclaimColor
	exclaimLabel.TextSize = 52
	exclaimLabel.Font = Enum.Font.GothamBlack
	exclaimLabel.Parent = bbGui

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(0, 0, 0)
	stroke.Thickness = isSecret and 4 or 3
	stroke.Parent = exclaimLabel

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, 0, 0, 22)
	nameLabel.Position = UDim2.new(0, 0, 0, 45)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = tostring(fishName)
	nameLabel.TextColor3 = exclaimColor
	nameLabel.TextSize = 14
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.Parent = bbGui

	local nameStroke = Instance.new("UIStroke")
	nameStroke.Color = Color3.fromRGB(0, 0, 0)
	nameStroke.Thickness = 2
	nameStroke.Parent = nameLabel

	local weightLabel = Instance.new("TextLabel")
	weightLabel.Size = UDim2.new(1, 0, 0, 16)
	weightLabel.Position = UDim2.new(0, 0, 0, 67)
	weightLabel.BackgroundTransparency = 1
	weightLabel.Text = string.format("%.2f kg", weight)
	weightLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
	weightLabel.TextSize = 12
	weightLabel.Font = Enum.Font.Gotham
	weightLabel.Parent = bbGui

	-- Pop-in animation
	bbGui.StudsOffset = Vector3.new(0, 1, 0)
	TweenService:Create(bbGui, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{StudsOffset = Vector3.new(0, 4, 0)}):Play()

	-- Pulse effect for legendary+
	if isLegendary or isSecret then
		task.spawn(function()
			local startTime = tick()
			while bbGui and bbGui.Parent do
				local elapsed = tick() - startTime
				if elapsed > 2.5 then break end
				local pulse = 0.8 + 0.2 * math.sin(elapsed * 8)
				exclaimLabel.TextSize = 52 * pulse
				RunService.Heartbeat:Wait()
			end
		end)
	end

	-- Fade out and destroy
	task.delay(3, function()
		if not bbGui or not bbGui.Parent then return end
		TweenService:Create(bbGui, TweenInfo.new(0.5), {StudsOffset = Vector3.new(0, 6, 0)}):Play()
		TweenService:Create(exclaimLabel, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
		TweenService:Create(nameLabel, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
		TweenService:Create(weightLabel, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
		TweenService:Create(stroke, TweenInfo.new(0.5), {Transparency = 1}):Play()
		TweenService:Create(nameStroke, TweenInfo.new(0.5), {Transparency = 1}):Play()
		task.wait(0.6)
		if bbGui and bbGui.Parent then bbGui:Destroy() end
	end)
end

-- ============================================
-- FISHING MINIGAME LOGIC
-- ============================================

CastRod.OnServerEvent:Connect(function(player)
	-- Rate limit check
	if isOnCooldown(player, "CastRod") then return end
	setCooldown(player, "CastRod")

	-- Already fishing check
	if fishingPlayers[player.UserId] then
		notify(player, "Already Fishing", "Wait for the current cast to finish!", Color3.fromRGB(255, 180, 50), 2)
		return
	end

	-- Validate player
	if not isPlayerAlive(player) then return end
	if not isNearWater(player.Character) then
		notify(player, "Too Far", "Get closer to the water to fish!", Color3.fromRGB(255, 80, 80), 2)
		return
	end

	-- Validate data
	local data = PlayerDataManager.getData(player)
	if not data then return end

	local rod = RodData.getRod(data.equippedRod)
	if not rod then
		warn("[FishingServer] Invalid equipped rod for player " .. tostring(player))
		return
	end

	-- Determine fish
	local rarity = FishData.rollRarity(rod.luck)
	local fishName = FishData.rollFishName(rarity)
	local weight = FishData.rollWeight(rarity, rod.luck)
	local value = FishData.getSellValue(rarity, weight)

	-- Sanity checks on generated fish
	if not validateNumber(weight, 0.01, SECURITY.MAX_FISH_WEIGHT) then
		weight = math.clamp(weight, 0.01, SECURITY.MAX_FISH_WEIGHT)
	end
	if not validateNumber(value, 1, SECURITY.MAX_FISH_VALUE) then
		value = math.clamp(value, 1, SECURITY.MAX_FISH_VALUE)
	end

	-- Calculate difficulty
	local weightFactor = math.clamp(weight / math.max(rod.power, 1), 0.3, 3.0)
	local duration = math.clamp(10 / weightFactor, SECURITY.MIN_DURATION, SECURITY.MAX_DURATION)
	local pullRate = math.clamp(weightFactor * 12 + 4, 6, 30)
	local tensionPerClick = math.clamp(8 + rod.power * 0.15, 8, 18)
	local tensionDecay = math.clamp(20 + weightFactor * 5, 20, 40)
	local surgeInterval = math.random(18, 45) / 10
	local surgeDuration = math.clamp(1.0 + weightFactor * 0.3, 1.0, 2.0)

	-- Store fishing session
	fishingPlayers[player.UserId] = {
		rarity = rarity,
		fishName = fishName,
		weight = weight,
		value = value,
		rodName = data.equippedRod,
		startTime = tick(),
	}

	-- Random bite delay
	local biteDelay = math.random(12, 40) / 10

	-- Notify casting
	notify(player, "Casting...", "Waiting for a bite...", Color3.fromRGB(0, 180, 255), biteDelay)

	task.delay(biteDelay, function()
		if not fishingPlayers[player.UserId] then return end
		if not isPlayerAlive(player) then
			fishingPlayers[player.UserId] = nil
			return
		end
		if not isNearWater(player.Character) then
			fishingPlayers[player.UserId] = nil
			notify(player, "Too Far!", "You moved away from the water!", Color3.fromRGB(255, 80, 80), 2)
			return
		end

		-- Validate still alive and near water one more time before sending
		local character = player.Character
		if not character then
			fishingPlayers[player.UserId] = nil
			return
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			fishingPlayers[player.UserId] = nil
			return
		end

		local success, err = pcall(function()
			StartMinigame:FireClient(player, {
				rarity = rarity,
				fishName = fishName,
				weight = weight,
				value = value,
				duration = duration,
				pullRate = pullRate,
				clickValue = math.clamp(rod.clickValue or 1, 1, 10),
				tensionPerClick = tensionPerClick,
				tensionDecay = tensionDecay,
				surgeInterval = surgeInterval,
				surgeDuration = surgeDuration,
				rodName = rod.name or data.equippedRod,
			})
		end)
		if not success then
			warn("[FishingServer] StartMinigame failed: " .. tostring(err))
			fishingPlayers[player.UserId] = nil
		end
	end)
end)

MinigameResult.OnServerEvent:Connect(function(player, success)
	-- Rate limit check
	if isOnCooldown(player, "MinigameResult") then return end
	setCooldown(player, "MinigameResult")

	-- Validate argument
	if not validateBoolean(success) then
		warn("[FishingServer] Invalid MinigameResult argument from " .. tostring(player))
		return
	end

	local fishData = fishingPlayers[player.UserId]
	if not fishData then return end

	fishingPlayers[player.UserId] = nil

	if success then
		-- Add fish to inventory
		local addSuccess = pcall(function()
			PlayerDataManager.addFish(player, fishData.rarity, fishData.fishName, fishData.weight, fishData.value)
		end)
		if not addSuccess then
			warn("[FishingServer] Failed to add fish for " .. tostring(player))
			return
		end

		-- Update stats safely
		pcall(function()
			PlayerDataManager.updateStat(player, "totalCaught", function(v) return (v or 0) + 1 end)
			PlayerDataManager.updateStat(player, "totalValue", function(v) return (v or 0) + fishData.value end)

			local currentBest = PlayerDataManager.getStat(player, "bestFish")
			if not currentBest or fishData.weight > (currentBest.weight or 0) then
				PlayerDataManager.setStat(player, "bestFish", {
					name = fishData.fishName,
					rarity = fishData.rarity,
					weight = fishData.weight,
					value = fishData.value,
				})
			end
		end)

		-- Sync and save
		syncData(player)

		-- Show exclamation
		pcall(function()
			showExclamation(player, fishData.rarity, fishData.fishName, fishData.weight)
		end)

		-- Success notification
		local rarityColor
		if FishData.getExclaimColor then
			rarityColor = FishData.getExclaimColor(fishData.rarity)
		else
			rarityColor = Color3.fromRGB(100, 255, 100)
		end
		notify(player, "CAUGHT!", string.format("%s (%.2f kg) - $%d", fishData.fishName, fishData.weight, fishData.value), rarityColor, 4)
	else
		-- Fail notification
		notify(player, "ESCAPED!", string.format("The %s got away!", fishData.fishName), Color3.fromRGB(255, 80, 80), 3)
	end
end)

-- ============================================
-- SHOP & SELLING
-- ============================================

SellFish.OnServerEvent:Connect(function(player)
	-- Rate limit check
	if isOnCooldown(player, "SellFish") then return end
	setCooldown(player, "SellFish")

	if not isPlayerAlive(player) then return end

	-- Distance check to sell zone
	local character = player.Character
	if character then
		local sellZone = workspace:FindFirstChild("StoneTurtleSellZone")
		if sellZone then
			local sellPart = sellZone:FindFirstChild("SellZone")
			if sellPart and sellPart:IsA("BasePart") then
				local hrp = character:FindFirstChild("HumanoidRootPart")
				if hrp then
					local dist = (hrp.Position - sellPart.Position).Magnitude
					if dist > SECURITY.SELL_DISTANCE then
						notify(player, "Too Far!", "Get closer to the sell zone!", Color3.fromRGB(255, 80, 80), 2)
						return
					end
				end
			end
		end
	end

	local total = 0
	local sellSuccess = pcall(function()
		total = PlayerDataManager.sellAllFish(player)
	end)

	if not sellSuccess then
		warn("[FishingServer] sellAllFish failed for " .. tostring(player))
		notify(player, "Error", "Failed to sell fish. Try again!", Color3.fromRGB(255, 80, 80), 2)
		return
	end

	if total > 0 then
		syncData(player)
		notify(player, "SOLD!", string.format("Sold all fish for $%d!", total), Color3.fromRGB(255, 200, 50), 3)
	else
		notify(player, "Nothing to Sell", "Your inventory is empty!", Color3.fromRGB(150, 150, 150), 2)
	end
end)

BuyRod.OnServerEvent:Connect(function(player, rodKey)
	-- Rate limit check
	if isOnCooldown(player, "BuyRod") then return end
	setCooldown(player, "BuyRod")

	-- Validate argument
	if not validateString(rodKey, 50) then
		warn("[FishingServer] Invalid BuyRod argument from " .. tostring(player))
		return
	end

	if not isPlayerAlive(player) then return end

	-- Distance check to shop
	local character = player.Character
	if character then
		local shop = workspace:FindFirstChild("ShipwreckBeachShop")
		if shop then
			local buyZone = shop:FindFirstChild("BuyZone")
			if buyZone and buyZone:IsA("BasePart") then
				local hrp = character:FindFirstChild("HumanoidRootPart")
				if hrp then
					local dist = (hrp.Position - buyZone.Position).Magnitude
					if dist > SECURITY.SHOP_DISTANCE then
						notify(player, "Too Far!", "Get closer to the shop!", Color3.fromRGB(255, 80, 80), 2)
						return
					end
				end
			end
		end
	end

	-- Validate rod exists
	local rod = RodData.getRod(rodKey)
	if not rod then
		notify(player, "Invalid Rod", "That rod doesn't exist!", Color3.fromRGB(255, 80, 80), 2)
		return
	end

	local success, message = PlayerDataManager.buyRod(player, rodKey)
	if success then
		syncData(player)
		notify(player, "Purchased!", string.format("You bought %s!", rod.name or rodKey), Color3.fromRGB(100, 255, 150), 3)
	else
		notify(player, "Purchase Failed", message or "Not enough coins or already owned!", Color3.fromRGB(255, 80, 80), 2)
	end
end)

EquipRod.OnServerEvent:Connect(function(player, rodKey)
	-- Rate limit check
	if isOnCooldown(player, "EquipRod") then return end
	setCooldown(player, "EquipRod")

	-- Validate argument
	if not validateString(rodKey, 50) then
		warn("[FishingServer] Invalid EquipRod argument from " .. tostring(player))
		return
	end

	-- Validate rod exists
	local rod = RodData.getRod(rodKey)
	if not rod then
		notify(player, "Invalid Rod", "That rod doesn't exist!", Color3.fromRGB(255, 80, 80), 2)
		return
	end

	local success = PlayerDataManager.equipRod(player, rodKey)
	if success then
		syncData(player)
		notify(player, "Equipped!", string.format("%s equipped!", rod.name or rodKey), Color3.fromRGB(100, 200, 255), 2)
	else
		notify(player, "Equip Failed", "You don't own that rod!", Color3.fromRGB(255, 80, 80), 2)
	end
end)

-- ============================================
-- DATA REMOTE FUNCTIONS (with validation)
-- ============================================

GetPlayerData.OnServerInvoke = function(player)
	return PlayerDataManager.getData(player)
end

GetFishDexData.OnServerInvoke = function(player)
	local data = PlayerDataManager.getData(player)
	if not data then return {} end

	local allFish = {}
	if FishData.getAllFish then
		allFish = FishData.getAllFish()
	end

	local caughtFish = {}
	for _, fish in ipairs(data.inventory or {}) do
		if typeof(fish.name) == "string" then
			caughtFish[fish.name] = true
		end
	end

	if data.caughtHistory and typeof(data.caughtHistory) == "table" then
		for name, _ in pairs(data.caughtHistory) do
			if typeof(name) == "string" then
				caughtFish[name] = true
			end
		end
	end

	local result = {}
	for _, fishInfo in ipairs(allFish) do
		if typeof(fishInfo) == "table" then
			table.insert(result, {
				fishName = tostring(fishInfo.name or "Unknown"),
				rarity = tostring(fishInfo.rarity or "Common"),
				image = fishInfo.image and tostring(fishInfo.image) or nil,
				description = fishInfo.description and tostring(fishInfo.description) or nil,
				caught = caughtFish[tostring(fishInfo.name)] == true,
			})
		end
	end

	return result
end

GetShopData.OnServerInvoke = function(player)
	local data = PlayerDataManager.getData(player)
	if not data then return {} end

	local allRods = {}
	if RodData.getAllRods then
		allRods = RodData.getAllRods()
	end

	local ownedLookup = {}
	if typeof(data.ownedRods) == "table" then
		for _, rodKey in ipairs(data.ownedRods) do
			if typeof(rodKey) == "string" then
				ownedLookup[rodKey] = true
			end
		end
	end

	local result = {}
	for _, rod in ipairs(allRods) do
		if typeof(rod) == "table" and typeof(rod.key) == "string" then
			table.insert(result, {
				key = rod.key,
				name = tostring(rod.name or rod.key),
				description = rod.description and tostring(rod.description) or "",
				price = typeof(rod.price) == "number" and math.floor(rod.price) or 0,
				image = rod.image and tostring(rod.image) or nil,
				stats = {
					power = typeof(rod.power) == "number" and rod.power or 1,
					luck = typeof(rod.luck) == "number" and rod.luck or 1,
					clickValue = typeof(rod.clickValue) == "number" and rod.clickValue or 1,
				},
				owned = ownedLookup[rod.key] == true,
				equipped = data.equippedRod == rod.key,
			})
		end
	end

	return result
end

GetInventoryData.OnServerInvoke = function(player)
	local data = PlayerDataManager.getData(player)
	if not data then
		return {
			inventory = {},
			coins = 0,
			equippedRod = "StarterRod",
			ownedRods = {},
			stats = {},
		}
	end

	-- Sanitize inventory to prevent client errors
	local safeInventory = {}
	if typeof(data.inventory) == "table" then
		for _, fish in ipairs(data.inventory) do
			if typeof(fish) == "table" then
				table.insert(safeInventory, {
					name = tostring(fish.name or "Unknown Fish"),
					rarity = tostring(fish.rarity or "Common"),
					weight = typeof(fish.weight) == "number" and fish.weight or 0.1,
					value = typeof(fish.value) == "number" and math.floor(fish.value) or 1,
				})
			end
		end
	end

	return {
		inventory = safeInventory,
		coins = typeof(data.coins) == "number" and math.floor(data.coins) or 0,
		equippedRod = tostring(data.equippedRod or "StarterRod"),
		ownedRods = data.ownedRods or {},
		stats = data.stats or {},
	}
end

GetLeaderboardData.OnServerInvoke = function(player)
	local allPlayers = Players:GetPlayers()
	local leaderboard = {}

	for _, p in ipairs(allPlayers) do
		local data = PlayerDataManager.getData(p)
		if data then
			table.insert(leaderboard, {
				name = tostring(p.DisplayName),
				coins = typeof(data.coins) == "number" and math.floor(data.coins) or 0,
				totalCaught = data.stats and typeof(data.stats.totalCaught) == "number" and data.stats.totalCaught or 0,
				bestFish = data.stats and data.stats.bestFish,
			})
		end
	end

	table.sort(leaderboard, function(a, b)
		return a.coins > b.coins
	end)

	local result = {}
	for i = 1, math.min(20, #leaderboard) do
		result[i] = leaderboard[i]
	end

	return result
end

-- ============================================
-- UI OPEN HANDLERS (No InvokeClient - client handles UI)
-- ============================================

OpenFishDex.OnServerEvent:Connect(function(player)
	if not player or not player.Parent then return end
	-- Server only logs the request; client will call GetFishDexData if needed
end)

OpenShop.OnServerEvent:Connect(function(player)
	if not player or not player.Parent then return end
	-- Server only logs the request; client will call GetShopData if needed
end)

OpenInventory.OnServerEvent:Connect(function(player)
	if not player or not player.Parent then return end
	-- Server only logs the request; client will call GetInventoryData if needed
end)

OpenSettings.OnServerEvent:Connect(function(player)
	if not player or not player.Parent then return end
	-- Client handles settings UI entirely
end)

-- ============================================
-- PLAYER MANAGEMENT
-- ============================================

local function onPlayerAdded(player)
	PlayerDataManager.initPlayer(player)

	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		syncData(player)
	end)

	if player.Character then
		task.wait(0.5)
		syncData(player)
	end

	-- Welcome notification
	task.delay(3, function()
		if player and player.Parent then
			notify(player, "Welcome!", "Press [E] near water to start fishing!", Color3.fromRGB(0, 200, 255), 5)
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
	onPlayerAdded(p)
end

Players.PlayerRemoving:Connect(function(player)
	fishingPlayers[player.UserId] = nil
	clearPlayerCooldowns(player)
	PlayerDataManager.removePlayer(player)
end)

-- ============================================
-- AUTO-SAVE LOOP
-- ============================================

task.spawn(function()
	while task.wait(60) do
		for _, player in ipairs(Players:GetPlayers()) do
			local success, err = pcall(function()
				PlayerDataManager.savePlayer(player)
			end)
			if not success then
				warn("[FishingServer] Auto-save failed for " .. tostring(player) .. ": " .. tostring(err))
			end
		end
	end
end)

-- ============================================
-- HEARTBEAT CLEANUP (Remove stale fishing sessions)
-- ============================================

RunService.Heartbeat:Connect(function()
	local now = tick()
	for userId, session in pairs(fishingPlayers) do
		-- If session is older than 60 seconds without result, clean it up
		if now - session.startTime > 60 then
			fishingPlayers[userId] = nil
			local player = Players:GetPlayerByUserId(userId)
			if player then
				warn("[FishingServer] Stale fishing session cleaned for " .. tostring(player))
			end
		end
	end
end)

-- ============================================
-- SERVER STARTUP
-- ============================================

print("[FishingServer] Server initialized successfully!")
print("[FishingServer] Active remotes:")
for _, remote in ipairs(remotes:GetChildren()) do
	print("  - " .. remote.Name .. " (" .. remote.ClassName .. ")")
end
print("[FishingServer] Security config loaded:")
for key, value in pairs(SECURITY.COOLDOWNS) do
	print("  - Cooldown [" .. key .. "]: " .. tostring(value) .. "s")
end
