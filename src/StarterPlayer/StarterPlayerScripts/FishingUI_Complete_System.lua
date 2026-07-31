local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local FishingUI = {}

-- ============================================================
-- CONFIGURATION
-- ============================================================
local CONFIG = {
	DarkBg = Color3.fromRGB(10, 10, 26),
	DarkBgLight = Color3.fromRGB(13, 13, 43),
	DarkPanel = Color3.fromRGB(26, 26, 46),
	DarkOverlay = Color3.fromRGB(0, 0, 0),

	GradientCyan = Color3.fromRGB(0, 212, 255),
	GradientPurple = Color3.fromRGB(123, 47, 247),
	GradientPink = Color3.fromRGB(255, 45, 149),

	Green = Color3.fromRGB(0, 255, 136),
	Red = Color3.fromRGB(255, 68, 68),
	Orange = Color3.fromRGB(255, 170, 0),
	Yellow = Color3.fromRGB(255, 212, 0),
	White = Color3.fromRGB(255, 255, 255),
	Gray = Color3.fromRGB(170, 170, 170),
	DarkGray = Color3.fromRGB(102, 102, 102),

	Rarity = {
		Common = Color3.fromRGB(180, 180, 180),
		Uncommon = Color3.fromRGB(80, 220, 80),
		Rare = Color3.fromRGB(80, 150, 255),
		Epic = Color3.fromRGB(180, 80, 255),
		Legendary = Color3.fromRGB(255, 180, 30),
		Mythic = Color3.fromRGB(255, 50, 50),
		Secret = Color3.fromRGB(0, 255, 200),
	},

	TweenFast = TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	TweenNormal = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	TweenSlow = TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	TweenBounce = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	TweenBounceSlow = TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	TweenPulse = TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),

	FontBold = Enum.Font.GothamBold,
	FontBlack = Enum.Font.GothamBlack,
	FontMedium = Enum.Font.GothamMedium,
}

-- ============================================================
-- UTILITY FUNCTIONS
-- ============================================================
local function tween(obj, info, props)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local function createCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius or UDim.new(0, 12)
	c.Parent = parent
	return c
end

local function createStroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or CONFIG.GradientCyan
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.4
	s.Parent = parent
	return s
end

local function createGradient(parent, c1, c2, c3)
	local g = Instance.new("UIGradient")
	if c3 then
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c1),
			ColorSequenceKeypoint.new(0.5, c2),
			ColorSequenceKeypoint.new(1, c3),
		})
	else
		g.Color = ColorSequence.new(c1, c2)
	end
	g.Rotation = 90
	g.Parent = parent
	return g
end

local function getRarityColor(rarity)
	return CONFIG.Rarity[rarity] or CONFIG.Rarity.Common
end

local function getRarityName(rarity)
	local names = { Common = "COMMON", Uncommon = "UNCOMMON", Rare = "RARE", Epic = "EPIC", Legendary = "LEGENDARY", Mythic = "MYTHIC", Secret = "SECRET" }
	return names[rarity] or "COMMON"
end

local function isMobile()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- ============================================================
-- BASE BUILDER
-- ============================================================
local function newScreenGui(name, order)
	local sg = Instance.new("ScreenGui")
	sg.Name = name
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = order or 0
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = playerGui
	return sg
end

-- ============================================================
-- 1. HINT UI
-- ============================================================
local HintUI = {}
HintUI.active = false
HintUI.gui = nil

function HintUI.Init()
	if HintUI.gui then return end

	local sg = newScreenGui("FishingHintUI", 100)
	HintUI.gui = sg

	local frame = Instance.new("Frame")
	frame.Name = "HintFrame"
	frame.Size = UDim2.new(0, 280, 0, 64)
	frame.Position = UDim2.new(0.5, -140, 0.88, 0)
	frame.BackgroundColor3 = CONFIG.DarkBgLight
	frame.BackgroundTransparency = 0.2
	frame.BorderSizePixel = 0
	frame.ZIndex = 10
	frame.Parent = sg
	createCorner(frame, UDim.new(0, 16))

	local stroke = createStroke(frame, CONFIG.GradientCyan, 1, 0.4)
	HintUI.stroke = stroke

	local fishIcon = Instance.new("ImageLabel")
	fishIcon.Name = "FishIcon"
	fishIcon.Size = UDim2.new(0, 36, 0, 36)
	fishIcon.Position = UDim2.new(0, 14, 0.5, -18)
	fishIcon.BackgroundTransparency = 1
	fishIcon.Image = "rbxassetid://14102041324"
	fishIcon.ZIndex = 11
	fishIcon.Parent = frame

	local hintText = Instance.new("TextLabel")
	hintText.Name = "HintText"
	hintText.Size = UDim2.new(0, 200, 0, 30)
	hintText.Position = UDim2.new(0, 56, 0.5, -15)
	hintText.BackgroundTransparency = 1
	hintText.Text = "[E]  FISH"
	hintText.TextColor3 = CONFIG.White
	hintText.TextSize = 18
	hintText.Font = CONFIG.FontBold
	hintText.TextXAlignment = Enum.TextXAlignment.Left
	hintText.ZIndex = 11
	hintText.Parent = frame
	HintUI.hintText = hintText

	local bar = Instance.new("Frame")
	bar.Name = "GradientBar"
	bar.Size = UDim2.new(1, 0, 0, 3)
	bar.Position = UDim2.new(0, 0, 1, -3)
	bar.BackgroundColor3 = CONFIG.GradientCyan
	bar.BorderSizePixel = 0
	bar.ZIndex = 12
	bar.Parent = frame
	createGradient(bar, CONFIG.GradientCyan, CONFIG.GradientPurple, CONFIG.GradientPink)

	frame.Size = UDim2.new(0, 0, 0, 64)
	frame.Visible = false

	-- Gradient rotation
	task.spawn(function()
		local grad = bar:FindFirstChildOfClass("UIGradient")
		while grad and grad.Parent do
			for i = 0, 360, 2 do
				if not grad then return end
				grad.Rotation = i
				RunService.RenderStepped:Wait()
			end
		end
	end)
end

function HintUI.Show()
	if not HintUI.gui then HintUI.Init() end
	if HintUI.active then return end
	HintUI.active = true

	local frame = HintUI.gui:FindFirstChild("HintFrame")
	frame.Visible = true
	tween(frame, CONFIG.TweenSlow, { Size = UDim2.new(0, 280, 0, 64) })

	-- Pulse stroke
	task.spawn(function()
		while HintUI.active and HintUI.stroke do
			tween(HintUI.stroke, CONFIG.TweenPulse, { Transparency = 0.1 })
			task.wait(1)
			if not HintUI.stroke then break end
			tween(HintUI.stroke, CONFIG.TweenPulse, { Transparency = 0.4 })
			task.wait(1)
		end
	end)
end

function HintUI.Hide()
	if not HintUI.active then return end
	HintUI.active = false
	local frame = HintUI.gui:FindFirstChild("HintFrame")
	tween(frame, CONFIG.TweenNormal, { Size = UDim2.new(0, 0, 0, 64) }).Completed:Connect(function()
		if not HintUI.active then frame.Visible = false end
	end)
end

-- ============================================================
-- 2. MINIGAME UI
-- ============================================================
local MinigameUI = {}
MinigameUI.active = false
MinigameUI.gui = nil
MinigameUI.connections = {}

