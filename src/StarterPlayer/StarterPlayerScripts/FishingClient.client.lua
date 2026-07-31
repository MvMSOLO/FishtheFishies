-- ============================================================================
-- FishingClient Script (Complete Integrated v5)
-- Client-side: UI, Casting, Minigame Simulation, Animation & Menu HUD
-- ============================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ============================================================================
-- REMOTES (Auto-created by Server, with timeout)
-- ============================================================================
local remotesFolder = ReplicatedStorage:WaitForChild("FishingRemotes", 10)
if not remotesFolder then
	error("[FishingClient] 'FishingRemotes' folder not found! Make sure the server script is running.")
end

local function getRemote(name, className)
	local r = remotesFolder:WaitForChild(name, 8)
	if not r then
		warn("[FishingClient] Remote '" .. name .. "' not found!")
		return nil
	end
	return r
end

local Remotes = {
	CastRod           = getRemote("CastRod", "RemoteEvent"),
	StartMinigame     = getRemote("StartMinigame", "RemoteEvent"),
	MinigameResult    = getRemote("MinigameResult", "RemoteEvent"),
	SellFish          = getRemote("SellFish", "RemoteEvent"),
	BuyRod            = getRemote("BuyRod", "RemoteEvent"),
	EquipRod          = getRemote("EquipRod", "RemoteEvent"),
	SyncData          = getRemote("SyncData", "RemoteEvent"),
	NotifyClient      = getRemote("NotifyClient", "RemoteEvent"),
	GetPlayerData     = getRemote("GetPlayerData", "RemoteFunction"),
	GetFishDexData    = getRemote("GetFishDexData", "RemoteFunction"),
	GetShopData       = getRemote("GetShopData", "RemoteFunction"),
	GetInventoryData  = getRemote("GetInventoryData", "RemoteFunction"),
	GetLeaderboardData= getRemote("GetLeaderboardData", "RemoteFunction"),
}

-- ============================================================================
-- MODULE REQUIRES
-- ============================================================================
local RodData = require(ReplicatedStorage:WaitForChild("RodData"))
local FishData = require(ReplicatedStorage:WaitForChild("FishData"))
local FishingUI = require(script.Parent:WaitForChild("FishingUI_Complete_System"))

local FishingAnimation
local ok, FishingAnimationModule = pcall(function()
	return require(script.Parent:WaitForChild("FishingAnimation"))
end)
if ok and FishingAnimationModule then
	FishingAnimation = FishingAnimationModule
else
	warn("[FishingClient] FishingAnimation module not found! Running without animations.")
end

-- ============================================================================
-- STATE
-- ============================================================================
local State = {
	isFishing = false,
	isMinigameActive = false,
	currentRod = nil,       -- rodData (table info)
	currentRodModel = nil,  -- FishingAnimation instance
	inventory = {},
	playerData = {},
	cooldownUntil = 0,
	castStartTime = 0,
}

-- ============================================================================
-- THEME & UI HELPERS
-- ============================================================================
local THEME = {
	BgDark       = Color3.fromRGB(10, 10, 26),      -- #0a0a1a
	BgPanel      = Color3.fromRGB(18, 18, 40),      -- panel bg
	BgGlass      = Color3.fromRGB(25, 25, 50),      -- glass bg
	AccentCyan   = Color3.fromRGB(0, 255, 255),     -- cyan
	AccentPink   = Color3.fromRGB(255, 0, 128),     -- pink
	AccentGold   = Color3.fromRGB(255, 215, 0),     -- gold
	TextPrimary  = Color3.fromRGB(240, 240, 255),   -- primary text
	Success      = Color3.fromRGB(0, 255, 128),     -- green
	Danger       = Color3.fromRGB(255, 50, 50),     -- red
	Warning      = Color3.fromRGB(255, 200, 0),     -- yellow
	CornerRadius = UDim.new(0, 12),
}

local UI = {}

