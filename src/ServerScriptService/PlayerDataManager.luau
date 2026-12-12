--!strict
-- PlayerDataManager — DataStore with in-memory fallback

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Remotes = ReplicatedStorage.Remotes

-- DataStore setup
local dataStore: DataStore? = nil
local useMemoryFallback = false
local memoryStore: { [number]: Types.PlayerData } = {}
local playerDataCache: { [Player]: Types.PlayerData } = {}
local playerProfiles: { [Player]: any } = {}

-- Default player data template
local function getDefaultData(player: Player): Types.PlayerData
	return {
		userId = player.UserId,
		name = player.Name,

		level = 1,
		experience = 0,
		strength = Constants.BASE_JUMP_POWER,
		speed = Constants.BASE_WALK_SPEED,
		coins = 100, -- Starting coins
		gems = 0,

		rebirths = 0,
		rebirthMultiplier = 1,

		strengthLevel = 1,
		speedLevel = 1,

		currentEggs = {},
		creatures = {},
		eggSlots = 3,
		maxEggSlots = 3,

		currentBiome = 1,
		unlockedBiomes = { 1 },
		highestHeightReached = 0,

		ownedGamepasses = {},

		shieldActive = false,
		shieldEndTime = 0,
		stealCooldownEnd = 0,

		totalEggsCollected = 0,
		totalCreaturesHatched = 0,
		totalStealsSuccessful = 0,
		totalStealsFailed = 0,
		playTime = 0,

		musicEnabled = true,
		sfxEnabled = true,
		notificationsEnabled = true,
	}
end

-- Initialize DataStore
local function initializeDataStore()
	local success, result = pcall(function()
		return DataStoreService:GetDataStore(Constants.DATASTORE_NAME)
	end)

	if success and result then
		dataStore = result
		print("[PlayerDataManager] DataStore connected")
	else
		warn("[PlayerDataManager] DataStore unavailable, using memory fallback")
		useMemoryFallback = true
	end
end

-- Load player data
function PlayerDataManager.LoadPlayerData(player: Player)
	local data: Types.PlayerData

	if useMemoryFallback or not dataStore then
		-- Memory fallback
		if memoryStore[player.UserId] then
			data = Utils.deepCopy(memoryStore[player.UserId])
			data.name = player.Name -- Update name in case it changed
		else
			data = getDefaultData(player)
			memoryStore[player.UserId] = Utils.deepCopy(data)
		end
	else
		-- DataStore
		local key = Constants.DATASTORE_KEY_PREFIX .. player.UserId
		local success, storedData = pcall(function()
			return dataStore:GetAsync(key)
		end)

		if success and storedData then
			data = Utils.deepCopy(storedData)
			data.name = player.Name
		else
			data = getDefaultData(player)
		end
	end

	playerDataCache[player] = data
	print(`[PlayerDataManager] Loaded data for {player.Name}`)
end

-- Save player data
function PlayerDataManager.SavePlayerData(player: Player)
	local data = playerDataCache[player]
	if not data then return end

	data.playTime += Constants.AUTO_SAVE_INTERVAL

	if useMemoryFallback or not dataStore then
		memoryStore[player.UserId] = Utils.deepCopy(data)
		return
	end

	local key = Constants.DATASTORE_KEY_PREFIX .. player.UserId
	local success, err = pcall(function()
		dataStore:SetAsync(key, data)
	end)

	if not success then
		warn(`[PlayerDataManager] Failed to save {player.Name}: {err}`)
		-- Fallback to memory
		memoryStore[player.UserId] = Utils.deepCopy(data)
		useMemoryFallback = true
	end
end

-- Get player data (cached)
function PlayerDataManager.GetPlayerData(player: Player): Types.PlayerData?
	return playerDataCache[player]
end

