--!strict
-- RarityCalculator — Odds calculation, roll resolution, Brazil regulation compliance

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Utils = require(ReplicatedStorage.Shared.Utils)

local RarityCalculator = {}

-- Rarity order for sorting
local RARITY_ORDER = {
	Common = 1,
	Uncommon = 2,
	Rare = 3,
	Epic = 4,
	Legendary = 5,
	Mythic = 6,
	Divine = 7,
}

-- Base odds (must be displayed per Brazil regulation)
RarityCalculator.BaseOdds = Constants.RARITY_ODDS

-- Calculate odds with luck multiplier
function RarityCalculator.CalculateOdds(luckMultiplier: number?): { [string]: number }
	local luck = luckMultiplier or 1
	local adjustedWeights: { [string]: number } = {}

	for rarity, baseOdds in pairs(Constants.RARITY_ODDS) do
		local order = RARITY_ORDER[rarity] or 1
		-- Higher luck increases rare odds exponentially
		local weight = baseOdds * (luck ^ (1 / order))
		adjustedWeights[rarity] = weight
	end

	-- Normalize to percentages
	local total = 0
	for _, weight in pairs(adjustedWeights) do
		total += weight
	end

	local odds: { [string]: number } = {}
	for rarity, weight in pairs(adjustedWeights) do
		odds[rarity] = Utils.round(weight / total * 100, 4)
	end

	return odds
end

-- Roll rarity based on odds
function RarityCalculator.RollRarity(odds: { [string]: number }): string
	local roll = math.random() * 100
	local cumulative = 0

	-- Sort by rarity order for consistent results
	local sortedRarities = {}
	for rarity in pairs(odds) do
		table.insert(sortedRarities, rarity)
	end
	table.sort(sortedRarities, function(a, b)
		return (RARITY_ORDER[a] or 99) < (RARITY_ORDER[b] or 99)
	end)

	for _, rarity in ipairs(sortedRarities) do
		cumulative += odds[rarity]
		if roll <= cumulative then
			return rarity
		end
	end

	-- Fallback
	return sortedRarities[1] or "Common"
end

-- Get odds for display (Brazil regulation)
function RarityCalculator.GetDisplayOdds(luckMultiplier: number?): { [string]: string }
	local odds = RarityCalculator.CalculateOdds(luckMultiplier)
	local display: { [string]: string } = {}

	for rarity, chance in pairs(odds) do
		if chance >= 1 then
			display[rarity] = string.format("%.2f%%", chance)
		elseif chance >= 0.01 then
			display[rarity] = string.format("%.4f%%", chance)
		else
			display[rarity] = string.format("%.6f%%", chance)
		end
	end

	return display
end

-- Format odds for UI display
function RarityCalculator.FormatOddsForUI(odds: { [string]: number }): { [string]: string }
	local formatted: { [string]: string } = {}
	for rarity, chance in pairs(odds) do
		formatted[rarity] = string.format("%.2f%%", chance)
	end
	return formatted
end

-- Get rarity color
function RarityCalculator.GetColor(rarity: string): Color3
	return Constants.RARITY_COLORS[rarity] or Color3.new(1, 1, 1)
end

-- Get rarity name with color tag for rich text
function RarityCalculator.GetRichTextName(rarity: string): string
	local color = RarityCalculator.GetColor(rarity)
	local hex = string.format("#%02X%02X%02X", color.R * 255, color.G * 255, color.B * 255)
	return `<font color="{hex}">{rarity}</font>`
end

-- Calculate egg hatch reward based on rarity
function RarityCalculator.GetHatchReward(rarity: string, biome: number): { coins: number, exp: number }
	local baseStats = Constants.CREATURE_BASE_STATS[rarity] or Constants.CREATURE_BASE_STATS.Common
	local biomeMultiplier = 1 + (biome - 1) * 0.5

	return {
		coins = math.floor(baseStats.income * 10 * biomeMultiplier),
		exp = math.floor(baseStats.health * 0.1 * biomeMultiplier),
	}
end

-- Calculate fusion output rarity
function RarityCalculator.GetFusionOutput(inputRarity: string): string?
	local currentIndex = RARITY_ORDER[inputRarity]
	if not currentIndex or currentIndex >= 7 then return nil end

	for rarity, index in pairs(RARITY_ORDER) do
		if index == currentIndex + 1 then
			return rarity
		end
	end
	return nil
end

-- Calculate fusion cost
function RarityCalculator.GetFusionCost(inputRarity: string): number
	local index = RARITY_ORDER[inputRarity] or 1
	return Constants.FUSION_COST_BASE * (2 ^ (index - 1))
end

-- Get rarity tier info for UI
function RarityCalculator.GetRarityInfo(rarity: string)
	local index = RARITY_ORDER[rarity] or 1
	local odds = Constants.RARITY_ODDS[rarity] or 0

	return {
		name = rarity,
		order = index,
		color = Constants.RARITY_COLORS[rarity],
		baseOdds = odds,
		baseOddsPercent = string.format("%.2f%%", odds * 100),
		stats = Constants.CREATURE_BASE_STATS[rarity],
	}
end

-- Get all rarity infos sorted
function RarityCalculator.GetAllRarityInfos()
	local infos = {}
	for rarity in pairs(RARITY_ORDER) do
		table.insert(infos, RarityCalculator.GetRarityInfo(rarity))
	end
	table.sort(infos, function(a, b) return a.order < b.order end)
	return infos
end

-- Validate odds sum to 100%
function RarityCalculator.ValidateOdds(odds: { [string]: number }): boolean
	local sum = 0
	for _, chance in pairs(odds) do
		sum += chance
	end
	return math.abs(sum - 100) < 0.01
end

return RarityCalculator