function MinigameUI.Init()
	if MinigameUI.gui then return end

	local sg = newScreenGui("FishingMinigameUI", 200)
	MinigameUI.gui = sg

	-- Overlay
	local overlay = Instance.new("Frame")
	overlay.Name = "Overlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = CONFIG.DarkOverlay
	overlay.BackgroundTransparency = 0.5
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 1
	overlay.Parent = sg
	MinigameUI.overlay = overlay

	-- Main Panel
	local panel = Instance.new("Frame")
	panel.Name = "MainPanel"
	panel.Size = UDim2.new(0, 600, 0, 360)
	panel.Position = UDim2.new(0.5, -300, 0.5, -180)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.BackgroundColor3 = CONFIG.DarkBg
	panel.BackgroundTransparency = 0.1
	panel.BorderSizePixel = 0
	panel.ZIndex = 10
	panel.Parent = sg
	createCorner(panel, UDim.new(0, 20))
	createStroke(panel, CONFIG.GradientCyan, 2, 0.3)
	MinigameUI.panel = panel

	-- === LEFT: Fish Info ===
	local left = Instance.new("Frame")
	left.Name = "LeftSection"
	left.Size = UDim2.new(0, 160, 0, 320)
	left.Position = UDim2.new(0, 20, 0, 20)
	left.BackgroundTransparency = 1
	left.ZIndex = 11
	left.Parent = panel

	local fishIconCont = Instance.new("Frame")
	fishIconCont.Name = "FishIconContainer"
	fishIconCont.Size = UDim2.new(0, 120, 0, 120)
	fishIconCont.Position = UDim2.new(0.5, -60, 0, 10)
	fishIconCont.BackgroundColor3 = CONFIG.DarkPanel
	fishIconCont.BackgroundTransparency = 0.5
	fishIconCont.BorderSizePixel = 0
	fishIconCont.ZIndex = 11
	fishIconCont.Parent = left
	createCorner(fishIconCont, UDim.new(0, 12))

	local fishIcon = Instance.new("ImageLabel")
	fishIcon.Name = "FishIcon"
	fishIcon.Size = UDim2.new(0, 100, 0, 100)
	fishIcon.Position = UDim2.new(0.5, -50, 0.5, -50)
	fishIcon.BackgroundTransparency = 1
	fishIcon.Image = "rbxassetid://14102041324"
	fishIcon.ZIndex = 12
	fishIcon.Parent = fishIconCont
	MinigameUI.fishIcon = fishIcon

	local fishName = Instance.new("TextLabel")
	fishName.Name = "FishName"
	fishName.Size = UDim2.new(1, 0, 0, 22)
	fishName.Position = UDim2.new(0, 0, 0, 140)
	fishName.BackgroundTransparency = 1
	fishName.Text = "Golden Marlin"
	fishName.TextColor3 = CONFIG.White
	fishName.TextSize = 16
	fishName.Font = CONFIG.FontBold
	fishName.ZIndex = 11
	fishName.Parent = left
	MinigameUI.fishName = fishName

	local rarityBadge = Instance.new("Frame")
	rarityBadge.Name = "RarityBadge"
	rarityBadge.Size = UDim2.new(0, 100, 0, 28)
	rarityBadge.Position = UDim2.new(0.5, -50, 0, 168)
	rarityBadge.BackgroundColor3 = CONFIG.Rarity.Legendary
	rarityBadge.BorderSizePixel = 0
	rarityBadge.ZIndex = 11
	rarityBadge.Parent = left
	createCorner(rarityBadge, UDim.new(0, 14))
	MinigameUI.rarityBadge = rarityBadge

	local rarityText = Instance.new("TextLabel")
	rarityText.Name = "RarityText"
	rarityText.Size = UDim2.new(1, 0, 1, 0)
	rarityText.BackgroundTransparency = 1
	rarityText.Text = "LEGENDARY"
	rarityText.TextColor3 = CONFIG.White
	rarityText.TextSize = 12
	rarityText.Font = CONFIG.FontBold
	rarityText.ZIndex = 12
	rarityText.Parent = rarityBadge
	MinigameUI.rarityText = rarityText

	local weightLabel = Instance.new("TextLabel")
	weightLabel.Name = "WeightLabel"
	weightLabel.Size = UDim2.new(1, 0, 0, 18)
	weightLabel.Position = UDim2.new(0, 0, 0, 206)
	weightLabel.BackgroundTransparency = 1
	weightLabel.Text = "12.5 kg"
	weightLabel.TextColor3 = CONFIG.Gray
	weightLabel.TextSize = 14
	weightLabel.Font = CONFIG.FontBold
	weightLabel.ZIndex = 11
	weightLabel.Parent = left
	MinigameUI.weightLabel = weightLabel

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Name = "ValueLabel"
	valueLabel.Size = UDim2.new(1, 0, 0, 18)
	valueLabel.Position = UDim2.new(0, 0, 0, 228)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Text = "$250"
	valueLabel.TextColor3 = CONFIG.Yellow
	valueLabel.TextSize = 14
	valueLabel.Font = CONFIG.FontBold
	valueLabel.ZIndex = 11
	valueLabel.Parent = left
	MinigameUI.valueLabel = valueLabel

	-- === CENTER: Tension Bar ===
	local center = Instance.new("Frame")
	center.Name = "CenterSection"
	center.Size = UDim2.new(0, 80, 0, 300)
	center.Position = UDim2.new(0.5, -40, 0, 20)
	center.BackgroundTransparency = 1
	center.ZIndex = 11
	center.Parent = panel

	local tensionBg = Instance.new("Frame")
	tensionBg.Name = "TensionBarBg"
	tensionBg.Size = UDim2.new(0, 50, 1, 0)
	tensionBg.Position = UDim2.new(0.5, -25, 0, 0)
	tensionBg.BackgroundColor3 = CONFIG.DarkPanel
	tensionBg.BorderSizePixel = 0
	tensionBg.ZIndex = 11
	tensionBg.Parent = center
	createCorner(tensionBg, UDim.new(0, 12))

	local sweetSpot = Instance.new("Frame")
	sweetSpot.Name = "SweetSpotZone"
	sweetSpot.Size = UDim2.new(1, -8, 0, 80)
	sweetSpot.Position = UDim2.new(0, 4, 0.35, 0)
	sweetSpot.BackgroundColor3 = CONFIG.Green
	sweetSpot.BackgroundTransparency = 0.4
	sweetSpot.BorderSizePixel = 0
	sweetSpot.ZIndex = 12
	sweetSpot.Parent = tensionBg
	createCorner(sweetSpot, UDim.new(0, 6))
	MinigameUI.sweetSpot = sweetSpot

	local sweetLine = Instance.new("Frame")
	sweetLine.Name = "SweetSpotLine"
	sweetLine.Size = UDim2.new(1, 0, 0, 2)
	sweetLine.Position = UDim2.new(0, 0, 0.5, -1)
	sweetLine.BackgroundColor3 = CONFIG.Green
	sweetLine.BackgroundTransparency = 0.2
	sweetLine.BorderSizePixel = 0
	sweetLine.ZIndex = 13
	sweetLine.Parent = sweetSpot

	local tensionFill = Instance.new("Frame")
	tensionFill.Name = "TensionFill"
	tensionFill.Size = UDim2.new(1, -8, 0, 0)
	tensionFill.Position = UDim2.new(0, 4, 1, -4)
	tensionFill.AnchorPoint = Vector2.new(0, 1)
	tensionFill.BackgroundColor3 = CONFIG.Green
	tensionFill.BorderSizePixel = 0
	tensionFill.ZIndex = 13
	tensionFill.Parent = tensionBg
	createCorner(tensionFill, UDim.new(0, 6))
	MinigameUI.tensionFill = tensionFill

	local fishInd = Instance.new("ImageLabel")
	fishInd.Name = "FishIndicator"
	fishInd.Size = UDim2.new(0, 44, 0, 44)
	fishInd.Position = UDim2.new(0.5, -22, 0, -22)
	fishInd.BackgroundTransparency = 1
	fishInd.Image = "rbxassetid://14102041324"
	fishInd.ZIndex = 14
	fishInd.Parent = tensionFill
	MinigameUI.fishIndicator = fishInd

	-- === RIGHT: Timer & Progress ===
	local right = Instance.new("Frame")
	right.Name = "RightSection"
	right.Size = UDim2.new(0, 120, 0, 300)
	right.Position = UDim2.new(1, -140, 0, 20)
	right.BackgroundTransparency = 1
	right.ZIndex = 11
	right.Parent = panel

	local timerLabel = Instance.new("TextLabel")
	timerLabel.Name = "TimerLabel"
	timerLabel.Size = UDim2.new(1, 0, 0, 80)
	timerLabel.Position = UDim2.new(0, 0, 0, 0)
	timerLabel.BackgroundTransparency = 1
	timerLabel.Text = "8"
	timerLabel.TextColor3 = CONFIG.White
	timerLabel.TextSize = 64
	timerLabel.Font = CONFIG.FontBlack
	timerLabel.ZIndex = 11
	timerLabel.Parent = right
	MinigameUI.timerLabel = timerLabel

	local secLabel = Instance.new("TextLabel")
	secLabel.Name = "SecondsLabel"
	secLabel.Size = UDim2.new(1, 0, 0, 20)
	secLabel.Position = UDim2.new(0, 0, 0, 70)
	secLabel.BackgroundTransparency = 1
	secLabel.Text = "seconds"
	secLabel.TextColor3 = CONFIG.DarkGray
	secLabel.TextSize = 12
	secLabel.Font = CONFIG.FontBold
	secLabel.ZIndex = 11
	secLabel.Parent = right

	local progBg = Instance.new("Frame")
	progBg.Name = "ProgressBarBg"
	progBg.Size = UDim2.new(0, 20, 0, 200)
	progBg.Position = UDim2.new(0.5, -10, 0, 100)
	progBg.BackgroundColor3 = CONFIG.DarkPanel
	progBg.BorderSizePixel = 0
	progBg.ZIndex = 11
	progBg.Parent = right
	createCorner(progBg, UDim.new(0, 12))

	local progFill = Instance.new("Frame")
	progFill.Name = "ProgressFill"
	progFill.Size = UDim2.new(1, -4, 0, 0)
	progFill.Position = UDim2.new(0, 2, 1, -2)
	progFill.AnchorPoint = Vector2.new(0, 1)
	progFill.BackgroundColor3 = CONFIG.GradientCyan
	progFill.BorderSizePixel = 0
	progFill.ZIndex = 12
	progFill.Parent = progBg
	createCorner(progFill, UDim.new(0, 6))
	createGradient(progFill, CONFIG.GradientCyan, CONFIG.GradientPurple)
	MinigameUI.progFill = progFill

	local spotInd = Instance.new("Frame")
	spotInd.Name = "SpotIndicator"
	spotInd.Size = UDim2.new(0, 16, 0, 16)
	spotInd.Position = UDim2.new(0.5, -8, 0.35, -8)
	spotInd.BackgroundColor3 = CONFIG.Green
	spotInd.BorderSizePixel = 0
	spotInd.ZIndex = 13
	spotInd.Parent = progBg
	createCorner(spotInd, UDim.new(0.5, 0))
	MinigameUI.spotIndicator = spotInd

	-- === BOTTOM: Click Zone ===
	local clickZone = Instance.new("TextButton")
	clickZone.Name = "ClickZone"
	clickZone.Size = UDim2.new(0, 400, 0, 70)
	clickZone.Position = UDim2.new(0.5, -200, 1, -90)
	clickZone.BackgroundColor3 = CONFIG.DarkPanel
	clickZone.BackgroundTransparency = 0.3
	clickZone.Text = "🖱 CLICK / TAP TO REEL!"
	clickZone.TextColor3 = CONFIG.Yellow
	clickZone.TextSize = 18
	clickZone.Font = CONFIG.FontBold
	clickZone.AutoButtonColor = false
	clickZone.ZIndex = 15
	clickZone.Parent = panel
	createCorner(clickZone, UDim.new(0, 12))
	createStroke(clickZone, CONFIG.Yellow, 1, 0.5)
	MinigameUI.clickZone = clickZone

	-- Surge flash frame
	local surgeFlash = Instance.new("Frame")
	surgeFlash.Name = "SurgeFlash"
	surgeFlash.Size = UDim2.new(1, 0, 1, 0)
	surgeFlash.BackgroundColor3 = CONFIG.Red
	surgeFlash.BackgroundTransparency = 1
	surgeFlash.BorderSizePixel = 0
	surgeFlash.ZIndex = 20
	surgeFlash.Parent = panel
	MinigameUI.surgeFlash = surgeFlash

	-- Initially hidden
	panel.Size = UDim2.new(0, 0, 0, 0)
	panel.Visible = false
	overlay.Visible = false
end

function MinigameUI.Show(fishInfo)
	if not MinigameUI.gui then MinigameUI.Init() end
	if MinigameUI.active then return end
	MinigameUI.active = true

	local rarityColor = getRarityColor(fishInfo.rarity)

	MinigameUI.fishIcon.Image = fishInfo.image or "rbxassetid://14102041324"
	MinigameUI.fishName.Text = fishInfo.fishName or "Unknown"
	MinigameUI.fishName.TextColor3 = rarityColor
	MinigameUI.rarityBadge.BackgroundColor3 = rarityColor
	MinigameUI.rarityText.Text = getRarityName(fishInfo.rarity)
	MinigameUI.weightLabel.Text = (fishInfo.weight or 0) .. " kg"
	MinigameUI.valueLabel.Text = "$" .. (fishInfo.value or 0)

	MinigameUI.panel.Visible = true
	MinigameUI.overlay.Visible = true

	-- Animate in
	tween(MinigameUI.panel, CONFIG.TweenBounceSlow, {
		Size = UDim2.new(0, 600, 0, 360),
	})
end

