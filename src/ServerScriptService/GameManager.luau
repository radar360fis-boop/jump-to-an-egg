--!strict
-- GameManager — Main game loop and initialization

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local PlayerDataManager = require(script.Parent.PlayerDataManager)
local MapBuilder = require(script.Parent.MapBuilder)
local EggSystem = require(script.Parent.EggSystem)
local TrainingSystem = require(script.Parent.TrainingSystem)
local CreatureSystem = require(script.Parent.CreatureSystem)
local BiomeSystem = require(script.Parent.BiomeSystem)
local ChaserSystem = require(script.Parent.ChaserSystem)
local DisasterSystem = require(script.Parent.DisasterSystem)
local StealingSystem = require(script.Parent.StealingSystem)
local GamepassSystem = require(script.Parent.GamepassSystem)
local RebirthSystem = require(script.Parent.RebirthSystem)
local LeaderboardSystem = require(script.Parent.LeaderboardSystem)

local Remotes = ReplicatedStorage.Remotes

-- Game State
local gameState = {
	isInitialized = false,
	disasterActive = false,
	currentDisaster = nil,
	disasterEndTime = 0,
	disasterWarningTime = 0,
}

-- Initialize all systems
local function initializeSystems()
	print("[GameManager] Initializing systems...")

	-- Build the map first
	MapBuilder.BuildMap()

	-- Initialize player data system
	PlayerDataManager.Initialize()

	-- Initialize egg system
	EggSystem.Initialize()

	-- Initialize training system
	TrainingSystem.Initialize()

	-- Initialize creature system
	CreatureSystem.Initialize()

	-- Initialize biome system
	BiomeSystem.Initialize()

	-- Initialize chaser system
	ChaserSystem.Initialize()

	-- Initialize disaster system
	DisasterSystem.Initialize()

	-- Initialize stealing system
	StealingSystem.Initialize()

	-- Initialize gamepass system
	GamepassSystem.Initialize()

	-- Initialize rebirth system
	RebirthSystem.Initialize()

	-- Initialize leaderboard
	LeaderboardSystem.Initialize()

	print("[GameManager] All systems initialized")
end

-- Player joining
local function onPlayerAdded(player: Player)
	print(`[GameManager] Player joined: {player.Name}`)

	-- Load player data
	PlayerDataManager.LoadPlayerData(player)

	-- Setup character
	player.CharacterAdded:Connect(function(character)
		task.wait(1) -- Wait for character to load
		PlayerDataManager.ApplyPlayerStats(player, character)

		-- Handle character death - return eggs to nests
		local humanoid = character:FindFirstChild("Humanoid") :: Humanoid?
		if humanoid then
			humanoid.Died:Connect(function()
				EggSystem.OnPlayerDied(player)
			end)
		end
	end)

	-- Send initial data to client
	task.wait(2)
	local data = PlayerDataManager.GetPlayerData(player)
	if data then
		Remotes.DataUpdated:FireClient(player, data)
	end
end

-- Player leaving
local function onPlayerRemoving(player: Player)
	print(`[GameManager] Player leaving: {player.Name}`)
	PlayerDataManager.SavePlayerData(player)
	PlayerDataManager.CleanupPlayer(player)
end

-- Handle training requests
Remotes.TrainStrength.OnServerEvent:Connect(function(player: Player)
	TrainingSystem.TrainStrength(player)
end)

Remotes.TrainSpeed.OnServerEvent:Connect(function(player: Player)
	TrainingSystem.TrainSpeed(player)
end)

-- Handle egg collection and hatching
Remotes.ClaimEgg.OnServerEvent:Connect(function(player: Player, eggId: string)
	-- Check if it's a hatch request (hatch_ prefix)
	if string.sub(eggId, 1, 6) == "hatch_" then
		local instanceId = string.sub(eggId, 7)
		EggSystem.StartHatching(player, instanceId)
	else
		EggSystem.ClaimEgg(player, eggId)
	end
end)

-- Handle stealing
Remotes.StealEgg.OnServerEvent:Connect(function(player: Player, targetPlayer: Player)
	StealingSystem.AttemptSteal(player, targetPlayer)
end)

-- Handle shield activation
Remotes.ActivateShield.OnServerEvent:Connect(function(player: Player)
	StealingSystem.ActivateShield(player)
end)

-- Handle fusion
Remotes.FuseCreatures.OnServerEvent:Connect(function(player: Player, creatureIds: { string })
	CreatureSystem.FuseCreatures(player, creatureIds)
end)

-- Handle rebirth
Remotes.Rebirth.OnServerEvent:Connect(function(player: Player)
	RebirthSystem.AttemptRebirth(player)
end)

-- Handle gamepass purchase
Remotes.PurchaseGamepass.OnServerEvent:Connect(function(player: Player, gamepassId: string)
	GamepassSystem.PurchaseGamepass(player, gamepassId)
end)

-- Leaderboard request
Remotes.RequestLeaderboard.OnServerInvoke = function(player: Player, statType: string)
	return LeaderboardSystem.GetLeaderboard(statType)
end

-- Periodic disaster check
task.spawn(function()
	while true do
		task.wait(30)
		if not gameState.disasterActive then
			DisasterSystem.CheckAndTriggerDisaster()
		end
	end
end)

-- Disaster update loop
RunService.Heartbeat:Connect(function(deltaTime: number)
	if gameState.disasterActive then
		gameState.disasterEndTime -= deltaTime
		gameState.disasterWarningTime -= deltaTime

		if gameState.disasterWarningTime <= 0 and gameState.disasterWarningTime > -1 then
			-- Warning phase ended, disaster starts
			DisasterSystem.StartDisaster(gameState.currentDisaster)
		end

		if gameState.disasterEndTime <= 0 then
			DisasterSystem.EndDisaster()
			gameState.disasterActive = false
			gameState.currentDisaster = nil
			Remotes.DisasterEnded:FireAllClients()
		end
	end
end)

-- Auto-save
task.spawn(function()
	while true do
		task.wait(Constants.AUTO_SAVE_INTERVAL)
		for _, player in ipairs(Players:GetPlayers()) do
			PlayerDataManager.SavePlayerData(player)
		end
	end
end)

-- Initialize on startup
initializeSystems()

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

print("[GameManager] GameManager loaded and running")

return nil