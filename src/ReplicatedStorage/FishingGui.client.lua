--[[
============================================================
  FISHING UI SYSTEM - COMPLETE MODULE
  Author: AI Generated
  Version: 1.0.0

  Features:
  - Dark Theme (#0a0a1a)
  - Glassmorphism Effects
  - Gradient Accents (#00d4ff -> #7b2ff7 -> #ff2d95)
  - TweenService Animations (Back/Quart/Bounce)
  - Full Mobile & Desktop Support
  - Hint UI, Minigame UI, Result Popup
============================================================
--]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ============================================================
--  CONFIGURATION & CONSTANTS
-- ============================================================
local CONFIG = {
	-- Colors
	DarkBg = Color3.fromRGB(10, 10, 26),
	DarkBgLight = Color3.fromRGB(13, 13, 43),
	DarkPanel = Color3.fromRGB(26, 26, 46),
	DarkOverlay = Color3.fromRGB(0, 0, 0),

	-- Gradient Colors
	GradientCyan = Color3.fromRGB(0, 212, 255),
	GradientPurple = Color3.fromRGB(123, 47, 247),
	GradientPink = Color3.fromRGB(255, 45, 149),

	-- Status Colors
	Green = Color3.fromRGB(0, 255, 136),
	Red = Color3.fromRGB(255, 68, 68),
	Orange = Color3.fromRGB(255, 170, 0),
	Yellow = Color3.fromRGB(255, 212, 0),
	White = Color3.fromRGB(255, 255, 255),
	Gray = Color3.fromRGB(170, 170, 170),
	DarkGray = Color3.fromRGB(102, 102, 102),

	-- Rarity Colors
	Rarity = {
		Common = Color3.fromRGB(180, 180, 180),
		Uncommon = Color3.fromRGB(80, 220, 80),
		Rare = Color3.fromRGB(80, 150, 255),
		Epic = Color3.fromRGB(180, 80, 255),
		Legendary = Color3.fromRGB(255, 180, 30),
		Mythic = Color3.fromRGB(255, 50, 50),
		Secret = Color3.fromRGB(0, 255, 200),
	},

	-- Animation Settings
	TweenInfo = {
		Fast = TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		Normal = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		Slow = TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		Bounce = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		BounceSlow = TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		Pulse = TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		Spin = TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut),
	},

	-- UI Dimensions
	CornerRadius = {
		Small = UDim.new(0, 6),
		Medium = UDim.new(0, 12),
		Large = UDim.new(0, 16),
		XLarge = UDim.new(0, 20),
		XXLarge = UDim.new(0, 24),
	},

	-- Fonts
	FontBold = Enum.Font.GothamBold,
	FontBlack = Enum.Font.GothamBlack,
	FontMedium = Enum.Font.GothamMedium,

	-- ZIndex Layers
	ZIndex = {
		Background = 1,
		Panel = 2,
		Content = 3,
		Highlight = 4,
		Glow = 5,
		Overlay = 6,
		Popup = 7,
		TopMost = 10,
	},
}

-- ============================================================
--  UTILITY FUNCTIONS
-- ============================================================
local Utils = {}

function Utils.CreateGradient(color1, color2, color3)
	local gradient = Instance.new("UIGradient")
	if color3 then
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, color1),
			ColorSequenceKeypoint.new(0.5, color2),
			ColorSequenceKeypoint.new(1, color3),
		})
	else
		gradient.Color = ColorSequence.new(color1, color2)
	end
	gradient.Rotation = 90
	return gradient
end

