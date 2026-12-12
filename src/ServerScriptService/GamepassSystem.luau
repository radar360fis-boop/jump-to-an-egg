--!strict
-- GamepassSystem — Gamepasses with placeholder IDs (79-499 Robux)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local PlayerDataManager = require(script.Parent.PlayerDataManager)
local Remotes = ReplicatedStorage.Remotes

local GamepassSystem = {}

-- Gamepass definitions
local GAMEPASSES = {
	DOUBLE_TRAIN = {
		id = Constants.GAMEPASS_IDS.DOUBLE_TRAIN,
		name = "Double Training",
		description = "2x gains from all training (squats & speed)",
		price = Constants.GAMEPASS_PRICES.DOUBLE_TRAIN,
		icon = "rbxassetid://10734950309", -- Placeholder
		benefit = "TrainingMultiplier",
		value = 2,
	},
	DOUBLE_SPEED = {
		id = Constants.GAMEPASS_IDS.DOUBLE_SPEED,
		name = "Double Speed",
		description = "Permanent 2x walk speed boost",
		price = Constants.GAMEPASS_PRICES.DOUBLE_SPEED,
		icon = "rbxassetid://10734950309",
		benefit = "SpeedMultiplier",
		value = 2,
	},
	VIP = {
		id = Constants.GAMEPASS_IDS.VIP,
		name = "VIP",
		description = "VIP tag, 2x coins from eggs, exclusive cosmetics",
		price = Constants.GAMEPASS_PRICES.VIP,
		icon = "rbxassetid://10734950309",
		benefit = "VIP",
		value = 2,
	},
	EXTRA_EGG_SLOT = {
		id = Constants.GAMEPASS_IDS.EXTRA_EGG_SLOT,
		name = "Extra Egg Slot",
		description = "+2 additional egg carrying slots",
		price = Constants.GAMEPASS_PRICES.EXTRA_EGG_SLOT,
		icon = "rbxassetid://10734950309",
		benefit = "EggSlots",
		value = 2,
	},
	SHIELD_MASTER = {
		id = Constants.GAMEPASS_IDS.SHIELD_MASTER,
		name = "Shield Master",
		description = "Shield duration +50%, cooldown -50%, steal success +10%",
		price = Constants.GAMEPASS_PRICES.SHIELD_MASTER,
		icon = "rbxassetid://10734950309",
		benefit = "ShieldMaster",
		value = 1.5,
	},
	LUCKY_FINDER = {
		id = Constants.GAMEPASS_IDS.LUCKY_FINDER,
		name = "Lucky Finder",
		description = "2x luck for rare egg finds, better mutation chances",
		price = Constants.GAMEPASS_PRICES.LUCKY_FINDER,
		icon = "rbxassetid://10734950309",
		benefit = "LuckMultiplier",
		value = 2,
	},
	REBIRTH_BOOST = {
		id = Constants.GAMEPASS_IDS.REBIRTH_BOOST,
		name = "Rebirth Boost",
		description = "Start each rebirth with 2x base stats, keep 50% creatures",
		price = Constants.GAMEPASS_PRICES.REBIRTH_BOOST,
		icon = "rbxassetid://10734950309",
		benefit = "RebirthBoost",
		value = 2,
	},
}

-- Owned gamepasses cache
local ownedCache: { [Player]: { string } } = {}

-- Initialize
function GamepassSystem.Initialize()
	print("[GamepassSystem] Initializing...")

	-- Check ownership on player join
	Players.PlayerAdded:Connect(function(player)
		task.wait(3)
		GamepassSystem.CheckOwnership(player)
	end)

	-- Listen for purchases
	MarketplaceService.ProcessReceipt = function(receiptInfo)
		local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		if player then
			for key, gp in pairs(GAMEPASSES) do
				if gp.id == receiptInfo.ProductId then
					GamepassSystem.GrantGamepass(player, key)
					break
				end
			end
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	print("[GamepassSystem] Initialized")
end

-- Check all gamepass ownership for player
function GamepassSystem.CheckOwnership(player: Player)
	local owned = {}

	for key, gp in pairs(GAMEPASSES) do
		local success, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gp.id)
		end)

		if success and owns then
			table.insert(owned, key)
		end
	end

	ownedCache[player] = owned

	-- Update player data
	local playerData = PlayerDataManager.GetPlayerData(player)
	if playerData then
		playerData.ownedGamepasses = owned
		PlayerDataManager.ApplyGamepassEffects(player, playerData)
		Remotes.DataUpdated:FireClient(player, playerData)
	end
