--!strict
-- DisasterSystem — Dynamic disasters: Meteor Shower, Push Wind, Rising Lava, Earthquake, Gravity Shift, Toxic Rain

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local MapBuilder = require(script.Parent.MapBuilder)
local Remotes = ReplicatedStorage.Remotes

local DisasterSystem = {}

-- Disaster state
local disasterState = {
	active = false,
	currentDisaster: Types.DisasterData?,
	endTime = 0,
	warningEndTime = 0,
}

-- Disaster definitions
local DISASTERS: { [string]: Types.DisasterData } = {
	MeteorShower = {
		id = "MeteorShower",
		name = "Meteor Shower ☄️",
		description = "Meteors rain from the sky! Dodge the impact zones!",
		duration = 45,
		warningTime = 10,
		effect = "MeteorShower",
		parameters = {
			meteorInterval = 1.5,
			meteorRadius = 15,
			meteorDamage = 50,
			warningRadius = 25,
		},
	},
	PushWind = {
		id = "PushWind",
		name = "Gale Force Winds 💨",
		description = "Strong winds push players! Jump against the wind!",
		duration = 30,
		warningTime = 8,
		effect = "PushWind",
		parameters = {
			force = 80,
			directionChangeInterval = 5,
			affectsJump = true,
		},
	},
	RisingLava = {
		id = "RisingLava",
		name = "Rising Lava 🌋",
		description = "Lava rises from below! Get to higher ground!",
		duration = 60,
		warningTime = 15,
		effect = "RisingLava",
		parameters = {
			riseSpeed = 2, -- studs per second
			startHeight = -50,
			damagePerSecond = 25,
			lavaColor = Color3.fromRGB(255, 100, 0),
		},
	},
	Earthquake = {
		id = "Earthquake",
		name = "Earthquake 🌍",
		description = "The ground shakes violently! Platforms may crumble!",
		duration = 35,
		warningTime = 10,
		effect = "Earthquake",
		parameters = {
			intensity = 5,
			platformBreakChance = 0.02,
			screenShake = true,
		},
	},
	GravityShift = {
		id = "GravityShift",
		name = "Gravity Anomaly 🌌",
		description = "Gravity fluctuates! Low gravity → High gravity!",
		duration = 40,
		warningTime = 8,
		effect = "GravityShift",
		parameters = {
			lowGravity = 50,
			highGravity = 300,
			cycleTime = 10,
		},
	},
	ToxicRain = {
		id = "ToxicRain",
		name = "Toxic Rain ☠️",
		description = "Corrosive rain damages players outdoors! Seek shelter!",
		duration = 50,
		warningTime = 10,
		effect = "ToxicRain",
		parameters = {
			damagePerSecond = 10,
			rainColor = Color3.fromRGB(100, 255, 100),
			indoorProtection = true,
		},
	},
}

-- Biome-specific disaster weights
local BIOME_DISASTER_WEIGHTS = {
	[1] = { MeteorShower = 30, PushWind = 25, RisingLava = 10, Earthquake = 20, GravityShift = 10, ToxicRain = 5 },
	[2] = { MeteorShower = 20, PushWind = 35, RisingLava = 5, Earthquake = 10, GravityShift = 20, ToxicRain = 10 },
	[3] = { MeteorShower = 15, PushWind = 25, RisingLava = 5, Earthquake = 30, GravityShift = 15, ToxicRain = 10 },
	[4] = { MeteorShower = 30, PushWind = 20, RisingLava = 15, Earthquake = 10, GravityShift = 25, ToxicRain = 0 },
}

-- Initialize
function DisasterSystem.Initialize()
	print("[DisasterSystem] Initializing...")

	-- Create disaster effects folder
	local disasterFolder = Workspace:FindFirstChild("DisasterZone")
	if not disasterFolder then
		disasterFolder = Instance.new("Folder")
		disasterFolder.Name = "DisasterZone"
		disasterFolder.Parent = Workspace
	end

	-- Create lava part (for RisingLava)
	DisasterSystem.CreateLavaPart()

	print("[DisasterSystem] Initialized")
end

-- Create lava part
function DisasterSystem.CreateLavaPart()
	local lava = Instance.new("Part")
	lava.Name = "DisasterLava"
	lava.Size = Vector3.new(1000, 10, 1000)
	lava.Position = Vector3.new(0, -100, 0)
	lava.Anchored = true
	lava.Transparency = 1
	lava.CanCollide = false
	lava.Parent = Workspace.DisasterZone

	-- Touch damage
	lava.Touched:Connect(function(hit)
		local character = hit.Parent
		local humanoid = character:FindFirstChild("Humanoid")
		if humanoid then
			humanoid:TakeDamage(25)
		end
	end)