function Utils.CreateStroke(parent, color, thickness, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or CONFIG.GradientCyan
	stroke.Thickness = thickness or 1
	stroke.Transparency = transparency or 0.4
	stroke.Parent = parent
	return stroke
end

function Utils.CreateCorner(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius or CONFIG.CornerRadius.Medium
	corner.Parent = parent
	return corner
end

function Utils.Tween(obj, info, properties)
	local tween = TweenService:Create(obj, info, properties)
	tween:Play()
	return tween
end

function Utils.TweenAsync(obj, info, properties)
	local tween = TweenService:Create(obj, info, properties)
	tween:Play()
	return tween.Completed
end

function Utils.FormatNumber(num)
	if num >= 1000000 then
		return string.format("%.1fM", num / 1000000)
	elseif num >= 1000 then
		return string.format("%.1fK", num / 1000)
	else
		return tostring(num)
	end
end

function Utils.GetRarityColor(rarity)
	return CONFIG.Rarity[rarity] or CONFIG.Rarity.Common
end

function Utils.GetRarityName(rarity)
	local names = {
		Common = "COMMON",
		Uncommon = "UNCOMMON",
		Rare = "RARE",
		Epic = "EPIC",
		Legendary = "LEGENDARY",
		Mythic = "MYTHIC",
		Secret = "SECRET",
	}
	return names[rarity] or "COMMON"
end

function Utils.IsMobile()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- ============================================================
--  BASE UI BUILDER
-- ============================================================
local UIBuilder = {}

function UIBuilder.CreateScreenGui(name, displayOrder)
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = name
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = displayOrder or 0
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui
	return screenGui
end

function UIBuilder.CreateFrame(props)
	local frame = Instance.new("Frame")
	frame.Name = props.Name or "Frame"
	frame.Size = props.Size or UDim2.new(0, 100, 0, 100)
	frame.Position = props.Position or UDim2.new(0, 0, 0, 0)
	frame.BackgroundColor3 = props.BackgroundColor3 or CONFIG.DarkBg
	frame.BackgroundTransparency = props.BackgroundTransparency or 0
	frame.BorderSizePixel = 0
	frame.ZIndex = props.ZIndex or CONFIG.ZIndex.Panel
	frame.ClipsDescendants = props.ClipsDescendants or false
	frame.Parent = props.Parent

	if props.CornerRadius then
		Utils.CreateCorner(frame, props.CornerRadius)
	end

	if props.Stroke then
		Utils.CreateStroke(frame, props.Stroke.Color, props.Stroke.Thickness, props.Stroke.Transparency)
	end

	return frame
end

function UIBuilder.CreateTextLabel(props)
	local label = Instance.new("TextLabel")
	label.Name = props.Name or "TextLabel"
	label.Size = props.Size or UDim2.new(1, 0, 1, 0)
	label.Position = props.Position or UDim2.new(0, 0, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = props.Text or ""
	label.TextColor3 = props.TextColor3 or CONFIG.White
	label.TextSize = props.TextSize or 14
	label.Font = props.Font or CONFIG.FontBold
	label.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center
	label.TextYAlignment = props.TextYAlignment or Enum.TextYAlignment.Center
	label.TextScaled = props.TextScaled or false
	label.TextWrapped = props.TextWrapped or false
	label.ZIndex = props.ZIndex or CONFIG.ZIndex.Content
	label.Parent = props.Parent

	if props.TextStroke then
		label.TextStrokeTransparency = props.TextStroke.Transparency or 0.8
		label.TextStrokeColor3 = props.TextStroke.Color or CONFIG.DarkOverlay
	end

	return label
end

function UIBuilder.CreateTextButton(props)
	local button = Instance.new("TextButton")
	button.Name = props.Name or "TextButton"
	button.Size = props.Size or UDim2.new(0, 100, 0, 40)
	button.Position = props.Position or UDim2.new(0, 0, 0, 0)
	button.BackgroundColor3 = props.BackgroundColor3 or CONFIG.GradientCyan
	button.BackgroundTransparency = props.BackgroundTransparency or 0
	button.Text = props.Text or "Button"
	button.TextColor3 = props.TextColor3 or CONFIG.White
	button.TextSize = props.TextSize or 16
	button.Font = props.Font or CONFIG.FontBold
	button.AutoButtonColor = false
	button.ZIndex = props.ZIndex or CONFIG.ZIndex.Content
	button.Parent = props.Parent

	if props.CornerRadius then
		Utils.CreateCorner(button, props.CornerRadius)
	end

	return button
end

function UIBuilder.CreateImageLabel(props)
	local img = Instance.new("ImageLabel")
	img.Name = props.Name or "ImageLabel"
	img.Size = props.Size or UDim2.new(0, 50, 0, 50)
	img.Position = props.Position or UDim2.new(0, 0, 0, 0)
	img.BackgroundTransparency = 1
	img.Image = props.Image or ""
	img.ImageColor3 = props.ImageColor3 or CONFIG.White
	img.ZIndex = props.ZIndex or CONFIG.ZIndex.Content
	img.Parent = props.Parent
	return img
end

-- ============================================================
--  HINT UI MODULE
-- ============================================================
local HintUI = {}
HintUI.active = false
HintUI.gui = nil
HintUI.pulseConnection = nil

function HintUI.Init()
	if HintUI.gui then return end

	local screenGui = UIBuilder.CreateScreenGui("FishingHintUI", CONFIG.ZIndex.TopMost)
	HintUI.gui = screenGui

	-- Main hint frame
	local mainFrame = UIBuilder.CreateFrame({
		Name = "HintFrame",
		Size = UDim2.new(0, 280, 0, 64),
		Position = UDim2.new(0.5, -140, 0.88, 0),
		BackgroundColor3 = CONFIG.DarkBgLight,
		BackgroundTransparency = 0.2,
		CornerRadius = CONFIG.CornerRadius.Large,
		ZIndex = CONFIG.ZIndex.Popup,
		Parent = screenGui,
	})

	local stroke = Utils.CreateStroke(mainFrame, CONFIG.GradientCyan, 1, 0.4)
	HintUI.stroke = stroke

	-- Fish icon
	local fishIcon = UIBuilder.CreateImageLabel({
		Name = "FishIcon",
		Size = UDim2.new(0, 36, 0, 36),
		Position = UDim2.new(0, 14, 0.5, -18),
		Image = "rbxassetid://12345678", -- Replace with your fish icon
		ZIndex = CONFIG.ZIndex.Content,
		Parent = mainFrame,
	})

	-- Hint text
	local hintText = UIBuilder.CreateTextLabel({
		Name = "HintText",
		Size = UDim2.new(0, 200, 0, 30),
		Position = UDim2.new(0, 56, 0.5, -15),
		Text = "[E]  FISH",
		TextSize = 18,
		Font = CONFIG.FontBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = mainFrame,
	})

	-- Gradient bar at bottom
	local gradientBar = UIBuilder.CreateFrame({
		Name = "GradientBar",
		Size = UDim2.new(1, 0, 0, 3),
		Position = UDim2.new(0, 0, 1, -3),
		BackgroundColor3 = CONFIG.GradientCyan,
		ZIndex = CONFIG.ZIndex.Highlight,
		Parent = mainFrame,
	})

	local barGradient = Utils.CreateGradient(CONFIG.GradientCyan, CONFIG.GradientPurple, CONFIG.GradientPink)
	barGradient.Parent = gradientBar

	-- Store references
	HintUI.mainFrame = mainFrame
	HintUI.gradientBar = gradientBar

	-- Start gradient animation
	task.spawn(function()
		while HintUI.gui and HintUI.gui.Parent do
			for i = 0, 360, 2 do
				if not barGradient or not barGradient.Parent then return end
				barGradient.Rotation = i
				RunService.RenderStepped:Wait()
			end
		end
	end)

	-- Initially hidden
	mainFrame.Size = UDim2.new(0, 0, 0, 64)
	mainFrame.Visible = false
end

function HintUI.Show()
	if not HintUI.gui then HintUI.Init() end
	if HintUI.active then return end

	HintUI.active = true
	HintUI.mainFrame.Visible = true

	-- Animate in
	Utils.Tween(HintUI.mainFrame, CONFIG.TweenInfo.Slow, {
		Size = UDim2.new(0, 280, 0, 64),
	})

	-- Start pulse animation
	task.spawn(function()
		while HintUI.active and HintUI.stroke do
			Utils.Tween(HintUI.stroke, CONFIG.TweenInfo.Pulse, { Transparency = 0.1 })
			task.wait(1)
			if not HintUI.stroke then break end
			Utils.Tween(HintUI.stroke, CONFIG.TweenInfo.Pulse, { Transparency = 0.4 })
			task.wait(1)
		end
	end)
end

function HintUI.Hide()
	if not HintUI.active then return end

	HintUI.active = false

	-- Animate out
	Utils.Tween(HintUI.mainFrame, CONFIG.TweenInfo.Normal, {
		Size = UDim2.new(0, 0, 0, 64),
	}).Completed:Connect(function()
		if not HintUI.active then
			HintUI.mainFrame.Visible = false
		end
	end)
end

function HintUI.Cleanup()
	if HintUI.gui then
		HintUI.gui:Destroy()
		HintUI.gui = nil
		HintUI.active = false
	end
end

-- ============================================================
--  MINIGAME UI MODULE
-- ============================================================
local MinigameUI = {}
MinigameUI.active = false
MinigameUI.gui = nil
MinigameUI.connections = {}

function MinigameUI.Init()
	if MinigameUI.gui then return end

	local screenGui = UIBuilder.CreateScreenGui("FishingMinigameUI", CONFIG.ZIndex.TopMost + 1)
	MinigameUI.gui = screenGui

	-- Dark overlay
	local overlay = UIBuilder.CreateFrame({
		Name = "Overlay",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = CONFIG.DarkOverlay,
		BackgroundTransparency = 0.5,
		ZIndex = CONFIG.ZIndex.Background,
		Parent = screenGui,
	})

	-- Main panel
	local mainPanel = UIBuilder.CreateFrame({
		Name = "MainPanel",
		Size = UDim2.new(0, 0, 0, 0),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = CONFIG.DarkBg,
		BackgroundTransparency = 0.1,
		CornerRadius = CONFIG.CornerRadius.XLarge,
		ZIndex = CONFIG.ZIndex.Panel,
		Parent = screenGui,
		Stroke = {
			Color = CONFIG.GradientCyan,
			Thickness = 2,
			Transparency = 0.3,
		},
	})

	MinigameUI.mainPanel = mainPanel
	MinigameUI.panelStroke = mainPanel:FindFirstChildOfClass("UIStroke")

	-- === LEFT SECTION - FISH INFO ===
	local leftSection = UIBuilder.CreateFrame({
		Name = "LeftSection",
		Size = UDim2.new(0, 160, 0, 320),
		Position = UDim2.new(0, 20, 0, 20),
		BackgroundTransparency = 1,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = mainPanel,
	})

	-- Fish icon container
	local fishIconContainer = UIBuilder.CreateFrame({
		Name = "FishIconContainer",
		Size = UDim2.new(0, 120, 0, 120),
		Position = UDim2.new(0.5, -60, 0, 10),
		BackgroundColor3 = CONFIG.DarkPanel,
		BackgroundTransparency = 0.5,
		CornerRadius = CONFIG.CornerRadius.Medium,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = leftSection,
	})

	local fishIcon = UIBuilder.CreateImageLabel({
		Name = "FishIcon",
		Size = UDim2.new(0, 100, 0, 100),
		Position = UDim2.new(0.5, -50, 0.5, -50),
		Image = "rbxassetid://12345678",
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = fishIconContainer,
	})
	MinigameUI.fishIcon = fishIcon

	-- Fish name
	local fishNameLabel = UIBuilder.CreateTextLabel({
		Name = "FishName",
		Size = UDim2.new(1, 0, 0, 22),
		Position = UDim2.new(0, 0, 0, 140),
		Text = "Golden Marlin",
		TextSize = 16,
		Font = CONFIG.FontBold,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = leftSection,
	})
	MinigameUI.fishNameLabel = fishNameLabel

	-- Rarity badge
	local rarityBadge = UIBuilder.CreateFrame({
		Name = "RarityBadge",
		Size = UDim2.new(0, 100, 0, 28),
		Position = UDim2.new(0.5, -50, 0, 168),
		BackgroundColor3 = CONFIG.Rarity.Legendary,
		CornerRadius = UDim.new(0, 14),
		ZIndex = CONFIG.ZIndex.Content,
		Parent = leftSection,
	})

	local rarityText = UIBuilder.CreateTextLabel({
		Name = "RarityText",
		Size = UDim2.new(1, 0, 1, 0),
		Text = "LEGENDARY",
		TextSize = 12,
		Font = CONFIG.FontBold,
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = rarityBadge,
	})
	MinigameUI.rarityBadge = rarityBadge
	MinigameUI.rarityText = rarityText

	-- Weight
	local weightLabel = UIBuilder.CreateTextLabel({
		Name = "WeightLabel",
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.new(0, 0, 0, 206),
		Text = "12.5 kg",
		TextSize = 14,
		TextColor3 = CONFIG.Gray,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = leftSection,
	})
	MinigameUI.weightLabel = weightLabel

	-- Value
	local valueLabel = UIBuilder.CreateTextLabel({
		Name = "ValueLabel",
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.new(0, 0, 0, 228),
		Text = "$250",
		TextSize = 14,
		TextColor3 = CONFIG.Yellow,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = leftSection,
	})
	MinigameUI.valueLabel = valueLabel

	-- === CENTER SECTION - TENSION BAR ===
	local centerSection = UIBuilder.CreateFrame({
		Name = "CenterSection",
		Size = UDim2.new(0, 80, 0, 300),
		Position = UDim2.new(0.5, -40, 0, 20),
		BackgroundTransparency = 1,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = mainPanel,
	})

	-- Tension bar background
	local tensionBarBg = UIBuilder.CreateFrame({
		Name = "TensionBarBg",
		Size = UDim2.new(0, 50, 1, 0),
		Position = UDim2.new(0.5, -25, 0, 0),
		BackgroundColor3 = CONFIG.DarkPanel,
		CornerRadius = CONFIG.CornerRadius.Medium,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = centerSection,
	})

	-- Sweet spot zone
	local sweetSpotZone = UIBuilder.CreateFrame({
		Name = "SweetSpotZone",
		Size = UDim2.new(1, -8, 0, 80),
		Position = UDim2.new(0, 4, 0.35, 0),
		BackgroundColor3 = CONFIG.Green,
		BackgroundTransparency = 0.4,
		CornerRadius = CONFIG.CornerRadius.Small,
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = tensionBarBg,
	})
	MinigameUI.sweetSpotZone = sweetSpotZone

	-- Sweet spot inner line
	local sweetSpotLine = UIBuilder.CreateFrame({
		Name = "SweetSpotLine",
		Size = UDim2.new(1, 0, 0, 2),
		Position = UDim2.new(0, 0, 0.5, -1),
		BackgroundColor3 = CONFIG.Green,
		BackgroundTransparency = 0.2,
		ZIndex = CONFIG.ZIndex.Content + 2,
		Parent = sweetSpotZone,
	})

	-- Tension fill (the moving bar)
	local tensionFill = UIBuilder.CreateFrame({
		Name = "TensionFill",
		Size = UDim2.new(1, -8, 0, 0),
		Position = UDim2.new(0, 4, 1, -4),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = CONFIG.Green,
		CornerRadius = CONFIG.CornerRadius.Small,
		ZIndex = CONFIG.ZIndex.Content + 2,
		Parent = tensionBarBg,
	})
	MinigameUI.tensionFill = tensionFill

	-- Fish indicator on tension bar
	local fishIndicator = UIBuilder.CreateImageLabel({
		Name = "FishIndicator",
		Size = UDim2.new(0, 44, 0, 44),
		Position = UDim2.new(0.5, -22, 0, -22),
		Image = "rbxassetid://12345678",
		ZIndex = CONFIG.ZIndex.Content + 3,
		Parent = tensionFill,
	})
	MinigameUI.fishIndicator = fishIndicator

	-- === RIGHT SECTION - TIMER & PROGRESS ===
	local rightSection = UIBuilder.CreateFrame({
		Name = "RightSection",
		Size = UDim2.new(0, 120, 0, 300),
		Position = UDim2.new(1, -140, 0, 20),
		BackgroundTransparency = 1,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = mainPanel,
	})

	-- Timer
	local timerLabel = UIBuilder.CreateTextLabel({
		Name = "TimerLabel",
		Size = UDim2.new(1, 0, 0, 80),
		Position = UDim2.new(0, 0, 0, 0),
		Text = "8",
		TextSize = 64,
		Font = CONFIG.FontBlack,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = rightSection,
	})
	MinigameUI.timerLabel = timerLabel

	local secondsLabel = UIBuilder.CreateTextLabel({
		Name = "SecondsLabel",
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.new(0, 0, 0, 70),
		Text = "seconds",
		TextSize = 12,
		TextColor3 = CONFIG.DarkGray,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = rightSection,
	})

	-- Progress bar
	local progressBarBg = UIBuilder.CreateFrame({
		Name = "ProgressBarBg",
		Size = UDim2.new(0, 20, 0, 200),
		Position = UDim2.new(0.5, -10, 0, 100),
		BackgroundColor3 = CONFIG.DarkPanel,
		CornerRadius = CONFIG.CornerRadius.Medium,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = rightSection,
	})

	local progressFill = UIBuilder.CreateFrame({
		Name = "ProgressFill",
		Size = UDim2.new(1, -4, 0, 0),
		Position = UDim2.new(0, 2, 1, -2),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = CONFIG.GradientCyan,
		CornerRadius = CONFIG.CornerRadius.Small,
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = progressBarBg,
	})

	local progressGradient = Utils.CreateGradient(CONFIG.GradientCyan, CONFIG.GradientPurple)
	progressGradient.Parent = progressFill
	MinigameUI.progressFill = progressFill

	-- Sweet spot indicator dot
	local spotIndicator = UIBuilder.CreateFrame({
		Name = "SpotIndicator",
		Size = UDim2.new(0, 16, 0, 16),
		Position = UDim2.new(0.5, -8, 0.35, -8),
		BackgroundColor3 = CONFIG.Green,
		CornerRadius = UDim.new(0.5, 0),
		ZIndex = CONFIG.ZIndex.Content + 2,
		Parent = progressBarBg,
	})
	MinigameUI.spotIndicator = spotIndicator

	-- === BOTTOM CLICK ZONE ===
	local isMobile = Utils.IsMobile()
	local clickZoneHeight = isMobile and 80 or 50

	local clickZone = UIBuilder.CreateFrame({
		Name = "ClickZone",
		Size = UDim2.new(0, 400, 0, clickZoneHeight),
		Position = UDim2.new(0.5, -200, 1, -clickZoneHeight - 20),
		BackgroundColor3 = CONFIG.DarkPanel,
		BackgroundTransparency = 0.3,
		CornerRadius = CONFIG.CornerRadius.Medium,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = mainPanel,
	})
	MinigameUI.clickZone = clickZone

	local clickText = UIBuilder.CreateTextLabel({
		Name = "ClickText",
		Size = UDim2.new(1, 0, 1, 0),
		Text = isMobile and "TAP!" or "CLICK!",
		TextSize = isMobile and 28 or 20,
		Font = CONFIG.FontBlack,
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = clickZone,
	})
	MinigameUI.clickText = clickText

	-- Click pulse effect
	clickZone.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or
			input.UserInputType == Enum.UserInputType.Touch then
			Utils.Tween(clickZone, TweenInfo.new(0.1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, 380, 0, clickZoneHeight - 4),
			}).Completed:Connect(function()
				Utils.Tween(clickZone, TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Size = UDim2.new(0, 400, 0, clickZoneHeight),
				})
			end)
		end
	end)

	-- Initially hidden
	mainPanel.Size = UDim2.new(0, 0, 0, 0)
	mainPanel.Visible = false
	overlay.Visible = false
