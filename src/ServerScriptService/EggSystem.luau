--!strict
-- EggSystem — Egg spawning, collection, hatching, respawning

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)
local EggData = require(ReplicatedStorage.Shared.EggData)

local PlayerDataManager = require(script.Parent.PlayerDataManager)
local Remotes = ReplicatedStorage.Remotes

local EggSystem = {}

-- Active eggs in world
local activeEggs: { [string]: { model: Model, eggData: Types.EggData, nestModel: Model } } = {}
local eggRespawnTimers: { [string]: number } = {}

-- Initialize
function EggSystem.Initialize()
	print("[EggSystem] Initializing...")

	-- Start spawn loop
	task.spawn(EggSystem.SpawnLoop)

	-- Start hatch update loop
	RunService.Heartbeat:Connect(EggSystem.UpdateHatching)

	print("[EggSystem] Initialized")
end

-- Spawn loop
function EggSystem.SpawnLoop()
	while true do
		task.wait(Constants.EGG_SPAWN_INTERVAL)
		EggSystem.CheckAndSpawnEggs()
	end
end

-- Check and spawn eggs for all biomes
function EggSystem.CheckAndSpawnEggs()
	for biomeId = 1, 4 do
		local currentEggsInBiome = 0
		for _, eggInfo in pairs(activeEggs) do
			if eggInfo.eggData.biome == biomeId then
				currentEggsInBiome += 1
			end
		end

		if currentEggsInBiome < Constants.MAX_EGGS_PER_BIOME then
			EggSystem.SpawnRandomEggInBiome(biomeId)
		end
	end
end

-- Spawn a random egg in a biome
function EggSystem.SpawnRandomEggInBiome(biomeId: number)
	local eggId = EggData.GetRandomEggForBiome(biomeId)
	if not eggId then return end

	local eggInfo = EggData.GetEgg(eggId)
	if not eggInfo then return end

	-- Find a nest for this egg
	local nestsFolder = Workspace:FindFirstChild("EggNests")
	if not nestsFolder then return end

	local availableNests: { Model } = {}
	for _, nest in ipairs(nestsFolder:GetChildren()) do
		local metadata = nest:FindFirstChild("Metadata")
		if metadata then
			local nestEggId = metadata:FindFirstChild("EggId") :: StringValue?
			local respawnTime = metadata:FindFirstChild("RespawnTime") :: NumberValue?
			if nestEggId and nestEggId.Value == eggId then
				if respawnTime and respawnTime.Value <= tick() then
					table.insert(availableNests, nest)
				end
			end
		end
	end

	if #availableNests == 0 then return end

	local nest = availableNests[math.random(1, #availableNests)]
	local base = nest:FindFirstChild("Base") :: BasePart?
	local eggVisual = nest:FindFirstChild("EggVisual") :: BasePart?

	if not base or not eggVisual then return end

	-- Create egg data
	local eggData: Types.EggData = {
		id = Utils.formatNumber(tick()) .. "_" .. math.random(1000, 9999),
		name = eggInfo.name,
		rarity = eggInfo.rarity,
		biome = biomeId,
		height = base.Position.Y,
		spawnTime = tick(),
		hatchTime = eggInfo.hatchTime,
		hatchProgress = 0,
		isHatching = false,
		creatureId = nil,
		ownerId = nil,
		isStolen = false,
		stolenFrom = nil,
	}

	-- Update visual
	eggVisual.Transparency = 0
	eggVisual.Color = Constants.RARITY_COLORS[eggInfo.rarity] or Color3.new(1, 1, 1)

	-- Add collection prompt
	local prompt = base:FindFirstChild("ProximityPrompt") :: ProximityPrompt?
	if prompt then
		prompt.ObjectText = eggInfo.name
		prompt.Enabled = true
	end

	-- Store active egg
	activeEggs[eggData.id] = {
		model = eggVisual,
		eggData = eggData,
		nestModel = nest,
	}

	-- Update nest respawn time
	local metadata = nest:FindFirstChild("Metadata")
	if metadata then
		local respawnTime = metadata:FindFirstChild("RespawnTime") :: NumberValue?
		if respawnTime then
			respawnTime.Value = tick() + Constants.EGG_SPAWN_INTERVAL * 5 -- 5 min respawn
		end
	end

	-- Notify clients
	Remotes.EggCollected:FireAllClients(eggData.id, eggData)

	print(`[EggSystem] Spawned {eggInfo.name} ({eggInfo.rarity}) in biome {biomeId}`)
end

-- Claim egg (player collects)
function EggSystem.ClaimEgg(player: Player, eggId: string)
	local activeEgg = activeEggs[eggId]
	if not activeEgg then
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Egg Gone!",
			message = "This egg was already collected.",
			duration = 3,
		})
		return
	end

	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	-- Check if player can carry more eggs
	if #playerData.currentEggs >= playerData.maxEggSlots then
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Inventory Full!",
			message = `You can only carry {playerData.maxEggSlots} eggs. Upgrade slots or hatch eggs!`,
			duration = 4,
		})
		return
	end

	-- Check biome unlock
	if not table.find(playerData.unlockedBiomes, activeEgg.eggData.biome) then
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Area Locked!",
			message = "You need to unlock this area first by training!",
			duration = 4,
		})
		return
	end

	-- Check strength requirement
	local biome = require(script.Parent.MapBuilder).GetBiomes()[activeEgg.eggData.biome]
	if biome and playerData.strength < biome.requiredStrength then
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Not Strong Enough!",
			message = `Requires {biome.requiredStrength} Jump Power. Train more squats!`,
			duration = 4,
		})
		return
	end

	-- Assign egg to player
	activeEgg.eggData.ownerId = player.UserId
	activeEgg.eggData.isHatching = false
	activeEgg.eggData.hatchProgress = 0

	-- Add to player inventory
	local success = PlayerDataManager.AddEgg(player, activeEgg.eggData)
	if not success then return end

	-- Hide visual
	activeEgg.model.Transparency = 1

	-- Disable prompt
	local base = activeEgg.nestModel:FindFirstChild("Base") :: BasePart?
	if base then
		local prompt = base:FindFirstChild("ProximityPrompt") :: ProximityPrompt?
		if prompt then
			prompt.Enabled = false
		end
	end

	-- Set respawn timer
	eggRespawnTimers[eggId] = tick() + Constants.EGG_SPAWN_INTERVAL * 5

	-- Remove from active
	activeEggs[eggId] = nil

	-- Notify client
	Remotes.EggCollected:FireClient(player, eggData.id, activeEgg.eggData)

	-- Show notification
	Remotes.ShowNotification:FireClient(player, {
		type = "Success",
		title = "Egg Collected!",
		message = `Got {activeEgg.eggData.name} ({activeEgg.eggData.rarity})! Return to base to hatch.`,
		duration = 4,
	})

	-- Trigger chaser if in biome with chaser
	local ChaserSystem = require(script.Parent.ChaserSystem)
	ChaserSystem.AlertChaser(player, activeEgg.eggData.biome)