function UI:Create(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	if parent then inst.Parent = parent end
	return inst
end

function UI:ApplyGlass(frame, transparency)
	frame.BackgroundColor3 = THEME.BgGlass
	frame.BackgroundTransparency = transparency or 0.25
	frame.BorderSizePixel = 0
	local stroke = Instance.new("UIStroke", frame)
	stroke.Color = THEME.AccentCyan
	stroke.Transparency = 0.7
	stroke.Thickness = 1
	local corner = Instance.new("UICorner", frame)
	corner.CornerRadius = THEME.CornerRadius
	return frame
end

-- ============================================================================
-- MAIN GUI CONSTRUCTION
-- ============================================================================
local MainGui = UI:Create("ScreenGui", {
	Name = "FishingClientUI_CompleteHUD",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

-- ---------- HUD Overlay (stats bar) ----------
local HudFrame = UI:Create("Frame", {
	Name = "HudFrame",
	Size = UDim2.new(0, 420, 0, 70),
	Position = UDim2.new(0.5, -210, 0, 20),
	AnchorPoint = Vector2.new(0.5, 0),
	Visible = true,
}, MainGui)
UI:ApplyGlass(HudFrame, 0.3)

local HudLayout = UI:Create("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 20),
}, HudFrame)

local MoneyLabel = UI:Create("TextLabel", {
	Name = "MoneyLabel",
	Size = UDim2.new(0, 120, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 18,
	TextColor3 = THEME.AccentGold,
	Text = "💰 0",
}, HudFrame)

local LevelLabel = UI:Create("TextLabel", {
	Name = "LevelLabel",
	Size = UDim2.new(0, 90, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 18,
	TextColor3 = THEME.AccentCyan,
	Text = "Lv. 1",
}, HudFrame)

local RodLabel = UI:Create("TextLabel", {
	Name = "RodLabel",
	Size = UDim2.new(0, 140, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	TextColor3 = THEME.TextPrimary,
	Text = "🎣 Yo'q",
}, HudFrame)

-- ---------- Fishing Action Button ----------
local FishButton = UI:Create("TextButton", {
	Name = "FishButton",
	Size = UDim2.new(0, 170, 0, 54),
	Position = UDim2.new(0.5, -85, 0.82, 0),
	AnchorPoint = Vector2.new(0.5, 0),
	Font = Enum.Font.GothamBlack,
	TextSize = 20,
	TextColor3 = THEME.BgDark,
	Text = "🎣 BALIQLASH",
	AutoButtonColor = false,
	Visible = true,
}, MainGui)
UI:ApplyGlass(FishButton, 0.1)
FishButton.BackgroundColor3 = THEME.AccentCyan

local FishBtnGrad = Instance.new("UIGradient", FishButton)
FishBtnGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, THEME.AccentCyan),
	ColorSequenceKeypoint.new(1, THEME.AccentPink),
})

-- Pulsing Hover Effects
FishButton.MouseEnter:Connect(function()
	TweenService:Create(FishButton, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = UDim2.new(0, 185, 0, 58)}):Play()
end)
FishButton.MouseLeave:Connect(function()
	TweenService:Create(FishButton, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = UDim2.new(0, 170, 0, 54)}):Play()
end)

-- ---------- Floating Menu Bar (Floating sidebar / bottom menu) ----------
local MenuBarFrame = UI:Create("Frame", {
	Name = "MenuBarFrame",
	Size = UDim2.new(0, 360, 0, 50),
	Position = UDim2.new(0.5, -180, 0.91, 0),
	AnchorPoint = Vector2.new(0.5, 0),
	Visible = true,
}, MainGui)
UI:ApplyGlass(MenuBarFrame, 0.25)

local MenuLayout = UI:Create("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 8),
}, MenuBarFrame)

