--[[
	FishingAnimation_Complete_v5.lua
	Professional Fishing Animation System for Roblox
	Language: Uzbek (comments & API documentation)

	BU MODUL FAQAT LOCALSCRIPT ICHIDA ISHLAYDI!
	ServerScript'dan require qilmang — workspace.CurrentCamera nil bo'ladi.

	V5 tuzatishlar (user review asosida):
	- math.randomseed → Random.new(42) (global RNG ta'siri yo'q)
	- Reel vibration: handle.CFrame emas, rodWeld.C0 + baseRodWeldC0 (conflict yo'q)
	- Camera shake: BindToRenderStep(Camera.Value + 1) (CameraScript bilan urishmaydi)
	- tick() → os.clock() (zamonaviy Luau)
	- Bobber: Workspace emas, FishingEffects folder'ga parent qilinadi
	- Sound: SoundPool (GC kam)
	- Attachment: AttachmentPool (memory leak yo'q)
	- Line: masofa 0.1 dan ko'p o'zgarganda hisoblanadi
	- Animation: AnimationTrack cache (LoadAnimation har safar emas)
	- Barcha Heartbeat looplar: HeartbeatManager (yagona update loop)
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

-- ========================================================================
-- LOCALSCRIPT TEKSHIRUVI
-- ========================================================================
if not RunService:IsClient() then
	error("[FishingAnimation] BU MODUL FAQAT LOCALSCRIPT ICHIDA ISHLAYDI! ServerScript'dan require qilmang.")
end

local player = Players.LocalPlayer
if not player then
	error("[FishingAnimation] LocalPlayer topilmadi. Faqat client-side ishlaydi.")
end

-- ========================================================================
-- CONFIG — ovozlar va boshqa sozlamalar (ixtiyoriy o'zgartiring)
-- ========================================================================
local CONFIG = {
	-- Ovoz IDlari (Audio asset bo'lishi kerak, rasm emas!)
	SOUNDS = {
		splash  = "rbxassetid://6333914154",  -- suv splash
		cast    = "rbxassetid://138104521",    -- o'q otish / cast
		success = "rbxassetid://6780919759",   -- muvaffaqiyat
		fail    = "rbxassetid://6780919601",   -- muvaffaqiyatsizlik
	},
}

-- ========================================================================
-- MATH UTILITIES
-- ========================================================================

local function lerp(startVal, endVal, t)
	return startVal + (endVal - startVal) * t
end

local function lerpVector3(startVec, endVec, t)
	return startVec:Lerp(endVec, t)
end

local function easeInOutCubic(t)
	if t < 0.5 then
		return 4 * t * t * t
	else
		local f = 2 * t - 2
		return 0.5 * f * f * f + 1
	end
end

local function easeOutBack(t)
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
end

--- Perlin noise (2D, deterministic, Random.new bilan)
local perlinPerm = {}
local function initPerlin()
	local rng = Random.new(42)
	for i = 0, 255 do
		perlinPerm[i] = i
	end
	for i = 255, 1, -1 do
		local j = rng:NextInteger(0, i)
		perlinPerm[i], perlinPerm[j] = perlinPerm[j], perlinPerm[i]
	end
	for i = 0, 255 do
		perlinPerm[i + 256] = perlinPerm[i]
	end
end
initPerlin()

local function fade(t)
	return t * t * t * (t * (t * 6 - 15) + 10)
end

local function grad(hash, x, y)
	local h = hash % 4
	if h == 0 then return x + y
	elseif h == 1 then return -x + y
	elseif h == 2 then return x - y
	else return -x - y end
end

local function perlinNoise(x, y)
	local X = math.floor(x) % 256
	local Y = math.floor(y) % 256
	local xf = x - math.floor(x)
	local yf = y - math.floor(y)
	local u = fade(xf)
	local v = fade(yf)

	local aa = perlinPerm[perlinPerm[X] + Y]
	local ab = perlinPerm[perlinPerm[X] + Y + 1]
	local ba = perlinPerm[perlinPerm[X + 1] + Y]
	local bb = perlinPerm[perlinPerm[X + 1] + Y + 1]

	local x1 = lerp(grad(aa, xf, yf), grad(ba, xf - 1, yf), u)
	local x2 = lerp(grad(ab, xf, yf - 1), grad(bb, xf - 1, yf - 1), u)
	return lerp(x1, x2, v)
end

-- ========================================================================
-- CONFIGURATION
-- ========================================================================
local CONFIG = {
	MAX_CAST_DISTANCE = 120,
	CAST_DURATION = 0.8,
	CAST_HEIGHT = 15,

	BOBBER_SCALE = Vector3.new(0.6, 0.4, 0.6),
	BOBBER_BOB_AMPLITUDE = 0.15,
	BOBBER_BOB_SPEED = 2.5,
	BOBBER_DRIFT_SPEED = 0.3,
	-- V5: Bobber hozir Anchored. Kelajakda "BodyPosition" yoki "Float" mode qo'shilishi mumkin.
	BOBBER_PHYSICS_MODE = "Anchored",

	REEL_SPIN_SPEED = 12,
	REEL_VIBRATION_AMPLITUDE = 0.03,
	REEL_VIBRATION_SPEED = 30,

	CAMERA_SHAKE_AMPLITUDE = 0.12,
	CAMERA_SHAKE_FREQUENCY = 15,
	CAMERA_FOV_IDLE = 70,
	CAMERA_FOV_CAST = 78,
	CAMERA_FOV_BITE = 65,
	CAMERA_TRANSITION_TIME = 0.6,

	SPLASH_PARTICLE_COUNT = 12,
	RIPPLE_COUNT = 3,
	CATCH_GLOW_DURATION = 1.5,

	LINE_BEAM_COLOR = Color3.fromRGB(200, 220, 255),
	LINE_BEAM_WIDTH = 0.06,
	LINE_SEGMENTS = 8,
	LINE_SAG = 0.4,
	LINE_DISTANCE_THRESHOLD = 0.1, -- V5: masofa shunchadan ko'p o'zgarganda hisoblanadi

	USE_ANIMATION_TRACKS = false,
	ANIMATION_FOLDER = "FishingAnimations",

	TWEEN_STYLE = Enum.EasingStyle.Quad,
	TWEEN_DIRECTION = Enum.EasingDirection.Out,
}

-- ========================================================================
-- EMITTER POOL
-- ========================================================================
local EmitterPool = {}
EmitterPool.__index = EmitterPool

function EmitterPool.new(template, capacity)
	local self = setmetatable({}, EmitterPool)
	self.template = template
	self.capacity = capacity or 50
	self.available = {}
	self.inUse = {}
	self.totalCreated = 0

	for _ = 1, self.capacity do
		local emitter = template:Clone()
		emitter.Enabled = false
		table.insert(self.available, emitter)
		self.totalCreated += 1
	end

	return self
end

function EmitterPool:Acquire(parent)
	local emitter
	if #self.available > 0 then
		emitter = table.remove(self.available)
	else
		emitter = self.template:Clone()
		self.totalCreated += 1
	end
	emitter.Parent = parent
	emitter.Enabled = true
	self.inUse[emitter] = true
	return emitter
end

function EmitterPool:Release(emitter)
	if not self.inUse[emitter] then return end
	emitter.Enabled = false
	emitter.Parent = nil
	self.inUse[emitter] = nil
	table.insert(self.available, emitter)
end

function EmitterPool:ReleaseAll()
	for emitter in pairs(self.inUse) do
		emitter.Enabled = false
		emitter.Parent = nil
		table.insert(self.available, emitter)
	end
	table.clear(self.inUse)
end

function EmitterPool:Destroy()
	self:ReleaseAll()
	for _, emitter in ipairs(self.available) do
		emitter:Destroy()
	end
	table.clear(self.available)
end

-- ========================================================================
-- ATTACHMENT POOL (V5: yangi)
-- ========================================================================
local AttachmentPool = {}
AttachmentPool.__index = AttachmentPool

function AttachmentPool.new(capacity)
	local self = setmetatable({}, AttachmentPool)
	self.capacity = capacity or 30
	self.available = {}
	self.inUse = {}

	for _ = 1, self.capacity do
		local att = Instance.new("Attachment")
		att.Parent = nil
		table.insert(self.available, att)
	end

	return self
end

function AttachmentPool:Acquire(worldPos, parent)
	local att
	if #self.available > 0 then
		att = table.remove(self.available)
	else
		att = Instance.new("Attachment")
	end
	att.WorldPosition = worldPos
	att.Parent = parent or Workspace.Terrain
	self.inUse[att] = true
	return att
end

function AttachmentPool:Release(att)
	if not self.inUse[att] then return end
	self.inUse[att] = nil
	att.Parent = nil
	table.insert(self.available, att)
end

function AttachmentPool:ReleaseAll()
	for att in pairs(self.inUse) do
		att.Parent = nil
		table.insert(self.available, att)
	end
	table.clear(self.inUse)
end

function AttachmentPool:Destroy()
	self:ReleaseAll()
	for _, att in ipairs(self.available) do
		att:Destroy()
	end
	table.clear(self.available)
end

-- ========================================================================
-- SOUND POOL (V5: yangi)
-- ========================================================================
local SoundPool = {}
SoundPool.__index = SoundPool

function SoundPool.new(soundId, capacity)
	local self = setmetatable({}, SoundPool)
	self.soundId = soundId
	self.capacity = capacity or 5
	self.available = {}
	self.inUse = {}

	for _ = 1, self.capacity do
		local sound = Instance.new("Sound")
		sound.SoundId = soundId
		sound.Parent = nil
		table.insert(self.available, sound)
	end

	return self
end

function SoundPool:Acquire(parent, volume)
	local sound
	if #self.available > 0 then
		sound = table.remove(self.available)
	else
		sound = Instance.new("Sound")
		sound.SoundId = self.soundId
	end
	sound.Volume = volume or 0.5
	sound.Parent = parent
	self.inUse[sound] = true
	return sound
end

function SoundPool:Release(sound)
	if not self.inUse[sound] then return end
	self.inUse[sound] = nil
	sound:Stop()
	sound.Parent = nil
	table.insert(self.available, sound)
end

function SoundPool:Play(parent, volume, maxDuration)
	local sound = self:Acquire(parent, volume)
	local returned = false

	local function returnToPool()
		if returned then return end
		returned = true
		self:Release(sound)
	end

	local conn
	conn = sound.Ended:Connect(function()
		if conn then conn:Disconnect() end
		returnToPool()
	end)

	task.delay(maxDuration or 5, returnToPool)
	sound:Play()
	return sound
end

function SoundPool:ReleaseAll()
	for sound in pairs(self.inUse) do
		sound:Stop()
		sound.Parent = nil
		table.insert(self.available, sound)
	end
	table.clear(self.inUse)
end

function SoundPool:Destroy()
	self:ReleaseAll()
	for _, sound in ipairs(self.available) do
		sound:Destroy()
	end
	table.clear(self.available)
end

-- ========================================================================
-- CANCELLATION TOKEN
-- ========================================================================
local CancellationToken = {}
CancellationToken.__index = CancellationToken

function CancellationToken.new()
	return setmetatable({
		cancelled = false,
		callbacks = {},
	}, CancellationToken)
end

function CancellationToken:Cancel()
	if self.cancelled then return end
	self.cancelled = true
	for _, cb in ipairs(self.callbacks) do
		pcall(cb)
	end
	table.clear(self.callbacks)
end

function CancellationToken:IsCancelled()
	return self.cancelled
end

function CancellationToken:OnCancel(callback)
	if self.cancelled then
		pcall(callback)
	else
		table.insert(self.callbacks, callback)
	end
end

function CancellationToken:Wait(duration)
	if self.cancelled then return false end
	local startTime = os.clock()
	while os.clock() - startTime < duration do
		if self.cancelled then return false end
		local remaining = duration - (os.clock() - startTime)
		if remaining <= 0 then break end
		if remaining > 0.03 then
			RunService.Heartbeat:Wait()
		else
			task.wait(remaining)
		end
	end
	return not self.cancelled
end

-- ========================================================================
-- TWEEN TRACKER
-- ========================================================================
local TweenTracker = {}
TweenTracker.__index = TweenTracker

function TweenTracker.new()
	return setmetatable({
		tweens = {},
		connections = {},
	}, TweenTracker)
end

function TweenTracker:Track(tween, onComplete)
	self.tweens[tween] = true

	local conn
	conn = tween.Completed:Connect(function(playbackState)
		if conn then
			conn:Disconnect()
			conn = nil
		end
		self.tweens[tween] = nil
		self.connections[tween] = nil
		if onComplete and playbackState == Enum.PlaybackState.Completed then
			onComplete()
		end
	end)
	self.connections[tween] = conn

	tween:Play()
end

function TweenTracker:CancelAll()
	for tween in pairs(self.tweens) do
		local conn = self.connections[tween]
		if conn then
			conn:Disconnect()
		end
		tween:Cancel()
	end
	table.clear(self.tweens)
	table.clear(self.connections)
end

function TweenTracker:Destroy()
	self:CancelAll()
end

-- ========================================================================
-- HEARTBEAT MANAGER (V5: yagona update loop)
-- ========================================================================
local HeartbeatManager = {}
HeartbeatManager.__index = HeartbeatManager

function HeartbeatManager.new()
	return setmetatable({
		callbacks = {},
		namedCallbacks = {},
		nextId = 1,
		connection = nil,
	}, HeartbeatManager)
end

function HeartbeatManager:Connect(name, callback)
	-- V5: nom bo'yicha duplicate yo'q
	if self.namedCallbacks[name] then
		return self.namedCallbacks[name]
	end

	local id = self.nextId
	self.nextId += 1
	self.callbacks[id] = {name = name, fn = callback}
	self.namedCallbacks[name] = id

	if not self.connection then
		self.connection = RunService.Heartbeat:Connect(function(dt)
			self:_Update(dt)
		end)
	end

	return id
end

function HeartbeatManager:DisconnectByName(name)
	local id = self.namedCallbacks[name]
	if id then
		self.callbacks[id] = nil
		self.namedCallbacks[name] = nil
	end

	if not next(self.callbacks) and self.connection then
		self.connection:Disconnect()
		self.connection = nil
	end
end

function HeartbeatManager:_Update(dt)
	local toRemove = {}

	for id, data in pairs(self.callbacks) do
		local success, shouldContinue = pcall(data.fn, dt)
		if not success then
			warn("[HeartbeatManager] Callback '" .. data.name .. "' xato:", shouldContinue)
			table.insert(toRemove, id)
		elseif not shouldContinue then
			table.insert(toRemove, id)
		end
	end

	for _, id in ipairs(toRemove) do
		local data = self.callbacks[id]
		self.callbacks[id] = nil
		if data then
			self.namedCallbacks[data.name] = nil
		end
	end

	if not next(self.callbacks) and self.connection then
		self.connection:Disconnect()
		self.connection = nil
	end
end

function HeartbeatManager:Destroy()
	if self.connection then
		self.connection:Disconnect()
		self.connection = nil
	end
	table.clear(self.callbacks)
	table.clear(self.namedCallbacks)
end

-- ========================================================================
-- BEAM COLOR SEQUENCES
-- ========================================================================
local PRESET_COLOR_SEQUENCES = {
	line = ColorSequence.new({
		ColorSequenceKeypoint.new(0, CONFIG.LINE_BEAM_COLOR),
		ColorSequenceKeypoint.new(1, CONFIG.LINE_BEAM_COLOR),
	}),
	catchGlow = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 215, 0)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 200)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 215, 0)),
	}),
	sparkle = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 240, 255)),
	}),
}