end

-- Update hatching progress
function EggSystem.UpdateHatching(deltaTime: number)
	for _, player in ipairs(Players:GetPlayers()) do
		local playerData = PlayerDataManager.GetPlayerData(player)
		if not playerData then continue end

		for _, egg in ipairs(playerData.currentEggs) do
			if egg.isHatching then
				egg.hatchProgress += deltaTime
				local progress = math.clamp(egg.hatchProgress / egg.hatchTime, 0, 1)

				-- Update client
				Remotes.DataUpdated:FireClient(player, playerData)

				-- Check if hatched
				if egg.hatchProgress >= egg.hatchTime then
					EggSystem.HatchEgg(player, egg)
				end
			end
		end
	end
end

-- Start hatching an egg
function EggSystem.StartHatching(player: Player, eggId: string)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	for _, egg in ipairs(playerData.currentEggs) do
		if egg.id == eggId then
			if egg.isHatching then
				Remotes.ShowNotification:FireClient(player, {
					type = "Info",
					title = "Already Hatching",
					message = "This egg is already in the incubator!",
					duration = 3,
				})
				return
			end

			egg.isHatching = true
			egg.hatchProgress = 0

			Remotes.ShowNotification:FireClient(player, {
				type = "Success",
				title = "Hatching Started!",
				message = `Incubating {egg.name}... {Utils.formatTime(egg.hatchTime)} remaining`,
				duration = 4,
			})

			Remotes.DataUpdated:FireClient(player, playerData)
			return
		end
	end
end

-- Hatch egg
function EggSystem.HatchEgg(player: Player, egg: Types.EggData)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	-- Determine creature
	local eggInfo = EggData.GetEgg(egg.name:gsub(" ", "_"):lower())
	local creaturePool = eggInfo and eggInfo.creaturePool or { "fluffhop" }
	local creatureId = creaturePool[math.random(1, #creaturePool)]

	-- Get base stats for rarity
	local baseStats = Constants.CREATURE_BASE_STATS[egg.rarity] or Constants.CREATURE_BASE_STATS.Common

	-- Apply mutations (10% chance)
	local mutations: { string } = {}
	if math.random() < 0.1 then
		local mutationTypes = { "Shiny", "Giant", "Tiny", "Glowing", "Sparkling", "Rainbow" }
		table.insert(mutations, mutationTypes[math.random(1, #mutationTypes)])
	end

	-- Size multiplier
	local sizeMultiplier = 1
	if table.find(mutations, "Giant") then sizeMultiplier = 1.5
	elseif table.find(mutations, "Tiny") then sizeMultiplier = 0.7 end

	-- Income multiplier from mutations
	local incomeMultiplier = 1
	if table.find(mutations, "Shiny") then incomeMultiplier = 1.5
	elseif table.find(mutations, "Rainbow") then incomeMultiplier = 3 end

	-- Create creature data
	local creatureData: Types.CreatureData = {
		id = Utils.formatNumber(tick()) .. "_" .. math.random(1000, 9999),
		name = creatureId:gsub("_", " "):gsub("(%l)(%w*)", function(a, b) return a:upper() .. b end),
		rarity = egg.rarity,
		baseHealth = baseStats.health,
		baseDamage = baseStats.damage,
		baseIncome = math.floor(baseStats.income * incomeMultiplier),
		currentHealth = baseStats.health,
		currentDamage = baseStats.damage,
		currentIncome = math.floor(baseStats.income * incomeMultiplier),
		level = 1,
		experience = 0,
		generation = 1,
		mutations = mutations,
		ownerId = player.UserId,
		hatchedFrom = egg.id,
	}

	-- Add to collection
	PlayerDataManager.AddCreature(player, creatureData)

	-- Remove egg
	PlayerDataManager.RemoveEgg(player, egg.id)

	-- Notify
	Remotes.EggHatched:FireClient(player, creatureData)

	Remotes.ShowNotification:FireClient(player, {
		type = "Achievement",
		title = "Egg Hatched! 🎉",
		message = `A {creatureData.name} ({egg.rarity}) was born! Income: ${creatureData.currentIncome}/s`,
		duration = 5,
		icon = "🐣",
	})
end

-- Get egg by ID
function EggSystem.GetActiveEgg(eggId: string)
	return activeEggs[eggId]
end

-- Get all active eggs
function EggSystem.GetAllActiveEggs()
	return activeEggs
end

return EggSystem