local function createMenuButton(name, text, color)
	local btn = UI:Create("TextButton", {
		Name = name,
		Size = UDim2.new(0, 62, 0, 36),
		BackgroundColor3 = THEME.BgDark,
		BackgroundTransparency = 0.4,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = color or THEME.TextPrimary,
		Text = text,
		AutoButtonColor = false,
	}, MenuBarFrame)
	local corner = Instance.new("UICorner", btn)
	corner.CornerRadius = UDim.new(0, 8)
	local stroke = Instance.new("UIStroke", btn)
	stroke.Color = color or THEME.AccentCyan
	stroke.Transparency = 0.6

	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundTransparency = 0.1, Size = UDim2.new(0, 66, 0, 38)}):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundTransparency = 0.4, Size = UDim2.new(0, 62, 0, 36)}):Play()
	end)
	return btn
end

local DexButton      = createMenuButton("DexButton", "🐟 DEX", THEME.AccentCyan)
local InvButton      = createMenuButton("InvButton", "🎒 INV", THEME.AccentPink)
local ShopButton     = createMenuButton("ShopButton", "🛒 DO'KON", THEME.AccentGold)
local SettingsButton = createMenuButton("SettingsButton", "⚙️ SOZ", THEME.TextPrimary)
local SellButton     = createMenuButton("SellButton", "💰 SOTISH", THEME.Success)

-- ============================================================================
-- NOTIFICATION CONVERSION
-- ============================================================================
local function queueNotification(text, color, duration)
	FishingUI.Notify({
		title = "BALIQCHILIK / FISHING",
		message = text,
		color = color or THEME.TextPrimary,
		duration = duration or 3,
	})
end

-- ============================================================================
-- HUD MENU CLICK HANDLERS
-- ============================================================================
DexButton.MouseButton1Click:Connect(function()
	if Remotes.GetFishDexData then
		local ok, data = pcall(function() return Remotes.GetFishDexData:InvokeServer() end)
		if ok and data then
			FishingUI.ShowFishDex(data)
		else
			warn("[FishingClient] GetFishDexData call failed.")
		end
	end
end)

InvButton.MouseButton1Click:Connect(function()
	if Remotes.GetInventoryData then
		local ok, data = pcall(function() return Remotes.GetInventoryData:InvokeServer() end)
		if ok and data then
			FishingUI.ShowInventory(data)
		else
			warn("[FishingClient] GetInventoryData call failed.")
		end
	end
end)

ShopButton.MouseButton1Click:Connect(function()
	if Remotes.GetShopData then
		local ok, data = pcall(function() return Remotes.GetShopData:InvokeServer() end)
		if ok and data then
			FishingUI.ShowShop(data)
		else
			warn("[FishingClient] GetShopData call failed.")
		end
	end
end)

SettingsButton.MouseButton1Click:Connect(function()
	FishingUI.ShowSettings()
end)

SellButton.MouseButton1Click:Connect(function()
	if Remotes.SellFish then
		Remotes.SellFish:FireServer()
	end
end)

-- ============================================================================
-- ROD DETECTION SYSTEM
-- ============================================================================
local function detectCurrentRod()
	local backpack = player:FindFirstChild("Backpack")
	local character = player.Character
	local fishingRodsFolder = Workspace:FindFirstChild("FishingRods")

	-- 1) Check Backpack
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") then
				local rodInfo = RodData.GetByName(item.Name)
				if rodInfo then
					return rodInfo
				end
			end
		end
	end

	-- 2) Check Equipped in Character
	if character then
		for _, item in ipairs(character:GetChildren()) do
			if item:IsA("Tool") then
				local rodInfo = RodData.GetByName(item.Name)
				if rodInfo then
					return rodInfo
				end
			end
		end

		-- 3) Check Model in FishingRods
		if fishingRodsFolder then
			for _, rodModel in ipairs(fishingRodsFolder:GetChildren()) do
				if rodModel:IsA("Model") then
					local isEquipped = false
					for _, desc in ipairs(rodModel:GetDescendants()) do
						if desc:IsA("Motor6D") or desc:IsA("Weld") then
							if desc.Part0 and desc.Part0:IsDescendantOf(character) then
								isEquipped = true
								break
							end
						end
					end
					if isEquipped then
						local rodInfo = RodData.GetByName(rodModel.Name)
						if rodInfo then
							rodInfo = table.clone(rodInfo)
							rodInfo.model = rodModel
							return rodInfo
						end
					end
				end
			end
		end
	end

	return nil