function MinigameUI.Update(tension, sweetSpotMin, sweetSpotMax, isSurging, timeAlive, duration, isInSweetSpot)
	if not MinigameUI.active then return end

	local panel = MinigameUI.panel
	local fillHeight = math.clamp(tension / 100, 0, 1) * 260

	MinigameUI.tensionFill.Size = UDim2.new(1, -8, 0, fillHeight)
	MinigameUI.tensionFill.Position = UDim2.new(0, 4, 1, -4 - (260 - fillHeight))

	-- Color based on position
	if isInSweetSpot then
		MinigameUI.tensionFill.BackgroundColor3 = CONFIG.Green
	elseif tension < sweetSpotMin then
		MinigameUI.tensionFill.BackgroundColor3 = CONFIG.Red
	else
		MinigameUI.tensionFill.BackgroundColor3 = CONFIG.Orange
	end

	-- Update sweet spot visual
	local spotSize = (sweetSpotMax - sweetSpotMin) / 100 * 260
	local spotPos = 1 - (sweetSpotMax / 100)
	MinigameUI.sweetSpot.Size = UDim2.new(1, -8, 0, spotSize)
	MinigameUI.sweetSpot.Position = UDim2.new(0, 4, spotPos, 0)
	MinigameUI.spotIndicator.Position = UDim2.new(0.5, -8, spotPos + (sweetSpotMax - sweetSpotMin) / 200, 0)

	-- Timer
	local remaining = math.ceil(duration - timeAlive)
	MinigameUI.timerLabel.Text = tostring(math.max(0, remaining))

	-- Progress
	local progress = math.clamp(timeAlive / duration, 0, 1)
	MinigameUI.progFill.Size = UDim2.new(1, -4, progress, 0)

	-- Surge flash
	if isSurging then
		tween(MinigameUI.surgeFlash, CONFIG.TweenFast, { BackgroundTransparency = 0.7 })
		MinigameUI.clickZone.Text = "🔥 SURGE! CLICK FAST!"
		MinigameUI.clickZone.TextColor3 = CONFIG.Red
	else
		tween(MinigameUI.surgeFlash, CONFIG.TweenFast, { BackgroundTransparency = 1 })
		if isInSweetSpot then
			MinigameUI.clickZone.Text = "✅ PERFECT! KEEP GOING!"
			MinigameUI.clickZone.TextColor3 = CONFIG.Green
		else
			MinigameUI.clickZone.Text = "🖱 CLICK / TAP TO REEL!"
			MinigameUI.clickZone.TextColor3 = CONFIG.Yellow
		end
	end

	-- Sweet spot pulse
	if isInSweetSpot then
		MinigameUI.sweetSpot.BackgroundTransparency = 0.3 + math.sin(tick() * 6) * 0.1
	else
		MinigameUI.sweetSpot.BackgroundTransparency = 0.5
	end
end

function MinigameUI.FlashSurge()
	if not MinigameUI.active then return end
	local flash = MinigameUI.surgeFlash
	flash.BackgroundTransparency = 0.5
	tween(flash, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
end

function MinigameUI.PulseClickZone()
	if not MinigameUI.active then return end
	local zone = MinigameUI.clickZone
	local originalSize = zone.Size
	tween(zone, CONFIG.TweenFast, { Size = UDim2.new(0, 420, 0, 80) })
	task.delay(0.1, function()
		tween(zone, CONFIG.TweenFast, { Size = originalSize })
	end)
end

function MinigameUI.Hide()
	if not MinigameUI.active then return end
	MinigameUI.active = false

	for _, conn in ipairs(MinigameUI.connections) do
		if typeof(conn) == "RBXScriptConnection" then conn:Disconnect() end
	end
	table.clear(MinigameUI.connections)

	tween(MinigameUI.panel, CONFIG.TweenNormal, {
		Size = UDim2.new(0, 0, 0, 0),
	}).Completed:Connect(function()
		MinigameUI.panel.Visible = false
		MinigameUI.overlay.Visible = false
	end)
end

-- ============================================================
-- 3. RESULT POPUP UI
-- ============================================================
local ResultUI = {}
ResultUI.active = false
ResultUI.gui = nil
ResultUI.glowConnection = nil

function ResultUI.Init()
	if ResultUI.gui then return end

	local sg = newScreenGui("FishingResultUI", 300)
	ResultUI.gui = sg

	local overlay = Instance.new("Frame")
	overlay.Name = "Overlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = CONFIG.DarkOverlay
	overlay.BackgroundTransparency = 0.6
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 1
	overlay.Parent = sg
	ResultUI.overlay = overlay

	local card = Instance.new("Frame")
	card.Name = "ResultCard"
	card.Size = UDim2.new(0, 0, 0, 0)
	card.Position = UDim2.new(0.5, 0, 0.5, 0)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.BackgroundColor3 = CONFIG.DarkBgLight
	card.BackgroundTransparency = 1
	card.BorderSizePixel = 0
	card.ZIndex = 10
	card.Parent = sg
	createCorner(card, UDim.new(0, 24))
	ResultUI.card = card

	local cardStroke = createStroke(card, CONFIG.Rarity.Legendary, 2, 0.3)
	ResultUI.cardStroke = cardStroke

	local particles = Instance.new("Frame")
	particles.Name = "Particles"
	particles.Size = UDim2.new(1, 0, 1, 0)
	particles.BackgroundTransparency = 1
	particles.ZIndex = 15
	particles.Parent = card
	ResultUI.particles = particles

	local fishIcon = Instance.new("ImageLabel")
	fishIcon.Name = "FishIcon"
	fishIcon.Size = UDim2.new(0, 0, 0, 0)
	fishIcon.Position = UDim2.new(0.5, 0, 0, 60)
	fishIcon.AnchorPoint = Vector2.new(0.5, 0)
	fishIcon.BackgroundTransparency = 1
	fishIcon.Image = "rbxassetid://14102041324"
	fishIcon.ZIndex = 12
	fishIcon.Parent = card
	ResultUI.fishIcon = fishIcon

	local glowRing = Instance.new("Frame")
	glowRing.Name = "GlowRing"
	glowRing.Size = UDim2.new(0, 220, 0, 220)
	glowRing.Position = UDim2.new(0.5, -110, 0, 20)
	glowRing.BackgroundTransparency = 1
	glowRing.ZIndex = 11
	glowRing.Parent = card
	createCorner(glowRing, UDim.new(0.5, 0))
	ResultUI.glowRing = glowRing

	local glowStroke = createStroke(glowRing, CONFIG.Rarity.Legendary, 3, 0.5)
	ResultUI.glowStroke = glowStroke

	local caughtText = Instance.new("TextLabel")
	caughtText.Name = "CaughtText"
	caughtText.Size = UDim2.new(1, 0, 0, 40)
	caughtText.Position = UDim2.new(0, 0, 0, 220)
	caughtText.BackgroundTransparency = 1
	caughtText.Text = "CAUGHT!"
	caughtText.TextColor3 = CONFIG.White
	caughtText.TextSize = 36
	caughtText.Font = CONFIG.FontBlack
	caughtText.ZIndex = 12
	caughtText.Parent = card
	ResultUI.caughtText = caughtText

	local fishName = Instance.new("TextLabel")
	fishName.Name = "FishName"
	fishName.Size = UDim2.new(1, 0, 0, 30)
	fishName.Position = UDim2.new(0, 0, 0, 262)
	fishName.BackgroundTransparency = 1
	fishName.Text = "Golden Marlin"
	fishName.TextColor3 = CONFIG.White
	fishName.TextSize = 24
	fishName.Font = CONFIG.FontBold
	fishName.ZIndex = 12
	fishName.Parent = card
	ResultUI.fishName = fishName

	local rarityBadge = Instance.new("Frame")
	rarityBadge.Name = "RarityBadge"
	rarityBadge.Size = UDim2.new(0, 120, 0, 32)
	rarityBadge.Position = UDim2.new(0.5, -60, 0, 300)
	rarityBadge.BackgroundColor3 = CONFIG.Rarity.Legendary
	rarityBadge.BorderSizePixel = 0
	rarityBadge.ZIndex = 12
	rarityBadge.Parent = card
	createCorner(rarityBadge, UDim.new(0, 16))
	ResultUI.rarityBadge = rarityBadge

	local rarityBadgeText = Instance.new("TextLabel")
	rarityBadgeText.Name = "RarityBadgeText"
	rarityBadgeText.Size = UDim2.new(1, 0, 1, 0)
	rarityBadgeText.BackgroundTransparency = 1
	rarityBadgeText.Text = "LEGENDARY"
	rarityBadgeText.TextColor3 = CONFIG.White
	rarityBadgeText.TextSize = 14
	rarityBadgeText.Font = CONFIG.FontBold
	rarityBadgeText.ZIndex = 13
	rarityBadgeText.Parent = rarityBadge
	ResultUI.rarityBadgeText = rarityBadgeText

	-- Info row
	local infoRow = Instance.new("Frame")
	infoRow.Name = "InfoRow"
	infoRow.Size = UDim2.new(0, 300, 0, 60)
	infoRow.Position = UDim2.new(0.5, -150, 0, 350)
	infoRow.BackgroundTransparency = 1
	infoRow.ZIndex = 12
	infoRow.Parent = card

	local weightCard = Instance.new("Frame")
	weightCard.Name = "WeightCard"
	weightCard.Size = UDim2.new(0, 140, 0, 60)
	weightCard.Position = UDim2.new(0, 0, 0, 0)
	weightCard.BackgroundColor3 = CONFIG.DarkPanel
	weightCard.BackgroundTransparency = 0.5
	weightCard.BorderSizePixel = 0
	weightCard.ZIndex = 12
	weightCard.Parent = infoRow
	createCorner(weightCard, UDim.new(0, 12))

	local weightValue = Instance.new("TextLabel")
	weightValue.Name = "WeightValue"
	weightValue.Size = UDim2.new(1, 0, 1, 0)
	weightValue.BackgroundTransparency = 1
	weightValue.Text = "12.5 kg"
	weightValue.TextColor3 = CONFIG.White
	weightValue.TextSize = 14
	weightValue.Font = CONFIG.FontBold
	weightValue.ZIndex = 13
	weightValue.Parent = weightCard
	ResultUI.weightValue = weightValue

	local valueCard = Instance.new("Frame")
	valueCard.Name = "ValueCard"
	valueCard.Size = UDim2.new(0, 140, 0, 60)
	valueCard.Position = UDim2.new(1, -140, 0, 0)
	valueCard.BackgroundColor3 = CONFIG.DarkPanel
	valueCard.BackgroundTransparency = 0.5
	valueCard.BorderSizePixel = 0
	valueCard.ZIndex = 12
	valueCard.Parent = infoRow
	createCorner(valueCard, UDim.new(0, 12))

	local valueAmount = Instance.new("TextLabel")
	valueAmount.Name = "ValueAmount"
	valueAmount.Size = UDim2.new(1, 0, 1, 0)
	valueAmount.BackgroundTransparency = 1
	valueAmount.Text = "$250"
	valueAmount.TextColor3 = CONFIG.Yellow
	valueAmount.TextSize = 14
	valueAmount.Font = CONFIG.FontBold
	valueAmount.ZIndex = 13
	valueAmount.Parent = valueCard
	ResultUI.valueAmount = valueAmount

	local continueBtn = Instance.new("TextButton")
	continueBtn.Name = "ContinueButton"
	continueBtn.Size = UDim2.new(0, 280, 0, 50)
	continueBtn.Position = UDim2.new(0.5, -140, 1, -70)
	continueBtn.BackgroundColor3 = CONFIG.GradientCyan
	continueBtn.Text = "CONTINUE"
	continueBtn.TextColor3 = CONFIG.White
	continueBtn.TextSize = 18
	continueBtn.Font = CONFIG.FontBold
	continueBtn.AutoButtonColor = false
	continueBtn.ZIndex = 13
	continueBtn.Parent = card
	createCorner(continueBtn, UDim.new(0, 12))
	createGradient(continueBtn, CONFIG.GradientCyan, CONFIG.GradientPurple)
	ResultUI.continueBtn = continueBtn

	continueBtn.MouseEnter:Connect(function()
		tween(continueBtn, CONFIG.TweenFast, { Size = UDim2.new(0, 290, 0, 54) })
	end)
	continueBtn.MouseLeave:Connect(function()
		tween(continueBtn, CONFIG.TweenFast, { Size = UDim2.new(0, 280, 0, 50) })
	end)
	continueBtn.MouseButton1Click:Connect(function()
		ResultUI.Hide()
	end)

	card.Visible = false
	overlay.Visible = false
end

function ResultUI.SpawnParticles(color, count)
	for i = 1, count do
		local p = Instance.new("Frame")
		p.Name = "Particle_" .. i
		p.Size = UDim2.new(0, math.random(4, 12), 0, math.random(4, 12))
		p.Position = UDim2.new(0.5, 0, 0.5, 0)
		p.BackgroundColor3 = color
		p.BorderSizePixel = 0
		p.ZIndex = 15
		p.Parent = ResultUI.particles
		createCorner(p, UDim.new(0.5, 0))

		local angle = math.random() * math.pi * 2
		local dist = math.random(100, 250)
		local dur = math.random(80, 120) / 100

		tween(p, TweenInfo.new(dur, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, math.cos(angle) * dist, 0.5, math.sin(angle) * dist),
			BackgroundTransparency = 1,
		}).Completed:Connect(function()
			p:Destroy()
		end)
	end