-- Update specific field
function PlayerDataManager.UpdatePlayerData(player: Player, updates: { [string]: any })
	local data = playerDataCache[player]
	if not data then return end

	for key, value in pairs(updates) do
		data[key] = value
	end

	Remotes.DataUpdated:FireClient(player, data)
end

-- Apply stats to character
function PlayerDataManager.ApplyPlayerStats(player: Player, character: Model)
	local data = playerDataCache[player]
	if not data then return end

	local humanoid = character:FindFirstChild("Humanoid") :: Humanoid?
	if humanoid then
		humanoid.JumpPower = data.strength
		humanoid.WalkSpeed = data.speed
	end
end

-- Add coins
function PlayerDataManager.AddCoins(player: Player, amount: number)
	local data = playerDataCache[player]
	if not data then return end

	data.coins += amount
	Remotes.DataUpdated:FireClient(player, data)
end

-- Add experience
function PlayerDataManager.AddExperience(player: Player, amount: number)
	local data = playerDataCache[player]
	if not data then return end

	data.experience += amount
	local xpForNextLevel = data.level * 100

	while data.experience >= xpForNextLevel do
		data.experience -= xpForNextLevel
		data.level += 1
		xpForNextLevel = data.level * 100

		-- Level up rewards
		data.strength += 2
		data.speed += 1

		Remotes.ShowNotification:FireClient(player, {
			type = "Achievement",
			title = "Level Up!",
			message = `You reached Level {data.level}!`,
			duration = 5,
		})
	end

	Remotes.DataUpdated:FireClient(player, data)
end

-- Add creature to collection
function PlayerDataManager.AddCreature(player: Player, creatureData: Types.CreatureData)
	local data = playerDataCache[player]
	if not data then return end

	table.insert(data.creatures, creatureData)
	data.totalCreaturesHatched += 1
	Remotes.DataUpdated:FireClient(player, data)
end

-- Remove egg from inventory
function PlayerDataManager.RemoveEgg(player: Player, eggId: string)
	local data = playerDataCache[player]
	if not data then return end

	for i, egg in ipairs(data.currentEggs) do
		if egg.id == eggId then
			table.remove(data.currentEggs, i)
			break
		end
	end

	Remotes.DataUpdated:FireClient(player, data)
end

-- Add egg to inventory
function PlayerDataManager.AddEgg(player: Player, eggData: Types.EggData)
	local data = playerDataCache[player]
	if not data then return end

	if #data.currentEggs >= data.maxEggSlots then
		return false -- Full
	end

	table.insert(data.currentEggs, eggData)
	data.totalEggsCollected += 1
	Remotes.DataUpdated:FireClient(player, data)
	return true
end

-- Unlock biome
function PlayerDataManager.UnlockBiome(player: Player, biomeId: number)
	local data = playerDataCache[player]
	if not data then return end

	if not table.find(data.unlockedBiomes, biomeId) then
		table.insert(data.unlockedBiomes, biomeId)
		table.sort(data.unlockedBiomes)
		data.currentBiome = math.max(data.currentBiome, biomeId)
		Remotes.BiomeUnlocked:FireClient(player, biomeId)
		Remotes.DataUpdated:FireClient(player, data)
	end
end

-- Update highest height
function PlayerDataManager.UpdateHeight(player: Player, height: number)
	local data = playerDataCache[player]
	if not data then return end

	if height > data.highestHeightReached then
		data.highestHeightReached = height
		Remotes.DataUpdated:FireClient(player, data)
	end
end

-- Cleanup on player leave
function PlayerDataManager.CleanupPlayer(player: Player)
	playerDataCache[player] = nil
	playerProfiles[player] = nil
end

-- Initialize
function PlayerDataManager.Initialize()
	initializeDataStore()
	print("[PlayerDataManager] Initialized")
end

-- Remote: GetPlayerData
Remotes.GetPlayerData.OnServerInvoke = function(player: Player)
	return PlayerDataManager.GetPlayerData(player)
end

return PlayerDataManager