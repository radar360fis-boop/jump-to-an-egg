--!strict
-- TrainingSystem — Squat training with leg weights (frog locomotion focus)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local PlayerDataManager = require(script.Parent.PlayerDataManager)
local Remotes = ReplicatedStorage.Remotes

local TrainingSystem = {}

-- Weight definitions (leg weights for squat training)
local WEIGHTS = {
	{
		id = "none",
		name = "No Weights",
		description = "Base training, no equipment",
		multiplier = 1.0,
		cost = 0,
		levelReq = 1,
		visual = "",
	},
	{
		id = "ankle_1kg",
		name = "1kg Ankle Weights",
		description = "Light weights for beginners",
		multiplier = 1.25,
		cost = 500,
		levelReq = 5,
		visual = "AnkleWeights_1kg",
	},
	{
		id = "ankle_2kg",
		name = "2kg Ankle Weights",
		description = "Standard training weights",
		multiplier = 1.5,
		cost = 2000,
		levelReq = 15,
		visual = "AnkleWeights_2kg",
	},
	{
		id = "ankle_5kg",
		name = "5kg Ankle Weights",
		description = "Heavy weights for serious trainers",
		multiplier = 2.0,
		cost = 10000,
		levelReq = 30,
		visual = "AnkleWeights_5kg",
	},
	{
		id = "ankle_10kg",
		name = "10kg Ankle Weights",
		description = "Elite weights for masters",
		multiplier = 3.0,
		cost = 50000,
		levelReq = 50,
		visual = "AnkleWeights_10kg",
	},
	{
		id = "titan_greaves",
		name = "Titan's Greaves",
		description = "Legendary weights of the ancients",
		multiplier = 5.0,
		cost = 500000,
		levelReq = 75,
		visual = "TitanGreaves",
	},
}

-- Server-side squat validation constants
local MIN_SQUAT_DURATION = 0.5 -- Minimum time holding squat (seconds)
local MAX_SQUAT_DURATION = 3.0 -- Maximum time to hold before auto-complete
local SQUAT_RATE_LIMIT = 0.8   -- Minimum time between completed squats (seconds)

-- Player squat state (server-authoritative)
local playerSquatState: { [Player]: {
	count: number,
	lastSquatTime: number,
	squatStartTime: number,      -- os.clock() when squat started
	isSquatting: boolean,
	currentWeightId: string,
	equippedWeight: typeof(WEIGHTS)[1],
	sessionGain: number,
} } = {}

-- Initialize
function TrainingSystem.Initialize()
	print("[TrainingSystem] Initializing...")

	-- Listen for squat input from clients (state changes: began/ended)
	Remotes.SquatProgress.OnServerEvent:Connect(function(player: Player, data: any)
		TrainingSystem.HandleSquatInput(player, data)
	end)

	-- Weight equip request
	Remotes.WeightEquipped.OnServerEvent:Connect(function(player: Player, weightId: string)
		TrainingSystem.EquipWeight(player, weightId)
	end)

	print("[TrainingSystem] Initialized")
end

-- Handle squat input (from client animation) - Server validates timing
function TrainingSystem.HandleSquatInput(player: Player, data: any)
	local state = playerSquatState[player]
	if not state then
		state = {
			count = 0,
			lastSquatTime = 0,
			squatStartTime = 0,
			isSquatting = false,
			currentWeightId = "none",
			equippedWeight = WEIGHTS[1],
			sessionGain = 0,
		}
		playerSquatState[player] = state
	end

	local now = os.clock() -- Use os.clock() for precise server-side timing

	-- Handle different data formats from client
	local isSquatting: boolean
	local isMobileJump = false

	if type(data) == "table" then
		-- New format from mobile/UIController: { mobileJump = true, state = "began"/"ended" }
		if data.mobileJump then
			isMobileJump = true
			isSquatting = (data.state == "began")
		else
			isSquatting = data.isSquatting or false
		end
	elseif type(data) == "boolean" then
		-- Legacy format from FrogLocomotion: true/false
		isSquatting = data
	else
		return -- Invalid data
	end

	if isSquatting and not state.isSquatting then
		-- Started squat (going down) - record server time
		state.isSquatting = true
		state.squatStartTime = now
		-- Notify client squat started (for UI feedback)
		Remotes.SquatProgress:FireClient(player, true)

	elseif not isSquatting and state.isSquatting then
		-- Completed squat (came back up) - VALIDATE on server
		local holdDuration = now - state.squatStartTime
		state.isSquatting = false

		-- Validate minimum hold duration (prevent tap-spam)
		if holdDuration < MIN_SQUAT_DURATION then
			Remotes.SquatProgress:FireClient(player, false) -- Squat too short
			return
		end

		-- Validate rate limit (minimum time between completed squats)
		if now - state.lastSquatTime < SQUAT_RATE_LIMIT then
			Remotes.SquatProgress:FireClient(player, false) -- Too fast
			return
		end

		-- Validate maximum hold duration (auto-complete if held too long)
		if holdDuration > MAX_SQUAT_DURATION then
			holdDuration = MAX_SQUAT_DURATION
		end

		state.lastSquatTime = now

		-- Process completed squat with validated hold duration
		TrainingSystem.ProcessSquat(player, state, holdDuration)
	end