end

-- Check and trigger random disaster
function DisasterSystem.CheckAndTriggerDisaster()
	if disasterState.active then return end

	-- Get average player biome
	local totalBiome = 0
	local playerCount = 0
	for _, player in ipairs(Players:GetPlayers()) do
		local playerData = require(script.Parent.PlayerDataManager).GetPlayerData(player)
		if playerData then
			totalBiome += playerData.currentBiome
			playerCount += 1
		end
	end

	if playerCount == 0 then return end

	local avgBiome = math.round(totalBiome / playerCount)
	local weights = BIOME_DISASTER_WEIGHTS[avgBiome] or BIOME_DISASTER_WEIGHTS[1]

	-- Weighted random
	local disasterId = Utils.weightedRandom(weights)
	local disaster = DISASTERS[disasterId]

	if disaster then
		DisasterSystem.StartDisasterWarning(disaster)
	end
end

-- Start disaster warning phase
function DisasterSystem.StartDisasterWarning(disaster: Types.DisasterData)
	disasterState.currentDisaster = disaster
	disasterState.warningEndTime = tick() + disaster.warningTime
	disasterState.active = true

	-- Notify all players
	Remotes.DisasterStarted:FireAllClients({
		disasterId = disaster.id,
		name = disaster.name,
		description = disaster.description,
		warningTime = disaster.warningTime,
		duration = disaster.duration,
		parameters = disaster.parameters,
	})

	print(`[DisasterSystem] Warning: {disaster.name} starting in {disaster.warningTime}s`)

	-- Warning effects
	task.spawn(function()
		task.wait(disaster.warningTime - 3)
		if disasterState.active and disasterState.currentDisaster == disaster then
			Remotes.ShowNotification:FireAllClients({
				type = "Warning",
				title = "⚠️ DISASTER IMMINENT!",
				message = `{disaster.name} begins in 3 seconds!`,
				duration = 4,
			})
		end
	end)
end

-- Start actual disaster
function DisasterSystem.StartDisaster(disaster: Types.DisasterData)
	disasterState.endTime = tick() + disaster.duration

	Remotes.ShowNotification:FireAllClients({
		type = "Warning",
		title = "🌪️ DISASTER ACTIVE!",
		message = `{disaster.name} — {disaster.description}`,
		duration = 5,
	})

	-- Start disaster effect
	DisasterSystem.RunDisasterEffect(disaster)

	print(`[DisasterSystem] Started: {disaster.name}`)
end