-- ========================================================================
-- WATER DETECTION
-- ========================================================================
local function IsWaterMaterial(rayResult)
	if not rayResult then return false end
	if rayResult.Material == Enum.Material.Water then
		return true
	end
	local instance = rayResult.Instance
	if instance and instance:IsA("BasePart") and instance.Material == Enum.Material.Water then
		return true
	end
	return false
end

-- ========================================================================
-- MAIN MODULE
-- ========================================================================
local FishingAnimation = {}
FishingAnimation.__index = FishingAnimation
FishingAnimation.CONFIG = CONFIG

-- V5: har bir instance uchun noyob render step ID
local renderStepIdCounter = 0

-- ========================================================================
-- CONSTRUCTOR
-- ========================================================================
function FishingAnimation.new(rodData)
	local self = setmetatable({}, FishingAnimation)

	self.rodData = rodData or {}
	self.state = "Idle"
	self.tweenTracker = TweenTracker.new()
	self.cancelToken = CancellationToken.new()
	self.heartbeatManager = HeartbeatManager.new()
	self.connections = {}
	self.effects = {}
	self.pools = {}
	self.animCache = {} -- V5: AnimationTrack cache

	-- V5: camera
	self.isShaking = false
	self.cameraHRPOffset = nil
	renderStepIdCounter += 1
	self.renderStepId = renderStepIdCounter

	-- V5: reel
	self.reelSpinning = false
	self.reelAngle = 0
	self.reelHeartbeatConn = nil
	self.baseRodWeldC0 = nil

	-- V5: line cache
	self.lastLineDistance = -999

	self:_InitPools()
	self:_SetupRodModel()

	return self
