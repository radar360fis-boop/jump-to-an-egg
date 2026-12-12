--!strict
-- ChaserSystem — Perseguidores por bioma (Águia, Gárgula, Entidade Cósmica)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local PathfindingService = game:GetService("PathfindingService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local MapBuilder = require(script.Parent.MapBuilder)
local Remotes = ReplicatedStorage.Remotes

local ChaserSystem = {}

-- Active chasers
local activeChasers: { [Player]: { model: Model, biomeId: number, targetEggId: string?, lastAttack: number } } = {}
local chaserModels: { [number]: Model } = {}

-- Chaser configurations
local CHASER_CONFIGS = {
	[2] = { -- Sky - Giant Eagle
		name = "Sky Guardian",
		speed = 35,
		damage = 25,
		attackRange = 15,
		attackCooldown = 2,
		flightHeight = 50,
		modelName = "GiantEagle",
		color = Color3.fromRGB(139, 69, 19),
		scale = 3,
		soundId = "rbxassetid://9120386436", -- Eagle screech
	},
	[3] = { -- Building - Stone Gargoyle
		name = "Stone Gargoyle",
		speed = 30,
		damage = 35,
		attackRange = 12,
		attackCooldown = 2.5,
		flightHeight = 0,
		modelName = "Gargoyle",
		color = Color3.fromRGB(100, 100, 100),
		scale = 2.5,
		soundId = "rbxassetid://9120386436",
	},
	[4] = { -- Galaxy - Void Stalker
		name = "Void Stalker",
		speed = 40,
		damage = 50,
		attackRange = 20,
		attackCooldown = 1.5,
		flightHeight = 30,
		modelName = "CosmicEntity",
		color = Color3.fromRGB(60, 20, 100),
		scale = 2,
		soundId = "rbxassetid://9120386436",
	},
}

-- Initialize
function ChaserSystem.Initialize()
	print("[ChaserSystem] Initializing...")

	-- Create chaser models in ServerStorage
	ChaserSystem.CreateChaserModels()

	-- Main chase loop
	RunService.Heartbeat:Connect(ChaserSystem.UpdateChasers)

	print("[ChaserSystem] Initialized")
end

-- Create chaser models
function ChaserSystem.CreateChaserModels()
	local serverStorage = game:GetService("ServerStorage")
	local chaserFolder = serverStorage:FindFirstChild("ChaserModels")
	if not chaserFolder then
		chaserFolder = Instance.new("Folder")
		chaserFolder.Name = "ChaserModels"
		chaserFolder.Parent = serverStorage
	end

	for biomeId, config in pairs(CHASER_CONFIGS) do
		local model = Instance.new("Model")
		model.Name = config.modelName

		-- Create humanoid
		local humanoid = Instance.new("Humanoid")
		humanoid.MaxHealth = 500
		humanoid.Health = 500
		humanoid.WalkSpeed = config.speed
		humanoid.JumpPower = 0
		humanoid.Parent = model

		-- Root part
		local rootPart = Instance.new("Part")
		rootPart.Name = "HumanoidRootPart"
		rootPart.Size = Vector3.new(4, 4, 4) * config.scale
		rootPart.Material = Enum.Material.Neon
		rootPart.Color = config.color
		rootPart.Anchored = false
		rootPart.CanCollide = true
		rootPart.Massless = false
		rootPart.Parent = model

		-- Body parts based on type
		if biomeId == 2 then -- Eagle
			ChaserSystem.CreateEagleModel(model, config)
		elseif biomeId == 3 then -- Gargoyle
			ChaserSystem.CreateGargoyleModel(model, config)
		elseif biomeId == 4 then -- Void
			ChaserSystem.CreateVoidModel(model, config)
		end

		-- Primary part
		model.PrimaryPart = rootPart

		chaserModels[biomeId] = model
		model.Parent = chaserFolder
	end
end

-- Eagle model
function ChaserSystem.CreateEagleModel(model: Model, config: typeof(CHASER_CONFIGS)[2])
	local root = model.HumanoidRootPart

	-- Wings
	for _, side in ipairs({ "Left", "Right" }) do
		local wing = Instance.new("Part")
		wing.Name = side .. "Wing"
		wing.Size = Vector3.new(8, 1, 4) * config.scale
		wing.Material = Enum.Material.SmoothPlastic
		wing.Color = config.color
		wing.Parent = model

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = wing
		weld.Parent = wing

		local offset = side == "Left" and -5 or 5
		wing.CFrame = root.CFrame * CFrame.new(offset * config.scale, 1 * config.scale, 0)
	end

	-- Head
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(2, 2, 3) * config.scale
	head.Material = Enum.Material.SmoothPlastic
	head.Color = Color3.fromRGB(255, 165, 0) -- Beak color
	head.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = head
	weld.Parent = head
	head.CFrame = root.CFrame * CFrame.new(0, 2 * config.scale, 4 * config.scale)

	-- Eyes
	for _, side in ipairs({ "Left", "Right" }) do
		local eye = Instance.new("Part")
		eye.Name = side .. "Eye"
		eye.Size = Vector3.new(0.5, 0.5, 0.5) * config.scale
		eye.Material = Enum.Material.Neon
		eye.Color = Color3.fromRGB(255, 0, 0)
		eye.Shape = Enum.PartType.Ball
		eye.Parent = model

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = eye
		weld.Parent = eye

		local offset = side == "Left" and -0.7 or 0.7
		eye.CFrame = head.CFrame * CFrame.new(offset * config.scale, 0.5 * config.scale, 1.5 * config.scale)
	end
end

-- Gargoyle model
function ChaserSystem.CreateGargoyleModel(model: Model, config: typeof(CHASER_CONFIGS)[3])
	local root = model.HumanoidRootPart

	-- Wings (stone)
	for _, side in ipairs({ "Left", "Right" }) do
		local wing = Instance.new("Part")
		wing.Name = side .. "Wing"
		wing.Size = Vector3.new(6, 0.5, 5) * config.scale
		wing.Material = Enum.Material.Slate
		wing.Color = config.color
		wing.Parent = model

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = wing
		weld.Parent = wing

		local offset = side == "Left" and -4 or 4
		wing.CFrame = root.CFrame * CFrame.new(offset * config.scale, 1.5 * config.scale, 0)
		wing.Orientation = Vector3.new(0, 0, side == "Left" and -30 or 30)
	end

	-- Head
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(2.5, 2.5, 2.5) * config.scale
	head.Material = Enum.Material.Slate
	head.Color = config.color
	head.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = head
	weld.Parent = head
	head.CFrame = root.CFrame * CFrame.new(0, 2.5 * config.scale, 2 * config.scale)

	-- Glowing eyes
	for _, side in ipairs({ "Left", "Right" }) do
		local eye = Instance.new("Part")
		eye.Name = side .. "Eye"
		eye.Size = Vector3.new(0.6, 0.6, 0.6) * config.scale
		eye.Material = Enum.Material.Neon
		eye.Color = Color3.fromRGB(255, 50, 50)
		eye.Shape = Enum.PartType.Ball
		eye.Parent = model

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = eye
		weld.Parent = eye

		local offset = side == "Left" and -0.8 or 0.8
		eye.CFrame = head.CFrame * CFrame.new(offset * config.scale, 0.5 * config.scale, 1.2 * config.scale)
	end

	-- Claws
	for _, leg in ipairs({ "LeftLeg", "RightLeg" }) do
		local claw = Instance.new("Part")
		claw.Name = leg .. "Claw"
		claw.Size = Vector3.new(1, 2, 1) * config.scale
		claw.Material = Enum.Material.Slate
		claw.Color = Color3.fromRGB(50, 50, 50)
		claw.Parent = model

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = claw
		weld.Parent = claw

		local offset = leg == "LeftLeg" and -2 or 2
		claw.CFrame = root.CFrame * CFrame.new(offset * config.scale, -3 * config.scale, 2 * config.scale)
	end
end

-- Void entity model
function ChaserSystem.CreateVoidModel(model: Model, config: typeof(CHASER_CONFIGS)[4])
	local root = model.HumanoidRootPart

	-- Core
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Size = Vector3.new(3, 3, 3) * config.scale
	core.Material = Enum.Material.Neon
	core.Color = config.color
	core.Shape = Enum.PartType.Ball
	core.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = core
	weld.Parent = core
	core.CFrame = root.CFrame

	-- Orbiting particles
	for i = 1, 6 do
		local particle = Instance.new("Part")
		particle.Name = `Orbit_{i}`
		particle.Size = Vector3.new(0.8, 0.8, 0.8) * config.scale
		particle.Material = Enum.Material.Neon
		particle.Color = Color3.fromRGB(100, 50, 200)
		particle.Shape = Enum.PartType.Ball
		particle.Parent = model

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = particle
		weld.Parent = particle

		task.spawn(function()
			local angle = (i / 6) * math.pi * 2
			while particle.Parent do
				angle += 0.02
				local radius = 5 * config.scale
				particle.CFrame = root.CFrame * CFrame.new(math.cos(angle) * radius, math.sin(angle * 0.7) * radius, math.sin(angle) * radius)
				task.wait()
			end
		end)
	end

	-- Trail particles
	local attachment = Instance.new("Attachment")
	attachment.Parent = root

	local trail = Instance.new("ParticleEmitter")
	trail.Color = ColorSequence.new(config.color, Color3.fromRGB(100, 50, 200))
	trail.Size = NumberSequence.new(1 * config.scale, 0)
	trail.Lifetime = NumberRange.new(0.5, 1)
	trail.Rate = 50
	trail.Speed = NumberRange.new(0, 5)
	trail.SpreadAngle = Vector2.new(180, 180)
	trail.Parent = attachment
end

-- Alert chaser when player picks up egg in biome
function ChaserSystem.AlertChaser(player: Player, biomeId: number)
	local config = CHASER_CONFIGS[biomeId]
	if not config then return end

	-- Check if player already has a chaser
	if activeChasers[player] then return end

	-- Get chaser spawn point
	local chasersFolder = Workspace:FindFirstChild("Chasers")
	if not chasersFolder then return end

	local spawnPart = chasersFolder:FindFirstChild(`ChaserSpawn_{config.modelName}`)
	if not spawnPart then return end

	-- Clone chaser model
	local model = chaserModels[biomeId]:Clone()
	model.Parent = Workspace.Chasers
	model:SetPrimaryPartCFrame(spawnPart.CFrame + Vector3.new(0, config.flightHeight, 0))

	-- Setup humanoid
	local humanoid = model:FindFirstChild("Humanoid") :: Humanoid?
	if humanoid then
		humanoid.WalkSpeed = config.speed
	end

	-- Store active chaser
	activeChasers[player] = {
		model = model,
		biomeId = biomeId,
		targetEggId = nil,
		lastAttack = 0,
	}

	-- Warn player
	Remotes.ChaserAlert:FireClient(player, {
		biomeId = biomeId,
		chaserName = config.name,
		message = `⚠️ {config.name} has been awakened! It's hunting you!`,
		duration = 5,
	})

	-- Play sound
	local sound = Instance.new("Sound")
	sound.SoundId = config.soundId
	sound.Volume = 1
	sound.PlayOnRemove = true
	sound.Parent = model
	sound:Destroy() -- Play on remove

	print(`[ChaserSystem] {config.name} alerted for {player.Name} in biome {biomeId}`)
end

-- Update all active chasers
function ChaserSystem.UpdateChasers(deltaTime: number)
	for player, chaserData in pairs(activeChasers) do
		if not player.Parent then
			ChaserSystem.RemoveChaser(player)
			continue
		end

		local character = player.Character
		if not character then continue end

		local hrp = character:FindFirstChild("HumanoidRootPart")
		if not hrp then continue end

		local model = chaserData.model
		if not model.Parent then
			activeChasers[player] = nil
			continue
		end

		local rootPart = model.PrimaryPart
		if not rootPart then continue end

		local config = CHASER_CONFIGS[chaserData.biomeId]
		if not config then continue end

		-- Calculate direction to player
		local toPlayer = (hrp.Position - rootPart.Position)
		local distance = toPlayer.Magnitude

		-- Move toward player
		if distance > config.attackRange then
			-- Simple movement (no pathfinding for performance)
			local direction = toPlayer.Unit
			local targetPos = rootPart.Position + direction * config.speed * deltaTime

			-- Maintain flight height for flying chasers
			if config.flightHeight > 0 then
				targetPos = Vector3.new(targetPos.X, math.max(targetPos.Y, hrp.Position.Y + config.flightHeight), targetPos.Z)
			end

			rootPart.CFrame = CFrame.lookAt(rootPart.Position, targetPos) * CFrame.new(0, 0, -config.speed * deltaTime)
		else
			-- Attack range
			if tick() - chaserData.lastAttack >= config.attackCooldown then
				ChaserSystem.AttackPlayer(player, chaserData, config)
			end
		end

		-- Visual: face player
		rootPart.CFrame = CFrame.lookAt(rootPart.Position, hrp.Position)
	end
end

-- Attack player
function ChaserSystem.AttackPlayer(player: Player, chaserData: typeof(activeChasers)[Player], config: typeof(CHASER_CONFIGS)[2])
	chaserData.lastAttack = tick()

	local character = player.Character
	if not character then return end

	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid then return end

	-- Deal damage
	humanoid:TakeDamage(config.damage)

	-- Knockback
	local hrp = character:FindFirstChild("HumanoidRootPart")
	local chaserRoot = chaserData.model.PrimaryPart
	if hrp and chaserRoot then
		local knockbackDir = (hrp.Position - chaserRoot.Position).Unit
		hrp.AssemblyLinearVelocity = knockbackDir * 50 + Vector3.new(0, 30, 0)
	end

	-- Check if player has egg
	local playerData = require(script.Parent.PlayerDataManager).GetPlayerData(player)
	if playerData and #playerData.currentEggs > 0 then
		-- Drop random egg
		local eggIndex = math.random(1, #playerData.currentEggs)
		local droppedEgg = playerData.currentEggs[eggIndex]
		table.remove(playerData.currentEggs, eggIndex)

		-- Respawn egg at nest
		require(script.Parent.EggSystem).RespawnEggAtNest(droppedEgg, chaserData.biomeId)

		Remotes.ShowNotification:FireClient(player, {
			type = "Error",
			title = "EGG STOLEN! 😱",
			message = `{config.name} knocked {droppedEgg.name} out of your hands!`,
			duration = 5,
		})

		Remotes.DataUpdated:FireClient(player, playerData)
	end

	-- Visual feedback
	Remotes.ChaserAlert:FireClient(player, {
		biomeId = chaserData.biomeId,
		chaserName = config.name,
		message = `💥 {config.name} attacked! -{config.damage} HP`,
		duration = 3,
	})
end

-- Remove chaser (player escaped or died)
function ChaserSystem.RemoveChaser(player: Player)
	local chaserData = activeChasers[player]
	if chaserData and chaserData.model.Parent then
		chaserData.model:Destroy()
	end
	activeChasers[player] = nil

	Remotes.ChaserAlert:FireClient(player, {
		biomeId = 0,
		chaserName = "",
		message = "🛡️ The chaser lost your trail. You're safe... for now.",
		duration = 4,
	})
end

-- Player escaped to base
function ChaserSystem.PlayerReachedBase(player: Player)
	ChaserSystem.RemoveChaser(player)

	Remotes.ShowNotification:FireClient(player, {
		type = "Success",
		title = "SAFE ZONE! 🏠",
		message = "You reached your base! The chaser cannot follow you here.",
		duration = 4,
	})
end

-- Get chaser info for biome
function ChaserSystem.GetChaserInfo(biomeId: number)
	return CHASER_CONFIGS[biomeId]
end

return ChaserSystem