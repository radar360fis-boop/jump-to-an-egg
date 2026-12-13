--!strict
-- StealingSystem — Player vs Player egg stealing with shields

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local PlayerDataManager = require(script.Parent.PlayerDataManager)
local Remotes = ReplicatedStorage.Remotes

local StealingSystem = {}

-- Active steal attempts
local stealAttempts: { [Player]: { target: Player, startTime: number, channelTime: number } } = {}
local stealCooldowns: { [Player]: number } = {}

local EggSystem = require(script.Parent.EggSystem)

-- Initialize
function StealingSystem.Initialize()
	print("[StealingSystem] Initializing...")

	-- Cooldown cleanup
	task.spawn(function()
		while true do
			task.wait(10)
			local now = tick()
			for player, cooldownEnd in pairs(stealCooldowns) do
				if now >= cooldownEnd then
					stealCooldowns[player] = nil
				end
			end
		end
	end)

	print("[StealingSystem] Initialized")
end

-- Attempt to steal egg from another player
function StealingSystem.AttemptSteal(thief: Player, target: Player)
	-- Validate
	if thief == target then
		Remotes.ShowNotification:FireClient(thief, {
			type = "Error",
			title = "Invalid Target",
			message = "You cannot steal from yourself!",
			duration = 3,
		})
		return
	end

	-- Check cooldown
	local now = tick()
	if stealCooldowns[thief] and now < stealCooldowns[thief] then
		local remaining = math.ceil(stealCooldowns[thief] - now)
		Remotes.ShowNotification:FireClient(thief, {
			type = "Error",
			title = "Steal on Cooldown",
			message = `Wait {remaining}s before stealing again`,
			duration = 3,
		})
		return
	end

	-- Check if thief already stealing
	if stealAttempts[thief] then
		Remotes.ShowNotification:FireClient(thief, {
			type = "Error",
			title = "Already Stealing",
			message = "Complete your current steal attempt first",
			duration = 3,
		})
		return
	end

	-- Check target has eggs
	local targetData = PlayerDataManager.GetPlayerData(target)
	if not targetData or #targetData.currentEggs == 0 then
		Remotes.ShowNotification:FireClient(thief, {
			type = "Error",
			title = "No Eggs!",
			message = `{target.Name} has no eggs to steal`,
			duration = 3,
		})
		return
	end

	-- Check target shield
	if targetData.shieldActive and now < targetData.shieldEndTime then
		Remotes.ShowNotification:FireClient(thief, {
			type = "Error",
			title = "Shield Active! 🛡️",
			message = `{target.Name} is protected by a shield!`,
			duration = 3,
		})

		-- Notify target
		Remotes.ShowNotification:FireClient(target, {
			type = "Success",
			title = "Shield Blocked Steal! 🛡️",
			message = `{thief.Name} tried to steal but your shield held!`,
			duration = 4,
		})
		return
	end

	-- Check distance
	local thiefChar = thief.Character
	local targetChar = target.Character
	if not thiefChar or not targetChar then return end

	local thiefHRP = thiefChar:FindFirstChild("HumanoidRootPart")
	local targetHRP = targetChar:FindFirstChild("HumanoidRootPart")
	if not thiefHRP or not targetHRP then return end

	local distance = (thiefHRP.Position - targetHRP.Position).Magnitude
	if distance > 15 then
		Remotes.ShowNotification:FireClient(thief, {
			type = "Error",
			title = "Too Far!",
			message = "Get closer to steal!",
			duration = 3,
		})
		return
	end

	-- Start steal channel
	stealAttempts[thief] = {
		target = target,
		startTime = now,
		channelTime = Constants.STEAL_CHANNEL_TIME,
	}

	-- Notify both players
	Remotes.ShowNotification:FireClient(thief, {
		type = "Info",
		title = "Stealing... 🤲",
		message = `Stealing from {target.Name}... {Constants.STEAL_CHANNEL_TIME}s`,
		duration = Constants.STEAL_CHANNEL_TIME,
	})

	Remotes.ShowNotification:FireClient(target, {
		type = "Warning",
		title = "⚠️ BEING STOLEN FROM!",
		message = `{thief.Name} is trying to steal your egg! Move away!`,
		duration = Constants.STEAL_CHANNEL_TIME,
	})

	-- Channel progress
	task.spawn(function()
		local attempt = stealAttempts[thief]
		while attempt and stealAttempts[thief] == attempt do
			task.wait(0.5)
			if not stealAttempts[thief] then break end

			local elapsed = tick() - attempt.startTime
			local remaining = Constants.STEAL_CHANNEL_TIME - elapsed

			if remaining <= 0 then
				StealingSystem.CompleteSteal(thief)
				break
			end

			-- Check distance again
			local thiefChar = thief.Character
			local targetChar = target.Character
			if thiefChar and targetChar then
				local thiefHRP = thiefChar:FindFirstChild("HumanoidRootPart")
				local targetHRP = targetChar:FindFirstChild("HumanoidRootPart")
				if thiefHRP and targetHRP then
					local dist = (thiefHRP.Position - targetHRP.Position).Magnitude
					if dist > 20 then
						StealingSystem.CancelSteal(thief, "Target moved too far")
						break
					end
				end
			end

			-- Check if target died
			local targetHumanoid = targetChar:FindFirstChild("Humanoid")
			if targetHumanoid and targetHumanoid.Health <= 0 then
				StealingSystem.CancelSteal(thief, "Target defeated")
				break
			end

			-- Update progress
			Remotes.ShowNotification:FireClient(thief, {
				type = "Info",
				title = "Stealing... 🤲",
				message = `Stealing from {target.Name}... {math.ceil(remaining)}s`,
				duration = 1,
			})
		end
	end)