end

-- ============================================================================
-- ROD EQUIPPING
-- ============================================================================
local function equipRod(rodInfo)
	if not rodInfo then
		warn("[FishingClient] equipRod: rodInfo is nil")
		return false
	end

	-- Clean old animation model
	if State.currentRodModel then
		State.currentRodModel:Unequip()
		State.currentRodModel = nil
	end

	State.currentRod = rodInfo
	RodLabel.Text = "🎣 " .. (rodInfo.displayName or rodInfo.name or "Noma'lum")

	if FishingAnimation then
		local ok, anim = pcall(function()
			return FishingAnimation.new(rodInfo)
		end)
		if ok and anim then
			State.currentRodModel = anim
			local character = player.Character
			if character then
				anim:Equip(character)
			end
		else
			warn("[FishingClient] FishingAnimation instantiation failed:", tostring(anim))
		end
	end

	-- Notify Server
	if Remotes.EquipRod then
		Remotes.EquipRod:FireServer(rodInfo.key or rodInfo.name)
	end

	return true
end

-- ============================================================================
-- FISHING CAST LOGIC
-- ============================================================================
local function getWaterPosition()
	local character = player.Character
	if not character then return nil end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end

	local rayOrigin = hrp.Position + Vector3.new(0, 5, 0)
	local rayDirection = hrp.CFrame.LookVector * 45 + Vector3.new(0, -15, 0)

	local raycastParams = RaycastParams.new()
	raycastParams.FilterDescendantsInstances = {character}
	raycastParams.FilterType = Enum.RaycastFilterType.Blacklist

	local result = Workspace:Raycast(rayOrigin, rayDirection, raycastParams)
	if result then
		return result.Position, result.Normal
	end

	return hrp.Position + hrp.CFrame.LookVector * 30, Vector3.new(0, 1, 0)
end

local function startFishing()
	if State.isFishing then return end
	if tick() < State.cooldownUntil then
		queueNotification("Iltimos, kuting... (cooldown)", THEME.Warning, 1.5)
		return
	end

	local rodInfo = detectCurrentRod()
	if not rodInfo then
		queueNotification("Baliq ovlash uchun qarmoq tanlang!", THEME.Danger, 2)
		return
	end

	equipRod(rodInfo)

	local castPos, castNormal = getWaterPosition()
	if not castPos then
		queueNotification("Suv havzasi topilmadi!", THEME.Danger, 2)
		return
	end

	State.isFishing = true
	State.castStartTime = tick()
	FishButton.Text = "⏳ KUTISH..."
	FishButton.BackgroundColor3 = THEME.Warning

	-- Trigger Casting Animations
	if State.currentRodModel and State.currentRodModel.Cast then
		pcall(function()
			State.currentRodModel:Cast(castPos, castNormal or Vector3.new(0, 1, 0), 1.0)
		end)
	end

	-- Send to Server
	if Remotes.CastRod then
		Remotes.CastRod:FireServer(castPos, castNormal)
	else
		warn("[FishingClient] CastRod remote not set up!")
		State.isFishing = false
		FishButton.Text = "🎣 BALIQLASH"
		FishButton.BackgroundColor3 = THEME.AccentCyan
	end
end

local function stopFishing()
	State.isFishing = false
	FishButton.Text = "🎣 BALIQLASH"
	FishButton.BackgroundColor3 = THEME.AccentCyan
	State.cooldownUntil = tick() + 1.5
end

-- ============================================================================
-- HIGH-FIDELITY PHYSICS MINIGAME LOGIC
-- ============================================================================
local minigameActive = false
local minigameHeartbeat = nil
local tension = 35
local progress = 15

