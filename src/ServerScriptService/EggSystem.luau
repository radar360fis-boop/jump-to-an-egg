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

-- Fast respawn delay when egg returns (player caught/died/stolen)
local FAST_RESPAWN_DELAY = 10 -- seconds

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
	local eggTypeId = EggData.GetRandomEggForBiome(biomeId)
	if not eggTypeId then return end

	local eggInfo = EggData.GetEgg(eggTypeId)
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
			if nestEggId and nestEggId.Value == eggTypeId then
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

	-- Generate unique instance ID for this egg spawn
	local instanceId = Utils.formatNumber(tick()) .. "_" .. math.random(1000, 9999)

	-- Create egg data - store typeId for hatch lookup, instanceId for collection
	local eggData: Types.EggData = {
		id = instanceId,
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
		typeId = eggTypeId, -- Store EggData ID for reliable hatch lookup
	}

	-- Update visual
	eggVisual.Transparency = 0
	eggVisual.Color = Constants.RARITY_COLORS[eggInfo.rarity] or Color3.new(1, 1, 1)

	-- Add collection prompt - send instanceId (unique) not typeId
	local prompt = base:FindFirstChild("ProximityPrompt") :: ProximityPrompt?
	if prompt then
		prompt.ObjectText = eggInfo.name
		prompt.Enabled = true
		-- Store instanceId in prompt for client to send back
		local instanceIdValue = prompt:FindFirstChild("InstanceId") :: StringValue?
		if not instanceIdValue then
			instanceIdValue = Instance.new("StringValue")
			instanceIdValue.Name = "InstanceId"
			instanceIdValue.Parent = prompt
		end
		instanceIdValue.Value = instanceId
	end

	-- Store active egg keyed by instanceId
	activeEggs[instanceId] = {
		model = eggVisual,
		eggData = eggData,
		nestModel = nest,
	}

	-- Update nest respawn time (normal 5 min)
	local metadata = nest:FindFirstChild("Metadata")
	if metadata then
		local respawnTime = metadata:FindFirstChild("RespawnTime") :: NumberValue?
		if respawnTime then
			respawnTime.Value = tick() + Constants.EGG_SPAWN_INTERVAL * 5 -- 5 min respawn
		end
		-- Store current instanceId on nest for reference
		local currentInstanceId = metadata:FindFirstChild("CurrentInstanceId") :: StringValue?
		if not currentInstanceId then
			currentInstanceId = Instance.new("StringValue")
			currentInstanceId.Name = "CurrentInstanceId"
			currentInstanceId.Parent = metadata
		end
		currentInstanceId.Value = instanceId
	end

	-- Notify clients
	Remotes.EggCollected:FireAllClients(instanceId, eggData)

	print(`[EggSystem] Spawned {eggInfo.name} ({eggInfo.rarity}) in biome {biomeId} (instance: {instanceId})`)
end

-- Claim egg (player collects) - accepts instanceId, falls back to typeId+biome search
function EggSystem.ClaimEgg(player: Player, eggId: string)
	-- First try direct instanceId lookup
	local activeEgg = activeEggs[eggId]

	-- Fallback: search by typeId + biome + no owner (in case client sent typeId)
	if not activeEgg then
		for instanceId, egg in pairs(activeEggs) do
			if (egg.eggData.typeId == eggId or egg.eggData.name == eggId) and not egg.eggData.ownerId then
				activeEgg = egg
				eggId = instanceId -- Use correct instanceId for cleanup
				break
			end
		end
	end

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

	-- Set normal respawn timer (5 min) - will be overridden to fast if player dies/loses egg
	eggRespawnTimers[eggId] = tick() + Constants.EGG_SPAWN_INTERVAL * 5

	-- Remove from active
	activeEggs[eggId] = nil

	-- Clear nest's CurrentInstanceId
	local metadata = activeEgg.nestModel:FindFirstChild("Metadata")
	if metadata then
		local currentInstanceId = metadata:FindFirstChild("CurrentInstanceId") :: StringValue?
		if currentInstanceId then
			currentInstanceId.Value = ""
		end
	end

	-- Notify client
	Remotes.EggCollected:FireClient(player, eggId, activeEgg.eggData)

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