end

function ResultUI.ShowSuccess(fishInfo)
	if not ResultUI.gui then ResultUI.Init() end
	if ResultUI.active then return end
	ResultUI.active = true

	local rarityColor = getRarityColor(fishInfo.rarity)

	ResultUI.fishIcon.Image = fishInfo.image or "rbxassetid://14102041324"
	ResultUI.fishName.Text = fishInfo.fishName or "Unknown Fish"
	ResultUI.fishName.TextColor3 = rarityColor
	ResultUI.caughtText.Text = "CAUGHT!"
	ResultUI.caughtText.TextColor3 = CONFIG.White
	ResultUI.rarityBadge.BackgroundColor3 = rarityColor
	ResultUI.rarityBadgeText.Text = getRarityName(fishInfo.rarity)
	ResultUI.weightValue.Text = (fishInfo.weight or 0) .. " kg"
	ResultUI.valueAmount.Text = "$" .. (fishInfo.value or 0)
	ResultUI.cardStroke.Color = rarityColor
	ResultUI.glowStroke.Color = rarityColor
	ResultUI.continueBtn.Text = "CONTINUE"

	local btnGrad = ResultUI.continueBtn:FindFirstChildOfClass("UIGradient")
	if btnGrad then
		btnGrad.Color = ColorSequence.new(CONFIG.GradientCyan, CONFIG.GradientPurple)
	end

	ResultUI.card.Size = UDim2.new(0, 0, 0, 0)
	ResultUI.card.BackgroundTransparency = 1
	ResultUI.card.Visible = true
	ResultUI.overlay.Visible = true

	tween(ResultUI.card, CONFIG.TweenBounceSlow, {
		Size = UDim2.new(0, 420, 0, 500),
		BackgroundTransparency = 0.1,
	})

	task.delay(0.2, function()
		tween(ResultUI.fishIcon, TweenInfo.new(0.4, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, 180, 0, 180),
			Position = UDim2.new(0.5, -90, 0, 60),
		})
	end)

	ResultUI.glowConnection = RunService.RenderStepped:Connect(function()
		if ResultUI.glowRing then
			ResultUI.glowRing.Rotation = (ResultUI.glowRing.Rotation + 1) % 360
			ResultUI.glowStroke.Transparency = 0.3 + (math.sin(tick() * 3) * 0.2)
		end
	end)

	ResultUI.SpawnParticles(rarityColor, 12)

	if fishInfo.rarity == "Secret" then
		task.spawn(function()
			while ResultUI.active do
				local hue = (tick() * 0.5) % 1
				local rc = Color3.fromHSV(hue, 1, 1)
				ResultUI.cardStroke.Color = rc
				ResultUI.glowStroke.Color = rc
				ResultUI.fishName.TextColor3 = rc
				task.wait(0.05)
			end
		end)
	end
end

function ResultUI.ShowFailure(fishInfo)
	if not ResultUI.gui then ResultUI.Init() end
	if ResultUI.active then return end
	ResultUI.active = true

	ResultUI.fishIcon.Image = fishInfo.image or "rbxassetid://14102041324"
	ResultUI.fishName.Text = fishInfo.fishName or "Unknown Fish"
	ResultUI.fishName.TextColor3 = CONFIG.Gray
	ResultUI.caughtText.Text = "ESCAPED!"
	ResultUI.caughtText.TextColor3 = CONFIG.Red
	ResultUI.rarityBadge.BackgroundColor3 = CONFIG.Gray
	ResultUI.rarityBadgeText.Text = "MISSED"
	ResultUI.weightValue.Text = "-- kg"
	ResultUI.valueAmount.Text = "$0"
	ResultUI.cardStroke.Color = CONFIG.Red
	ResultUI.glowStroke.Color = CONFIG.Red
	ResultUI.continueBtn.Text = "TRY AGAIN"
	ResultUI.continueBtn.BackgroundColor3 = CONFIG.Red

	local btnGrad = ResultUI.continueBtn:FindFirstChildOfClass("UIGradient")
	if btnGrad then btnGrad:Destroy() end

	ResultUI.card.Size = UDim2.new(0, 0, 0, 0)
	ResultUI.card.BackgroundTransparency = 1
	ResultUI.card.Visible = true
	ResultUI.overlay.Visible = true

	tween(ResultUI.card, CONFIG.TweenNormal, {
		Size = UDim2.new(0, 320, 0, 280),
		BackgroundTransparency = 0.1,
	})

	-- Shake
	task.spawn(function()
		local orig = ResultUI.card.Position
		for i = 1, 6 do
			ResultUI.card.Position = orig + UDim2.new(0, (i % 2 == 0 and 5 or -5), 0, 0)
			task.wait(0.05)
		end
		ResultUI.card.Position = orig
	end)
end

function ResultUI.Hide()
	if not ResultUI.active then return end
	ResultUI.active = false

	if ResultUI.glowConnection then
		ResultUI.glowConnection:Disconnect()
		ResultUI.glowConnection = nil
	end

	tween(ResultUI.card, CONFIG.TweenNormal, {
		Size = UDim2.new(0, 0, 0, 0),
		BackgroundTransparency = 1,
	}).Completed:Connect(function()
		ResultUI.card.Visible = false
		ResultUI.overlay.Visible = false
		for _, c in ipairs(ResultUI.particles:GetChildren()) do
			c:Destroy()
		end
	end)
end

function ResultUI.IsVisible()
	return ResultUI.active
end

-- ============================================================
-- 4. NOTIFICATION SYSTEM
-- ============================================================
local NotifUI = {}
NotifUI.gui = nil
NotifUI.queue = {}
NotifUI.active = false

function NotifUI.Init()
	if NotifUI.gui then return end

	local sg = newScreenGui("FishingNotifUI", 400)
	NotifUI.gui = sg

	local container = Instance.new("Frame")
	container.Name = "Container"
	container.Size = UDim2.new(0, 340, 1, 0)
	container.Position = UDim2.new(1, -360, 0, 80)
	container.BackgroundTransparency = 1
	container.ZIndex = 10
	container.Parent = sg
	NotifUI.container = container
end

function NotifUI.Show(data)
	if not NotifUI.gui then NotifUI.Init() end

	table.insert(NotifUI.queue, data)
	if NotifUI.active then return end

	NotifUI.active = true

	local function showNext()
		if #NotifUI.queue == 0 then
			NotifUI.active = false
			return
		end

		local notif = table.remove(NotifUI.queue, 1)
		local color = notif.color or CONFIG.GradientCyan

		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, 0, 0, 70)
		frame.Position = UDim2.new(1, 20, 0, 0)
		frame.BackgroundColor3 = CONFIG.DarkBgLight
		frame.BackgroundTransparency = 0.15
		frame.BorderSizePixel = 0
		frame.ZIndex = 11
		frame.Parent = NotifUI.container
		createCorner(frame, UDim.new(0, 12))
		createStroke(frame, color, 1, 0.4)

		local icon = Instance.new("ImageLabel")
		icon.Size = UDim2.new(0, 40, 0, 40)
		icon.Position = UDim2.new(0, 12, 0.5, -20)
		icon.BackgroundTransparency = 1
		icon.Image = notif.icon or "rbxassetid://14102041324"
		icon.ZIndex = 12
		icon.Parent = frame

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(0, 260, 0, 22)
		title.Position = UDim2.new(0, 60, 0, 10)
		title.BackgroundTransparency = 1
		title.Text = notif.title or "Notification"
		title.TextColor3 = color
		title.TextSize = 16
		title.Font = CONFIG.FontBold
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.ZIndex = 12
		title.Parent = frame

		local msg = Instance.new("TextLabel")
		msg.Size = UDim2.new(0, 260, 0, 18)
		msg.Position = UDim2.new(0, 60, 0, 34)
		msg.BackgroundTransparency = 1
		msg.Text = notif.message or ""
		msg.TextColor3 = CONFIG.Gray
		msg.TextSize = 13
		msg.Font = CONFIG.FontMedium
		msg.TextXAlignment = Enum.TextXAlignment.Left
		msg.TextWrapped = true
		msg.ZIndex = 12
		msg.Parent = frame

		-- Slide in
		tween(frame, CONFIG.TweenSlow, { Position = UDim2.new(0, 0, 0, 0) })

		task.delay(notif.duration or 3, function()
			tween(frame, CONFIG.TweenNormal, { Position = UDim2.new(1, 20, 0, 0) }).Completed:Connect(function()
				frame:Destroy()
				-- Shift remaining notifs up
				for _, child in ipairs(NotifUI.container:GetChildren()) do
					if child:IsA("Frame") then
						tween(child, CONFIG.TweenFast, { Position = child.Position - UDim2.new(0, 0, 0, 80) })
					end
				end
				showNext()
			end)
		end)
	end

	showNext()
