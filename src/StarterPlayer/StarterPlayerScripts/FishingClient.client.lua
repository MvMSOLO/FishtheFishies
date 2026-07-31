-- ============================================================================
-- FishingClient Script
-- Client-side: UI boshqaruvi, changal tizimi, minigame, animatsiya integratsiyasi
-- ============================================================================
-- MUAMMO TARIXI va FIXLAR:
--   Bug #1: Missing Remotes → Server avto-yaratadi (FishingServer_Fixed_v3).
--   Bug #2: Rod detection → Endi Workspace.FishingRods ichidagi Model lar ham
--           qo'llab-quvvatlanadi (faqat Backpack/Tool emas).
--   Bug #3: GUI references → Barcha remote nomlari server bilan moslashtirildi.
-- ============================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ContextActionService = game:GetService("ContextActionService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = Workspace.CurrentCamera

-- ============================================================================
-- REMOTES (Server avto-yaratadi, ammo kutish chegarasi bilan)
-- ============================================================================
local remotesFolder = ReplicatedStorage:WaitForChild("FishingRemotes", 10)
if not remotesFolder then
	error("[FishingClient] 'FishingRemotes' 10 soniya ichida topilmadi! Server script ishga tushganini tekshiring.")
end

local function getRemote(name, className)
	className = className or "RemoteEvent"
	local r = remotesFolder:WaitForChild(name, 8)
	if not r then
		warn("[FishingClient] Remote '" .. name .. "' topilmadi! Server tomonda yaratilganiga ishonch hosil qiling.")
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
	OpenFishDex       = getRemote("OpenFishDex", "RemoteEvent"),
	OpenShop          = getRemote("OpenShop", "RemoteEvent"),
	OpenInventory     = getRemote("OpenInventory", "RemoteEvent"),
	OpenSettings      = getRemote("OpenSettings", "RemoteEvent"),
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
local FishingAnimation
local ok, FishingAnimationModule = pcall(function()
	return require(ReplicatedStorage:WaitForChild("FishingAnimation"))
end)
if ok and FishingAnimationModule then
	FishingAnimation = FishingAnimationModule
else
	warn("[FishingClient] FishingAnimation moduli topilmadi. Animatsiyalarsiz ishlaydi.")
end

-- ============================================================================
-- STATE
-- ============================================================================
local State = {
	isFishing = false,
	isMinigameActive = false,
	currentRod = nil,       -- rodData (jadvallik ma'lumot)
	currentRodModel = nil,  -- FishingAnimation obyekti
	inventory = {},
	playerData = {},
	cooldownUntil = 0,
	castStartTime = 0,
}

-- ============================================================================
-- UI THEME CONSTANTS (Dark #0a0a1a + Glassmorphism + Cyan-to-Pink)
-- ============================================================================
local THEME = {
	BgDark       = Color3.fromRGB(10, 10, 26),      -- #0a0a1a
	BgPanel      = Color3.fromRGB(18, 18, 40),      -- panel fon
	BgGlass      = Color3.fromRGB(25, 25, 50),      -- glassmorphism fon
	AccentCyan   = Color3.fromRGB(0, 255, 255),     -- cyan
	AccentPink   = Color3.fromRGB(255, 0, 128),     -- pink
	AccentGold   = Color3.fromRGB(255, 215, 0),     -- gold
	TextPrimary  = Color3.fromRGB(240, 240, 255),   -- asosiy matn
	TextSecondary= Color3.fromRGB(160, 160, 200),   -- ikkilamchi matn
	Success      = Color3.fromRGB(0, 255, 128),     -- yashil
	Danger       = Color3.fromRGB(255, 50, 50),     -- qizil
	Warning      = Color3.fromRGB(255, 200, 0),     -- sariq
	CornerRadius = UDim.new(0, 12),
	StrokeColor  = Color3.fromRGB(0, 255, 255),
}

-- ============================================================================
-- UI BUILDER HELPERS
-- ============================================================================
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

function UI:ApplyGradientText(label)
	local grad = Instance.new("UIGradient", label)
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, THEME.AccentCyan),
		ColorSequenceKeypoint.new(1, THEME.AccentPink),
	})
	return grad
end

function UI:TweenIn(guiObject, duration)
	guiObject.Size = UDim2.new(guiObject.Size.X.Scale, guiObject.Size.X.Offset, 0, 0)
	guiObject.Visible = true
	TweenService:Create(guiObject, TweenInfo.new(duration or 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(guiObject.Size.X.Scale, guiObject.Size.X.Offset, guiObject.Size.Y.Scale, guiObject.Size.Y.Offset),
	}):Play()
