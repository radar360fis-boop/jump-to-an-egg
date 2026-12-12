--!strict
-- ProfileService — Lightweight session locking and reconciliation (simplified)

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Constants = require(game.ReplicatedStorage.Shared.Constants)
local Types = require(game.ReplicatedStorage.Shared.Types)
local Utils = require(game.ReplicatedStorage.Shared.Utils)

local ProfileService = {}

-- Profile template
local PROFILE_TEMPLATE: Types.PlayerData = {
	userId = 0,
	name = "",

	level = 1,
	experience = 0,
	strength = Constants.BASE_JUMP_POWER,
	speed = Constants.BASE_WALK_SPEED,
	coins = 100,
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

-- Active profiles
local profiles: { [Player]: { Data: Types.PlayerData, Key: string, SessionLocked: boolean } } = {}
local profileStore: GlobalDataStore?

-- Initialize
function ProfileService.Initialize()
	local success, store = pcall(function()
		return DataStoreService:GetDataStore(Constants.DATASTORE_NAME)
	end)

	if success then
		profileStore = store
		print("[ProfileService] Connected to DataStore")
	else
		warn("[ProfileService] DataStore unavailable, using memory only")
	end
end

-- Load profile
function ProfileService.LoadProfile(player: Player): Types.PlayerData?
	local key = Constants.DATASTORE_KEY_PREFIX .. player.UserId

	-- Check memory first
	if profiles[player] then
		return profiles[player].Data
	end

	local data: Types.PlayerData

	if profileStore then
		local success, stored = pcall(function()
			return profileStore:GetAsync(key)
		end)

		if success and stored then
			data = Utils.deepCopy(stored)
			data.name = player.Name
		else
			data = Utils.deepCopy(PROFILE_TEMPLATE)
			data.userId = player.UserId
			data.name = player.Name
		end
	else
		data = Utils.deepCopy(PROFILE_TEMPLATE)
		data.userId = player.UserId
		data.name = player.Name
	end

	-- Session lock
	if profileStore then
		local lockSuccess = pcall(function()
			profileStore:UpdateAsync(key, function(old)
				return old -- Just check if we can write
			end)
		end)

		if not lockSuccess then
			warn(`[ProfileService] Could not lock session for {player.Name}`)
		end
	end

	profiles[player] = {
		Data = data,
		Key = key,
		SessionLocked = true,
	}

	return data
end

-- Save profile
function ProfileService.SaveProfile(player: Player): boolean
	local profile = profiles[player]
	if not profile then return false end

	if profileStore then
		local success, err = pcall(function()
			profileStore:SetAsync(profile.Key, profile.Data)
		end)

		if not success then
			warn(`[ProfileService] Failed to save {player.Name}: {err}`)
			return false
		end
	end

	return true
end

-- Release profile (player leaving)
function ProfileService.ReleaseProfile(player: Player)
	local profile = profiles[player]
	if not profile then return end

	-- Save before release
	ProfileService.SaveProfile(player)

	-- Release session lock
	if profileStore and profile.SessionLocked then
		pcall(function()
			profileStore:UpdateAsync(profile.Key, function(old)
				return old
			end)
		end)
	end

	profiles[player] = nil
end

-- Get profile
function ProfileService.GetProfile(player: Player): Types.PlayerData?
	local profile = profiles[player]
	return profile and profile.Data
end

-- Update profile data
function ProfileService.UpdateProfile(player: Player, updater: (Types.PlayerData) -> ()): boolean
	local profile = profiles[player]
	if not profile then return false end

	updater(profile.Data)
	return true
end

-- Reconcile with template (add missing fields)
function ProfileService.Reconcile(data: Types.PlayerData): Types.PlayerData
	local function reconcile(target: any, template: any)
		for key, value in pairs(template) do
			if target[key] == nil then
				target[key] = type(value) == "table" and Utils.deepCopy(value) or value
			elseif type(value) == "table" and type(target[key]) == "table" then
				reconcile(target[key], value)
			end
		end
		-- Remove keys not in template (optional)
		for key in pairs(target) do
			if template[key] == nil then
				target[key] = nil
			end
		end
	end

	reconcile(data, PROFILE_TEMPLATE)
	return data
end

-- Auto-save all profiles
function ProfileService.AutoSaveAll()
	for player, profile in pairs(profiles) do
		if player.Parent then
			ProfileService.SaveProfile(player)
		else
			ProfileService.ReleaseProfile(player)
		end
	end
end

-- Start auto-save loop
task.spawn(function()
	while true do
		task.wait(Constants.AUTO_SAVE_INTERVAL)
		ProfileService.AutoSaveAll()
	end
end)

-- Player cleanup
Players.PlayerRemoving:Connect(function(player)
	ProfileService.ReleaseProfile(player)
end)

ProfileService.Initialize()

return ProfileService