end

-- Process a completed squat (server-authoritative with validated hold duration)
function TrainingSystem.ProcessSquat(player: Player, state: typeof(playerSquatState)[Player], holdDuration: number)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	state.count += 1

	-- Calculate gain - optionally scale with hold duration (longer hold = slightly more gain)
	local baseGain = Constants.STRENGTH_GAIN_PER_TRAIN
	local weightMultiplier = state.equippedWeight.multiplier
	local levelMultiplier = 1 + (playerData.strengthLevel - 1) * 0.1
	local rebirthMultiplier = playerData.rebirthMultiplier

	-- Small bonus for longer holds (capped at 1.2x for MAX_SQUAT_DURATION)
	local holdBonus = 1.0 + math.clamp((holdDuration - MIN_SQUAT_DURATION) / (MAX_SQUAT_DURATION - MIN_SQUAT_DURATION), 0, 1) * 0.2

	local totalGain = math.floor(baseGain * weightMultiplier * levelMultiplier * rebirthMultiplier * holdBonus)

	-- Apply strength gain
	playerData.strength += totalGain
	playerData.strength = math.min(playerData.strength, Constants.MAX_JUMP_POWER)

	-- Cap at max
	if playerData.strength >= Constants.MAX_JUMP_POWER then
		totalGain = 0
		Remotes.ShowNotification:FireClient(player, {
			type = "Achievement",
			title = "MAX STRENGTH REACHED! 💪",
			message = "You've reached the maximum jump power!",
			duration = 5,
		})
	end

	state.sessionGain += totalGain

	-- Update character immediately
	PlayerDataManager.ApplyPlayerStats(player, player.Character)

	-- Fire progress event to client for UI feedback
	Remotes.SquatProgress:FireClient(player, {
		count = state.count,
		gain = totalGain,
		totalGain = state.sessionGain,
		holdDuration = holdDuration, -- Send back validated hold time
		weightName = state.equippedWeight.name,
		weightMultiplier = state.equippedWeight.multiplier,
		currentStrength = playerData.strength,
		maxStrength = Constants.MAX_JUMP_POWER,
		level = playerData.strengthLevel,
	})

	-- Check level up
	local xpForNextLevel = playerData.strengthLevel * 100
	if state.count >= xpForNextLevel then
		TrainingSystem.LevelUpStrength(player)
	end

	-- Update player data
	Remotes.DataUpdated:FireClient(player, playerData)
end

-- Level up strength
function TrainingSystem.LevelUpStrength(player: Player)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	playerData.strengthLevel += 1

	Remotes.ShowNotification:FireClient(player, {
		type = "Achievement",
		title = "STRENGTH LEVEL UP! 📈",
		message = `Squat Level {playerData.strengthLevel} reached! Each squat now gives more power!`,
		duration = 5,
	})

	Remotes.DataUpdated:FireClient(player, playerData)
end

-- Equip weight
function TrainingSystem.EquipWeight(player: Player, weightId: string)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	local weight = nil
	for _, w in ipairs(WEIGHTS) do
		if w.id == weightId then
			weight = w
			break
		end
	end

	if not weight then return end

	-- Check level requirement
	if playerData.strengthLevel < weight.levelReq then
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Level Too Low",
			message = `Requires Squat Level {weight.levelReq}`,
			duration = 3,
		})
		return
	end

	-- Check cost (if not free)
	if weight.cost > 0 and playerData.coins < weight.cost then
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Not Enough Coins",
			message = `Costs {Utils.formatNumber(weight.cost)} coins`,
			duration = 3,
		})
		return
	end

	-- Purchase if needed
	if weight.cost > 0 then
		playerData.coins -= weight.cost
	end

	-- Equip
	local state = playerSquatState[player]
	if not state then
		state = {
			count = 0,
			lastSquatTime = 0,
			isSquatting = false,
			currentWeightId = "none",
			equippedWeight = WEIGHTS[1],
			sessionGain = 0,
		}
		playerSquatState[player] = state
	end

	state.currentWeightId = weightId
	state.equippedWeight = weight

	-- Update visual on character
	TrainingSystem.UpdateWeightVisual(player, weight)

	Remotes.WeightEquipped:FireClient(player, weight)
	Remotes.DataUpdated:FireClient(player, playerData)

	Remotes.ShowNotification:FireClient(player, {
		type = "Success",
		title = "Weight Equipped!",
		message = `Now using {weight.name} (×{weight.multiplier} gain)`,
		duration = 3,
	})
end