end

-- ============================================================
-- 5. FISHDEX / CATALOG UI
-- ============================================================
local FishDexUI = {}
FishDexUI.gui = nil
FishDexUI.active = false
FishDexUI.currentFilter = "All"
FishDexUI.fishData = {}

function FishDexUI.Init()
	if FishDexUI.gui then return end

	local sg = newScreenGui("FishDexUI", 250)
	FishDexUI.gui = sg

	local overlay = Instance.new("Frame")
	overlay.Name = "Overlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = CONFIG.DarkOverlay
	overlay.BackgroundTransparency = 0.7
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 1
	overlay.Parent = sg

	local main = Instance.new("Frame")
	main.Name = "MainPanel"
	main.Size = UDim2.new(0, 900, 0, 600)
	main.Position = UDim2.new(0.5, -450, 0.5, -300)
	main.AnchorPoint = Vector2.new(0.5, 0.5)
	main.BackgroundColor3 = CONFIG.DarkBg
	main.BackgroundTransparency = 0.05
	main.BorderSizePixel = 0
	main.ZIndex = 10
	main.Parent = sg
	createCorner(main, UDim.new(0, 20))
	createStroke(main, CONFIG.GradientPurple, 2, 0.3)
	FishDexUI.main = main

	-- Title
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0, 300, 0, 40)
	title.Position = UDim2.new(0, 30, 0, 15)
	title.BackgroundTransparency = 1
	title.Text = "🐟 FISH DEX"
	title.TextColor3 = CONFIG.GradientCyan
	title.TextSize = 28
	title.Font = CONFIG.FontBlack
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 11
	title.Parent = main

	-- Close button
	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 40, 0, 40)
	closeBtn.Position = UDim2.new(1, -50, 0, 15)
	closeBtn.BackgroundColor3 = CONFIG.Red
	closeBtn.Text = "✕"
	closeBtn.TextColor3 = CONFIG.White
	closeBtn.TextSize = 20
	closeBtn.Font = CONFIG.FontBold
	closeBtn.AutoButtonColor = false
	closeBtn.ZIndex = 11
	closeBtn.Parent = main
	createCorner(closeBtn, UDim.new(0.5, 0))
	closeBtn.MouseButton1Click:Connect(function()
		FishDexUI.Hide()
	end)

	-- Filter tabs
	local filterFrame = Instance.new("Frame")
	filterFrame.Size = UDim2.new(0, 500, 0, 36)
	filterFrame.Position = UDim2.new(0, 30, 0, 60)
	filterFrame.BackgroundTransparency = 1
	filterFrame.ZIndex = 11
	filterFrame.Parent = main
	FishDexUI.filterFrame = filterFrame

	local filters = {"All", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret"}
	local filterBtns = {}
	for i, f in ipairs(filters) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, 70, 1, 0)
		btn.Position = UDim2.new(0, (i-1) * 80, 0, 0)
		btn.BackgroundColor3 = CONFIG.DarkPanel
		btn.Text = f
		btn.TextColor3 = CONFIG.Gray
		btn.TextSize = 12
		btn.Font = CONFIG.FontBold
		btn.AutoButtonColor = false
		btn.ZIndex = 12
		btn.Parent = filterFrame
		createCorner(btn, UDim.new(0, 8))
		filterBtns[f] = btn

		btn.MouseButton1Click:Connect(function()
			FishDexUI.currentFilter = f
			FishDexUI.RefreshGrid()
			-- Update active style
			for name, b in pairs(filterBtns) do
				if name == f then
					b.BackgroundColor3 = getRarityColor(name)
					b.TextColor3 = CONFIG.White
				else
					b.BackgroundColor3 = CONFIG.DarkPanel
					b.TextColor3 = CONFIG.Gray
				end
			end
		end)
	end
	filterBtns["All"].BackgroundColor3 = CONFIG.GradientCyan
	filterBtns["All"].TextColor3 = CONFIG.White

	-- Scroll frame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "FishGrid"
	scroll.Size = UDim2.new(1, -40, 1, -120)
	scroll.Position = UDim2.new(0, 20, 0, 100)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = CONFIG.GradientPurple
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.ZIndex = 11
	scroll.Parent = main
	FishDexUI.scroll = scroll

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(0, 160, 0, 200)
	gridLayout.CellPadding = UDim2.new(0, 12, 0, 12)
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = scroll

	local function updateCanvas()
		local content = gridLayout.AbsoluteContentSize
		scroll.CanvasSize = UDim2.new(0, 0, 0, content.Y + 20)
	end
	gridLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)

	-- Detail panel (right side)
	local detailPanel = Instance.new("Frame")
	detailPanel.Name = "DetailPanel"
	detailPanel.Size = UDim2.new(0, 280, 1, -120)
	detailPanel.Position = UDim2.new(1, -300, 0, 100)
	detailPanel.BackgroundColor3 = CONFIG.DarkPanel
	detailPanel.BackgroundTransparency = 0.5
	detailPanel.BorderSizePixel = 0
	detailPanel.ZIndex = 11
	detailPanel.Parent = main
	createCorner(detailPanel, UDim.new(0, 16))
	FishDexUI.detailPanel = detailPanel

	local detailText = Instance.new("TextLabel")
	detailText.Size = UDim2.new(1, -20, 1, -20)
	detailText.Position = UDim2.new(0, 10, 0, 10)
	detailText.BackgroundTransparency = 1
	detailText.Text = "Baliqni tanlang..."
	detailText.TextColor3 = CONFIG.Gray
	detailText.TextSize = 14
	detailText.Font = CONFIG.FontMedium
	detailText.TextWrapped = true
	detailText.TextYAlignment = Enum.TextYAlignment.Top
	detailText.ZIndex = 12
	detailText.Parent = detailPanel
	FishDexUI.detailText = detailText

	-- Initially hidden
	main.Visible = false
	overlay.Visible = false
end

function FishDexUI.SetData(fishList)
	FishDexUI.fishData = fishList or {}
end

