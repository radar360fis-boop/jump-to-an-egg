--!strict
-- DataStore — Wrapper for DataStore with ProfileService-like features

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Constants = require(game.ReplicatedStorage.Shared.Constants)
local Utils = require(game.ReplicatedStorage.Shared.Utils)

local DataStore = {}

-- Configuration
local DATASTORE_NAME = Constants.DATASTORE_NAME
local BACKUP_INTERVAL = 300 -- 5 minutes
local MAX_RETRIES = 3
local RETRY_DELAY = 2

-- Session data
local sessionData: { [string]: any } = {}
local sessionLocked: { [string]: boolean } = {}
local autoSaveConnections: { [string]: RBXScriptConnection } = {}

-- Get DataStore
local function getDataStore(name: string): GlobalDataStore?
	local success, store = pcall(function()
		return DataStoreService:GetDataStore(name)
	end)
	return success and store or nil
end

-- Load data with retries
function DataStore.Load(key: string, defaultValue: any?): any
	local store = getDataStore(DATASTORE_NAME)
	if not store then
		return sessionData[key] or defaultValue
	end

	local fullKey = Constants.DATASTORE_KEY_PREFIX .. key

	for attempt = 1, MAX_RETRIES do
		local success, result = pcall(function()
			return store:GetAsync(fullKey)
		end)

		if success then
			sessionData[key] = result or defaultValue
			return result or defaultValue
		end

		if attempt < MAX_RETRIES then
			task.wait(RETRY_DELAY * attempt)
		end
	end

	-- Fallback to session
	warn(`[DataStore] Failed to load {key}, using session/memory`)
	return sessionData[key] or defaultValue
end

-- Save data with retries
function DataStore.Save(key: string, value: any): boolean
	local store = getDataStore(DATASTORE_NAME)
	if not store then
		sessionData[key] = value
		return true
	end

	local fullKey = Constants.DATASTORE_KEY_PREFIX .. key

	for attempt = 1, MAX_RETRIES do
		local success, err = pcall(function()
			store:SetAsync(fullKey, value)
		end)

		if success then
			sessionData[key] = value
			return true
		end

		if attempt < MAX_RETRIES then
			task.wait(RETRY_DELAY * attempt)
		end
	end

	warn(`[DataStore] Failed to save {key} after {MAX_RETRIES} attempts`)
	return false
end

-- Update data atomically
function DataStore.Update(key: string, updateFunc: (any) -> any): any
	local store = getDataStore(DATASTORE_NAME)
	if not store then
		local current = sessionData[key]
		local new = updateFunc(current)
		sessionData[key] = new
		return new
	end

	local fullKey = Constants.DATASTORE_KEY_PREFIX .. key

	for attempt = 1, MAX_RETRIES do
		local success, result = pcall(function()
			return store:UpdateAsync(fullKey, function(old)
				return updateFunc(old)
			end)
		end)

		if success then
			sessionData[key] = result
			return result
		end

		if attempt < MAX_RETRIES then
			task.wait(RETRY_DELAY * attempt)
		end
	end

	warn(`[DataStore] Failed to update {key}`)
	return nil
end

-- Increment numeric value
function DataStore.Increment(key: string, delta: number): number
	return DataStore.Update(key, function(current)
		return (current or 0) + delta
	end) or delta
end

-- Lock session (prevent concurrent modifications)
function DataStore.LockSession(key: string): boolean
	if sessionLocked[key] then
		return false
	end
	sessionLocked[key] = true
	return true
end

function DataStore.UnlockSession(key: string)
	sessionLocked[key] = nil
end

-- Check if session locked
function DataStore.IsSessionLocked(key: string): boolean
	return sessionLocked[key] == true
end

-- Auto-save setup
function DataStore.StartAutoSave(key: string, getDataFunc: () -> any, interval: number?): RBXScriptConnection
	local saveInterval = interval or Constants.AUTO_SAVE_INTERVAL

	local connection = RunService.Heartbeat:Connect(function()
		-- Use a simple timer
	end)

	-- Better: use task.spawn loop
	task.spawn(function()
		while sessionData[key] ~= nil do
			task.wait(saveInterval)
			if sessionData[key] then
				local data = getDataFunc()
				if data then
					DataStore.Save(key, data)
				end
			else
				break
			end
		end
	end)

	return connection
end

-- Stop auto-save
function DataStore.StopAutoSave(key: string)
	if autoSaveConnections[key] then
		autoSaveConnections[key]:Disconnect()
		autoSaveConnections[key] = nil
	end
end

-- Backup all session data
function DataStore.BackupAll()
	for key, value in pairs(sessionData) do
		DataStore.Save(key, value)
	end
end

-- Clear session data
function DataStore.ClearSession(key: string)
	sessionData[key] = nil
	sessionLocked[key] = nil
	DataStore.StopAutoSave(key)
end

-- Get session data (memory only)
function DataStore.GetSession(key: string): any
	return sessionData[key]
end

-- Set session data (memory only)
function DataStore.SetSession(key: string, value: any)
	sessionData[key] = value
end

-- Ordered DataStore for leaderboards
function DataStore.GetOrderedStore(name: string): GlobalDataStore?
	return getDataStore(name)
end

-- Version info
DataStore.VERSION = "1.0.0"

return DataStore