-- PlayerDataManager ModuleScript
-- Manages player data: coins, inventory, equipped rod, owned rods

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local PlayerDataManager = {}

local dataStore
pcall(function()
	dataStore = DataStoreService:GetDataStore("FishingGame_v1")
end)

local playerData = {}

local function DEFAULT_DATA()
	return {
		coins = 0,
		inventory = {},
		equippedRod = "StarterRod",
		ownedRods = {"StarterRod"},
	}
end

function PlayerDataManager.getData(player)
	return playerData[player.UserId]
end

function PlayerDataManager.initPlayer(player)
	local data = DEFAULT_DATA()

	if dataStore then
		local ok, saved = pcall(function()
			return dataStore:GetAsync("player_" .. player.UserId)
		end)
		if ok and saved then
			data.coins = saved.coins or data.coins
			data.inventory = saved.inventory or data.inventory
			data.equippedRod = saved.equippedRod or data.equippedRod
			data.ownedRods = saved.ownedRods or data.ownedRods
		end
	end

	playerData[player.UserId] = data
	return data
end

function PlayerDataManager.savePlayer(player)
	local data = playerData[player.UserId]
	if not data or not dataStore then return end

	pcall(function()
		dataStore:SetAsync("player_" .. player.UserId, {
			coins = data.coins,
			inventory = data.inventory,
			equippedRod = data.equippedRod,
			ownedRods = data.ownedRods,
		})
	end)
end

function PlayerDataManager.removePlayer(player)
	PlayerDataManager.savePlayer(player)
	playerData[player.UserId] = nil
end

function PlayerDataManager.addFish(player, rarity, name, weight, value)
	local data = playerData[player.UserId]
	if not data then return end

	table.insert(data.inventory, {
		rarity = rarity,
		name = name,
		weight = weight,
		value = value,
	})
end

function PlayerDataManager.sellAllFish(player)
	local data = playerData[player.UserId]
	if not data then return 0 end

	local total = 0
	for _, fish in ipairs(data.inventory) do
		total = total + fish.value
	end

	data.coins = data.coins + total
	data.inventory = {}
	return total
end

function PlayerDataManager.buyRod(player, rodKey)
	local data = playerData[player.UserId]
	if not data then return false, "No data" end

	local RodData = require(game.ReplicatedStorage.RodData)
	local rod = RodData.getRod(rodKey)
	if not rod then return false, "Invalid rod" end

	if table.find(data.ownedRods, rodKey) then
		return false, "Already owned"
	end

	if data.coins < rod.price then
		return false, "Not enough coins"
	end

	data.coins = data.coins - rod.price
	table.insert(data.ownedRods, rodKey)
	return true
end

function PlayerDataManager.equipRod(player, rodKey)
	local data = playerData[player.UserId]
	if not data then return false end

	if not table.find(data.ownedRods, rodKey) then
		return false
	end

	data.equippedRod = rodKey
	return true
end

return PlayerDataManager