end

function UI:TweenOut(guiObject, duration, onComplete)
	local tween = TweenService:Create(guiObject, TweenInfo.new(duration or 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = UDim2.new(guiObject.Size.X.Scale, guiObject.Size.X.Offset, 0, 0),
	})
	tween.Completed:Connect(function()
		guiObject.Visible = false
		if onComplete then onComplete() end
	end)
	tween:Play()
end

-- ============================================================================
-- MAIN GUI CONSTRUCTION
-- ============================================================================
local MainGui = UI:Create("ScreenGui", {
	Name = "FishingClientUI_FixedV4",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

-- ---------- HUD Overlay (stats bar) ----------
local HudFrame = UI:Create("Frame", {
	Name = "HudFrame",
	Size = UDim2.new(0, 380, 0, 70),
	Position = UDim2.new(0.5, -190, 0, 20),
	AnchorPoint = Vector2.new(0.5, 0),
	Visible = true,
}, MainGui)
UI:ApplyGlass(HudFrame, 0.3)

local HudLayout = UI:Create("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 16),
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
	Size = UDim2.new(0, 100, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 18,
	TextColor3 = THEME.AccentCyan,
	Text = "Lv. 1",
}, HudFrame)

local RodLabel = UI:Create("TextLabel", {
	Name = "RodLabel",
	Size = UDim2.new(0, 120, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = THEME.TextPrimary,
	Text = "🎣 Yo'q",
}, HudFrame)

-- ---------- Fishing Button ----------
local FishButton = UI:Create("TextButton", {
	Name = "FishButton",
	Size = UDim2.new(0, 160, 0, 50),
	Position = UDim2.new(0.5, -80, 0.85, 0),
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

-- Hover effektlar
FishButton.MouseEnter:Connect(function()
	TweenService:Create(FishButton, TweenInfo.new(0.2), {Size = UDim2.new(0, 170, 0, 54)}):Play()
end)
FishButton.MouseLeave:Connect(function()
	TweenService:Create(FishButton, TweenInfo.new(0.2), {Size = UDim2.new(0, 160, 0, 50)}):Play()
end)

-- ---------- Minigame UI ----------
local MinigameFrame = UI:Create("Frame", {
	Name = "MinigameFrame",
	Size = UDim2.new(0, 400, 0, 80),
	Position = UDim2.new(0.5, -200, 0.7, 0),
	AnchorPoint = Vector2.new(0.5, 0),
	Visible = false,
}, MainGui)
UI:ApplyGlass(MinigameFrame, 0.15)

local MinigameBar = UI:Create("Frame", {
	Name = "Bar",
	Size = UDim2.new(0.9, 0, 0, 24),
	Position = UDim2.new(0.05, 0, 0.5, -12),
	BackgroundColor3 = Color3.fromRGB(40, 40, 60),
	BorderSizePixel = 0,
}, MinigameFrame)
Instance.new("UICorner", MinigameBar).CornerRadius = UDim.new(1, 0)

local MinigameZone = UI:Create("Frame", {
	Name = "Zone",
	Size = UDim2.new(0.25, 0, 1, 0),
	Position = UDim2.new(0.375, 0, 0, 0),
	BackgroundColor3 = THEME.Success,
	BorderSizePixel = 0,
}, MinigameBar)
Instance.new("UICorner", MinigameZone).CornerRadius = UDim.new(1, 0)

local MinigamePointer = UI:Create("Frame", {
	Name = "Pointer",
	Size = UDim2.new(0, 6, 1.4, 0),
	Position = UDim2.new(0, -3, -0.2, 0),
	BackgroundColor3 = THEME.AccentCyan,
	BorderSizePixel = 0,
}, MinigameZone)
Instance.new("UICorner", MinigamePointer).CornerRadius = UDim.new(1, 0)

local MinigameTitle = UI:Create("TextLabel", {
	Name = "Title",
	Size = UDim2.new(1, 0, 0, 24),
	Position = UDim2.new(0, 0, 0, 4),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = THEME.TextPrimary,
	Text = "BOSHLANGICHNI USHLANG! [SPACE]",
}, MinigameFrame)

-- ---------- Notification Frame ----------
local NotifFrame = UI:Create("Frame", {
	Name = "NotifFrame",
	Size = UDim2.new(0, 340, 0, 60),
	Position = UDim2.new(0.5, -170, 0.15, 0),
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundTransparency = 1,
	Visible = false,
}, MainGui)

local NotifLabel = UI:Create("TextLabel", {
	Name = "Label",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 18,
	TextColor3 = THEME.TextPrimary,
	Text = "",
	TextWrapped = true,
}, NotifFrame)

-- ============================================================================
-- NOTIFICATION SYSTEM
-- ============================================================================
local notifQueue = {}
local notifBusy = false

local function showNotification(text, color, duration)
	duration = duration or 3
	color = color or THEME.TextPrimary
	NotifLabel.Text = text
	NotifLabel.TextColor3 = color
	NotifFrame.BackgroundTransparency = 0.4
	NotifFrame.BackgroundColor3 = THEME.BgDark
	NotifFrame.Visible = true

	NotifFrame.Position = UDim2.new(0.5, -170, 0.15, -20)
	NotifFrame.BackgroundTransparency = 1
	NotifLabel.TextTransparency = 1

	TweenService:Create(NotifFrame, TweenInfo.new(0.3), {
		Position = UDim2.new(0.5, -170, 0.15, 0),
		BackgroundTransparency = 0.4,
	}):Play()
	TweenService:Create(NotifLabel, TweenInfo.new(0.3), {TextTransparency = 0}):Play()

	task.delay(duration, function()
		TweenService:Create(NotifLabel, TweenInfo.new(0.3), {TextTransparency = 1}):Play()
		TweenService:Create(NotifFrame, TweenInfo.new(0.3), {
			Position = UDim2.new(0.5, -170, 0.15, -20),
			BackgroundTransparency = 1,
		}):Play()
		task.wait(0.35)
		NotifFrame.Visible = false
		notifBusy = false
		if #notifQueue > 0 then
			local nextNotif = table.remove(notifQueue, 1)
			showNotification(nextNotif.text, nextNotif.color, nextNotif.duration)
		end
	end)
end

local function queueNotification(text, color, duration)
	if notifBusy then
		table.insert(notifQueue, {text = text, color = color, duration = duration})
		return
	end
	notifBusy = true
	showNotification(text, color, duration)
end

-- ============================================================================
-- ROD DETECTION SYSTEM (V4 Fix)
-- ============================================================================
--[[
	V4 FIX: Endi uchta manba tekshiriladi:
	1) Backpack ichidagi Tool nomi
	2) Character ishga tushirilgan Tool
	3) Workspace.FishingRods ichidagi Model (Userning custom rod modellari)
--]]
local function detectCurrentRod()
	local backpack = player:FindFirstChild("Backpack")
	local character = player.Character
	local fishingRodsFolder = Workspace:FindFirstChild("FishingRods")

	-- 1) Backpack dan nom bo'yicha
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

	-- 2) Character dan hozirgi equipped Tool
	if character then
		for _, item in ipairs(character:GetChildren()) do
			if item:IsA("Tool") then
				local rodInfo = RodData.GetByName(item.Name)
				if rodInfo then
					return rodInfo
				end
			end
		end

		-- 3) V4 FIX: Workspace.FishingRods ichidagi Model
		if fishingRodsFolder then
			for _, rodModel in ipairs(fishingRodsFolder:GetChildren()) do
				if rodModel:IsA("Model") then
					-- Model character ga weld qilinganmi?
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
							-- V4: model reference ni qo'shamiz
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
-- ROD EQUIPPING (V4 Fix)
-- ============================================================================
local function equipRod(rodInfo)
	if not rodInfo then
		warn("[FishingClient] equipRod: rodInfo = nil")
		return false
	end

	-- Avvalgi changalni tozalaymiz
	if State.currentRodModel then
		State.currentRodModel:Unequip()
		State.currentRodModel = nil
	end

	State.currentRod = rodInfo
	RodLabel.Text = "🎣 " .. (rodInfo.displayName or rodInfo.name or "Noma'lum")

	-- FishingAnimation moduli mavjud bo'lsa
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
			warn("[FishingClient] FishingAnimation.new() xato:", tostring(anim))
		end
	end

	-- Serverga xabar beramiz
	if Remotes.EquipRod then
		Remotes.EquipRod:FireServer(rodInfo.name or rodInfo.id)
	end

	return true