-- Run disaster effect
function DisasterSystem.RunDisasterEffect(disaster: Types.DisasterData)
	local params = disaster.parameters

	if disaster.effect == "MeteorShower" then
		task.spawn(function()
			while disasterState.active and disasterState.currentDisaster == disaster do
				task.wait(params.meteorInterval)
				if not disasterState.active then break end

				-- Spawn meteor at random player
				local players = Players:GetPlayers()
				if #players == 0 then break end

				local target = players[math.random(1, #players)]
				local character = target.Character
				if not character then continue end

				local hrp = character:FindFirstChild("HumanoidRootPart")
				if not hrp then continue end

				DisasterSystem.SpawnMeteor(hrp.Position, params)
			end
		end)

	elseif disaster.effect == "PushWind" then
		task.spawn(function()
			local direction = Vector3.new(math.random(-1, 1), 0, math.random(-1, 1)).Unit
			while disasterState.active and disasterState.currentDisaster == disaster do
				task.wait(params.directionChangeInterval)
				if not disasterState.active then break end

				direction = Vector3.new(math.random(-1, 1), 0, math.random(-1, 1)).Unit

				Remotes.ShowNotification:FireAllClients({
					type = "Info",
					title = "💨 Wind Shift!",
					message = "Wind direction changed!",
					duration = 2,
				})
			end
		end)

		-- Apply wind force continuously
		task.spawn(function()
			while disasterState.active and disasterState.currentDisaster == disaster do
				task.wait(0.1)
				if not disasterState.active then break end

				for _, player in ipairs(Players:GetPlayers()) do
					local character = player.Character
					if not character then continue end

					local hrp = character:FindFirstChild("HumanoidRootPart")
					if not hrp then continue end

					-- Only affect if not grounded
					local humanoid = character:FindFirstChild("Humanoid")
					if humanoid and humanoid:GetState() ~= Enum.HumanoidStateType.Running then
						hrp:ApplyImpulse(direction * params.force * hrp.AssemblyMass)
					end
				end
			end
		end)

	elseif disaster.effect == "RisingLava" then
		local lava = Workspace.DisasterZone:FindFirstChild("DisasterLava")
		if lava then
			local startHeight = params.startHeight
			local targetHeight = startHeight + params.riseSpeed * disaster.duration

			task.spawn(function()
				local startTime = tick()
				while disasterState.active and disasterState.currentDisaster == disaster do
					task.wait(0.1)
					if not disasterState.active then break end

					local elapsed = tick() - startTime
					local newHeight = startHeight + params.riseSpeed * elapsed

					lava.Position = Vector3.new(0, newHeight, 0)
					lava.Transparency = 0.3
					lava.Color = params.lavaColor
					lava.Material = Enum.Material.Neon
					lava.CanCollide = true

					-- Damage players touching lava
					local touching = lava:GetTouchingParts()
					for _, part in ipairs(touching) do
						local character = part.Parent
						local humanoid = character:FindFirstChild("Humanoid")
						if humanoid and humanoid.Health > 0 then
							humanoid:TakeDamage(params.damagePerSecond * 0.1)
						end
					end
				end
			end)
		end

	elseif disaster.effect == "Earthquake" then
		task.spawn(function()
			while disasterState.active and disasterState.currentDisaster == disaster do
				task.wait(0.5)
				if not disasterState.active then break end

				-- Screen shake for all players
				if params.screenShake then
					Remotes.ShowNotification:FireAllClients({
						type = "Info",
						title = "🌍 QUAKE!",
						message = "",
						duration = 0.5,
					})
				end

				-- Chance to break platforms
				if math.random() < params.platformBreakChance then
					DisasterSystem.BreakRandomPlatform()
				end
			end
		end)

	elseif disaster.effect == "GravityShift" then
		task.spawn(function()
			local lowG = params.lowGravity
			local highG = params.highGravity
			local cycle = params.cycleTime
			local startTime = tick()

			while disasterState.active and disasterState.currentDisaster == disaster do
				task.wait(0.1)
				if not disasterState.active then break end

				local elapsed = tick() - startTime
				local phase = (elapsed % cycle) / cycle
				local gravity = phase < 0.5 and lowG or highG

				Workspace.Gravity = gravity
			end

			Workspace.Gravity = 196.2 -- Reset
		end)

	elseif disaster.effect == "ToxicRain" then
		-- Create rain particles
		local rain = Instance.new("ParticleEmitter")
		rain.Color = ColorSequence.new(params.rainColor)
		rain.Size = NumberSequence.new(0.3, 0.1)
		rain.Lifetime = NumberRange.new(1, 2)
		rain.Rate = 500
		rain.Speed = NumberRange.new(50, 100)
		rain.SpreadAngle = Vector2.new(180, 180)
		rain.Acceleration = Vector3.new(0, -100, 0)

		-- Attach to camera area
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			if character then
				local hrp = character:FindFirstChild("HumanoidRootPart")
				if hrp then
					local attachment = Instance.new("Attachment")
					attachment.Parent = hrp
					attachment.Position = Vector3.new(0, 50, 0)

					local rainClone = rain:Clone()
					rainClone.Parent = attachment

					task.spawn(function()
						while disasterState.active and disasterState.currentDisaster == disaster do
							task.wait(1)
							if not disasterState.active then break end

							-- Damage if not indoors
							local rayParams = RaycastParams.new()
							rayParams.FilterDescendantsInstances = { character }
							rayParams.FilterType = Enum.RaycastFilterType.Exclude

							local ray = Workspace:Raycast(hrp.Position, Vector3.new(0, 100, 0), rayParams)
							if not ray then -- No roof above
								local humanoid = character:FindFirstChild("Humanoid")
								if humanoid then
									humanoid:TakeDamage(params.damagePerSecond)
								end
							end
						end

						rainClone:Destroy()
						attachment:Destroy()
					end)
				end
			end
		end
	end
end

-- Spawn meteor
function DisasterSystem.SpawnMeteor(targetPos: Vector3, params: { [string]: any })
	-- Warning marker
	local marker = Instance.new("Part")
	marker.Name = "MeteorWarning"
	marker.Size = Vector3.new(params.warningRadius * 2, 1, params.warningRadius * 2)
	marker.Position = targetPos + Vector3.new(0, 0.5, 0)
	marker.Anchored = true
	marker.Material = Enum.Material.Neon
	marker.Color = Color3.fromRGB(255, 50, 50)
	marker.Transparency = 0.5
	marker.Shape = Enum.PartType.Cylinder
	marker.Orientation = Vector3.new(0, 0, 90)
	marker.Parent = Workspace.DisasterZone
	marker.CanCollide = false

	-- Pulse warning
	task.spawn(function()
		for i = 1, 10 do
			if not marker.Parent then return end
			marker.Transparency = i % 2 == 0 and 0.3 or 0.7
			task.wait(0.2)
		end
	end)

	-- Wait then impact
	task.wait(2)

	if not marker.Parent then return end

	-- Impact effect
	local explosion = Instance.new("Explosion")
	explosion.Position = targetPos
	explosion.BlastRadius = params.meteorRadius
	explosion.BlastPressure = 0
	explosion.DestroyJointRadiusPercent = 0
	explosion.Parent = Workspace

	-- Visual meteor
	local meteor = Instance.new("Part")
	meteor.Size = Vector3.new(5, 5, 5)
	meteor.Position = targetPos + Vector3.new(0, 200, 0)
	meteor.Material = Enum.Material.Neon
	meteor.Color = Color3.fromRGB(255, 150, 0)
	meteor.Shape = Enum.PartType.Ball
	meteor.Parent = Workspace.DisasterZone
	meteor.CanCollide = false
	meteor.Anchored = true

	-- Fall animation
	local tween = TweenService:Create(meteor, TweenInfo.new(1.5, Enum.EasingStyle.Quad), {
		Position = targetPos,
	})
	tween:Play()

	tween.Completed:Wait()

	-- Impact particles
	local attachment = Instance.new("Attachment")
	attachment.Position = targetPos
	attachment.Parent = Workspace.DisasterZone

	local particles = Instance.new("ParticleEmitter")
	particles.Color = ColorSequence.new(Color3.fromRGB(255, 150, 0), Color3.fromRGB(255, 50, 0))
	particles.Size = NumberSequence.new(3, 0)
	particles.Lifetime = NumberRange.new(0.5, 1.5)
	particles.Rate = 200
	particles.Speed = NumberRange.new(20, 50)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Acceleration = Vector3.new(0, -50, 0)
	particles.Parent = attachment

	game:GetService("Debris"):AddItem(attachment, 2)
	game:GetService("Debris"):AddItem(meteor, 2)
	game:GetService("Debris"):AddItem(marker, 0)
end

-- Break random platform
function DisasterSystem.BreakRandomPlatform()
	local mapFolder = Workspace:FindFirstChild("Map")
	if not mapFolder then return end

	local platforms: { BasePart } = {}
	for _, biomeFolder in ipairs(mapFolder:GetChildren()) do
		for _, platform in ipairs(biomeFolder:GetChildren()) do
			if platform:IsA("BasePart") and platform.Name:find("Platform") then
				table.insert(platforms, platform)
			end
		end
	end

	if #platforms == 0 then return end

	local platform = platforms[math.random(1, #platforms)]
	platform.Anchored = false
	platform.CanCollide = true
	platform.Velocity = Vector3.new(math.random(-20, 20), 30, math.random(-20, 20))

	game:GetService("Debris"):AddItem(platform, 10)
end

-- End disaster
function DisasterSystem.EndDisaster()
	disasterState.active = false
	disasterState.currentDisaster = nil
	disasterState.endTime = 0

	-- Reset gravity
	Workspace.Gravity = 196.2

	-- Reset lava
	local lava = Workspace.DisasterZone:FindFirstChild("DisasterLava")
	if lava then
		lava.Position = Vector3.new(0, -100, 0)
		lava.Transparency = 1
		lava.CanCollide = false
	end

	Remotes.ShowNotification:FireAllClients({
		type = "Success",
		title = "✅ Disaster Passed",
		message = "The disaster has ended. Stay alert for the next one!",
		duration = 4,
	})

	print("[DisasterSystem] Disaster ended")
end

-- Get current disaster state
function DisasterSystem.GetState()
	return disasterState
end

-- Get all disaster definitions
function DisasterSystem.GetDisasters()
	return DISASTERS
end

return DisasterSystem