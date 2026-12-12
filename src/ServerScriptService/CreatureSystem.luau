--!strict
-- CreatureSystem — Fusion (3→1 deterministic), collection, income $/s

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local PlayerDataManager = require(script.Parent.PlayerDataManager)
local Remotes = ReplicatedStorage.Remotes

local CreatureSystem = {}

-- Income timer
local incomeTimers: { [Player]: number } = {}

-- Initialize
function CreatureSystem.Initialize()
	print("[CreatureSystem] Initializing...")

	-- Income generation loop
	task.spawn(function()
		while true do
			task.wait(1)
			CreatureSystem.GenerateIncome()
		end
	end)

	print("[CreatureSystem] Initialized")
end

-- Generate passive income from creatures
function CreatureSystem.GenerateIncome()
	for _, player in ipairs(Players:GetPlayers()) do
		local playerData = PlayerDataManager.GetPlayerData(player)
		if not playerData then continue end

		local totalIncome = 0
		for _, creature in ipairs(playerData.creatures) do
			totalIncome += creature.currentIncome
		end

		if totalIncome > 0 then
			playerData.coins += totalIncome
			Remotes.DataUpdated:FireClient(player, playerData)
		end
	end
end

-- Fusion system (3→1 deterministic)
function CreatureSystem.FuseCreatures(player: Player, creatureIds: { string })
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	if #creatureIds ~= Constants.FUSION_REQUIRED_COUNT then
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Invalid Fusion",
			message = `Fusion requires exactly {Constants.FUSION_REQUIRED_COUNT} creatures of the same rarity`,
			duration = 4,
		})
		return
	end

	-- Find creatures
	local creaturesToFuse: { Types.CreatureData } = {}
	for _, id in ipairs(creatureIds) do
		local found = false
		for i, creature in ipairs(playerData.creatures) do
			if creature.id == id then
				table.insert(creaturesToFuse, creature)
				table.remove(playerData.creatures, i)
				found = true
				break
			end
		end
		if not found then
			Remotes.ShowNotification:FireClient(player, {
				type = "Error",
				title = "Creature Not Found",
				message = "One or more creatures no longer exist",
				duration = 3,
			})
			-- Restore removed creatures
			for _, c in ipairs(creaturesToFuse) do
				table.insert(playerData.creatures, c)
			end
			return
		end
	end

	-- Check all same rarity
	local rarity = creaturesToFuse[1].rarity
	for _, c in ipairs(creaturesToFuse) do
		if c.rarity ~= rarity then
			Remotes.ShowNotification:FireClient(player, {
				type = "Error",
				title = "Rarity Mismatch",
				message = "All creatures must be the same rarity",
				duration = 3,
			})
			-- Restore
			for _, c in ipairs(creaturesToFuse) do
				table.insert(playerData.creatures, c)
			end
			return
		end
	end

	-- Check if can fuse (not max rarity)
	local rarityOrder = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Divine = 7 }
	local currentRarityIndex = rarityOrder[rarity]
	if currentRarityIndex >= 7 then
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Max Rarity",
			message = "Divine creatures cannot be fused further",
			duration = 3,
		})
		for _, c in ipairs(creaturesToFuse) do
			table.insert(playerData.creatures, c)
		end
		return
	end

	-- Determine output rarity
	local nextRarityIndex = currentRarityIndex + 1
	local outputRarity = ""
	for r, i in pairs(rarityOrder) do
		if i == nextRarityIndex then
			outputRarity = r
			break
		end
	end

	-- Calculate cost
	local cost = Constants.FUSION_COST_BASE * (2 ^ (currentRarityIndex - 1))
	if playerData.coins < cost then
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Not Enough Coins",
			message = `Fusion costs {Utils.formatNumber(cost)} coins`,
			duration = 3,
		})
		for _, c in ipairs(creaturesToFuse) do
			table.insert(playerData.creatures, c)
		end
		return
	end

	playerData.coins -= cost

	-- Determine output creature (from fused creatures' pools)
	local outputCreaturePool = creaturesToFuse[1].name -- Use first as base
	local baseStats = Constants.CREATURE_BASE_STATS[outputRarity] or Constants.CREATURE_BASE_STATS.Common

	-- Inherit mutations (50% chance each)
	local inheritedMutations: { string } = {}
	for _, c in ipairs(creaturesToFuse) do
		for _, mut in ipairs(c.mutations) do
			if math.random() < 0.5 and not table.find(inheritedMutations, mut) then
				table.insert(inheritedMutations, mut)
			end
		end
	end

	-- New mutation chance (15%)
	if math.random() < 0.15 then
		local mutationTypes = { "Shiny", "Giant", "Tiny", "Glowing", "Sparkling", "Rainbow", "Cosmic", "Void" }
		table.insert(inheritedMutations, mutationTypes[math.random(1, #mutationTypes)])
	end

	-- Generation = max parent gen + 1
	local maxGen = 1
	for _, c in ipairs(creaturesToFuse) do
		maxGen = math.max(maxGen, c.generation)
	end

	-- Income multiplier from mutations
	local incomeMultiplier = 1
	for _, mut in ipairs(inheritedMutations) do
		if mut == "Shiny" then incomeMultiplier *= 1.5
		elseif mut == "Rainbow" then incomeMultiplier *= 3
		elseif mut == "Cosmic" then incomeMultiplier *= 2
		elseif mut == "Void" then incomeMultiplier *= 2.5 end
	end

	-- Create fused creature
	local fusedCreature: Types.CreatureData = {
		id = Utils.formatNumber(tick()) .. "_" .. math.random(1000, 9999),
		name = outputCreaturePool .. " " .. outputRarity,
		rarity = outputRarity,
		baseHealth = baseStats.health,
		baseDamage = baseStats.damage,
		baseIncome = math.floor(baseStats.income * incomeMultiplier),
		currentHealth = baseStats.health,
		currentDamage = baseStats.damage,
		currentIncome = math.floor(baseStats.income * incomeMultiplier),
		level = 1,
		experience = 0,
		generation = maxGen + 1,
		mutations = inheritedMutations,
		ownerId = player.UserId,
		hatchedFrom = "fusion",
	}

	PlayerDataManager.AddCreature(player, fusedCreature)

	Remotes.ShowNotification:FireClient(player, {
		type = "Achievement",
		title = "FUSION SUCCESSFUL! ✨",
		message = `Created {fusedCreature.name} ({outputRarity})! Income: ${fusedCreature.currentIncome}/s`,
		duration = 6,
		icon = "✨",
	})

	Remotes.DataUpdated:FireClient(player, playerData)
end

-- Get fusion preview
function CreatureSystem.GetFusionPreview(player: Player, creatureIds: { string })
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return nil end

	if #creatureIds ~= 3 then return nil end

	local creatures: { Types.CreatureData } = {}
	for _, id in ipairs(creatureIds) do
		for _, c in ipairs(playerData.creatures) do
			if c.id == id then
				table.insert(creatures, c)
				break
			end
		end
	end

	if #creatures ~= 3 then return nil end

	local rarity = creatures[1].rarity
	for _, c in ipairs(creatures) do
		if c.rarity ~= rarity then return nil end
	end

	local rarityOrder = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Divine = 7 }
	local currentRarityIndex = rarityOrder[rarity]
	if currentRarityIndex >= 7 then return nil end

	local nextRarityIndex = currentRarityIndex + 1
	local outputRarity = ""
	for r, i in pairs(rarityOrder) do
		if i == nextRarityIndex then outputRarity = r end
	end

	local cost = Constants.FUSION_COST_BASE * (2 ^ (currentRarityIndex - 1))
	local baseStats = Constants.CREATURE_BASE_STATS[outputRarity]

	return {
		outputRarity = outputRarity,
		cost = cost,
		baseIncome = baseStats.income,
		possibleMutations = { "Shiny", "Giant", "Tiny", "Glowing", "Sparkling", "Rainbow", "Cosmic", "Void" },
	}
end

-- Level up creature
function CreatureSystem.LevelUpCreature(player: Player, creatureId: string)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	for _, creature in ipairs(playerData.creatures) do
		if creature.id == creatureId then
			creature.level += 1
			creature.currentHealth = math.floor(creature.baseHealth * (1 + creature.level * 0.1))
			creature.currentDamage = math.floor(creature.baseDamage * (1 + creature.level * 0.1))
			creature.currentIncome = math.floor(creature.baseIncome * (1 + creature.level * 0.2))

			Remotes.ShowNotification:FireClient(player, {
				type = "Success",
				title = "Creature Level Up!",
				message = `{creature.name} reached Level {creature.level}! Income: ${creature.currentIncome}/s`,
				duration = 3,
			})

			Remotes.DataUpdated:FireClient(player, playerData)
			return
		end
	end
end

-- Get total income
function CreatureSystem.GetTotalIncome(player: Player): number
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return 0 end

	local total = 0
	for _, creature in ipairs(playerData.creatures) do
		total += creature.currentIncome
	end
	return total
end

-- Get creatures by rarity
function CreatureSystem.GetCreaturesByRarity(player: Player, rarity: string): { Types.CreatureData }
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return {} end

	local result = {}
	for _, creature in ipairs(playerData.creatures) do
		if creature.rarity == rarity then
			table.insert(result, creature)
		end
	end
	return result
end

-- Get collection completion
function CreatureSystem.GetCollectionProgress(player: Player)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return {} end

	local rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Divine" }
	local progress = {}

	for _, rarity in ipairs(rarities) do
		local creatures = CreatureSystem.GetCreaturesByRarity(player, rarity)
		local uniqueNames = {}
		for _, c in ipairs(creatures) do
			uniqueNames[c.name] = true
		end
		progress[rarity] = {
			count = #creatures,
			unique = Utils.tableLength(uniqueNames),
		}
	end

	return progress
end

return CreatureSystem