local function startMinigame(fishInfo)
	if State.isMinigameActive then return end
	State.isMinigameActive = true
	minigameActive = true

	-- Extract server minigame physics parameters
	local duration = fishInfo.duration or 15
	local pullRate = fishInfo.pullRate or 15
	local clickValue = fishInfo.clickValue or 8
	local tensionPerClick = fishInfo.tensionPerClick or 10
	local tensionDecay = fishInfo.tensionDecay or 25
	local surgeInterval = fishInfo.surgeInterval or 3
	local surgeDuration = fishInfo.surgeDuration or 1.5

	-- Initialize states
	tension = 35
	progress = 15
	local timeAlive = 0

	-- Show beautiful minigame HUD
	FishingUI.ShowMinigame(fishInfo)

	-- Reel animation start
	if State.currentRodModel and State.currentRodModel.StartReeling then
		pcall(function() State.currentRodModel:StartReeling() end)
	end

	-- Connect input clicking
	local inputConn
	inputConn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.KeyCode == Enum.KeyCode.Space or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			tension = math.clamp(tension + (clickValue * 1.5), 0, 100)
			FishingUI.PulseClickZone()
		end
	end)

	if minigameHeartbeat then
		minigameHeartbeat:Disconnect()
		minigameHeartbeat = nil
	end

	-- Loop simulation
	minigameHeartbeat = RunService.Heartbeat:Connect(function(dt)
		if not minigameActive then return end
		timeAlive = timeAlive + dt

		-- Decay tension over time
		tension = math.max(0, tension - (tensionDecay * dt))

		-- Handle fish surge struggling
		local isSurging = (timeAlive % surgeInterval) < surgeDuration

		-- Simulated moving sweet spot center
		local speed = isSurging and 4 or 2
		local range = isSurging and 25 or 15
		local baseCenter = 50 + math.sin(timeAlive * speed) * range

		-- Dynamic Sweet Spot Bounds
		local width = isSurging and 18 or 28
		local sweetSpotMin = math.max(5, baseCenter - width / 2)
		local sweetSpotMax = math.min(95, baseCenter + width / 2)

		local isInSweetSpot = (tension >= sweetSpotMin and tension <= sweetSpotMax)

		-- Progress calculation
		if isInSweetSpot then
			progress = math.clamp(progress + (pullRate * dt), 0, 100)
		else
			progress = math.max(0, progress - (10 * dt))
		end

		-- Render state on beautiful complete UI
		FishingUI.UpdateMinigame(tension, sweetSpotMin, sweetSpotMax, isSurging, timeAlive, duration, isInSweetSpot)

		-- Visual surge flash
		if isSurging and (timeAlive % surgeInterval) < (dt * 2) then
			FishingUI.FlashSurge()
		end

		-- VICTORY
		if progress >= 100 then
			minigameActive = false
			State.isMinigameActive = false
			FishingUI.HideMinigame()

			if minigameHeartbeat then minigameHeartbeat:Disconnect() minigameHeartbeat = nil end
			if inputConn then inputConn:Disconnect() end

			if State.currentRodModel then
				pcall(function()
					State.currentRodModel:StopReeling()
					State.currentRodModel:PlayCatchAnimation(fishInfo)
				end)
			end

			if Remotes.MinigameResult then
				Remotes.MinigameResult:FireServer(true)
			end

			FishingUI.ShowResult(true, fishInfo)
			stopFishing()
		end

		-- LOSS (timeout or line snap)
		local lineSnapped = tension >= 100
		local timeout = timeAlive >= duration

		if lineSnapped or timeout then
			minigameActive = false
			State.isMinigameActive = false
			FishingUI.HideMinigame()

			if minigameHeartbeat then minigameHeartbeat:Disconnect() minigameHeartbeat = nil end
			if inputConn then inputConn:Disconnect() end

			if State.currentRodModel then
				pcall(function()
					State.currentRodModel:StopReeling()
					State.currentRodModel:ResetCamera()
				end)
			end

			if Remotes.MinigameResult then
				Remotes.MinigameResult:FireServer(false)
			end

			FishingUI.ShowResult(false, fishInfo)
			stopFishing()

			if lineSnapped then
				queueNotification("Qarmoq uzildi! (Line snapped!)", THEME.Danger, 3)
			else
				queueNotification("Baliq qochib ketdi! (Time's up!)", THEME.Danger, 3)
			end
		end
	end)