-- Hatch egg - uses stored typeId for reliable creature pool lookup
function EggSystem.HatchEgg(player: Player, egg: Types.EggData)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	-- Determine creature using stored typeId (reliable) instead of name parsing
	local eggInfo = egg.typeId and EggData.GetEgg(egg.typeId) or EggData.GetEgg(egg.name:gsub(" ", "_"):lower())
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

-- Return egg to nest (fast respawn) - called when player dies, egg stolen, etc.
function EggSystem.ReturnEggToNest(eggData: Types.EggData, reason: string?)
	if not eggData then return end

	local nest = nil
	local nestsFolder = Workspace:FindFirstChild("EggNests")
	if nestsFolder then
		for _, n in ipairs(nestsFolder:GetChildren()) do
			local metadata = n:FindFirstChild("Metadata")
			if metadata then
				local currentInstanceId = metadata:FindFirstChild("CurrentInstanceId") :: StringValue?
				if currentInstanceId and currentInstanceId.Value == eggData.id then
					nest = n
					break
				end
				-- Also check by typeId if instanceId not found
				local nestEggId = metadata:FindFirstChild("EggId") :: StringValue?
				if nestEggId and nestEggId.Value == eggData.typeId then
					nest = n
				end
			end
		end
	end

	if nest then
		local base = nest:FindFirstChild("Base") :: BasePart?
		local eggVisual = nest:FindFirstChild("EggVisual") :: BasePart?
		local metadata = nest:FindFirstChild("Metadata")

		if base and eggVisual and metadata then
			-- Reset visual
			eggVisual.Transparency = 0
			local eggInfo = EggData.GetEgg(eggData.typeId or "")
			if eggInfo then
				eggVisual.Color = Constants.RARITY_COLORS[eggInfo.rarity] or Color3.new(1, 1, 1)
			end

			-- Re-enable prompt with new instanceId
			local prompt = base:FindFirstChild("ProximityPrompt") :: ProximityPrompt?
			if prompt then
				prompt.Enabled = true
				local instanceIdValue = prompt:FindFirstChild("InstanceId") :: StringValue?
				if not instanceIdValue then
					instanceIdValue = Instance.new("StringValue")
					instanceIdValue.Name = "InstanceId"
					instanceIdValue.Parent = prompt
				end
				instanceIdValue.Value = "" -- Will be set on respawn
			end

			-- Set FAST respawn timer (e.g., 10 seconds)
			local respawnTime = metadata:FindFirstChild("RespawnTime") :: NumberValue?
			if respawnTime then
				respawnTime.Value = tick() + FAST_RESPAWN_DELAY
			end

			-- Clear current instance
			local currentInstanceId = metadata:FindFirstChild("CurrentInstanceId") :: StringValue?
			if currentInstanceId then
				currentInstanceId.Value = ""
			end

			print(`[EggSystem] Egg returned to nest (fast respawn in {FAST_RESPAWN_DELAY}s): {eggData.name} - {reason or "unknown"}`)
		end
	else
		-- No nest found, just trigger normal spawn loop to handle it
		print(`[EggSystem] No nest found for returned egg {eggData.name}, will respawn naturally`)
	end
end

-- Alias used by ChaserSystem when a chaser knocks an egg loose
function EggSystem.RespawnEggAtNest(eggData: Types.EggData, biomeId: number?)
	EggSystem.ReturnEggToNest(eggData, "chaser caught carrier")
end

-- Handle player death - return all carried eggs to nests with fast respawn
function EggSystem.OnPlayerDied(player: Player)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	for _, egg in ipairs(playerData.currentEggs) do
		if egg.ownerId == player.UserId and not egg.isHatching then
			EggSystem.ReturnEggToNest(egg, `player {player.Name} died`)
		end
	end

	-- Clear player's eggs (non-hatching ones)
	local eggsToKeep = {}
	for _, egg in ipairs(playerData.currentEggs) do
		if egg.isHatching then
			table.insert(eggsToKeep, egg)
		end
	end
	playerData.currentEggs = eggsToKeep
	Remotes.DataUpdated:FireClient(player, playerData)
end

return EggSystem