--!strict
-- EconomyHelper — Coin formatting, costs, scaling, economy balance

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Utils = require(ReplicatedStorage.Shared.Utils)

local EconomyHelper = {}

-- Format coins for display
function EconomyHelper.FormatCoins(amount: number): string
	return Utils.formatNumber(amount)
end

-- Format coins with commas
function EconomyHelper.FormatCoinsFull(amount: number): string
	return Utils.formatWithCommas(amount)
end

-- Calculate training cost
function EconomyHelper.GetTrainingCost(level: number, baseCost: number, multiplier: number): number
	return math.floor(baseCost * (multiplier ^ (level - 1)))
end

-- Calculate strength training cost
function EconomyHelper.GetStrengthCost(level: number): number
	return EconomyHelper.GetTrainingCost(level, Constants.STRENGTH_COST_BASE, Constants.STRENGTH_COST_MULTIPLIER)
end

-- Calculate speed training cost
function EconomyHelper.GetSpeedCost(level: number): number
	return EconomyHelper.GetTrainingCost(level, Constants.SPEED_COST_BASE, Constants.SPEED_COST_MULTIPLIER)
end

-- Calculate egg hatch value
function EconomyHelper.GetEggValue(rarity: string, biome: number): number
	local baseStats = Constants.CREATURE_BASE_STATS[rarity] or Constants.CREATURE_BASE_STATS.Common
	local biomeMult = 1 + (biome - 1) * 0.5
	return math.floor(baseStats.income * 10 * biomeMult)
end

-- Calculate creature income per second
function EconomyHelper.GetCreatureIncome(creature: any): number
	-- creature has baseIncome, level, mutations
	local income = creature.baseIncome or creature.currentIncome or 1
	local levelMult = 1 + (creature.level - 1) * 0.2

	-- Mutation multipliers
	local mutationMult = 1
	for _, mut in ipairs(creature.mutations or {}) do
		if mut == "Shiny" then mutationMult *= 1.5
		elseif mut == "Rainbow" then mutationMult *= 3
		elseif mut == "Cosmic" then mutationMult *= 2
		elseif mut == "Void" then mutationMult *= 2.5 end
	end

	return math.floor(income * levelMult * mutationMult)
end

-- Calculate total player income
function EconomyHelper.GetTotalIncome(creatures: { any }): number
	local total = 0
	for _, creature in ipairs(creatures) do
		total += EconomyHelper.GetCreatureIncome(creature)
	end
	return total
end

-- Calculate steal cooldown reduction
function EconomyHelper.GetStealCooldown(hasShieldMaster: boolean): number
	local base = Constants.STEAL_COOLDOWN
	if hasShieldMaster then
		return math.floor(base * 0.5)
	end
	return base
end

-- Calculate shield duration
function EconomyHelper.GetShieldDuration(hasShieldMaster: boolean): number
	local base = Constants.SHIELD_DURATION
	if hasShieldMaster then
		return math.floor(base * 1.5)
	end
	return base
end

-- Calculate shield cooldown
function EconomyHelper.GetShieldCooldown(hasShieldMaster: boolean): number
	local base = Constants.SHIELD_COOLDOWN
	if hasShieldMaster then
		return math.floor(base * 0.5)
	end
	return base
end

-- Calculate biome unlock cost (coins)
function EconomyHelper.GetBiomeUnlockCost(biomeId: number): number
	return 1000 * (10 ^ (biomeId - 2))
end

-- Calculate rebirth cost
function EconomyHelper.GetRebirthCost(rebirthNumber: number): number
	return Constants.REBIRTH_COST_MULTIPLIER * (2 ^ (rebirthNumber - 1))
end

-- Calculate fusion cost
function EconomyHelper.GetFusionCost(rarity: string): number
	local rarityOrder = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Divine = 7 }
	local index = rarityOrder[rarity] or 1
	return Constants.FUSION_COST_BASE * (2 ^ (index - 1))
end

-- Calculate gamepass price in Robux (placeholder)
function EconomyHelper.GetGamepassPrice(gamepassId: string): number
	return Constants.GAMEPASS_PRICES[gamepassId] or 0
end

-- Apply VIP bonus
function EconomyHelper.ApplyVIPBonus(value: number, isVIP: boolean): number
	if isVIP then
		return math.floor(value * 2)
	end
	return value
end

-- Apply lucky finder bonus
function EconomyHelper.ApplyLuckyBonus(odds: { [string]: number }, hasLucky: boolean): { [string]: number }
	if not hasLucky then return odds end

	local boosted = {}
	for rarity, chance in pairs(odds) do
		boosted[rarity] = chance * 2
	end

	-- Renormalize
	local total = 0
	for _, chance in pairs(boosted) do
		total += chance
	end

	for rarity in pairs(boosted) do
		boosted[rarity] = boosted[rarity] / total * 100
	end

	return boosted
end

-- Get daily reward
function EconomyHelper.GetDailyReward(day: number, isVIP: boolean): { coins: number, gems: number }
	local baseCoins = 100 * day
	local baseGems = math.floor(day / 7) -- 1 gem per week

	if isVIP then
		baseCoins *= 2
		baseGems *= 2
	end

	return {
		coins = baseCoins,
		gems = baseGems,
	}
end

-- Calculate prestige/rebirth bonus
function EconomyHelper.GetRebirthBonus(rebirths: number): number
	return 1 + rebirths * 0.5
end

-- Format time remaining
function EconomyHelper.FormatTimeRemaining(seconds: number): string
	return Utils.formatTime(seconds)
end

-- Check if player can afford
function EconomyHelper.CanAfford(playerCoins: number, cost: number): boolean
	return playerCoins >= cost
end

-- Calculate sell value (percentage of buy)
function EconomyHelper.GetSellValue(buyPrice: number, sellPercent: number?): number
	local percent = sellPercent or 0.5
	return math.floor(buyPrice * percent)
end

-- Economy balance constants (for reference)
EconomyHelper.BALANCE = {
	-- Time to earn certain amounts (at base income)
	TimeToFirstBiome = 300, -- 5 minutes
	TimeToMaxStrength = 3600, -- 1 hour of squats
	TimeToFirstRebirth = 7200, -- 2 hours
	-- Income scaling
	BaseIncomePerSecond = 1,
	MaxIncomePerSecond = 10000,
	-- Coin sinks
	TrainingCostGrowth = 1.5,
	FusionCostGrowth = 2,
	RebirthCostGrowth = 2,
}

return EconomyHelper