end

-- ============================================================================
-- REMOTE EVENT CONNECTORS
-- ============================================================================
if Remotes.StartMinigame then
	Remotes.StartMinigame.OnClientEvent:Connect(function(fishInfo)
		startMinigame(fishInfo)
	end)
end

if Remotes.NotifyClient then
	Remotes.NotifyClient.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then return end
		FishingUI.Notify({
			title = data.title or "BALIQCHILIK INFO",
			message = data.message or "",
			color = data.color or THEME.TextPrimary,
			duration = data.duration or 3,
		})
	end)
end

if Remotes.SyncData then
	Remotes.SyncData.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then return end
		State.playerData = data
		local coins = data.coins or data.money or 0
		MoneyLabel.Text = "💰 " .. tostring(coins)
		LevelLabel.Text = "Lv. " .. tostring(data.level or 1)
		if data.equippedRod then
			local rodInfo = RodData.GetByName(data.equippedRod)
			if rodInfo then
				RodLabel.Text = "🎣 " .. (rodInfo.displayName or rodInfo.name)
			end
		end

		-- Sync with Open menus dynamically
		FishingUI.SetInventoryData(data)
		if Remotes.GetShopData then
			task.spawn(function()
				local shopData = Remotes.GetShopData:InvokeServer()
				FishingUI.SetShopItems(shopData)
			end)
		end
	end)
end

-- ============================================================================
-- DATA SYNCING LOOP
-- ============================================================================
local function refreshPlayerData()
	if Remotes.GetPlayerData then
		local ok, data = pcall(function()
			return Remotes.GetPlayerData:InvokeServer()
		end)
		if ok and type(data) == "table" then
			State.playerData = data
			local coins = data.coins or data.money or 0
			MoneyLabel.Text = "💰 " .. tostring(coins)
			LevelLabel.Text = "Lv. " .. tostring(data.level or 1)
			if data.equippedRod then
				local rodInfo = RodData.GetByName(data.equippedRod)
				if rodInfo then
					RodLabel.Text = "🎣 " .. (rodInfo.displayName or rodInfo.name)
				end
			end
		end
	end
end

-- Init data load
refreshPlayerData()

-- Background sync every 10s
task.spawn(function()
	while true do
		task.wait(10)
		refreshPlayerData()
	end
end)

-- ============================================================================
-- CHARACTER INITIALIZATION
-- ============================================================================
local function onCharacterAdded(character)
	if State.currentRodModel then
		State.currentRodModel:Unequip()
		State.currentRodModel = nil
	end
	State.currentRod = nil

	local hrp = character:WaitForChild("HumanoidRootPart", 5)
	if not hrp then return end

	task.delay(1, function()
		local rodInfo = detectCurrentRod()
		if rodInfo then
			equipRod(rodInfo)
		end
	end)
end

if player.Character then
	onCharacterAdded(player.Character)
end
player.CharacterAdded:Connect(onCharacterAdded)

-- ============================================================================
-- ACTION INPUT HANDLERS
-- ============================================================================
FishButton.MouseButton1Click:Connect(function()
	if State.isFishing then
		stopFishing()
	else
		startFishing()
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.F then
		if State.isFishing then
			stopFishing()
		else
			startFishing()
		end
	end
end)

print("[FishingClient] Fully Integrated v5 loaded successfully!")
queueNotification("🎣 Baliqchilik tizimi v5 muvaffaqiyatli yuklandi!", THEME.Success, 3)
