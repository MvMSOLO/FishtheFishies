-- FishData ModuleScript
-- Contains all fish definitions, rarity tables, weight ranges, and sell values

local FishData = {}

-- Rarity definitions
-- baseWeight: used for weighted random selection (scaled to 10M for precision)
-- rarityFactor: exponent for luck modifier (negative = less likely with more luck)
-- Secret at 0.0007%, Mythic at 0.11% as specified
FishData.RARITIES = {
	{name = "Common",     baseWeight = 5000000, color = Color3.fromRGB(180, 180, 180), exclaimColor = Color3.fromRGB(255, 255, 255), rarityFactor = -0.2},
	{name = "Uncommon",   baseWeight = 2500000, color = Color3.fromRGB(80, 220, 80),   exclaimColor = Color3.fromRGB(100, 255, 100), rarityFactor = -0.1},
	{name = "Rare",       baseWeight = 1500000, color = Color3.fromRGB(80, 150, 255),  exclaimColor = Color3.fromRGB(80, 150, 255),  rarityFactor = 0.15},
	{name = "Epic",       baseWeight = 700000,  color = Color3.fromRGB(180, 80, 255),  exclaimColor = Color3.fromRGB(255, 100, 200), rarityFactor = 0.25},
	{name = "Legendary",  baseWeight = 250000,  color = Color3.fromRGB(255, 180, 30),  exclaimColor = Color3.fromRGB(255, 220, 50),  rarityFactor = 0.35},
	{name = "Mythic",     baseWeight = 11000,   color = Color3.fromRGB(255, 50, 50),   exclaimColor = Color3.fromRGB(255, 50, 50),   rarityFactor = 0.5},
	{name = "Secret",     baseWeight = 70,      color = Color3.fromRGB(0, 255, 200),   exclaimColor = Color3.fromRGB(255, 255, 255), rarityFactor = 0.8},
}

-- Fish species per rarity
FishData.FISH = {
	Common    = {"Sardine", "Anchovy", "Mackerel", "Carp", "Trout", "Perch", "Minnow", "Bluegill", "Sunfish", "Goldfish"},
	Uncommon  = {"Salmon", "Tuna", "Bass", "Catfish", "Pike", "Cod", "Halibut", "Snapper"},
	Rare      = {"Swordfish", "Marlin", "Barracuda", "Mahi Mahi", "Grouper", "Sturgeon", "Wahoo"},
	Epic      = {"Hammerhead Shark", "Giant Squid", "Manta Ray", "Giant Octopus", "Moray Eel", "Tiger Shark"},
	Legendary = {"Golden Koi", "Crystal Anglerfish", "Thunder Eel", "Phoenix Fish", "Frostbitten Marlin"},
	Mythic    = {"Leviathan Spawn", "Kraken Tendril", "Abyssal Seraph", "Void Tidal Wraith", "Deepborn Horror"},
	Secret    = {"Celestial Devourer", "Time-Eaten Cod", "Starlight Leviathan"},
}

-- Weight ranges per rarity (min, max in kg)
FishData.WEIGHT_RANGES = {
	Common    = {0.1, 2.0},
	Uncommon  = {0.5, 5.0},
	Rare      = {2.0, 12.0},
	Epic      = {5.0, 25.0},
	Legendary = {10.0, 50.0},
	Mythic    = {25.0, 100.0},
	Secret    = {50.0, 200.0},
}

-- Sell value per kg per rarity (in coins)
FishData.SELL_VALUE = {
	Common    = 5,
	Uncommon  = 15,
	Rare      = 40,
	Epic      = 100,
	Legendary = 250,
	Mythic    = 600,
	Secret    = 1500,
}

-- Roll a rarity based on luck stat
-- luck = 1 means base weights, higher luck shifts probability toward rarer fish
function FishData.rollRarity(luck)
	luck = luck or 1
	local weights = {}
	local total = 0
	for i, rarity in ipairs(FishData.RARITIES) do
		local w = rarity.baseWeight * (luck ^ rarity.rarityFactor)
		weights[i] = w
		total = total + w
	end
	local roll = math.random() * total
	local cumulative = 0
	for i, w in ipairs(weights) do
		cumulative = cumulative + w
		if roll <= cumulative then
			return FishData.RARITIES[i].name
		end
	end
	return "Common"
end

-- Roll a fish weight based on rarity and luck
-- Higher luck slightly increases fish weight (bigger fish = more value but harder to catch)
function FishData.rollWeight(rarity, luck)
	luck = luck or 1
	local range = FishData.WEIGHT_RANGES[rarity]
	if not range then return 1 end
	local baseWeight = range[1] + math.random() * (range[2] - range[1])
	local luckMultiplier = 1 + (luck - 1) * 0.1
	return math.floor(baseWeight * luckMultiplier * 100) / 100
end

-- Roll a random fish name from a rarity tier
function FishData.rollFishName(rarity)
	local fishList = FishData.FISH[rarity]
	if not fishList or #fishList == 0 then return "Unknown Fish" end
	return fishList[math.random(1, #fishList)]
end

-- Get sell value for a fish (coins)
function FishData.getSellValue(rarity, weight)
	local perKg = FishData.SELL_VALUE[rarity] or 5
	return math.floor(perKg * weight)
end

-- Get exclaim color for "!" indicator
-- Get rarity color for UI
function FishData.getRarityColor(rarity)
	for _, r in ipairs(FishData.RARITIES) do
		if r.name == rarity then return r.color end
	end
	return Color3.fromRGB(255, 255, 255)
end

-- Get rarity index (1 = Common, 7 = Secret)
function FishData.getRarityIndex(rarity)
	for i, r in ipairs(FishData.RARITIES) do
		if r.name == rarity then return i end
	end
	return 1
end

-- Exclamation indicator colors per rarity (user-specified)
-- Common = white, Rare = blue, Epic = pink, Legendary = yellow, Mythic = red, Secret = white (with black outline)
FishData.EXCLAIM_COLORS = {
	Common    = Color3.fromRGB(255, 255, 255),
	Uncommon  = Color3.fromRGB(100, 255, 100),
	Rare      = Color3.fromRGB(80, 150, 255),
	Epic      = Color3.fromRGB(255, 105, 180),
	Legendary = Color3.fromRGB(255, 215, 0),
	Mythic    = Color3.fromRGB(255, 50, 50),
	Secret    = Color3.fromRGB(255, 255, 255),
}

-- Get exclamation color for a given rarity
function FishData.getExclaimColor(rarity)
	return FishData.EXCLAIM_COLORS[rarity] or Color3.fromRGB(255, 255, 255)
end

-- Get all fish as a list of species tables
function FishData.getAllFish()
	local list = {}
	for _, rarityInfo in ipairs(FishData.RARITIES) do
		local rarity = rarityInfo.name
		local speciesList = FishData.FISH[rarity]
		if speciesList then
			for _, name in ipairs(speciesList) do
				table.insert(list, {
					name = name,
					rarity = rarity,
					image = "rbxassetid://14102041324", -- default beautiful fish icon
					description = string.format("A beautiful %s fish from the deep waters of FishTheFishies! This species is known for its distinct features and is categorized under %s rarity.", name, rarity),
				})
			end
		end
	end
	return list
end

return FishData