end

function MinigameUI.Show(fishInfo)
	if not MinigameUI.gui then MinigameUI.Init() end
	if MinigameUI.active then return end

	MinigameUI.active = true

	-- Update fish info
	MinigameUI.fishIcon.Image = fishInfo.image or "rbxassetid://12345678"
	MinigameUI.fishNameLabel.Text = fishInfo.fishName or "Unknown Fish"
	MinigameUI.fishNameLabel.TextColor3 = Utils.GetRarityColor(fishInfo.rarity)

	local rarityColor = Utils.GetRarityColor(fishInfo.rarity)
	MinigameUI.rarityBadge.BackgroundColor3 = rarityColor
	MinigameUI.rarityText.Text = Utils.GetRarityName(fishInfo.rarity)

	MinigameUI.weightLabel.Text = (fishInfo.weight or 0) .. " kg"
	MinigameUI.valueLabel.Text = "$" .. (fishInfo.value or 0)

	-- Show overlay and panel
	MinigameUI.gui.Overlay.Visible = true
	MinigameUI.mainPanel.Visible = true

	-- Animate panel in
	Utils.Tween(MinigameUI.mainPanel, CONFIG.TweenInfo.BounceSlow, {
		Size = UDim2.new(0, 500, 0, 360),
	})

	-- Animate inner elements with delay
	local children = MinigameUI.mainPanel:GetDescendants()
	for i, child in ipairs(children) do
		if child:IsA("GuiObject") and child ~= MinigameUI.mainPanel then
			child.BackgroundTransparency = child.BackgroundTransparency + 0.3
			if child:IsA("TextLabel") or child:IsA("TextButton") then
				child.TextTransparency = 0.3
			end

			task.delay(0.1 + (i * 0.02), function()
				if not child or not child.Parent then return end
				Utils.Tween(child, CONFIG.TweenInfo.Fast, {
					BackgroundTransparency = math.max(0, child.BackgroundTransparency - 0.3),
				})
				if child:IsA("TextLabel") or child:IsA("TextButton") then
					Utils.Tween(child, CONFIG.TweenInfo.Fast, {
						TextTransparency = 0,
					})
				end
			end)
		end
	end