end

-- ============================================================================
-- FISHING LOGIC
-- ============================================================================
local function getWaterPosition()
	local character = player.Character
	if not character then return nil end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end

	local rayOrigin = hrp.Position + Vector3.new(0, 5, 0)
	local rayDirection = hrp.CFrame.LookVector * 30 + Vector3.new(0, -10, 0)

	local raycastParams = RaycastParams.new()
	raycastParams.FilterDescendantsInstances = {character}
	raycastParams.FilterType = Enum.RaycastFilterType.Blacklist

	local result = Workspace:Raycast(rayOrigin, rayDirection, raycastParams)
	if result then
		return result.Position, result.Normal
	end

	-- Fallback: oldinda 30 studs masofada
	return hrp.Position + hrp.CFrame.LookVector * 30, Vector3.new(0, 1, 0)
end

local function startFishing()
	if State.isFishing then return end
	if tick() < State.cooldownUntil then
		queueNotification("Kuting... (cooldown)", THEME.Warning, 1.5)
		return
	end

	local rodInfo = detectCurrentRod()
	if not rodInfo then
		queueNotification("Changalingizni tanlang!", THEME.Danger, 2)
		return
	end

	-- Changalni kiyish
	equipRod(rodInfo)

	local castPos, castNormal = getWaterPosition()
	if not castPos then
		queueNotification("Suv topilmadi!", THEME.Danger, 2)
		return
	end

	State.isFishing = true
	State.castStartTime = tick()
	FishButton.Text = "⏳ KUTISH..."
	FishButton.BackgroundColor3 = THEME.Warning

	-- Animatsiya: Cast
	if State.currentRodModel and State.currentRodModel.Cast then
		local ok = pcall(function()
			State.currentRodModel:Cast(castPos, castNormal or Vector3.new(0, 1, 0))
		end)
		if not ok then
			warn("[FishingClient] Cast animatsiya xatosi")
		end
	end

	-- Serverga yuborish
	if Remotes.CastRod then
		Remotes.CastRod:FireServer(castPos, castNormal)
	else
		warn("[FishingClient] CastRod remote ulanmagan!")
		State.isFishing = false
		FishButton.Text = "🎣 BALIQLASH"
		FishButton.BackgroundColor3 = THEME.AccentCyan
		return
	end
