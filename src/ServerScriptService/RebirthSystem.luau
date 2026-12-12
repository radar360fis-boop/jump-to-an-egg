--!strict
-- RebirthSystem — Rebirth with multipliers, keep progress

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local PlayerDataManager = require(script.Parent.PlayerDataManager)
local GamepassSystem = require(script.Parent.GamepassSystem)
local Remotes = ReplicatedStorage.Remotes

local RebirthSystem = {}

-- Rebirth tiers
local REBIRTH_TIERS = {
	[1] = { name = "Newborn", minLevel = 50, costMult = 1, statMult = 1.5, eggLuckMult = 1.2, color = Color3.fromRGB(180, 180, 180) },
	[2] = { name = "Apprentice", minLevel = 50, costMult = 2, statMult = 1.5, eggLuckMult = 1.2, color = Color3.fromRGB(76, 175, 80) },
	[3] = { name = "Adept", minLevel = 50, costMult = 4, statMult = 1.5, eggLuckMult = 1.2, color = Color3.fromRGB(33, 150, 243) },
	[4] = { name = "Expert", minLevel = 50, costMult = 8, statMult = 1.5, eggLuckMult = 1.2, color = Color3.fromRGB(156, 39, 176) },
	[5] = { name = "Master", minLevel = 50, costMult = 16, statMult = 1.5, eggLuckMult = 1.2, color = Color3.fromRGB(255, 152, 0) },
	[6] = { name = "Grandmaster", minLevel = 50, costMult = 32, statMult = 1.5, eggLuckMult = 1.2, color = Color3.fromRGB(244, 67, 54) },
	[7] = { name = "Legend", minLevel = 50, costMult = 64, statMult = 1.5, eggLuckMult = 1.2, color = Color3.fromRGB(255, 215, 0) },
	[8] = { name = "Mythic", minLevel = 50, costMult = 128, statMult = 1.5, eggLuckMult = 1.2, color = Color3.fromRGB(255, 100, 200) },
	[9] = { name = "Divine", minLevel = 50, costMult = 256, statMult = 1.5, eggLuckMult = 1.2, color = Color3.fromRGB(100, 200, 255) },
	[10] = { name = "Transcendent", minLevel = 50, costMult = 512, statMult = 1.5, eggLuckMult = 1.2, color = Color3.fromRGB(255, 255, 255) },
}

-- Initialize
function RebirthSystem.Initialize()
	print("[RebirthSystem] Initialized")
end

-- Attempt rebirth
function RebirthSystem.AttemptRebirth(player: Player)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	-- Check minimum level
	if playerData.level < Constants.REBIRTH_MIN_LEVEL then
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Level Too Low",
			message = `Requires Level {Constants.REBIRTH_MIN_LEVEL} to Rebirth`,
			duration = 4,
		})
		return
	end

	-- Calculate cost
	local nextRebirth = playerData.rebirths + 1
	local tier = REBIRTH_TIERS[math.min(nextRebirth, 10)]
	local baseCost = Constants.REBIRTH_COST_MULTIPLIER * tier.costMult

	-- Gamepass discount
	if GamepassSystem.PlayerOwnsGamepass(player, "REBIRTH_BOOST") then
		baseCost = math.floor(baseCost * 0.5)
	end

	if playerData.coins < baseCost then
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Not Enough Coins",
			message = `Rebirth costs {Utils.formatNumber(baseCost)} coins`,
			duration = 3,
		})
		return
	end

	-- Confirm rebirth (in production, would show confirmation UI)
	RebirthSystem.PerformRebirth(player, baseCost, nextRebirth, tier)
end

