-- RodData ModuleScript
-- Contains all fishing rod definitions with power, luck, and pricing

local RodData = {}

-- power: how much fish weight the rod can handle (higher = easier minigame)
-- luck: affects fish rarity rolls and weight (higher = better fish)
-- clickValue: how much progress each click adds during minigame (higher = easier)
-- price: cost in coins (0 = free/starter)
RodData.RODS = {
	StarterRod = {
		name = "Starter Rod",
		power = 5,
		luck = 1,
		clickValue = 8,
		price = 0,
		description = "A basic wooden rod. Everyone starts with one!",
	},
	SteampunkCoralRod = {
		name = "Steampunk Coral Rod",
		power = 15,
		luck = 2,
		clickValue = 12,
		price = 750,
		description = "Gears and coral fused together. Decent power and extra luck.",
	},
	NeonMysticRod = {
		name = "Neon Mystic Rod",
		power = 30,
		luck = 3,
		clickValue = 15,
		price = 3000,
		description = "Cyberpunk energy flows through this rod. Great balance of power and luck.",
	},
	AncientBoneRod = {
		name = "Ancient Bone Rod",
		power = 60,
		luck = 5,
		clickValue = 20,
		price = 15000,
		description = "Forged from dragon bones. Ultimate power and legendary luck.",
	},
}

RodData.STARTER_ROD = "StarterRod"

-- Get rod data by key
function RodData.getRod(rodKey)
	return RodData.RODS[rodKey]
end

-- Get all rods ordered by price (cheapest first)
function RodData.getOrderedRods()
	local ordered = {}
	for key, rod in pairs(RodData.RODS) do
		table.insert(ordered, {key = key, rod = rod})
	end
	table.sort(ordered, function(a, b) return a.rod.price < b.rod.price end)
	return ordered
end

return RodData