function FishDexUI.RefreshGrid()
	if not FishDexUI.scroll then return end

	for _, child in ipairs(FishDexUI.scroll:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextButton") then
			child:Destroy()
		end
	end

	for i, fish in ipairs(FishDexUI.fishData) do
		if FishDexUI.currentFilter ~= "All" and fish.rarity ~= FishDexUI.currentFilter then
			continue
		end

		local card = Instance.new("TextButton")
		card.Size = UDim2.new(0, 160, 0, 200)
		card.BackgroundColor3 = CONFIG.DarkPanel
		card.BackgroundTransparency = 0.4
		card.Text = ""
		card.AutoButtonColor = false
		card.ZIndex = 12
		card.Parent = FishDexUI.scroll
		createCorner(card, UDim.new(0, 12))

		local rarityColor = getRarityColor(fish.rarity)
		createStroke(card, rarityColor, 1, 0.5)

		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(0, 100, 0, 100)
		img.Position = UDim2.new(0.5, -50, 0, 10)
		img.BackgroundTransparency = 1
		img.Image = fish.image or "rbxassetid://14102041324"
		img.ZIndex = 13
		img.Parent = card

		local name = Instance.new("TextLabel")
		name.Size = UDim2.new(1, -10, 0, 20)
		name.Position = UDim2.new(0, 5, 0, 115)
		name.BackgroundTransparency = 1
		name.Text = fish.fishName or "???"
		name.TextColor3 = CONFIG.White
		name.TextSize = 14
		name.Font = CONFIG.FontBold
		name.TextWrapped = true
		name.ZIndex = 13
		name.Parent = card

		local rarity = Instance.new("TextLabel")
		rarity.Size = UDim2.new(1, -10, 0, 16)
		rarity.Position = UDim2.new(0, 5, 0, 138)
		rarity.BackgroundTransparency = 1
		rarity.Text = fish.rarity or "Common"
		rarity.TextColor3 = rarityColor
		rarity.TextSize = 12
		rarity.Font = CONFIG.FontBold
		rarity.ZIndex = 13
		rarity.Parent = card

		local caught = Instance.new("TextLabel")
		caught.Size = UDim2.new(1, -10, 0, 16)
		caught.Position = UDim2.new(0, 5, 0, 158)
		caught.BackgroundTransparency = 1
		caught.Text = fish.caught and "✅ Tutildi" or "❌ Tutilmagan"
		caught.TextColor3 = fish.caught and CONFIG.Green or CONFIG.Red
		caught.TextSize = 11
		caught.Font = CONFIG.FontMedium
		caught.ZIndex = 13
		caught.Parent = card

		card.MouseButton1Click:Connect(function()
			FishDexUI.detailText.Text = string.format(
				"<font size=\"24\">%s</font>\n<font color=\"%s\">%s</font>\n\nOg'irlik: %s kg\nQiymat: $%s\n\n%s",
				fish.fishName or "???",
				tostring(rarityColor),
				fish.rarity or "Common",
				tostring(fish.weight or 0),
				tostring(fish.value or 0),
				fish.description or "Tavsif yo'q."
			)
		end)
	end
end

function FishDexUI.Show()
	if not FishDexUI.gui then FishDexUI.Init() end
	if FishDexUI.active then return end
	FishDexUI.active = true

	FishDexUI.main.Visible = true
	FishDexUI.gui.Overlay.Visible = true

	FishDexUI.main.Size = UDim2.new(0, 0, 0, 0)
	tween(FishDexUI.main, CONFIG.TweenBounceSlow, { Size = UDim2.new(0, 900, 0, 600) })

	FishDexUI.RefreshGrid()
end

function FishDexUI.Hide()
	if not FishDexUI.active then return end
	FishDexUI.active = false

	tween(FishDexUI.main, CONFIG.TweenNormal, { Size = UDim2.new(0, 0, 0, 0) }).Completed:Connect(function()
		FishDexUI.main.Visible = false
		FishDexUI.gui.Overlay.Visible = false
	end)
end

-- ============================================================
-- 6. INVENTORY / EQUIPMENT UI
-- ============================================================
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InventoryUI = {}
InventoryUI.gui = nil
InventoryUI.active = false
InventoryUI.currentTab = "Fish"
InventoryUI.data = {
	inventory = {},
	coins = 0,
	equippedRod = "StarterRod",
	ownedRods = {"StarterRod"},
	stats = { totalCaught = 0, totalValue = 0, bestFish = nil }
}

function InventoryUI.Init()
	if InventoryUI.gui then return end

	local sg = newScreenGui("FishingInventoryUI", 260)
	InventoryUI.gui = sg

	local overlay = Instance.new("Frame")
	overlay.Name = "Overlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = CONFIG.DarkOverlay
	overlay.BackgroundTransparency = 0.7
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 1
	overlay.Parent = sg

	local main = Instance.new("Frame")
	main.Name = "MainPanel"
	main.Size = UDim2.new(0, 800, 0, 550)
	main.Position = UDim2.new(0.5, -400, 0.5, -275)
	main.AnchorPoint = Vector2.new(0.5, 0.5)
	main.BackgroundColor3 = CONFIG.DarkBg
	main.BackgroundTransparency = 0.05
	main.BorderSizePixel = 0
	main.ZIndex = 10
	main.Parent = sg
	createCorner(main, UDim.new(0, 20))
	createStroke(main, CONFIG.GradientPink, 2, 0.3)
	InventoryUI.main = main

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0, 300, 0, 40)
	title.Position = UDim2.new(0, 30, 0, 15)
	title.BackgroundTransparency = 1
	title.Text = "🎒 INVENTORY"
	title.TextColor3 = CONFIG.GradientPink
	title.TextSize = 28
	title.Font = CONFIG.FontBlack
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 11
	title.Parent = main

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 40, 0, 40)
	closeBtn.Position = UDim2.new(1, -50, 0, 15)
	closeBtn.BackgroundColor3 = CONFIG.Red
	closeBtn.Text = "✕"
	closeBtn.TextColor3 = CONFIG.White
	closeBtn.TextSize = 20
	closeBtn.Font = CONFIG.FontBold
	closeBtn.AutoButtonColor = false
	closeBtn.ZIndex = 11
	closeBtn.Parent = main
	createCorner(closeBtn, UDim.new(0.5, 0))
	closeBtn.MouseButton1Click:Connect(function()
		InventoryUI.Hide()
	end)

	-- Tabs
	local tabFrame = Instance.new("Frame")
	tabFrame.Size = UDim2.new(0, 400, 0, 36)
	tabFrame.Position = UDim2.new(0, 30, 0, 60)
	tabFrame.BackgroundTransparency = 1
	tabFrame.ZIndex = 11
	tabFrame.Parent = main

	local tabs = {"Fish", "Rods", "Stats"}
	local tabBtns = {}
	for i, t in ipairs(tabs) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, 110, 1, 0)
		btn.Position = UDim2.new(0, (i-1) * 120, 0, 0)
		btn.BackgroundColor3 = CONFIG.DarkPanel
		btn.Text = t
		btn.TextColor3 = CONFIG.Gray
		btn.TextSize = 14
		btn.Font = CONFIG.FontBold
		btn.AutoButtonColor = false
		btn.ZIndex = 12
		btn.Parent = tabFrame
		createCorner(btn, UDim.new(0, 8))
		tabBtns[t] = btn

		btn.MouseButton1Click:Connect(function()
			InventoryUI.currentTab = t
			InventoryUI.RefreshGrid()
			-- Update styles
			for name, b in pairs(tabBtns) do
				if name == t then
					b.BackgroundColor3 = CONFIG.GradientPink
					b.TextColor3 = CONFIG.White
				else
					b.BackgroundColor3 = CONFIG.DarkPanel
					b.TextColor3 = CONFIG.Gray
				end
			end
		end)
	end
	tabBtns["Fish"].BackgroundColor3 = CONFIG.GradientPink
	tabBtns["Fish"].TextColor3 = CONFIG.White

	-- Content scroll area
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "InventoryScroll"
	scroll.Size = UDim2.new(1, -60, 1, -130)
	scroll.Position = UDim2.new(0, 30, 0, 110)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = CONFIG.GradientPink
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.ZIndex = 11
	scroll.Parent = main
	InventoryUI.scroll = scroll

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(0, 160, 0, 200)
	gridLayout.CellPadding = UDim2.new(0, 15, 0, 15)
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = scroll

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 10)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = scroll
	listLayout.Enabled = false

	local function updateCanvas()
		local activeLayout = gridLayout.Enabled and gridLayout or listLayout
		local content = activeLayout.AbsoluteContentSize
		scroll.CanvasSize = UDim2.new(0, 0, 0, content.Y + 20)
	end
	gridLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
	listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)

	InventoryUI.gridLayout = gridLayout
	InventoryUI.listLayout = listLayout

	main.Visible = false
	overlay.Visible = false
end

function InventoryUI.SetData(data)
	if type(data) == "table" then
		InventoryUI.data = data
	end
end