end

-- ========================================================================
-- EFFECTS FOLDER (V5: Workspace emas, alohida folder)
-- ========================================================================
function FishingAnimation:_GetEffectsFolder()
	if self.effectsFolder and self.effectsFolder.Parent then
		return self.effectsFolder
	end

	local folder = Workspace:FindFirstChild("FishingEffects")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "FishingEffects"
		folder.Parent = Workspace
	end
	self.effectsFolder = folder
	return folder
end

-- ========================================================================
-- POOL INITIALIZATION (V5: SoundPool + AttachmentPool qo'shildi)
-- ========================================================================
function FishingAnimation:_InitPools()
	-- Splash
	local splashTemplate = Instance.new("ParticleEmitter")
	splashTemplate.Name = "SplashDroplet"
	splashTemplate.Texture = "rbxassetid://258128463"
	splashTemplate.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(0.3, 0.6),
		NumberSequenceKeypoint.new(1, 0),
	})
	splashTemplate.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.7, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	splashTemplate.Lifetime = NumberRange.new(0.4, 0.8)
	splashTemplate.Speed = NumberRange.new(3, 8)
	splashTemplate.SpreadAngle = Vector2.new(30, 30)
	splashTemplate.Acceleration = Vector3.new(0, -15, 0)
	splashTemplate.Rate = 0
	splashTemplate.LightEmission = 0.5
	splashTemplate.LightInfluence = 0.3
	splashTemplate.Color = ColorSequence.new(Color3.fromRGB(180, 220, 255))
	self.pools.splash = EmitterPool.new(splashTemplate, 20)

	-- Ripple
	local rippleTemplate = Instance.new("ParticleEmitter")
	rippleTemplate.Name = "Ripple"
	rippleTemplate.Texture = "rbxassetid://258128463"
	rippleTemplate.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 2.5),
	})
	rippleTemplate.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.8),
		NumberSequenceKeypoint.new(1, 1),
	})
	rippleTemplate.Lifetime = NumberRange.new(1.2, 2)
	rippleTemplate.Speed = NumberRange.new(0, 0.5)
	rippleTemplate.Rate = 0
	rippleTemplate.LightEmission = 0.3
	rippleTemplate.Color = ColorSequence.new(Color3.fromRGB(200, 230, 255))
	self.pools.ripple = EmitterPool.new(rippleTemplate, 10)

	-- Sparkle
	local sparkleTemplate = Instance.new("ParticleEmitter")
	sparkleTemplate.Name = "Sparkle"
	sparkleTemplate.Texture = "rbxassetid://258128463"
	sparkleTemplate.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.4),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkleTemplate.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	sparkleTemplate.Lifetime = NumberRange.new(0.3, 0.7)
	sparkleTemplate.Speed = NumberRange.new(1, 3)
	sparkleTemplate.SpreadAngle = Vector2.new(180, 180)
	sparkleTemplate.Rate = 0
	sparkleTemplate.LightEmission = 1
	sparkleTemplate.Color = PRESET_COLOR_SEQUENCES.sparkle
	self.pools.sparkle = EmitterPool.new(sparkleTemplate, 15)

	-- V5: AttachmentPool
	self.pools.attachment = AttachmentPool.new(30)

	-- V5: SoundPools (CONFIG dan olinadi, pcall bilan himoyalangan)
	local function safeSoundPool(id, count)
		if type(id) ~= "string" or id == "" then
			warn("[FishingAnimation] Noto'g'ri sound ID, SoundPool o'tkazib yuboriladi.")
			return nil
		end
		local ok, pool = pcall(SoundPool.new, id, count)
		if ok then
			return pool
		else
			warn("[FishingAnimation] SoundPool yaratilmadi (noto'g'ri ID yoki audio emas): " .. tostring(id))
			return nil
		end
	end
	self.pools.soundSplash = safeSoundPool(CONFIG.SOUNDS.splash, 5)
	self.pools.soundCast   = safeSoundPool(CONFIG.SOUNDS.cast, 3)
	self.pools.soundSuccess = safeSoundPool(CONFIG.SOUNDS.success, 3)
	self.pools.soundFail   = safeSoundPool(CONFIG.SOUNDS.fail, 3)