end

function MinigameUI.Update(tension, sweetSpotMin, sweetSpotMax, isSurging, timeAlive, duration, isInSweetSpot)
	if not MinigameUI.active then return end

	-- Update tension fill position and color
	local tensionPercent = math.clamp(tension, 0, 1)
	local barHeight = 300 * tensionPercent

	MinigameUI.tensionFill.Size = UDim2.new(1, -8, 0, barHeight)

	-- Color based on position
	if isInSweetSpot then
		MinigameUI.tensionFill.BackgroundColor3 = CONFIG.Green
	elseif tension < sweetSpotMin then
		MinigameUI.tensionFill.BackgroundColor3 = CONFIG.Red
	else
		MinigameUI.tensionFill.BackgroundColor3 = CONFIG.Orange
	end

	-- Update sweet spot zone position
	MinigameUI.sweetSpotZone.Position = UDim2.new(0, 4, 1 - sweetSpotMax, 0)
	MinigameUI.sweetSpotZone.Size = UDim2.new(1, -8, 0, (sweetSpotMax - sweetSpotMin) * 300)

	-- Sweet spot pulse animation
	if isInSweetSpot then
		MinigameUI.sweetSpotZone.BackgroundTransparency = 0.3 + (math.sin(tick() * 5) * 0.1)
	end

	-- Update timer
	local timeLeft = math.max(0, duration - timeAlive)
	MinigameUI.timerLabel.Text = tostring(math.ceil(timeLeft))

	-- Update progress bar
	local progressPercent = math.clamp(timeAlive / duration, 0, 1)
	MinigameUI.progressFill.Size = UDim2.new(1, -4, progressPercent, 0)

	-- Spot indicator color
	MinigameUI.spotIndicator.BackgroundColor3 = isInSweetSpot and CONFIG.Green or CONFIG.Red

	-- Surge effect
	if isSurging then
		MinigameUI.panelStroke.Color = CONFIG.Red
		MinigameUI.panelStroke.Thickness = 3
		MinigameUI.mainPanel.BackgroundColor3 = Color3.fromRGB(30, 10, 10)
	else
		MinigameUI.panelStroke.Color = CONFIG.GradientCyan
		MinigameUI.panelStroke.Thickness = 2
		MinigameUI.mainPanel.BackgroundColor3 = CONFIG.DarkBg
	end