function InventoryUI.RefreshGrid()
	if not InventoryUI.scroll then return end

	-- Clean up previous content
	for _, child in ipairs(InventoryUI.scroll:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextButton") then
			child:Destroy()
		end
	end

	local t = InventoryUI.currentTab
	if t == "Fish" then
		InventoryUI.gridLayout.Enabled = true
		InventoryUI.listLayout.Enabled = false

		local fishList = InventoryUI.data.inventory or {}
		if #fishList == 0 then
			local emptyLabel = Instance.new("TextLabel")
			emptyLabel.Size = UDim2.new(1, 0, 0, 100)
			emptyLabel.BackgroundTransparency = 1
			emptyLabel.Text = "Sizda hech qanday baliq yo'q! 🎣"
			emptyLabel.TextColor3 = CONFIG.Gray
			emptyLabel.TextSize = 18
			emptyLabel.Font = CONFIG.FontBold
			emptyLabel.ZIndex = 12
			emptyLabel.Parent = InventoryUI.scroll
		else
			for i, fish in ipairs(fishList) do
				local card = Instance.new("Frame")
				card.Size = UDim2.new(0, 160, 0, 200)
				card.BackgroundColor3 = CONFIG.DarkPanel
				card.BackgroundTransparency = 0.4
				card.ZIndex = 12
				card.Parent = InventoryUI.scroll
				createCorner(card, UDim.new(0, 12))

				local rarityColor = getRarityColor(fish.rarity)
				createStroke(card, rarityColor, 1, 0.5)

				local img = Instance.new("ImageLabel")
				img.Size = UDim2.new(0, 100, 0, 100)
				img.Position = UDim2.new(0.5, -50, 0, 10)
				img.BackgroundTransparency = 1
				img.Image = "rbxassetid://14102041324"
				img.ZIndex = 13
				img.Parent = card

				local name = Instance.new("TextLabel")
				name.Size = UDim2.new(1, -10, 0, 20)
				name.Position = UDim2.new(0, 5, 0, 115)
				name.BackgroundTransparency = 1
				name.Text = fish.name or "Unknown Fish"
				name.TextColor3 = CONFIG.White
				name.TextSize = 14
				name.Font = CONFIG.FontBold
				name.TextWrapped = true
				name.ZIndex = 13
				name.Parent = card

				local rarity = Instance.new("TextLabel")
				rarity.Size = UDim2.new(1, -10, 0, 16)
				rarity.Position = UDim2.new(0, 5, 0, 138)
				rarity.BackgroundTransparency = 1
				rarity.Text = getRarityName(fish.rarity)
				rarity.TextColor3 = rarityColor
				rarity.TextSize = 11
				rarity.Font = CONFIG.FontBold
				rarity.ZIndex = 13
				rarity.Parent = card

				local weightVal = Instance.new("TextLabel")
				weightVal.Size = UDim2.new(1, -10, 0, 16)
				weightVal.Position = UDim2.new(0, 5, 0, 156)
				weightVal.BackgroundTransparency = 1
				weightVal.Text = string.format("%.2f kg ($%d)", fish.weight or 0.1, fish.value or 1)
				weightVal.TextColor3 = CONFIG.Yellow
				weightVal.TextSize = 11
				weightVal.Font = CONFIG.FontMedium
				weightVal.ZIndex = 13
				weightVal.Parent = card
			end
		end

	elseif t == "Rods" then
		InventoryUI.gridLayout.Enabled = true
		InventoryUI.listLayout.Enabled = false

		-- Fetch and display rods
		local RodData = require(ReplicatedStorage:FindFirstChild("RodData"))
		local allRods = RodData and RodData.getAllRods() or {}
		local ownedRods = InventoryUI.data.ownedRods or {"StarterRod"}
		local equippedRod = InventoryUI.data.equippedRod or "StarterRod"

		for _, rod in ipairs(allRods) do
			local isOwned = table.find(ownedRods, rod.key) ~= nil
			if isOwned then
				local card = Instance.new("Frame")
				card.Size = UDim2.new(0, 160, 0, 200)
				card.BackgroundColor3 = CONFIG.DarkPanel
				card.BackgroundTransparency = 0.4
				card.ZIndex = 12
				card.Parent = InventoryUI.scroll
				createCorner(card, UDim.new(0, 12))

				local isEquipped = equippedRod == rod.key
				local accentColor = isEquipped and CONFIG.Green or CONFIG.GradientCyan
				createStroke(card, accentColor, 1.5, 0.4)

				local img = Instance.new("ImageLabel")
				img.Size = UDim2.new(0, 90, 0, 90)
				img.Position = UDim2.new(0.5, -45, 0, 10)
				img.BackgroundTransparency = 1
				img.Image = rod.image or "rbxassetid://14102041324"
				img.ZIndex = 13
				img.Parent = card

				local name = Instance.new("TextLabel")
				name.Size = UDim2.new(1, -10, 0, 18)
				name.Position = UDim2.new(0, 5, 0, 105)
				name.BackgroundTransparency = 1
				name.Text = rod.name or rod.key
				name.TextColor3 = CONFIG.White
				name.TextSize = 13
				name.Font = CONFIG.FontBold
				name.ZIndex = 13
				name.Parent = card

				local stats = Instance.new("TextLabel")
				stats.Size = UDim2.new(1, -10, 0, 16)
				stats.Position = UDim2.new(0, 5, 0, 124)
				stats.BackgroundTransparency = 1
				stats.Text = string.format("Power: %d | Luck: %dx", rod.power, rod.luck)
				stats.TextColor3 = CONFIG.Gray
				stats.TextSize = 10
				stats.Font = CONFIG.FontMedium
				stats.ZIndex = 13
				stats.Parent = card

				local actionBtn = Instance.new("TextButton")
				actionBtn.Size = UDim2.new(1, -20, 0, 30)
				actionBtn.Position = UDim2.new(0, 10, 1, -40)
				actionBtn.BackgroundColor3 = isEquipped and CONFIG.Green or CONFIG.DarkBg
				actionBtn.Text = isEquipped and "EQUIPPED" or "EQUIP"
				actionBtn.TextColor3 = CONFIG.White
				actionBtn.TextSize = 12
				actionBtn.Font = CONFIG.FontBold
				actionBtn.AutoButtonColor = false
				actionBtn.ZIndex = 14
				actionBtn.Parent = card
				createCorner(actionBtn, UDim.new(0, 6))

				if not isEquipped then
					actionBtn.MouseButton1Click:Connect(function()
						local remotes = ReplicatedStorage:FindFirstChild("FishingRemotes")
						local equipRemote = remotes and remotes:FindFirstChild("EquipRod")
						if equipRemote then
							equipRemote:FireServer(rod.key)
						else
							warn("[FishingUI] EquipRod remote not found!")
						end
					end)
				end
			end
		end

	elseif t == "Stats" then
		InventoryUI.gridLayout.Enabled = false
		InventoryUI.listLayout.Enabled = true

		local stats = InventoryUI.data.stats or { totalCaught = 0, totalValue = 0, bestFish = nil }

		local function createStatRow(titleText, valueText, order)
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, 0, 0, 50)
			row.BackgroundColor3 = CONFIG.DarkPanel
			row.BackgroundTransparency = 0.5
			row.BorderSizePixel = 0
			row.LayoutOrder = order
			row.ZIndex = 12
			row.Parent = InventoryUI.scroll
			createCorner(row, UDim.new(0, 10))

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(0.5, -20, 1, 0)
			lbl.Position = UDim2.new(0, 15, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = titleText
			lbl.TextColor3 = CONFIG.Gray
			lbl.TextSize = 16
			lbl.Font = CONFIG.FontBold
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.ZIndex = 13
			lbl.Parent = row

			local val = Instance.new("TextLabel")
			val.Size = UDim2.new(0.5, -20, 1, 0)
			val.Position = UDim2.new(0.5, 5, 0, 0)
			val.BackgroundTransparency = 1
			val.Text = valueText
			val.TextColor3 = CONFIG.White
			val.TextSize = 16
			val.Font = CONFIG.FontBold
			val.TextXAlignment = Enum.TextXAlignment.Right
			val.ZIndex = 13
			val.Parent = row
		end

		createStatRow("Coins (Tilla ko'paymasi):", "💰 " .. tostring(InventoryUI.data.coins or 0), 1)
		createStatRow("Total Catch (Jami tutilganlar):", "🐟 " .. tostring(stats.totalCaught or 0) .. " ta", 2)
		createStatRow("Total Earnings (Jami daromad):", "$ " .. tostring(stats.totalValue or 0), 3)

		local bestName = "Yo'q"
		if stats.bestFish then
			bestName = string.format("%s (%.2f kg, $%d)", stats.bestFish.name or "Noma'lum", stats.bestFish.weight or 0, stats.bestFish.value or 0)
		end
		createStatRow("Best Catch (Eng katta baliq):", bestName, 4)
	end
end

function InventoryUI.Show()
	if not InventoryUI.gui then InventoryUI.Init() end
	if InventoryUI.active then return end
	InventoryUI.active = true

	InventoryUI.main.Visible = true
	InventoryUI.gui:FindFirstChild("Overlay").Visible = true

	InventoryUI.main.Size = UDim2.new(0, 0, 0, 0)
	tween(InventoryUI.main, CONFIG.TweenBounceSlow, { Size = UDim2.new(0, 800, 0, 550) })

	InventoryUI.RefreshGrid()
end

function InventoryUI.Hide()
	if not InventoryUI.active then return end
	InventoryUI.active = false

	tween(InventoryUI.main, CONFIG.TweenNormal, { Size = UDim2.new(0, 0, 0, 0) }).Completed:Connect(function()
		InventoryUI.main.Visible = false
		InventoryUI.gui:FindFirstChild("Overlay").Visible = false
	end)
end

-- ============================================================
-- 7. SHOP UI
-- ============================================================
local ShopUI = {}
ShopUI.gui = nil
ShopUI.active = false

function ShopUI.Init()
	if ShopUI.gui then return end

	local sg = newScreenGui("FishingShopUI", 270)
	ShopUI.gui = sg

	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = CONFIG.DarkOverlay
	overlay.BackgroundTransparency = 0.7
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 1
	overlay.Parent = sg

	local main = Instance.new("Frame")
	main.Size = UDim2.new(0, 850, 0, 580)
	main.Position = UDim2.new(0.5, -425, 0.5, -290)
	main.AnchorPoint = Vector2.new(0.5, 0.5)
	main.BackgroundColor3 = CONFIG.DarkBg
	main.BackgroundTransparency = 0.05
	main.BorderSizePixel = 0
	main.ZIndex = 10
	main.Parent = sg
	createCorner(main, UDim.new(0, 20))
	createStroke(main, CONFIG.Yellow, 2, 0.3)
	ShopUI.main = main

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0, 300, 0, 40)
	title.Position = UDim2.new(0, 30, 0, 15)
	title.BackgroundTransparency = 1
	title.Text = "🛒 FISHING SHOP"
	title.TextColor3 = CONFIG.Yellow
	title.TextSize = 28
	title.Font = CONFIG.FontBlack
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 11
	title.Parent = main

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 40, 0, 40)
	closeBtn.Position = UDim2.new(1, -50, 0, 15)
	closeBtn.BackgroundColor3 = CONFIG.Red
	closeBtn.Text = "✕"
	closeBtn.TextColor3 = CONFIG.White
	closeBtn.TextSize = 20
	closeBtn.Font = CONFIG.FontBold
	closeBtn.AutoButtonColor = false
	closeBtn.ZIndex = 11
	closeBtn.Parent = main
	createCorner(closeBtn, UDim.new(0.5, 0))
	closeBtn.MouseButton1Click:Connect(function()
		ShopUI.Hide()
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -40, 1, -80)
	scroll.Position = UDim2.new(0, 20, 0, 70)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = CONFIG.Yellow
	scroll.ZIndex = 11
	scroll.Parent = main
	ShopUI.scroll = scroll

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0, 200, 0, 260)
	layout.CellPadding = UDim2.new(0, 15, 0, 15)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local function updateCanvas()
		local cs = layout.AbsoluteContentSize
		scroll.CanvasSize = UDim2.new(0, 0, 0, cs.Y + 20)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)

	main.Visible = false
	overlay.Visible = false
end

function ShopUI.SetItems(items)
	if not ShopUI.scroll then return end

	for _, c in ipairs(ShopUI.scroll:GetChildren()) do
		if c:IsA("Frame") or c:IsA("TextButton") then c:Destroy() end
	end

	for i, item in ipairs(items or {}) do
		local card = Instance.new("Frame")
		card.Size = UDim2.new(0, 200, 0, 260)
		card.BackgroundColor3 = CONFIG.DarkPanel
		card.BackgroundTransparency = 0.4
		card.BorderSizePixel = 0
		card.ZIndex = 12
		card.Parent = ShopUI.scroll
		createCorner(card, UDim.new(0, 12))
		createStroke(card, CONFIG.Yellow, 1, 0.4)

		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(0, 120, 0, 120)
		img.Position = UDim2.new(0.5, -60, 0, 15)
		img.BackgroundTransparency = 1
		img.Image = item.image or "rbxassetid://14102041324"
		img.ZIndex = 13
		img.Parent = card

		local name = Instance.new("TextLabel")
		name.Size = UDim2.new(1, -10, 0, 22)
		name.Position = UDim2.new(0, 5, 0, 140)
		name.BackgroundTransparency = 1
		name.Text = item.name or "Item"
		name.TextColor3 = CONFIG.White
		name.TextSize = 16
		name.Font = CONFIG.FontBold
		name.ZIndex = 13
		name.Parent = card

		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(1, -10, 0, 36)
		desc.Position = UDim2.new(0, 5, 0, 164)
		desc.BackgroundTransparency = 1
		desc.Text = item.description or ""
		desc.TextColor3 = CONFIG.Gray
		desc.TextSize = 11
		desc.Font = CONFIG.FontMedium
		desc.TextWrapped = true
		desc.ZIndex = 13
		desc.Parent = card

		local priceFrame = Instance.new("Frame")
		priceFrame.Size = UDim2.new(1, -20, 0, 36)
		priceFrame.Position = UDim2.new(0, 10, 0, 210)
		priceFrame.BackgroundColor3 = CONFIG.DarkBg
		priceFrame.BackgroundTransparency = 0.3
		priceFrame.BorderSizePixel = 0
		priceFrame.ZIndex = 13
		priceFrame.Parent = card
		createCorner(priceFrame, UDim.new(0, 8))

		local price = Instance.new("TextLabel")
		price.Size = UDim2.new(0.5, 0, 1, 0)
		price.BackgroundTransparency = 1
		price.Text = "$" .. (item.price or 0)
		price.TextColor3 = CONFIG.Yellow
		price.TextSize = 14
		price.Font = CONFIG.FontBold
		price.ZIndex = 14
		price.Parent = priceFrame

		local buyBtn = Instance.new("TextButton")
		buyBtn.Size = UDim2.new(0.5, -4, 1, -4)
		buyBtn.Position = UDim2.new(0.5, 2, 0, 2)
		buyBtn.BackgroundColor3 = CONFIG.GradientCyan
		buyBtn.Text = "BUY"
		buyBtn.TextColor3 = CONFIG.White
		buyBtn.TextSize = 14
		buyBtn.Font = CONFIG.FontBold
		buyBtn.AutoButtonColor = false
		buyBtn.ZIndex = 14
		buyBtn.Parent = priceFrame
		createCorner(buyBtn, UDim.new(0, 6))
		createGradient(buyBtn, CONFIG.GradientCyan, CONFIG.GradientPurple)

		buyBtn.MouseButton1Click:Connect(function()
			-- Fire purchase event to server
			local remotes = ReplicatedStorage:FindFirstChild("FishingRemotes")
			local buyRodRemote = remotes and remotes:FindFirstChild("BuyRod")
			if buyRodRemote then
				buyRodRemote:FireServer(item.key)
			else
				warn("[FishingUI] BuyRod remote not found!")
			end
		end)
	end
end

function ShopUI.Show()
	if not ShopUI.gui then ShopUI.Init() end
	if ShopUI.active then return end
	ShopUI.active = true

	ShopUI.main.Visible = true
	ShopUI.gui:FindFirstChild("Overlay").Visible = true

	ShopUI.main.Size = UDim2.new(0, 0, 0, 0)
	tween(ShopUI.main, CONFIG.TweenBounceSlow, { Size = UDim2.new(0, 850, 0, 580) })
