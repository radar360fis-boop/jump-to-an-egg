--!strict
-- BiomeSystem — Vertical progression: Sky → Building → Galaxy

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local PlayerDataManager = require(script.Parent.PlayerDataManager)
local MapBuilder = require(script.Parent.MapBuilder)
local Remotes = ReplicatedStorage.Remotes

local BiomeSystem = {}

-- Biome unlock requirements
local BIOME_REQUIREMENTS = {
	[1] = { -- Meadow (starter)
		strength = 0,
		speed = 0,
		coins = 0,
		level = 1,
	},
	[2] = { -- Sky / Clouds (Céu)
		strength = 50,
		speed = 20,
		coins = 1000,
		level = 5,
	},
	[3] = { -- Building Tops (Prédio)
		strength = 150,
		speed = 40,
		coins = 10000,
		level = 15,
	},
	[4] = { -- Galaxy / Space (Galáxia)
		strength = 300,
		speed = 60,
		coins = 100000,
		level = 30,
	},
}

-- Initialize
function BiomeSystem.Initialize()
	print("[BiomeSystem] Initializing...")

	-- Monitor player height for biome progression
	task.spawn(function()
		while true do
			task.wait(2)
			BiomeSystem.CheckPlayerHeights()
		end
	end)

	print("[BiomeSystem] Initialized")
end

-- Check player heights and unlock biomes
function BiomeSystem.CheckPlayerHeights()
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if not character then continue end

		local hrp = character:FindFirstChild("HumanoidRootPart")
		if not hrp then continue end

		local height = hrp.Position.Y
		PlayerDataManager.UpdateHeight(player, height)

		local playerData = PlayerDataManager.GetPlayerData(player)
		if not playerData then continue end

		-- Check each biome unlock
		for biomeId = 2, 4 do
			if not table.find(playerData.unlockedBiomes, biomeId) then
				if BiomeSystem.CanUnlockBiome(playerData, biomeId) then
					BiomeSystem.UnlockBiome(player, biomeId)
				end
			end
		end
	end
end

-- Check if player meets requirements for biome
function BiomeSystem.CanUnlockBiome(playerData: Types.PlayerData, biomeId: number): boolean
	local req = BIOME_REQUIREMENTS[biomeId]
	if not req then return false end

	return playerData.strength >= req.strength
		and playerData.speed >= req.speed
		and playerData.coins >= req.coins
		and playerData.level >= req.level
end

-- Unlock biome for player
function BiomeSystem.UnlockBiome(player: Player, biomeId: number)
	local biomeData = MapBuilder.GetBiomes()[biomeId]
	if not biomeData then return end

	PlayerDataManager.UnlockBiome(player, biomeId)

	Remotes.ShowNotification:FireClient(player, {
		type = "Achievement",
		title = "NEW AREA UNLOCKED! 🌍",
		message = `{biomeData.name} is now accessible! New eggs, new chasers, greater rewards!`,
		duration = 6,
		icon = "🗺️",
	})

	print(`[BiomeSystem] {player.Name} unlocked biome {biomeId}: {biomeData.name}`)
end

-- Get biome requirements for UI
function BiomeSystem.GetBiomeRequirements(biomeId: number)
	return BIOME_REQUIREMENTS[biomeId] or {}
end

-- Get all biome requirements
function BiomeSystem.GetAllRequirements()
	return BIOME_REQUIREMENTS
end

-- Get biome data
function BiomeSystem.GetBiomeData(biomeId: number)
	return MapBuilder.GetBiomes()[biomeId]
end

-- Get current biome for player
function BiomeSystem.GetPlayerBiome(player: Player): number
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return 1 end
	return playerData.currentBiome
end

-- Get unlocked biomes for player
function BiomeSystem.GetUnlockedBiomes(player: Player): { number }
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return { 1 } end
	return playerData.unlockedBiomes
end

-- Check if biome is unlocked
function BiomeSystem.IsBiomeUnlocked(player: Player, biomeId: number): boolean
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return biomeId == 1 end
	return table.find(playerData.unlockedBiomes, biomeId) ~= nil
end

-- Get progress toward next biome
function BiomeSystem.GetNextBiomeProgress(player: Player)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return nil end

	local currentBiome = playerData.currentBiome
	if currentBiome >= 4 then return nil end -- Max biome

	local nextBiome = currentBiome + 1
	local req = BIOME_REQUIREMENTS[nextBiome]
	if not req then return nil end

	return {
		nextBiome = nextBiome,
		nextBiomeName = MapBuilder.GetBiomes()[nextBiome]?.name or "Unknown",
		requirements = {
			strength = { current = playerData.strength, required = req.strength, met = playerData.strength >= req.strength },
			speed = { current = playerData.speed, required = req.speed, met = playerData.speed >= req.speed },
			coins = { current = playerData.coins, required = req.coins, met = playerData.coins >= req.coins },
			level = { current = playerData.level, required = req.level, met = playerData.level >= req.level },
		},
		overallProgress = 0, -- Calculated client-side
	}
end

return BiomeSystem