end

function MinigameUI.Hide()
	if not MinigameUI.active then return end

	MinigameUI.active = false

	-- Animate out
	Utils.Tween(MinigameUI.mainPanel, CONFIG.TweenInfo.Normal, {
		Size = UDim2.new(0, 0, 0, 0),
	}).Completed:Connect(function()
		MinigameUI.mainPanel.Visible = false
		MinigameUI.gui.Overlay.Visible = false
	end)
end

function MinigameUI.Cleanup()
	for _, conn in ipairs(MinigameUI.connections) do
		conn:Disconnect()
	end
	MinigameUI.connections = {}

	if MinigameUI.gui then
		MinigameUI.gui:Destroy()
		MinigameUI.gui = nil
		MinigameUI.active = false
	end
end

-- ============================================================
--  RESULT POPUP MODULE
-- ============================================================
local ResultUI = {}
ResultUI.active = false
ResultUI.gui = nil
ResultUI.particles = {}
ResultUI.glowConnection = nil

function ResultUI.Init()
	if ResultUI.gui then return end

	local screenGui = UIBuilder.CreateScreenGui("FishingResultUI", CONFIG.ZIndex.TopMost + 2)
	ResultUI.gui = screenGui

	-- Dark overlay
	local overlay = UIBuilder.CreateFrame({
		Name = "Overlay",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = CONFIG.DarkOverlay,
		BackgroundTransparency = 0.6,
		ZIndex = CONFIG.ZIndex.Background,
		Parent = screenGui,
	})

	-- Main card
	local card = UIBuilder.CreateFrame({
		Name = "ResultCard",
		Size = UDim2.new(0, 0, 0, 0),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = CONFIG.DarkBgLight,
		BackgroundTransparency = 1,
		CornerRadius = CONFIG.CornerRadius.XXLarge,
		ZIndex = CONFIG.ZIndex.Panel,
		Parent = screenGui,
	})
	ResultUI.card = card

	-- Card stroke (will be colored by rarity)
	local cardStroke = Utils.CreateStroke(card, CONFIG.Rarity.Legendary, 2, 0.3)
	ResultUI.cardStroke = cardStroke

	-- Stars/Particles container
	local particlesContainer = UIBuilder.CreateFrame({
		Name = "Particles",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		ZIndex = CONFIG.ZIndex.Glow,
		Parent = card,
	})
	ResultUI.particlesContainer = particlesContainer

	-- Fish icon
	local fishIcon = UIBuilder.CreateImageLabel({
		Name = "FishIcon",
		Size = UDim2.new(0, 0, 0, 0),
		Position = UDim2.new(0.5, 0, 0, 60),
		AnchorPoint = Vector2.new(0.5, 0),
		Image = "rbxassetid://12345678",
		ZIndex = CONFIG.ZIndex.Content + 2,
		Parent = card,
	})
	ResultUI.fishIcon = fishIcon

	-- Glow ring around fish
	local glowRing = UIBuilder.CreateFrame({
		Name = "GlowRing",
		Size = UDim2.new(0, 220, 0, 220),
		Position = UDim2.new(0.5, -110, 0, 20),
		BackgroundTransparency = 1,
		ZIndex = CONFIG.ZIndex.Glow,
		Parent = card,
	})

	local glowStroke = Utils.CreateStroke(glowRing, CONFIG.Rarity.Legendary, 3, 0.5)
	Utils.CreateCorner(glowRing, UDim.new(0.5, 0))
	ResultUI.glowRing = glowRing
	ResultUI.glowStroke = glowStroke

	-- CAUGHT text
	local caughtText = UIBuilder.CreateTextLabel({
		Name = "CaughtText",
		Size = UDim2.new(1, 0, 0, 40),
		Position = UDim2.new(0, 0, 0, 220),
		Text = "CAUGHT!",
		TextSize = 36,
		Font = CONFIG.FontBlack,
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = card,
	})
	ResultUI.caughtText = caughtText

	-- Fish name
	local fishName = UIBuilder.CreateTextLabel({
		Name = "FishName",
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.new(0, 0, 0, 262),
		Text = "Golden Marlin",
		TextSize = 24,
		Font = CONFIG.FontBold,
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = card,
	})
	ResultUI.fishName = fishName

	-- Rarity badge
	local rarityBadge = UIBuilder.CreateFrame({
		Name = "RarityBadge",
		Size = UDim2.new(0, 120, 0, 32),
		Position = UDim2.new(0.5, -60, 0, 300),
		BackgroundColor3 = CONFIG.Rarity.Legendary,
		CornerRadius = UDim.new(0, 16),
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = card,
	})

	local rarityBadgeText = UIBuilder.CreateTextLabel({
		Name = "RarityBadgeText",
		Size = UDim2.new(1, 0, 1, 0),
		Text = "LEGENDARY",
		TextSize = 14,
		Font = CONFIG.FontBold,
		ZIndex = CONFIG.ZIndex.Content + 2,
		Parent = rarityBadge,
	})
	ResultUI.rarityBadge = rarityBadge
	ResultUI.rarityBadgeText = rarityBadgeText

	-- Info row container
	local infoRow = UIBuilder.CreateFrame({
		Name = "InfoRow",
		Size = UDim2.new(0, 300, 0, 60),
		Position = UDim2.new(0.5, -150, 0, 350),
		BackgroundTransparency = 1,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = card,
	})

	-- Weight card
	local weightCard = UIBuilder.CreateFrame({
		Name = "WeightCard",
		Size = UDim2.new(0, 140, 0, 60),
		Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = CONFIG.DarkPanel,
		BackgroundTransparency = 0.5,
		CornerRadius = CONFIG.CornerRadius.Medium,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = infoRow,
	})

	local weightIcon = UIBuilder.CreateImageLabel({
		Name = "WeightIcon",
		Size = UDim2.new(0, 24, 0, 24),
		Position = UDim2.new(0, 10, 0.5, -12),
		Image = "rbxassetid://12345678", -- Scale icon
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = weightCard,
	})

	local weightValue = UIBuilder.CreateTextLabel({
		Name = "WeightValue",
		Size = UDim2.new(0, 90, 0, 24),
		Position = UDim2.new(0, 40, 0.5, -12),
		Text = "12.5 kg",
		TextSize = 14,
		Font = CONFIG.FontBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = weightCard,
	})
	ResultUI.weightValue = weightValue

	-- Value card
	local valueCard = UIBuilder.CreateFrame({
		Name = "ValueCard",
		Size = UDim2.new(0, 140, 0, 60),
		Position = UDim2.new(1, -140, 0, 0),
		BackgroundColor3 = CONFIG.DarkPanel,
		BackgroundTransparency = 0.5,
		CornerRadius = CONFIG.CornerRadius.Medium,
		ZIndex = CONFIG.ZIndex.Content,
		Parent = infoRow,
	})

	local valueIcon = UIBuilder.CreateImageLabel({
		Name = "ValueIcon",
		Size = UDim2.new(0, 24, 0, 24),
		Position = UDim2.new(0, 10, 0.5, -12),
		Image = "rbxassetid://12345678", -- Coin icon
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = valueCard,
	})

	local valueAmount = UIBuilder.CreateTextLabel({
		Name = "ValueAmount",
		Size = UDim2.new(0, 90, 0, 24),
		Position = UDim2.new(0, 40, 0.5, -12),
		Text = "$250",
		TextSize = 14,
		Font = CONFIG.FontBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = CONFIG.Yellow,
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = valueCard,
	})
	ResultUI.valueAmount = valueAmount

	-- Continue button
	local continueBtn = UIBuilder.CreateTextButton({
		Name = "ContinueButton",
		Size = UDim2.new(0, 280, 0, 50),
		Position = UDim2.new(0.5, -140, 1, -70),
		BackgroundColor3 = CONFIG.GradientCyan,
		Text = "CONTINUE",
		TextSize = 18,
		Font = CONFIG.FontBold,
		CornerRadius = CONFIG.CornerRadius.Medium,
		ZIndex = CONFIG.ZIndex.Content + 1,
		Parent = card,
	})

	local btnGradient = Utils.CreateGradient(CONFIG.GradientCyan, CONFIG.GradientPurple)
	btnGradient.Parent = continueBtn
	ResultUI.continueBtn = continueBtn

	-- Button hover effects
	continueBtn.MouseEnter:Connect(function()
		Utils.Tween(continueBtn, CONFIG.TweenInfo.Fast, {
			Size = UDim2.new(0, 290, 0, 54),
		})
	end)

	continueBtn.MouseLeave:Connect(function()
		Utils.Tween(continueBtn, CONFIG.TweenInfo.Fast, {
			Size = UDim2.new(0, 280, 0, 50),
		})
	end)

	continueBtn.MouseButton1Click:Connect(function()
		ResultUI.Hide()
	end)

	-- Initially hidden
	card.Visible = false
	overlay.Visible = false