end

function ShopUI.Hide()
	if not ShopUI.active then return end
	ShopUI.active = false

	tween(ShopUI.main, CONFIG.TweenNormal, { Size = UDim2.new(0, 0, 0, 0) }).Completed:Connect(function()
		ShopUI.main.Visible = false
		ShopUI.gui:FindFirstChild("Overlay").Visible = false
	end)
end

-- ============================================================
-- 8. SETTINGS UI
-- ============================================================
local SettingsUI = {}
SettingsUI.gui = nil
SettingsUI.active = false

function SettingsUI.Init()
	if SettingsUI.gui then return end

	local sg = newScreenGui("FishingSettingsUI", 280)
	SettingsUI.gui = sg

	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = CONFIG.DarkOverlay
	overlay.BackgroundTransparency = 0.7
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 1
	overlay.Parent = sg

	local main = Instance.new("Frame")
	main.Size = UDim2.new(0, 500, 0, 450)
	main.Position = UDim2.new(0.5, -250, 0.5, -225)
	main.AnchorPoint = Vector2.new(0.5, 0.5)
	main.BackgroundColor3 = CONFIG.DarkBg
	main.BackgroundTransparency = 0.05
	main.BorderSizePixel = 0
	main.ZIndex = 10
	main.Parent = sg
	createCorner(main, UDim.new(0, 20))
	createStroke(main, CONFIG.GradientCyan, 2, 0.3)
	SettingsUI.main = main

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0, 300, 0, 40)
	title.Position = UDim2.new(0, 30, 0, 15)
	title.BackgroundTransparency = 1
	title.Text = "⚙️ SETTINGS"
	title.TextColor3 = CONFIG.GradientCyan
	title.TextSize = 28
	title.Font = CONFIG.FontBlack
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 11
	title.Parent = main

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 40, 0, 40)
	closeBtn.Position = UDim2.new(1, -50, 0, 15)
	closeBtn.BackgroundColor3 = CONFIG.Red
	closeBtn.Text = "✕"
	closeBtn.TextColor3 = CONFIG.White
	closeBtn.TextSize = 20
	closeBtn.Font = CONFIG.FontBold
	closeBtn.AutoButtonColor = false
	closeBtn.ZIndex = 11
	closeBtn.Parent = main
	createCorner(closeBtn, UDim.new(0.5, 0))
	closeBtn.MouseButton1Click:Connect(function()
		SettingsUI.Hide()
	end)

	-- Settings list
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -40, 1, -80)
	scroll.Position = UDim2.new(0, 20, 0, 70)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = CONFIG.GradientCyan
	scroll.ZIndex = 11
	scroll.Parent = main
	SettingsUI.scroll = scroll

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 10)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = scroll

	local function updateCanvas()
		scroll.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 20)
	end
	listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)

	local settings = {
		{ name = "Show Hints", type = "toggle", default = true },
		{ name = "Show Particles", type = "toggle", default = true },
		{ name = "Minigame Difficulty", type = "slider", default = 50, min = 1, max = 100 },
		{ name = "Sound Effects", type = "toggle", default = true },
		{ name = "Music", type = "toggle", default = true },
		{ name = "Auto-Equip Rod", type = "toggle", default = false },
	}

	for i, s in ipairs(settings) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 50)
		row.BackgroundColor3 = CONFIG.DarkPanel
		row.BackgroundTransparency = 0.5
		row.BorderSizePixel = 0
		row.ZIndex = 12
		row.Parent = scroll
		createCorner(row, UDim.new(0, 10))

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(0, 250, 1, 0)
		label.Position = UDim2.new(0, 15, 0, 0)
		label.BackgroundTransparency = 1
		label.Text = s.name
		label.TextColor3 = CONFIG.White
		label.TextSize = 16
		label.Font = CONFIG.FontBold
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.ZIndex = 13
		label.Parent = row

		if s.type == "toggle" then
			local toggle = Instance.new("TextButton")
			toggle.Size = UDim2.new(0, 60, 0, 30)
			toggle.Position = UDim2.new(1, -75, 0.5, -15)
			toggle.BackgroundColor3 = s.default and CONFIG.Green or CONFIG.Red
			toggle.Text = s.default and "ON" or "OFF"
			toggle.TextColor3 = CONFIG.White
			toggle.TextSize = 12
			toggle.Font = CONFIG.FontBold
			toggle.AutoButtonColor = false
			toggle.ZIndex = 13
			toggle.Parent = row
			createCorner(toggle, UDim.new(0, 15))

			local enabled = s.default
			toggle.MouseButton1Click:Connect(function()
				enabled = not enabled
				toggle.BackgroundColor3 = enabled and CONFIG.Green or CONFIG.Red
				toggle.Text = enabled and "ON" or "OFF"
			end)
		elseif s.type == "slider" then
			local sliderBg = Instance.new("Frame")
			sliderBg.Size = UDim2.new(0, 120, 0, 8)
			sliderBg.Position = UDim2.new(1, -140, 0.5, -4)
			sliderBg.BackgroundColor3 = CONFIG.DarkBg
			sliderBg.BorderSizePixel = 0
			sliderBg.ZIndex = 13
			sliderBg.Parent = row
			createCorner(sliderBg, UDim.new(0.5, 0))

			local sliderFill = Instance.new("Frame")
			sliderFill.Size = UDim2.new(s.default / 100, 0, 1, 0)
			sliderFill.BackgroundColor3 = CONFIG.GradientCyan
			sliderFill.BorderSizePixel = 0
			sliderFill.ZIndex = 14
			sliderFill.Parent = sliderBg
			createCorner(sliderFill, UDim.new(0.5, 0))
		end
	end

	main.Visible = false
	overlay.Visible = false
end

function SettingsUI.Show()
	if not SettingsUI.gui then SettingsUI.Init() end
	if SettingsUI.active then return end
	SettingsUI.active = true

	SettingsUI.main.Visible = true
	SettingsUI.gui:FindFirstChild("Overlay").Visible = true

	SettingsUI.main.Size = UDim2.new(0, 0, 0, 0)
	tween(SettingsUI.main, CONFIG.TweenBounceSlow, { Size = UDim2.new(0, 500, 0, 450) })
end

function SettingsUI.Hide()
	if not SettingsUI.active then return end
	SettingsUI.active = false

	tween(SettingsUI.main, CONFIG.TweenNormal, { Size = UDim2.new(0, 0, 0, 0) }).Completed:Connect(function()
		SettingsUI.main.Visible = false
		SettingsUI.gui:FindFirstChild("Overlay").Visible = false
	end)
end

-- ============================================================
-- MAIN EXPORT FUNCTIONS
-- ============================================================

FishingUI._state = {
	hintVisible = false,
	minigameVisible = false,
	resultVisible = false,
	fishDexVisible = false,
	inventoryVisible = false,
	shopVisible = false,
	settingsVisible = false,
}

function FishingUI.Init()
	HintUI.Init()
	MinigameUI.Init()
	ResultUI.Init()
	NotifUI.Init()
	FishDexUI.Init()
	InventoryUI.Init()
	ShopUI.Init()
	SettingsUI.Init()
	print("🎣 FishingUI Complete System Initialized!")
end

-- Hint
function FishingUI.ShowHint()
	HintUI.Show()
	FishingUI._state.hintVisible = true
end
function FishingUI.HideHint()
	HintUI.Hide()
	FishingUI._state.hintVisible = false
end

-- Minigame
function FishingUI.ShowMinigame(fishInfo)
	MinigameUI.Show(fishInfo)
	FishingUI._state.minigameVisible = true
end
function FishingUI.UpdateMinigame(tension, sweetSpotMin, sweetSpotMax, isSurging, timeAlive, duration, isInSweetSpot)
	MinigameUI.Update(tension, sweetSpotMin, sweetSpotMax, isSurging, timeAlive, duration, isInSweetSpot)
end
function FishingUI.FlashSurge()
	MinigameUI.FlashSurge()
end
function FishingUI.PulseClickZone()
	MinigameUI.PulseClickZone()
end
function FishingUI.HideMinigame()
	MinigameUI.Hide()
	FishingUI._state.minigameVisible = false
end

-- Result
function FishingUI.ShowResult(success, fishInfo)
	if success then
		ResultUI.ShowSuccess(fishInfo)
	else
		ResultUI.ShowFailure(fishInfo)
	end
	FishingUI._state.resultVisible = true
end
function FishingUI.HideResult()
	ResultUI.Hide()
	FishingUI._state.resultVisible = false
end
function FishingUI.IsResultVisible()
	return ResultUI.IsVisible()
end

-- Notifications
function FishingUI.Notify(data)
	NotifUI.Show(data)
end

-- FishDex
function FishingUI.ShowFishDex(data)
	if data then FishDexUI.SetData(data) end
	FishDexUI.Show()
end
function FishingUI.HideFishDex()
	FishDexUI.Hide()
end
function FishingUI.SetFishDexData(data)
	FishDexUI.SetData(data)
end

-- Inventory
function FishingUI.ShowInventory(data)
	if data then InventoryUI.SetData(data) end
	InventoryUI.Show()
end
function FishingUI.HideInventory()
	InventoryUI.Hide()
end
function FishingUI.SetInventoryData(data)
	InventoryUI.SetData(data)
end

-- Shop
function FishingUI.ShowShop(items)
	if items then ShopUI.SetItems(items) end
	ShopUI.Show()
end
function FishingUI.HideShop()
	ShopUI.Hide()
end
function FishingUI.SetShopItems(items)
	ShopUI.SetItems(items)
end

-- Settings
function FishingUI.ShowSettings()
	SettingsUI.Show()
end
function FishingUI.HideSettings()
	SettingsUI.Hide()
end

-- Cleanup
function FishingUI.Cleanup()
	if HintUI.gui then HintUI.gui:Destroy(); HintUI.gui = nil end
	if MinigameUI.gui then MinigameUI.gui:Destroy(); MinigameUI.gui = nil end
	if ResultUI.gui then ResultUI.gui:Destroy(); ResultUI.gui = nil end
	if NotifUI.gui then NotifUI.gui:Destroy(); NotifUI.gui = nil end
	if FishDexUI.gui then FishDexUI.gui:Destroy(); FishDexUI.gui = nil end
	if InventoryUI.gui then InventoryUI.gui:Destroy(); InventoryUI.gui = nil end
	if ShopUI.gui then ShopUI.gui:Destroy(); ShopUI.gui = nil end
	if SettingsUI.gui then SettingsUI.gui:Destroy(); SettingsUI.gui = nil end
	print("🎣 FishingUI System Cleaned Up!")
end

-- Auto-init
FishingUI.Init()

return FishingUI
