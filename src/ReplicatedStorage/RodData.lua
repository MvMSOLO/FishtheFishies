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

-- Get all rods as a flat list with key included
function RodData.getAllRods()
	local ordered = RodData.getOrderedRods()
	local flat = {}
	for _, entry in ipairs(ordered) do
		local r = entry.rod
		table.insert(flat, {
			key = entry.key,
			name = r.name,
			description = r.description,
			price = r.price,
			power = r.power,
			luck = r.luck,
			clickValue = r.clickValue,
			image = "rbxassetid://14102041324", -- nice default fishing rod icon
		})
	end
	return flat
end

-- Get rod by key or display name (fixes client rod detection)
function RodData.GetByName(name)
	if not name then return nil end
	for key, rod in pairs(RodData.RODS) do
		if key == name or rod.name == name then
			-- Include the key in the returned rod table so caller knows which one it is
			local copy = table.clone(rod)
			copy.key = key
			return copy
		end
	end
	return nil
end

return RodData