end

function ResultUI.ShowSuccess(fishInfo)
	if not ResultUI.gui then ResultUI.Init() end
	if ResultUI.active then return end

	ResultUI.active = true

	local rarityColor = Utils.GetRarityColor(fishInfo.rarity)

	-- Update content
	ResultUI.fishIcon.Image = fishInfo.image or "rbxassetid://12345678"
	ResultUI.fishName.Text = fishInfo.fishName or "Unknown Fish"
	ResultUI.fishName.TextColor3 = rarityColor
	ResultUI.caughtText.Text = "CAUGHT!"
	ResultUI.caughtText.TextColor3 = CONFIG.White

	ResultUI.rarityBadge.BackgroundColor3 = rarityColor
	ResultUI.rarityBadgeText.Text = Utils.GetRarityName(fishInfo.rarity)

	ResultUI.weightValue.Text = (fishInfo.weight or 0) .. " kg"
	ResultUI.valueAmount.Text = "$" .. (fishInfo.value or 0)

	ResultUI.cardStroke.Color = rarityColor
	ResultUI.glowStroke.Color = rarityColor

	-- Set success card size
	ResultUI.card.Size = UDim2.new(0, 0, 0, 0)
	ResultUI.card.BackgroundTransparency = 1

	-- Show
	ResultUI.card.Visible = true
	ResultUI.gui.Overlay.Visible = true

	-- Animate card in
	Utils.Tween(ResultUI.card, CONFIG.TweenInfo.BounceSlow, {
		Size = UDim2.new(0, 420, 0, 500),
		BackgroundTransparency = 0.1,
	})

	-- Animate fish icon bounce in with delay
	task.delay(0.2, function()
		Utils.Tween(ResultUI.fishIcon, TweenInfo.new(0.4, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, 180, 0, 180),
			Position = UDim2.new(0.5, -90, 0, 60),
		})
	end)

	-- Start glow ring rotation
	ResultUI.glowConnection = RunService.RenderStepped:Connect(function()
		if ResultUI.glowRing then
			ResultUI.glowRing.Rotation = (ResultUI.glowRing.Rotation + 1) % 360
			ResultUI.glowStroke.Transparency = 0.3 + (math.sin(tick() * 3) * 0.2)
		end
	end)

	-- Spawn particles
	ResultUI.SpawnParticles(rarityColor, 12)

	-- Secret rarity rainbow effect
	if fishInfo.rarity == "Secret" then
		task.spawn(function()
			while ResultUI.active do
				local hue = (tick() * 0.5) % 1
				local rainbowColor = Color3.fromHSV(hue, 1, 1)
				ResultUI.cardStroke.Color = rainbowColor
				ResultUI.glowStroke.Color = rainbowColor
				ResultUI.fishName.TextColor3 = rainbowColor
				task.wait(0.05)
			end
		end)
	end