-- Update weight visual on character
function TrainingSystem.UpdateWeightVisual(player: Player, weight: typeof(WEIGHTS)[1])
	local character = player.Character
	if not character then return end

	-- Remove old weight visuals
	for _, child in ipairs(character:GetChildren()) do
		if child.Name:find("WeightVisual") or child.Name:find("AnkleWeight") or child.Name:find("TitanGreaves") then
			child:Destroy()
		end
	end

	if weight.id == "none" then return end

	-- Create new visual (simple parts on legs)
	for _, legName in ipairs({ "LeftLeg", "RightLeg" }) do
		local leg = character:FindFirstChild(legName)
		if leg then
			local visual = Instance.new("Part")
			visual.Name = `WeightVisual_{weight.id}`
			visual.Size = Vector3.new(1.2, 0.8, 1.2)
			visual.Material = Enum.Material.Metal
			visual.Color = Color3.fromRGB(100, 100, 120)
			visual.Massless = true
			visual.CanCollide = false
			visual.Parent = character

			local weld = Instance.new("WeldConstraint")
			weld.Part0 = leg
			weld.Part1 = visual
			weld.Parent = visual

			-- Position at ankle
			visual.CFrame = leg.CFrame * CFrame.new(0, -leg.Size.Y/2 - 0.4, 0)
		end
	end
end

-- Get available weights for player
function TrainingSystem.GetAvailableWeights(player: Player): { typeof(WEIGHTS)[1] }
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return {} end

	local available = {}
	for _, weight in ipairs(WEIGHTS) do
		if playerData.strengthLevel >= weight.levelReq then
			table.insert(available, weight)
		end
	end
	return available
end

-- Get current weight
function TrainingSystem.GetCurrentWeight(player: Player): typeof(WEIGHTS)[1]
	local state = playerSquatState[player]
	if state then
		return state.equippedWeight
	end
	return WEIGHTS[1]
end

-- Get squat stats for UI
function TrainingSystem.GetSquatStats(player: Player)
	local state = playerSquatState[player]
	local playerData = PlayerDataManager.GetPlayerData(player)

	if not state or not playerData then
		return {
			count = 0,
			level = 1,
			gainPerSquat = Constants.STRENGTH_GAIN_PER_TRAIN,
			weightName = "No Weights",
			weightMultiplier = 1.0,
			currentStrength = Constants.BASE_JUMP_POWER,
			maxStrength = Constants.MAX_JUMP_POWER,
			progressToNextLevel = 0,
			availableWeights = { WEIGHTS[1] },
		}
	end

	local baseGain = Constants.STRENGTH_GAIN_PER_TRAIN
	local weightMultiplier = state.equippedWeight.multiplier
	local levelMultiplier = 1 + (playerData.strengthLevel - 1) * 0.1
	local rebirthMultiplier = playerData.rebirthMultiplier
	local gainPerSquat = math.floor(baseGain * weightMultiplier * levelMultiplier * rebirthMultiplier)

	local xpForNextLevel = playerData.strengthLevel * 100
	local progress = state.count % xpForNextLevel / xpForNextLevel

	return {
		count = state.count,
		level = playerData.strengthLevel,
		gainPerSquat = gainPerSquat,
		weightName = state.equippedWeight.name,
		weightMultiplier = state.equippedWeight.multiplier,
		currentStrength = playerData.strength,
		maxStrength = Constants.MAX_JUMP_POWER,
		progressToNextLevel = progress,
		availableWeights = TrainingSystem.GetAvailableWeights(player),
	}
end

-- Speed training (treadmill - secondary)
function TrainingSystem.TrainSpeed(player: Player)
	local playerData = PlayerDataManager.GetPlayerData(player)
	if not playerData then return end

	local cost = Constants.SPEED_COST_BASE * (Constants.SPEED_COST_MULTIPLIER ^ (playerData.speedLevel - 1))
	cost = math.floor(cost)

	if playerData.coins < cost then
		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "Not Enough Coins",
			message = `Speed training costs {Utils.formatNumber(cost)} coins`,
			duration = 3,
		})
		return
	end

	playerData.coins -= cost
	playerData.speed += Constants.SPEED_GAIN_PER_TRAIN
	playerData.speed = math.min(playerData.speed, Constants.MAX_WALK_SPEED)

	PlayerDataManager.ApplyPlayerStats(player, player.Character)

	-- Check level up
	if playerData.speed % 10 == 0 then
		playerData.speedLevel += 1
		Remotes.ShowNotification:FireClient(player, {
			type = "Achievement",
			title = "SPEED LEVEL UP! 🏃",
			message = `Speed Level {playerData.speedLevel} reached!`,
			duration = 4,
		})
	end

	Remotes.DataUpdated:FireClient(player, playerData)

	Remotes.ShowNotification:FireClient(player, {
		type = "Success",
		title = "Speed Training Complete!",
		message = `Speed increased to {playerData.speed}!`,
		duration = 3,
	})
end

-- Strength training (legacy pull-up bar - kept for compatibility)
function TrainingSystem.TrainStrength(player: Player)
	-- Redirect to squat training info
	Remotes.ShowNotification:FireClient(player, {
		type = "Info",
		title = "Use Squat Training! 🏋️",
		message = "Go to the Training Area and squat (press C / crouch) to build leg strength!",
		duration = 4,
	})
end

return TrainingSystem