end

-- ========================================================================
-- ROD MODEL SETUP
-- ========================================================================
-- ========================================================================
-- ROD MODEL HELPERS (V5 Fix)
-- ========================================================================
function FishingAnimation:_FindJewelPart(rodModel)
	-- Model ichidan neon/jewel qidiramiz (yorug' effektlar uchun)
	self.jewelPart = rodModel:FindFirstChild("Jewel")
		or rodModel:FindFirstChild("Gem")
		or rodModel:FindFirstChild("Crystal")
	if self.jewelPart then
		-- Mavjud bo'lsa neon yorug'lik qo'shamiz
		if not self.jewelPart:FindFirstChildWhichIsA("PointLight") then
			local light = Instance.new("PointLight", self.jewelPart)
			light.Color = self.jewelPart.Color or Color3.fromRGB(255, 30, 60)
			light.Brightness = 2
			light.Range = 8
		end
	end
end

function FishingAnimation:_SetupReelFromModel(rodModel)
	-- Model ichidan reel qismini qidiramiz
	self.reel = rodModel:FindFirstChild("Reel") or rodModel:FindFirstChild("reel")
		or rodModel:FindFirstChild("ReelHolder") or rodModel:FindFirstChild("reelHolder")
		or rodModel:FindFirstChildWhichIsA("BasePart", false)

	if self.reel and self.handle then
		-- ReelMotor yaratish (agar avval mavjud bo'lmasa)
		local existingMotor = self.handle:FindFirstChild("ReelMotor")
		if not existingMotor then
			self.reelMotor = Instance.new("Motor6D")
			self.reelMotor.Name = "ReelMotor"
			self.reelMotor.Part0 = self.handle
			self.reelMotor.Part1 = self.reel
			self.reelMotor.C0 = CFrame.new(0, 1.5, 0.6) * CFrame.Angles(0, 0, math.pi / 2)
			self.reelMotor.Parent = self.handle
		else
			self.reelMotor = existingMotor
		end
	end

	-- Attachment'larni handle ga qo'shamiz
	if self.handle then
		local tip = self.handle:FindFirstChild("RodTip")
		if not tip then
			self.tip = Instance.new("Attachment")
			self.tip.Name = "RodTip"
			local sz = self.handle.Size or Vector3.new(1, 8, 1)
			self.tip.Position = Vector3.new(0, sz.Y / 2, 0)
			self.tip.Parent = self.handle
		else
			self.tip = tip
		end

		local lineAtt = self.handle:FindFirstChild("LineAttachment")
		if not lineAtt and self.reel then
			self.lineAttachment = Instance.new("Attachment")
			self.lineAttachment.Name = "LineAttachment"
			self.lineAttachment.Parent = self.reel
		elseif lineAtt then
			self.lineAttachment = lineAtt
		end
	end
end

function FishingAnimation:_CreateProceduralRod(rodData)
	-- Fallback: oddiy procedural changal
	local handle
	if rodData.MeshId then
		handle = Instance.new("MeshPart")
		handle.MeshId = rodData.MeshId
		if rodData.TextureId and typeof(rodData.TextureId) == "string" then
			pcall(function() handle.TextureID = rodData.TextureId end)
		end
	else
		handle = Instance.new("Part")
	end

	handle.Name = "FishingRod"
	handle.Size = rodData.Size or Vector3.new(1, 8, 1)
	handle.CanCollide = false
	handle.CanQuery = false
	handle.CanTouch = false
	handle.Anchored = false
	handle.CastShadow = true
	if rodData.Color then handle.Color = rodData.Color end
	if rodData.Material then handle.Material = rodData.Material end

	local reel = Instance.new("Part")
	reel.Name = "Reel"
	reel.Size = Vector3.new(0.8, 0.8, 0.4)
	reel.CanCollide = false
	reel.CanQuery = false
	reel.CanTouch = false
	reel.Anchored = false
	reel.Color = Color3.fromRGB(100, 100, 100)
	reel.Material = Enum.Material.Metal
	reel.Parent = handle

	local reelMotor = Instance.new("Motor6D")
	reelMotor.Name = "ReelMotor"
	reelMotor.Part0 = handle
	reelMotor.Part1 = reel
	reelMotor.C0 = CFrame.new(0, 1.5, 0.6) * CFrame.Angles(0, 0, math.pi / 2)
	reelMotor.Parent = handle

	local tip = Instance.new("Attachment")
	tip.Name = "RodTip"
	tip.Position = Vector3.new(0, (rodData.Size and rodData.Size.Y or 8) / 2, 0)
	tip.Parent = handle

	local lineAtt = Instance.new("Attachment")
	lineAtt.Name = "LineAttachment"
	lineAtt.Position = Vector3.new(0, 0, 0)
	lineAtt.Parent = reel

	self.handle = handle
	self.reel = reel
	self.reelMotor = reelMotor
	self.tip = tip
	self.lineAttachment = lineAtt
end

function FishingAnimation:_SetupRodModel()
	--[[
		V5 Fix: Uchta usul bilan ishlaydi:
		1) Agar rodData ichida 'model' mavjud bo'lsa — shuni kloni olinadi
		2) Agar rodData ichida 'templateName' mavjud bo'lsa —
		   ReplicatedStorage/Workspace dan shu nomdagi model qidiriladi
		3) Aks holda — fallback procedural changal yaratiladi
	--]]
	local rodData = self.rodData or {}

	-- ========== USUL 1: Pre-built model (rodData.model) ==========
	if typeof(rodData.model) == "Instance" and rodData.model:IsA("Model") then
		local rodModel = rodData.model:Clone()
		rodModel.Name = rodData.name or "FishingRod"
		local handle = rodModel:FindFirstChild("Handle") or rodModel:FindFirstChildWhichIsA("BasePart")
		if handle then
			self.rodModel = rodModel
			self.handle = handle
			self:_FindJewelPart(rodModel)
			self:_SetupReelFromModel(rodModel)
			warn("[FishingAnimation] Pre-built model yuklandi: " .. rodModel.Name)
			return
		else
			warn("[FishingAnimation] Modelda Handle/BasePart yo'q, fallbackga o'tiladi.")
			rodModel:Destroy()
		end

		-- ========== USUL 2: templateName orqali qidirish ==========
	elseif type(rodData.templateName) == "string" and rodData.templateName ~= "" then
		local sources = {
			workspace:FindFirstChild(rodData.templateName),
			ReplicatedStorage:FindFirstChild(rodData.templateName),
			ReplicatedStorage:FindFirstChild("FishingRods") and ReplicatedStorage.FishingRods:FindFirstChild(rodData.templateName),
		}
		for _, src in ipairs(sources) do
			if src and src:IsA("Model") then
				local rodModel = src:Clone()
				local handle = rodModel:FindFirstChild("Handle") or rodModel:FindFirstChildWhichIsA("BasePart")
				if handle then
					self.rodModel = rodModel
					self.handle = handle
					self:_FindJewelPart(rodModel)
					self:_SetupReelFromModel(rodModel)
					warn("[FishingAnimation] Template nomi bilan model yuklandi: " .. rodData.templateName)
					return
				else
					rodModel:Destroy()
				end
			end
		end
		warn("[FishingAnimation] Template '" .. rodData.templateName .. "' topilmadi, fallbackga o'tiladi.")
	end

	-- ========== USUL 3: Fallback procedural ==========
	self:_CreateProceduralRod(rodData)
	warn("[FishingAnimation] Procedural fallback changal yaratildi.")