end

function ResultUI.ShowFailure(fishInfo)
	if not ResultUI.gui then ResultUI.Init() end
	if ResultUI.active then return end

	ResultUI.active = true

	-- Update content for failure
	ResultUI.fishIcon.Image = fishInfo.image or "rbxassetid://12345678"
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

	-- Set failure card size (smaller)
	ResultUI.card.Size = UDim2.new(0, 0, 0, 0)
	ResultUI.card.BackgroundTransparency = 1

	-- Show
	ResultUI.card.Visible = true
	ResultUI.gui.Overlay.Visible = true

	-- Animate in faster
	Utils.Tween(ResultUI.card, CONFIG.TweenInfo.Normal, {
		Size = UDim2.new(0, 320, 0, 280),
		BackgroundTransparency = 0.1,
	})

	-- Shake animation
	task.spawn(function()
		local originalPos = ResultUI.card.Position
		for i = 1, 3 do
			ResultUI.card.Position = originalPos + UDim2.new(0, 5, 0, 0)
			task.wait(0.05)
			ResultUI.card.Position = originalPos + UDim2.new(0, -5, 0, 0)
			task.wait(0.05)
		end
		ResultUI.card.Position = originalPos
	end)
end

function ResultUI.SpawnParticles(color, count)
	for i = 1, count do
		local particle = UIBuilder.CreateFrame({
			Name = "Particle_" .. i,
			Size = UDim2.new(0, math.random(4, 12), 0, math.random(4, 12)),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundColor3 = color,
			CornerRadius = UDim.new(0.5, 0),
			ZIndex = CONFIG.ZIndex.Glow,
			Parent = ResultUI.particlesContainer,
		})

		local angle = math.random() * math.pi * 2
		local distance = math.random(100, 250)
		local duration = math.random(80, 120) / 100

		Utils.Tween(particle, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, math.cos(angle) * distance, 0.5, math.sin(angle) * distance),
			BackgroundTransparency = 1,
		}).Completed:Connect(function()
			particle:Destroy()
		end)
	end