end

local function stopFishing()
	State.isFishing = false
	FishButton.Text = "🎣 BALIQLASH"
	FishButton.BackgroundColor3 = THEME.AccentCyan
	State.cooldownUntil = tick() + 1.5
end

-- ============================================================================
-- MINIGAME LOGIC
-- ============================================================================
local minigameConnection = nil
local minigamePointerPos = 0.5
local minigamePointerSpeed = 0.6
local minigamePointerDir = 1
local minigameZoneStart = 0.35
local minigameZoneEnd = 0.65
local minigameProgress = 0
local minigameTargetProgress = 100
local minigameActive = false

local function startMinigame(zoneWidth, duration, difficulty)
	if State.isMinigameActive then return end
	State.isMinigameActive = true
	minigameActive = true
	minigameProgress = 0
	minigamePointerPos = 0.5
	minigamePointerDir = 1
	minigamePointerSpeed = (difficulty or 1) * 0.5 + 0.3

	local zoneW = math.clamp(zoneWidth or 0.25, 0.1, 0.5)
	minigameZoneStart = 0.5 - zoneW / 2
	minigameZoneEnd = 0.5 + zoneW / 2

	MinigameZone.Size = UDim2.new(zoneW, 0, 1, 0)
	MinigameZone.Position = UDim2.new(minigameZoneStart, 0, 0, 0)
	MinigameFrame.Visible = true
	MinigameTitle.Text = "USHLANG! [SPACE yoki Click]"

	-- Pointer harakati
	if minigameConnection then
		minigameConnection:Disconnect()
		minigameConnection = nil
	end

	minigameConnection = RunService.RenderStepped:Connect(function(dt)
		if not minigameActive then return end
		minigamePointerPos += minigamePointerSpeed * minigamePointerDir * dt * 2
		if minigamePointerPos >= 1 then
			minigamePointerPos = 1
			minigamePointerDir = -1
		elseif minigamePointerPos <= 0 then
			minigamePointerPos = 0
			minigamePointerDir = 1
		end
		MinigamePointer.Position = UDim2.new(minigamePointerPos, -3, -0.2, 0)

		-- Progress
		if minigamePointerPos >= minigameZoneStart and minigamePointerPos <= minigameZoneEnd then
			minigameProgress += dt * 25
			MinigameBar.BackgroundColor3 = Color3.fromRGB(60, 80, 60)
		else
			minigameProgress -= dt * 15
			MinigameBar.BackgroundColor3 = Color3.fromRGB(80, 40, 40)
		end
		minigameProgress = math.clamp(minigameProgress, 0, minigameTargetProgress)
		MinigameZone.BackgroundColor3 = Color3.lerp(THEME.Danger, THEME.Success, minigameProgress / minigameTargetProgress)

		if minigameProgress >= minigameTargetProgress then
			minigameActive = false
			MinigameFrame.Visible = false
			if minigameConnection then
				minigameConnection:Disconnect()
				minigameConnection = nil
			end
			if Remotes.MinigameResult then
				Remotes.MinigameResult:FireServer(true)
			end
			State.isMinigameActive = false
		end
	end)

	-- Timeout
	task.delay(duration or 10, function()
		if not minigameActive then return end
		minigameActive = false
		MinigameFrame.Visible = false
		if minigameConnection then
			minigameConnection:Disconnect()
			minigameConnection = nil
		end
		if Remotes.MinigameResult then
			Remotes.MinigameResult:FireServer(false)
		end
		State.isMinigameActive = false
		queueNotification("Baliq qochib ketti!", THEME.Danger, 2)
	end)
