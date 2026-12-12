--!strict
-- LeaderboardSystem — Global leaderboards for coins, height, creatures, rebirths, level

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local PlayerDataManager = require(script.Parent.PlayerDataManager)
local Remotes = ReplicatedStorage.Remotes

local LeaderboardSystem = {}

-- DataStores for leaderboards
local leaderboardStores: { [string]: GlobalDataStore } = {}
local cachedLeaderboards: { [string]: { Types.LeaderboardEntry } } = {}
local useMemoryFallback = false
local memoryLeaderboards: { [string]: { Types.LeaderboardEntry } } = {}

-- Leaderboard types
local LEADERBOARD_TYPES = {
	"Coins",
	"Height",
	"Creatures",
	"Rebirths",
	"Level",
}

-- Initialize
function LeaderboardSystem.Initialize()
	print("[LeaderboardSystem] Initializing...")

	-- Try to connect DataStores
	for _, statType in ipairs(LEADERBOARD_TYPES) do
		local success, store = pcall(function()
			return DataStoreService:GetOrderedDataStore(`JumpToAnEgg_{statType}`)
		end)

		if success and store then
			leaderboardStores[statType] = store
		else
			useMemoryFallback = true
		end
	end

	-- Start update loop
	task.spawn(LeaderboardSystem.UpdateLoop)

	print("[LeaderboardSystem] Initialized")
end

-- Update loop
function LeaderboardSystem.UpdateLoop()
	while true do
		task.wait(60) -- Update every minute

		for _, player in ipairs(Players:GetPlayers()) do
			LeaderboardSystem.UpdatePlayerEntry(player)
		end

		-- Refresh cache
		LeaderboardSystem.RefreshCache()
	end
end

-- Update single player entry
function LeaderboardSystem.UpdatePlayerEntry(player: Player)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	local entries = {
		Coins = playerData.coins,
		Height = playerData.highestHeightReached,
		Creatures = #playerData.creatures,
		Rebirths = playerData.rebirths,
		Level = playerData.level,
	}

	for statType, value in pairs(entries) do
		if useMemoryFallback or not leaderboardStores[statType] then
			-- Memory fallback
			if not memoryLeaderboards[statType] then
				memoryLeaderboards[statType] = {}
			end

			-- Remove old entry
			local entries = memoryLeaderboards[statType]
			for i = #entries, 1, -1 do
				if entries[i].userId == player.UserId then
					table.remove(entries, i)
				end
			end

			-- Add new entry
			table.insert(entries, {
				userId = player.UserId,
				name = player.Name,
				value = value,
				rank = 0,
				statType = statType,
			})

			-- Sort
			table.sort(entries, function(a, b) return a.value > b.value end)

			-- Update ranks
			for i, entry in ipairs(entries) do
				entry.rank = i
			end
		else
			-- DataStore
			local store = leaderboardStores[statType]
			pcall(function()
				store:SetAsync(tostring(player.UserId), value)
			end)
		end
	end
end

-- Refresh cached leaderboards
function LeaderboardSystem.RefreshCache()
	for _, statType in ipairs(LEADERBOARD_TYPES) do
		if useMemoryFallback or not leaderboardStores[statType] then
			cachedLeaderboards[statType] = memoryLeaderboards[statType] or {}
		else
			local store = leaderboardStores[statType]
			local success, pages = pcall(function()
				return store:GetSortedAsync(false, 100)
			end)

			if success then
				local entries: { Types.LeaderboardEntry } = {}
				local currentPage = pages
				local count = 0

				while currentPage and count < 100 do
					local pageItems = currentPage:GetCurrentPage()
					for _, item in ipairs(pageItems) do
						count += 1
						table.insert(entries, {
							userId = tonumber(item.key) or 0,
							name = `Player_{item.key}`,
							value = item.value,
							rank = count,
							statType = statType,
						})
						if count >= 100 then break end
					end

					if count >= 100 then break end
					currentPage = pages:AdvanceToNextPageAsync()
				end

				cachedLeaderboards[statType] = entries
			end
		end
	end
end

-- Get leaderboard
function LeaderboardSystem.GetLeaderboard(statType: string): { Types.LeaderboardEntry }
	return cachedLeaderboards[statType] or {}
end

-- Get player rank
function LeaderboardSystem.GetPlayerRank(player: Player, statType: string): number?
	local entries = cachedLeaderboards[statType]
	if not entries then return nil end

	for _, entry in ipairs(entries) do
		if entry.userId == player.UserId then
			return entry.rank
		end
	end
	return nil
end

-- Get top player
function LeaderboardSystem.GetTopPlayer(statType: string): Types.LeaderboardEntry?
	local entries = cachedLeaderboards[statType]
	if entries and #entries > 0 then
		return entries[1]
	end
	return nil
end

-- Remote handler
Remotes.RequestLeaderboard.OnServerInvoke = function(player: Player, statType: string)
	return LeaderboardSystem.GetLeaderboard(statType)
end

return LeaderboardSystem