end

function ResultUI.Hide()
	if not ResultUI.active then return end

	ResultUI.active = false

	if ResultUI.glowConnection then
		ResultUI.glowConnection:Disconnect()
		ResultUI.glowConnection = nil
	end

	Utils.Tween(ResultUI.card, CONFIG.TweenInfo.Normal, {
		Size = UDim2.new(0, 0, 0, 0),
		BackgroundTransparency = 1,
	}).Completed:Connect(function()
		ResultUI.card.Visible = false
		ResultUI.gui.Overlay.Visible = false

		-- Clear particles
		for _, child in ipairs(ResultUI.particlesContainer:GetChildren()) do
			child:Destroy()
		end
	end)
end

function ResultUI.IsVisible()
	return ResultUI.active
end

function ResultUI.Cleanup()
	if ResultUI.glowConnection then
		ResultUI.glowConnection:Disconnect()
		ResultUI.glowConnection = nil
	end

	if ResultUI.gui then
		ResultUI.gui:Destroy()
		ResultUI.gui = nil
		ResultUI.active = false
	end
end

-- ============================================================
--  MAIN FISHING UI MODULE (EXPORT)
-- ============================================================
local FishingUI = {}

-- State tracking
FishingUI._state = {
	hintVisible = false,
	minigameVisible = false,
	resultVisible = false,
}

-- Initialize all sub-modules
function FishingUI.Init()
	HintUI.Init()
	MinigameUI.Init()
	ResultUI.Init()
	print("🎣 FishingUI System Initialized!")
end

-- Hint functions
function FishingUI.ShowHint()
	HintUI.Show()
	FishingUI._state.hintVisible = true
end

function FishingUI.HideHint()
	HintUI.Hide()
	FishingUI._state.hintVisible = false
end

-- Minigame functions
function FishingUI.ShowMinigame(fishInfo)
	MinigameUI.Show(fishInfo)
	FishingUI._state.minigameVisible = true
end

function FishingUI.UpdateMinigame(tension, sweetSpotMin, sweetSpotMax, isSurging, timeAlive, duration, isInSweetSpot)
	MinigameUI.Update(tension, sweetSpotMin, sweetSpotMax, isSurging, timeAlive, duration, isInSweetSpot)
end

function FishingUI.HideMinigame()
	MinigameUI.Hide()
	FishingUI._state.minigameVisible = false
end

-- Result functions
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

-- Cleanup everything
function FishingUI.Cleanup()
	HintUI.Cleanup()
	MinigameUI.Cleanup()
	ResultUI.Cleanup()
	FishingUI._state = {}
	print("🎣 FishingUI System Cleaned Up!")
end

-- Auto-init on module load
FishingUI.Init()

-- Return the module
return FishingUI