end

-- Complete steal
function StealingSystem.CompleteSteal(thief: Player)
	local attempt = stealAttempts[thief]
	if not attempt then return end

	local target = attempt.target
	stealAttempts[thief] = nil

	-- Set cooldown
	stealCooldowns[thief] = tick() + Constants.STEAL_COOLDOWN

	local thiefData = PlayerDataManager.GetPlayerData(thief)
	local targetData = PlayerDataManager.GetPlayerData(target)

	if not thiefData or not targetData or #targetData.currentEggs == 0 then
		Remotes.ShowNotification:FireClient(thief, {
			type = "Error",
			title = "Steal Failed",
			message = "Target has no eggs anymore",
			duration = 3,
		})
		return
	end

	-- Check thief has space
	if #thiefData.currentEggs >= thiefData.maxEggSlots then
		Remotes.ShowNotification:FireClient(thief, {
			type = "Error",
			title = "Inventory Full!",
			message = "No space for stolen egg!",
			duration = 3,
		})
		return
	end

	-- Calculate success chance
	local baseChance = Constants.STEAL_SUCCESS_BASE_CHANCE
	-- VIP bonus
	if table.find(thiefData.ownedGamepasses, "SHIELD_MASTER") then
		baseChance += 0.1
	end

	local success = math.random() < baseChance

	if success then
		-- Steal random egg
		local eggIndex = math.random(1, #targetData.currentEggs)
		local stolenEgg = targetData.currentEggs[eggIndex]
		table.remove(targetData.currentEggs, eggIndex)

		stolenEgg.isStolen = true
		stolenEgg.stolenFrom = target.UserId
		stolenEgg.ownerId = thief.UserId

		PlayerDataManager.AddEgg(thief, stolenEgg)

		-- Return stolen egg to its original nest with FAST respawn (10s)
		EggSystem.ReturnEggToNest(stolenEgg, `stolen by {thief.Name}`)

		thiefData.totalStealsSuccessful += 1
		targetData.totalStealsFailed += 1

		Remotes.ShowNotification:FireClient(thief, {
			type = "Success",
			title = "STEAL SUCCESSFUL! 🎉",
			message = `Stole {stolenEgg.name} from {target.Name}!`,
			duration = 5,
			icon = "🥚",
		})

		Remotes.ShowNotification:FireClient(target, {
			type = "Error",
			title = "EGG STOLEN! 😱",
			message = `{thief.Name} stole your {stolenEgg.name}!`,
			duration = 5,
		})
	else
		thiefData.totalStealsFailed += 1

		Remotes.ShowNotification:FireClient(thief, {
			type = "Error",
			title = "Steal Failed! ❌",
			message = `{target.Name} fought you off!`,
			duration = 3,
		})

		Remotes.ShowNotification:FireClient(target, {
			type = "Success",
			title = "Defended Egg! 🛡️",
			message = `You fought off {thief.Name}!`,
			duration = 4,
		})
	end

	Remotes.DataUpdated:FireClient(thief, thiefData)
	Remotes.DataUpdated:FireClient(target, targetData)
end

-- Cancel steal
function StealingSystem.CancelSteal(thief: Player, reason: string)
	local attempt = stealAttempts[thief]
	if not attempt then return end

	stealAttempts[thief] = nil
	stealCooldowns[thief] = tick() + Constants.STEAL_COOLDOWN

	Remotes.ShowNotification:FireClient(thief, {
		type = "Error",
		title = "Steal Cancelled",
		message = reason,
		duration = 3,
	})

	if attempt.target and attempt.target.Parent then
		Remotes.ShowNotification:FireClient(attempt.target, {
			type = "Info",
			title = "Steal Attempt Ended",
			message = `{thief.Name} stopped stealing: {reason}`,
			duration = 3,
		})
	end
end

-- Activate shield
function StealingSystem.ActivateShield(player: Player)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	local now = tick()

	-- Check cooldown
	if playerData.shieldEndTime > now then
		local remaining = math.ceil(playerData.shieldEndTime - now)
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Shield Active",
			message = `Shield active for {remaining}s more`,
			duration = 3,
		})
		return
	end

	-- Check shield cooldown
	if playerData.stealCooldownEnd > now then
		-- This is actually the shield cooldown
		local cooldownEnd = playerData.stealCooldownEnd
		if cooldownEnd > now then
			local remaining = math.ceil(cooldownEnd - now)
			Remotes.ShowNotification:FireClient(player, {
				type = "Error",
				title = "Shield on Cooldown",
				message = `Wait {remaining}s`,
				duration = 3,
			})
			return
		end
	end

	-- Activate
	playerData.shieldActive = true
	playerData.shieldEndTime = now + Constants.SHIELD_DURATION
	-- Set cooldown for next use
	playerData.stealCooldownEnd = now + Constants.SHIELD_COOLDOWN

	Remotes.ShowNotification:FireClient(player, {
		type = "Success",
		title = "SHIELD ACTIVATED! 🛡️",
		message = `Protected for {Constants.SHIELD_DURATION}s. Cooldown: {Constants.SHIELD_COOLDOWN}s`,
		duration = 4,
	})

	Remotes.DataUpdated:FireClient(player, playerData)

	-- Auto-deactivate
	task.spawn(function()
		task.wait(Constants.SHIELD_DURATION)
		local data = PlayerDataManager.GetPlayerData(player)
		if data then
			data.shieldActive = false
			Remotes.DataUpdated:FireClient(player, data)
			Remotes.ShowNotification:FireClient(player, {
				type = "Info",
				title = "Shield Expired",
				message = "Your shield has faded",
				duration = 3,
			})
		end
	end)
end

-- Get steal status for UI
function StealingSystem.GetStealStatus(player: Player)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return nil end

	local now = tick()

	return {
		shieldActive = playerData.shieldActive,
		shieldTimeRemaining = math.max(0, playerData.shieldEndTime - now),
		shieldCooldownRemaining = math.max(0, playerData.stealCooldownEnd - now),
		stealCooldownRemaining = stealCooldowns[player] and math.max(0, stealCooldowns[player] - now) or 0,
		canSteal = not stealCooldowns[player] or now >= stealCooldowns[player],
	}
end

return StealingSystem