-- Perform rebirth
function RebirthSystem.PerformRebirth(player: Player, cost: number, rebirthNumber: number, tier: typeof(REBIRTH_TIERS)[1])
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	-- Deduct cost
	playerData.coins -= cost

	-- Store pre-rebirth stats for reference
	local oldStrength = playerData.strength
	local oldSpeed = playerData.speed

	-- Apply rebirth
	playerData.rebirths = rebirthNumber
	playerData.rebirthMultiplier = playerData.rebirthMultiplier * tier.statMult

	-- Gamepass boost
	if GamepassSystem.PlayerOwnsGamepass(player, "REBIRTH_BOOST") then
		playerData.rebirthMultiplier = playerData.rebirthMultiplier * 2
	end

	-- Reset core stats but keep multipliers
	playerData.level = 1
	playerData.experience = 0
	playerData.strength = math.floor(Constants.BASE_JUMP_POWER * playerData.rebirthMultiplier)
	playerData.speed = math.floor(Constants.BASE_WALK_SPEED * playerData.rebirthMultiplier)

	-- Reset training levels but keep some progress
	playerData.strengthLevel = math.max(1, math.floor(playerData.strengthLevel * 0.5))
	playerData.speedLevel = math.max(1, math.floor(playerData.speedLevel * 0.5))

	-- Keep creatures (maybe half with gamepass)
	local keepCreatures = GamepassSystem.PlayerOwnsGamepass(player, "REBIRTH_BOOST") and 0.5 or 0.25
	local creaturesToKeep = math.floor(#playerData.creatures * keepCreatures)
	if creaturesToKeep > 0 then
		-- Keep highest income creatures
		table.sort(playerData.creatures, function(a, b) return a.currentIncome > b.currentIncome end)
		local kept = {}
		for i = 1, math.min(creaturesToKeep, #playerData.creatures) do
			table.insert(kept, playerData.creatures[i])
		end
		playerData.creatures = kept
	else
		playerData.creatures = {}
	end

	-- Reset eggs
	playerData.currentEggs = {}

	-- Reset biome progress (keep unlocked)
	-- playerData.currentBiome = 1 -- Optionally reset

	-- Reset height
	playerData.highestHeightReached = 0

	-- Apply to character
	PlayerDataManager.ApplyPlayerStats(player, player.Character)

	Remotes.ShowNotification:FireClient(player, {
		type = "Achievement",
		title = "REBIRTH COMPLETE! ✨",
		message = `Rebirth {rebirthNumber} ({tier.name})! Multiplier: ×{Utils.round(playerData.rebirthMultiplier, 2)}`,
		duration = 6,
		icon = "✨",
	})

	Remotes.DataUpdated:FireClient(player, playerData)
	Remotes.Rebirth:FireClient(player, rebirthNumber, tier)

	print(`[RebirthSystem] {player.Name} rebirthed to {rebirthNumber} ({tier.name})`)
end

-- Get rebirth info for UI
function RebirthSystem.GetRebirthInfo(player: Player)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return nil end

	local nextRebirth = playerData.rebirths + 1
	local tier = REBIRTH_TIERS[math.min(nextRebirth, 10)]
	local baseCost = Constants.REBIRTH_COST_MULTIPLIER * tier.costMult

	if GamepassSystem.PlayerOwnsGamepass(player, "REBIRTH_BOOST") then
		baseCost = math.floor(baseCost * 0.5)
	end

	local canRebirth = playerData.level >= Constants.REBIRTH_MIN_LEVEL and playerData.coins >= baseCost

	return {
		currentRebirths = playerData.rebirths,
		currentMultiplier = playerData.rebirthMultiplier,
		nextRebirthNumber = nextRebirth,
		nextTierName = tier.name,
		nextTierColor = tier.color,
		cost = baseCost,
		canRebirth = canRebirth,
		minLevel = Constants.REBIRTH_MIN_LEVEL,
		currentLevel = playerData.level,
		allTiers = REBIRTH_TIERS,
	}
end

-- Get rebirth multiplier for stats
function RebirthSystem.GetMultiplier(player: Player): number
	local playerData = PlayerDataManager.GetPlayerData(player)
	return playerData and playerData.rebirthMultiplier or 1
end

return RebirthSystem