end

-- ========================================================================
-- EQUIP / UNEQUIP
-- ========================================================================
function FishingAnimation:Equip(character)
	if not character then return end

	self.character = character
	self.humanoid = character:WaitForChild("Humanoid", 5)
	self.hrp = character:WaitForChild("HumanoidRootPart", 5)

	if not self.humanoid or not self.hrp then
		warn("[FishingAnimation] Character komponentlari topilmadi")
		return
	end

	-- V5 Fix: Agar pre-built model bo'lsa, butun modelni character ga qo'shamiz
	if self.rodModel then
		self.rodModel.Parent = character
	else
		self.handle.Parent = character
	end

	local rightHand = character:FindFirstChild("RightHand")
	local rightArm = character:FindFirstChild("RightArm")

	if rightHand then
		local weld = Instance.new("Motor6D")
		weld.Part0 = rightHand
		weld.Part1 = self.handle
		weld.C0 = CFrame.new(0, -0.5, 0) * CFrame.Angles(math.rad(-90), 0, 0)
		weld.Parent = rightHand
		self.rodWeld = weld
		self.baseRodWeldC0 = weld.C0 -- V5: base saqlanadi
	elseif rightArm then
		local weld = Instance.new("Motor6D")
		weld.Part0 = rightArm
		weld.Part1 = self.handle
		weld.C0 = CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), 0, 0)
		weld.Parent = rightArm
		self.rodWeld = weld
		self.baseRodWeldC0 = weld.C0 -- V5: base saqlanadi
	else
		warn("[FishingAnimation] Qo'l topilmadi (ni R15 ni R6)")
	end

	self:_SetupCharacterAnimator()
	self:PlayIdleAnimation()
end

function FishingAnimation:Unequip()
	self:Cleanup()
	if self.rodModel then
		self.rodModel:Destroy()
		self.rodModel = nil
		self.handle = nil
	elseif self.handle then
		self.handle:Destroy()
		self.handle = nil
	end
	self.reel = nil
	self.reelMotor = nil
	self.jewelPart = nil
end

-- ========================================================================
-- CHARACTER ANIMATOR
-- ========================================================================
function FishingAnimation:_SetupCharacterAnimator()
	local character = self.character
	if not character then return end

	local function FindJoint(jointNames)
		for _, name in ipairs(jointNames) do
			local joint = character:FindFirstChild(name, true)
			if joint then return joint end
		end
		return nil
	end

	self.joints = {
		rightShoulder = FindJoint({"RightShoulder", "Right Shoulder", "RightUpperArm", "Right Arm"}),
		rightElbow = FindJoint({"RightElbow", "Right Elbow", "RightLowerArm", "RightArm"}),
		rightWrist = FindJoint({"RightWrist", "Right Wrist", "RightHand", "Right Hand"}),
		leftShoulder = FindJoint({"LeftShoulder", "Left Shoulder", "LeftUpperArm", "Left Arm"}),
		neck = FindJoint({"Neck", "Head"}),
	}

	if not self.joints.rightShoulder then
		warn("[FishingAnimation] RightShoulder joint topilmadi. Ba'zi animatsiyalar ishlamaydi.")
	end
end

function FishingAnimation:_SetJointC0(jointName, cframe)
	local joint = self.joints and self.joints[jointName]
	if joint and joint:IsA("Motor6D") then
		local tween = TweenService:Create(joint, TweenInfo.new(0.3, CONFIG.TWEEN_STYLE, CONFIG.TWEEN_DIRECTION), {
			C0 = cframe,
		})
		self.tweenTracker:Track(tween)
	end
end

-- ========================================================================
-- IDLE ANIMATION
-- ========================================================================
function FishingAnimation:PlayIdleAnimation()
	if CONFIG.USE_ANIMATION_TRACKS then
		self:_PlayAnimationTrack("Idle")
	else
		self:_SetJointC0("rightShoulder", CFrame.new(1, 0.5, 0) * CFrame.Angles(math.rad(-30), 0, math.rad(-20)))
		self:_SetJointC0("rightElbow", CFrame.new(0, -0.5, 0) * CFrame.Angles(math.rad(-60), 0, 0))
		self:_SetJointC0("neck", CFrame.new(0, 1, 0) * CFrame.Angles(math.rad(-10), 0, 0))
	end