end

-- Grant gamepass (after purchase)
function GamepassSystem.GrantGamepass(player: Player, gamepassKey: string)
	local gp = GAMEPASSES[gamepassKey]
	if not gp then return end

	local owned = ownedCache[player] or {}
	if not table.find(owned, gamepassKey) then
		table.insert(owned, gamepassKey)
		ownedCache[player] = owned
	end

	-- Update player data
	local playerData = PlayerDataManager.GetPlayerData(player)
	if playerData then
		playerData.ownedGamepasses = owned
		PlayerDataManager.ApplyGamepassEffects(player, playerData)
		Remotes.DataUpdated:FireClient(player, playerData)
	end

	Remotes.ShowNotification:FireClient(player, {
		type = "Achievement",
		title = "GAMEPASS UNLOCKED! 🎁",
		message = `You now own: {gp.name}!`,
		duration = 5,
		icon = "🎁",
	})
end

-- Purchase gamepass (prompt)
function GamepassSystem.PurchaseGamepass(player: Player, gamepassKey: string)
	local gp = GAMEPASSES[gamepassKey]
	if not gp then return end

	-- Check if already owned
	local owned = ownedCache[player] or {}
	if table.find(owned, gamepassKey) then
		Remotes.ShowNotification:FireClient(player, {
			type = "Info",
			title = "Already Owned",
			message = `You already own {gp.name}!`,
			duration = 3,
		})
		return
	end

	-- Prompt purchase
	MarketplaceService:PromptGamePassPurchase(player, gp.id)
end

-- Get gamepass info
function GamepassSystem.GetGamepassInfo(gamepassKey: string)
	return GAMEPASSES[gamepassKey]
end

-- Get all gamepasses
function GamepassSystem.GetAllGamepasses()
	return GAMEPASSES
end

-- Check if player owns gamepass
function GamepassSystem.PlayerOwnsGamepass(player: Player, gamepassKey: string): boolean
	local owned = ownedCache[player]
	if owned then
		return table.find(owned, gamepassKey) ~= nil
	end

	-- Fallback to data
	local playerData = PlayerDataManager.GetPlayerData(player)
	if playerData then
		return table.find(playerData.ownedGamepasses, gamepassKey) ~= nil
	end

	return false
end

-- Apply gamepass effects to player data
function GamepassSystem.ApplyEffects(playerData: Types.PlayerData)
	-- This is called from PlayerDataManager
	-- Effects are applied dynamically in other systems
end

-- Get training multiplier
function GamepassSystem.GetTrainingMultiplier(player: Player): number
	if GamepassSystem.PlayerOwnsGamepass(player, "DOUBLE_TRAIN") then
		return 2
	end
	return 1
end

-- Get speed multiplier
function GamepassSystem.GetSpeedMultiplier(player: Player): number
	if GamepassSystem.PlayerOwnsGamepass(player, "DOUBLE_SPEED") then
		return 2
	end
	return 1
end

-- Get egg slot bonus
function GamepassSystem.GetEggSlotBonus(player: Player): number
	if GamepassSystem.PlayerOwnsGamepass(player, "EXTRA_EGG_SLOT") then
		return 2
	end
	return 0
end

-- Get VIP multiplier
function GamepassSystem.GetVIPMultiplier(player: Player): number
	if GamepassSystem.PlayerOwnsGamepass(player, "VIP") then
		return 2
	end
	return 1
end

-- Get shield master bonus
function GamepassSystem.GetShieldMasterBonus(player: Player): number
	if GamepassSystem.PlayerOwnsGamepass(player, "SHIELD_MASTER") then
		return 1.5
	end
	return 1
end

-- Get luck multiplier
function GamepassSystem.GetLuckMultiplier(player: Player): number
	if GamepassSystem.PlayerOwnsGamepass(player, "LUCKY_FINDER") then
		return 2
	end
	return 1
end

-- Get rebirth boost
function GamepassSystem.GetRebirthBoost(player: Player): number
	if GamepassSystem.PlayerOwnsGamepass(player, "REBIRTH_BOOST") then
		return 2
	end
	return 1
end

return GamepassSystem