end

local function onMinigameInput()
	if not minigameActive then return end
	-- SPACE bosilganda pointer tezligi o'zgaradi ("tormozlash" effekti)
	minigamePointerSpeed = math.max(0.1, minigamePointerSpeed * 0.7)
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.Space or input.UserInputType == Enum.UserInputType.MouseButton1 then
		onMinigameInput()
	end
end)

-- ============================================================================
-- REMOTE EVENT HANDLERS
-- ============================================================================
if Remotes.StartMinigame then
	Remotes.StartMinigame.OnClientEvent:Connect(function(zoneWidth, duration, difficulty)
		startMinigame(zoneWidth, duration, difficulty)
	end)
end

if Remotes.NotifyClient then
	Remotes.NotifyClient.OnClientEvent:Connect(function(message, msgType)
		local color = THEME.TextPrimary
		if msgType == "success" then color = THEME.Success
		elseif msgType == "error" then color = THEME.Danger
		elseif msgType == "warning" then color = THEME.Warning
		elseif msgType == "rare" then color = THEME.AccentPink
		elseif msgType == "legendary" then color = THEME.AccentGold
		end
		queueNotification(tostring(message), color, 3.5)
	end)
end

if Remotes.SyncData then
	Remotes.SyncData.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then return end
		State.playerData = data
		MoneyLabel.Text = "💰 " .. tostring(data.money or 0)
		LevelLabel.Text = "Lv. " .. tostring(data.level or 1)
		if data.equippedRod then
			local rodInfo = RodData.GetByName(data.equippedRod)
			if rodInfo then
				RodLabel.Text = "🎣 " .. (rodInfo.displayName or rodInfo.name)
			end
		end
	end)
end

-- ============================================================================
-- DATA FETCHING
-- ============================================================================
local function refreshPlayerData()
	if Remotes.GetPlayerData then
		local ok, data = pcall(function()
			return Remotes.GetPlayerData:InvokeServer()
		end)
		if ok and type(data) == "table" then
			State.playerData = data
			MoneyLabel.Text = "💰 " .. tostring(data.money or 0)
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

-- Dastlabki ma'lumotlarni yuklash
refreshPlayerData()

-- Har 10 sekundda yangilash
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
	-- Avvalgi changalni tozalaymiz
	if State.currentRodModel then
		State.currentRodModel:Unequip()
		State.currentRodModel = nil
	end
	State.currentRod = nil

	-- Character to'liq yuklanguncha kutamiz
	local hrp = character:WaitForChild("HumanoidRootPart", 5)
	if not hrp then return end

	-- Agar equipped rod bo'lsa, avtomatik kiyamiz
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
-- FISH BUTTON HANDLER
-- ============================================================================
FishButton.MouseButton1Click:Connect(function()
	if State.isFishing then
		stopFishing()
	else
		startFishing()
	end
end)

-- ============================================================================
-- KEYBOARD SHORTCUTS
-- ============================================================================
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.F then
		if State.isFishing then
			stopFishing()
		else
			startFishing()
		end
	end
end)

-- ============================================================================
-- INIT COMPLETE
-- ============================================================================
print("[FishingClient_Fixed_v4] Yuklandi! Remotes:")
for name, remote in pairs(Remotes) do
	print("  - " .. name .. ": " .. (remote and "OK" or "YO'Q"))
end
queueNotification("🎣 Fishing Client v4 ishga tushdi!", THEME.Success, 3)