end

-- ========================================================================
-- CAST ANIMATION
-- ========================================================================
function FishingAnimation:PlayCastAnimation()
	if CONFIG.USE_ANIMATION_TRACKS then
		self:_PlayAnimationTrack("Cast")
	else
		self:_SetJointC0("rightShoulder", CFrame.new(1, 0.5, 0) * CFrame.Angles(math.rad(-120), 0, math.rad(-10)))
		self:_SetJointC0("rightElbow", CFrame.new(0, -0.5, 0) * CFrame.Angles(math.rad(-30), 0, 0))
		self:_SetJointC0("neck", CFrame.new(0, 1, 0) * CFrame.Angles(math.rad(-20), 0, 0))
	end

	self.pools.soundCast:Play(self.handle, 0.4, 2)
end

-- ========================================================================
-- CASTING (V5: HeartbeatManager orqali)
-- ========================================================================
function FishingAnimation:Cast(startPos, direction, power)
	self.cancelToken:Cancel()
	self.cancelToken = CancellationToken.new()
	local token = self.cancelToken

	self.state = "Casting"
	self:PlayCastAnimation()

	local distance = math.min(power * CONFIG.MAX_CAST_DISTANCE, CONFIG.MAX_CAST_DISTANCE)
	local endPos = startPos + direction * distance

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
	raycastParams.FilterDescendantsInstances = {self.character, self.handle}

	local rayResult = Workspace:Raycast(startPos, direction * distance * 1.5, raycastParams)

	if not IsWaterMaterial(rayResult) then
		self:PlayCastFail()
		return false
	end

	if rayResult then
		endPos = rayResult.Position
	end

	local arcHeight = CONFIG.CAST_HEIGHT * math.min(power, 1)
	local midPoint = (startPos + endPos) / 2 + Vector3.new(0, arcHeight, 0)

	self:SpawnBobber(endPos)
	self:SetupFishingLine()

	local castDuration = CONFIG.CAST_DURATION * math.min(power + 0.3, 1)
	self:_TweenCastArc(startPos, midPoint, endPos, castDuration, token)
	self:_ZoomCamera(CONFIG.CAMERA_FOV_CAST, castDuration)

	return true
end

function FishingAnimation:_TweenCastArc(startPos, midPoint, endPos, duration, token)
	self.castStartTime = os.clock()
	self.castDuration = duration
	self.castStartPos = startPos
	self.castMidPoint = midPoint
	self.castEndPos = endPos

	self.heartbeatManager:Connect("castArc", function(dt)
		if token:IsCancelled() then return false end

		local t = (os.clock() - self.castStartTime) / self.castDuration
		if t >= 1 then
			self.state = "Waiting"
			self:PlayIdleAnimation()
			self:_StartBobberBobbing(token)
			return false
		end

		local eased = easeInOutCubic(t)
		local pos1 = lerpVector3(self.castStartPos, self.castMidPoint, eased)
		local pos2 = lerpVector3(self.castMidPoint, self.castEndPos, eased)
		local finalPos = lerpVector3(pos1, pos2, eased)

		if self.bobber then
			self.bobber.CFrame = CFrame.new(finalPos)
		end
		self:_UpdateLine()
		return true
	end)
end

-- ========================================================================
-- BOBBER (V5: HeartbeatManager, FishingEffects folder)
-- ========================================================================
function FishingAnimation:SpawnBobber(position)
	if self.bobber then
		self.bobber:Destroy()
	end

	self.bobber = Instance.new("Part")
	self.bobber.Name = "Bobber"
	self.bobber.Shape = Enum.PartType.Ball
	self.bobber.Size = CONFIG.BOBBER_SCALE
	self.bobber.Color = Color3.fromRGB(255, 50, 50)
	self.bobber.Material = Enum.Material.Plastic
	self.bobber.CanCollide = false
	self.bobber.CanQuery = false
	self.bobber.CanTouch = false
	self.bobber.Anchored = true
	self.bobber.CFrame = CFrame.new(position)
	-- V5: Workspace emas, alohida folder
	self.bobber.Parent = self:_GetEffectsFolder()

	local attachment = Instance.new("Attachment")
	attachment.Name = "BobberAttachment"
	attachment.Parent = self.bobber

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 100, 100)
	light.Brightness = 1
	light.Range = 5
	light.Parent = self.bobber
	self.bobberLight = light
end

function FishingAnimation:_StartBobberBobbing(token)
	if not self.bobber then return end
	self.bobberStartTime = os.clock()
	self.bobberBasePos = self.bobber.Position

	self.heartbeatManager:Connect("bobber", function(dt)
		if token:IsCancelled() or self.state ~= "Waiting" or not self.bobber then
			return false
		end

		local elapsed = os.clock() - self.bobberStartTime
		local noiseX = perlinNoise(elapsed * CONFIG.BOBBER_DRIFT_SPEED, 0) * 0.1
		local noiseZ = perlinNoise(0, elapsed * CONFIG.BOBBER_DRIFT_SPEED) * 0.1
		local bobY = math.sin(elapsed * CONFIG.BOBBER_BOB_SPEED) * CONFIG.BOBBER_BOB_AMPLITUDE

		self.bobber.CFrame = CFrame.new(
			self.bobberBasePos.X + noiseX,
			self.bobberBasePos.Y + bobY,
			self.bobberBasePos.Z + noiseZ
		)

		self:_UpdateLine()
		return true
	end)
end

function FishingAnimation:DestroyBobber()
	if self.bobber then
		self:_CreateSplash(self.bobber.Position)
		self.bobber:Destroy()
		self.bobber = nil
	end
end

-- ========================================================================
-- FISHING LINE (V5: masofa caching)
-- ========================================================================
function FishingAnimation:SetupFishingLine()
	if self.fishingLine then
		self.fishingLine:Destroy()
	end

	self.fishingLine = Instance.new("Beam")
	self.fishingLine.Name = "FishingLine"
	self.fishingLine.Color = PRESET_COLOR_SEQUENCES.line
	self.fishingLine.Width0 = CONFIG.LINE_BEAM_WIDTH
	self.fishingLine.Width1 = CONFIG.LINE_BEAM_WIDTH
	self.fishingLine.Segments = CONFIG.LINE_SEGMENTS
	self.fishingLine.FaceCamera = true
	self.fishingLine.LightEmission = 0.3
	self.fishingLine.LightInfluence = 0.5
	self.fishingLine.Attachment0 = self.tip
	self.fishingLine.Parent = self.handle

	self.lastLineDistance = -999
	self:_UpdateLine()
end

function FishingAnimation:_UpdateLine()
	if not self.fishingLine or not self.bobber then return end

	local bobberAttachment = self.bobber:FindFirstChild("BobberAttachment")
	if not bobberAttachment then return end

	self.fishingLine.Attachment1 = bobberAttachment

	local distance = (self.tip.WorldPosition - bobberAttachment.WorldPosition).Magnitude

	-- V5: faqat threshold'dan ko'p o'zgarganda hisoblaymiz
	if math.abs(distance - self.lastLineDistance) < CONFIG.LINE_DISTANCE_THRESHOLD then
		return
	end
	self.lastLineDistance = distance

	local sag = math.min(distance * 0.05, CONFIG.LINE_SAG)
	self.fishingLine.CurveSize0 = sag * 0.5
	self.fishingLine.CurveSize1 = sag * 0.5
end

function FishingAnimation:DestroyFishingLine()
	if self.fishingLine then
		self.fishingLine:Destroy()
		self.fishingLine = nil
	end
	self.lastLineDistance = -999
end

-- ========================================================================
-- REELING (V5: HeartbeatManager, baseRodWeldC0)
-- ========================================================================
function FishingAnimation:StartReeling()
	self.state = "Reeling"
	self:PlayReelAnimation()
	self:_StartSpinReel()
	self:_StartReelVibration()
	self:_ZoomCamera(CONFIG.CAMERA_FOV_IDLE, 0.5)
end

function FishingAnimation:_StartSpinReel()
	if self.reelSpinning then return end
	self.reelSpinning = true

	self.reelHeartbeatConn = RunService.Heartbeat:Connect(function(dt)
		if not self.reelSpinning then return end
		self.reelAngle += dt * CONFIG.REEL_SPIN_SPEED
		if self.reelMotor then
			self.reelMotor.C0 = CFrame.new(0, 1.5, 0.6) * CFrame.Angles(self.reelAngle, 0, math.pi / 2)
		end
	end)
end

function FishingAnimation:_StopSpinReel()
	self.reelSpinning = false
	if self.reelHeartbeatConn then
		self.reelHeartbeatConn:Disconnect()
		self.reelHeartbeatConn = nil
	end
end

function FishingAnimation:_StartReelVibration()
	-- V5: rodWeld.C0 + baseRodWeldC0 ishlatiladi (handle.CFrame emas)
	if not self.rodWeld or not self.baseRodWeldC0 then return end

	self.heartbeatManager:Connect("reelVibration", function(dt)
		if self.state ~= "Reeling" or not self.rodWeld then
			return false
		end

		local vibration = math.sin(os.clock() * CONFIG.REEL_VIBRATION_SPEED) * CONFIG.REEL_VIBRATION_AMPLITUDE
		self.rodWeld.C0 = self.baseRodWeldC0 * CFrame.new(0, vibration, 0)
		return true
	end)
end

function FishingAnimation:StopReeling()
	self:_StopSpinReel()
	self.heartbeatManager:DisconnectByName("reelVibration")
	-- V5: weld C0 base holatiga qaytariladi
	if self.rodWeld and self.baseRodWeldC0 then
		self.rodWeld.C0 = self.baseRodWeldC0
	end
	self.state = "Idle"
	self:PlayIdleAnimation()
end

function FishingAnimation:PlayReelAnimation()
	if CONFIG.USE_ANIMATION_TRACKS then
		self:_PlayAnimationTrack("Reel")
	else
		self:_SetJointC0("rightShoulder", CFrame.new(1, 0.5, 0) * CFrame.Angles(math.rad(-45), 0, math.rad(-30)))
		self:_SetJointC0("rightElbow", CFrame.new(0, -0.5, 0) * CFrame.Angles(math.rad(-90), 0, 0))
	end
end

-- ========================================================================
-- BITE ANIMATION
-- ========================================================================
function FishingAnimation:PlayBiteAnimation()
	self.state = "Bite"

	if self.bobber then
		local targetPos = self.bobber.Position - Vector3.new(0, 1.5, 0)
		local tween = TweenService:Create(self.bobber, TweenInfo.new(0.15, Enum.EasingStyle.Exponential), {
			Position = targetPos,
		})
		self.tweenTracker:Track(tween)

		task.delay(0.15, function()
			if self.bobber then
				local tween2 = TweenService:Create(self.bobber, TweenInfo.new(0.3, Enum.EasingStyle.Elastic), {
					Position = targetPos + Vector3.new(0, 0.5, 0),
				})
				self.tweenTracker:Track(tween2)
			end
		end)
	end

	self:_SaveCameraRelativeOffset()
	self:_StartCameraShake()
	self:_ZoomCamera(CONFIG.CAMERA_FOV_BITE, 0.3)

	if self.bobber then
		self:_CreateSplash(self.bobber.Position)
	end
end

-- ========================================================================
-- CAMERA (V5: BindToRenderStep, drift yo'q)
-- ========================================================================
function FishingAnimation:_SaveCameraRelativeOffset()
	local camera = Workspace.CurrentCamera
	if not camera or not self.hrp then return end
	self.cameraHRPOffset = self.hrp.CFrame:ToObjectSpace(camera.CFrame)
end

function FishingAnimation:_StartCameraShake()
	if self.isShaking then return end
	self.isShaking = true
	self:_SaveCameraRelativeOffset()

	local shakeName = "FishingCameraShake_" .. self.renderStepId
	RunService:BindToRenderStep(shakeName, Enum.RenderPriority.Camera.Value + 1, function()
		if not self.isShaking then
			RunService:UnbindFromRenderStep(shakeName)
			return
		end

		local camera = Workspace.CurrentCamera
		if not camera or not self.hrp or not self.cameraHRPOffset then
			RunService:UnbindFromRenderStep(shakeName)
			return
		end

		local shakeX = math.sin(os.clock() * CONFIG.CAMERA_SHAKE_FREQUENCY) * CONFIG.CAMERA_SHAKE_AMPLITUDE
		local shakeY = math.cos(os.clock() * CONFIG.CAMERA_SHAKE_FREQUENCY * 1.3) * CONFIG.CAMERA_SHAKE_AMPLITUDE * 0.5
		local shakeZ = math.sin(os.clock() * CONFIG.CAMERA_SHAKE_FREQUENCY * 0.7) * CONFIG.CAMERA_SHAKE_AMPLITUDE * 0.3

		local baseCameraCFrame = self.hrp.CFrame * self.cameraHRPOffset
		local shakeOffset = CFrame.new(shakeX, shakeY, shakeZ)
		camera.CFrame = baseCameraCFrame * shakeOffset
	end)
end

function FishingAnimation:_StopCameraShake()
	self.isShaking = false
	self.cameraHRPOffset = nil
end

function FishingAnimation:_ZoomCamera(targetFOV, duration)
	local camera = Workspace.CurrentCamera
	if not camera then return end

	local tween = TweenService:Create(camera, TweenInfo.new(duration, CONFIG.TWEEN_STYLE, CONFIG.TWEEN_DIRECTION), {
		FieldOfView = targetFOV,
	})
	self.tweenTracker:Track(tween)
end

function FishingAnimation:ResetCamera()
	self:_StopCameraShake()
	self:_ZoomCamera(CONFIG.CAMERA_FOV_IDLE, 0.5)
end

-- ========================================================================
-- CATCH ANIMATION
-- ========================================================================
function FishingAnimation:PlayCatchAnimation(fishData)
	self.cancelToken:Cancel()
	self.cancelToken = CancellationToken.new()

	self.state = "Catching"
	self:_StopCameraShake()
	self:ResetCamera()

	if CONFIG.USE_ANIMATION_TRACKS then
		self:_PlayAnimationTrack("Catch")
	else
		self:_SetJointC0("rightShoulder", CFrame.new(1, 0.5, 0) * CFrame.Angles(math.rad(-150), 0, 0))
		self:_SetJointC0("rightElbow", CFrame.new(0, -0.5, 0) * CFrame.Angles(math.rad(-20), 0, 0))
	end

	self:_CreateCatchGlow()

	if self.handle then
		self:_CreateSparkles(self.handle.Position)
	end

	self.pools.soundSuccess:Play(self.handle, 0.5, 3)

	task.delay(1.5, function()
		if self.state == "Catching" then
			self.state = "Idle"
			self:PlayIdleAnimation()
		end
	end)
end

function FishingAnimation:_CreateCatchGlow()
	if not self.handle then return end

	local glow = Instance.new("PointLight")
	glow.Name = "CatchGlow"
	glow.Color = Color3.fromRGB(255, 215, 0)
	glow.Brightness = 3
	glow.Range = 10
	glow.Parent = self.handle

	local tween = TweenService:Create(glow, TweenInfo.new(CONFIG.CATCH_GLOW_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Brightness = 0,
	})
	self.tweenTracker:Track(tween, function()
		if glow then glow:Destroy() end
	end)
end

-- ========================================================================
-- EFFECTS (V5: AttachmentPool + SoundPool)
-- ========================================================================
function FishingAnimation:_CreateSplash(position)
	local attachment = self.pools.attachment:Acquire(position)
	local emitter = self.pools.splash:Acquire(attachment)
	emitter:Emit(CONFIG.SPLASH_PARTICLE_COUNT)

	local rippleAttachment = self.pools.attachment:Acquire(position - Vector3.new(0, 0.1, 0))
	local ripple = self.pools.ripple:Acquire(rippleAttachment)
	ripple:Emit(CONFIG.RIPPLE_COUNT)

	self.pools.soundSplash:Play(attachment, 0.3, 2)

	task.delay(2, function()
		self.pools.splash:Release(emitter)
		self.pools.ripple:Release(ripple)
		self.pools.attachment:Release(attachment)
		self.pools.attachment:Release(rippleAttachment)
	end)
end

function FishingAnimation:_CreateSparkles(position)
	local attachment = self.pools.attachment:Acquire(position)
	local emitter = self.pools.sparkle:Acquire(attachment)
	emitter:Emit(8)

	task.delay(1, function()
		self.pools.sparkle:Release(emitter)
		self.pools.attachment:Release(attachment)
	end)
end

function FishingAnimation:PlayCastFail()
	if not self.handle then return end

	self.pools.soundFail:Play(self.handle, 0.3, 2)

	local tween = TweenService:Create(self.handle, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 3, true), {
		CFrame = self.handle.CFrame * CFrame.new(0, 0.1, 0),
	})
	self.tweenTracker:Track(tween)
end

-- ========================================================================
-- ANIMATION TRACKS (V5: cache)
-- ========================================================================
function FishingAnimation:_PlayAnimationTrack(animName)
	if not CONFIG.USE_ANIMATION_TRACKS then return end

	local animator = self:_GetAnimator()
	if not animator then return end

	-- V5: cache tekshiruvi
	if not self.animCache[animName] then
		local animFolder = game.ReplicatedStorage:FindFirstChild(CONFIG.ANIMATION_FOLDER)
		if not animFolder then
			warn("[FishingAnimation] Animation folder topilmadi:", CONFIG.ANIMATION_FOLDER)
			return
		end
		local animObj = animFolder:FindFirstChild(animName)
		if not animObj then
			warn("[FishingAnimation] Animation topilmadi:", animName)
			return
		end
		self.animCache[animName] = animator:LoadAnimation(animObj)
	end

	local track = self.animCache[animName]
	if self.currentAnimTrack and self.currentAnimTrack ~= track then
		self.currentAnimTrack:Stop(0.2)
	end
	self.currentAnimTrack = track
	track.Priority = Enum.AnimationPriority.Action
	track:Play(0.2)
end

function FishingAnimation:_GetAnimator()
	if not self.character then return nil end
	local humanoid = self.character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	return animator
end

-- ========================================================================
-- CLEANUP / DESTROY
-- ========================================================================
function FishingAnimation:Cleanup()
	self.cancelToken:Cancel()
	self.tweenTracker:Destroy()

	-- V5: barcha heartbeat callbacklar tozalanadi
	self.heartbeatManager:DisconnectByName("castArc")
	self.heartbeatManager:DisconnectByName("bobber")
	self.heartbeatManager:DisconnectByName("reelVibration")

	self:_StopCameraShake()
	self:_StopSpinReel()

	-- V5: barcha pool'lar tozalanadi
	for _, pool in pairs(self.pools) do
		if pool.ReleaseAll then
			pool:ReleaseAll()
		end
	end

	self:DestroyBobber()
	self:DestroyFishingLine()

	for _, effect in ipairs(self.effects) do
		if effect then effect:Destroy() end
	end
	table.clear(self.effects)

	if self.rodWeld then
		self.rodWeld:Destroy()
		self.rodWeld = nil
	end

	self.state = "Idle"
	self.currentAnimTrack = nil
end

function FishingAnimation:Destroy()
	self:Cleanup()

	for _, pool in pairs(self.pools) do
		if pool.Destroy then
			pool:Destroy()
		end
	end
	table.clear(self.pools)

	self.heartbeatManager:Destroy()

	if self.handle then
		self.handle:Destroy()
		self.handle = nil
	end

	setmetatable(self, nil)
end

-- ========================================================================
-- RETURN
-- ========================================================================
return FishingAnimation
