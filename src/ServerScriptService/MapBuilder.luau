--!strict
-- MapBuilder — Procedural world generation: vertical biomes (Sky → Building → Galaxy)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)
local EggData = require(ReplicatedStorage.Shared.EggData)

local MapBuilder = {}

-- Biome definitions matching João's vertical layers
local BIOMES: { [number]: Types.BiomeData } = {
	[1] = { -- Ground / Meadow (Base)
		id = 1,
		name = "Meadow Hills",
		description = "Rolling green hills where your journey begins",
		minHeight = 0,
		maxHeight = 500,
		platformColor = Color3.fromRGB(60, 180, 80),
		skyColor = Color3.fromRGB(135, 206, 235),
		fogColor = Color3.fromRGB(180, 220, 180),
		eggRarityWeights = { Common = 50, Uncommon = 25, Rare = 15, Epic = 7, Legendary = 2, Mythic = 0.8, Divine = 0.2 },
		creatureTypes = { "fluffhop", "meadow_mouse", "luminous_hopper", "prism_sprite", "stardust_stag" },
		requiredStrength = 0,
		requiredSpeed = 0,
		disasterTypes = { "MeteorShower", "PushWind" },
	},
	[2] = { -- Sky / Clouds (Céu)
		id = 2,
		name = "Cloud Kingdom",
		description = "Float among the clouds — watch for the Sky Guardian!",
		minHeight = 500,
		maxHeight = 1500,
		platformColor = Color3.fromRGB(200, 220, 255),
		skyColor = Color3.fromRGB(180, 210, 255),
		fogColor = Color3.fromRGB(220, 230, 255),
		eggRarityWeights = { Common = 40, Uncommon = 30, Rare = 20, Epic = 8, Legendary = 1.5, Mythic = 0.4, Divine = 0.1 },
		creatureTypes = { "cumulus_cub", "thunder_thrasher", "solar_seraph", "nimbus_monarch" },
		requiredStrength = 50,
		requiredSpeed = 20,
		disasterTypes = { "PushWind", "GravityShift", "MeteorShower" },
	},
	[3] = { -- Building Tops (Prédio)
		id = 3,
		name = "Neon City Rooftops",
		description = "Leap between skyscrapers — the Gargoyle watches",
		minHeight = 1500,
		maxHeight = 3000,
		platformColor = Color3.fromRGB(40, 40, 60),
		skyColor = Color3.fromRGB(20, 20, 40),
		fogColor = Color3.fromRGB(60, 60, 100),
		eggRarityWeights = { Common = 30, Uncommon = 30, Rare = 25, Epic = 10, Legendary = 3, Mythic = 1.5, Divine = 0.5 },
		creatureTypes = { "data_drifter", "cyber_stalker", "hologram_harbinger", "singularity_sovereign" },
		requiredStrength = 150,
		requiredSpeed = 40,
		disasterTypes = { "Earthquake", "PushWind", "ToxicRain" },
	},
	[4] = { -- Galaxy / Space (Galáxia)
		id = 4,
		name = "Celestial Spire",
		description = "Reach the stars — the Cosmic Entity awaits",
		minHeight = 3000,
		maxHeight = 5000,
		platformColor = Color3.fromRGB(60, 20, 100),
		skyColor = Color3.fromRGB(10, 5, 30),
		fogColor = Color3.fromRGB(40, 15, 80),
		eggRarityWeights = { Common = 20, Uncommon = 25, Rare = 30, Epic = 15, Legendary = 5, Mythic = 3, Divine = 2 },
		creatureTypes = { "stellar_sprout", "nebula_navigator", "supernova_sentinel", "galactic_guardian" },
		requiredStrength = 300,
		requiredSpeed = 60,
		disasterTypes = { "MeteorShower", "GravityShift", "RisingLava" },
	},
}

-- Chaser definitions per biome
local CHASERS: { [number]: { name: string, modelName: string, speed: number, damage: number, description: string } } = {
	[2] = { -- Sky
		name = "Sky Guardian",
		modelName = "GiantEagle",
		speed = 35,
		damage = 25,
		description = "A massive eagle that dives from above",
	},
	[3] = { -- Building
		name = "Stone Gargoyle",
		modelName = "Gargoyle",
		speed = 30,
		damage = 35,
		description = "Ancient stone guardian awakened by intruders",
	},
	[4] = { -- Galaxy
		name = "Void Stalker",
		modelName = "CosmicEntity",
		speed = 40,
		damage = 50,
		description = "An entity from beyond the stars",
	},
}

-- Map containers
local mapFolder: Folder
local playerBasesFolder: Folder
local eggNestsFolder: Folder
local chasersFolder: Folder
local disasterZoneFolder: Folder
local trainingAreaFolder: Folder

-- Create base folders
local function createFolders()
	mapFolder = Instance.new("Folder")
	mapFolder.Name = "Map"
	mapFolder.Parent = Workspace

	playerBasesFolder = Instance.new("Folder")
	playerBasesFolder.Name = "PlayerBases"
	playerBasesFolder.Parent = Workspace

	eggNestsFolder = Instance.new("Folder")
	eggNestsFolder.Name = "EggNests"
	eggNestsFolder.Parent = Workspace

	chasersFolder = Instance.new("Folder")
	chasersFolder.Name = "Chasers"
	chasersFolder.Parent = Workspace

	disasterZoneFolder = Instance.new("Folder")
	disasterZoneFolder.Name = "DisasterZone"
	disasterZoneFolder.Parent = Workspace

	trainingAreaFolder = Instance.new("Folder")
	trainingAreaFolder.Name = "TrainingArea"
	trainingAreaFolder.Parent = Workspace
end

-- Create a platform
local function createPlatform(position: Vector3, size: Vector3, color: Color3, name: string, parent: Instance): Part
	local platform = Instance.new("Part")
	platform.Name = name
	platform.Size = size
	platform.Position = position
	platform.Anchored = true
	platform.Material = Enum.Material.Neon
	platform.BrickColor = BrickColor.new(color)
	platform.Color = color
	platform.Transparency = 0.1
	platform.Parent = parent

	-- Add glow effect
	local pointLight = Instance.new("PointLight")
	pointLight.Color = color
	pointLight.Range = 15
	pointLight.Brightness = 0.5
	pointLight.Parent = platform

	return platform
end

-- Create jump pad (boosted jump)
local function createJumpPad(position: Vector3, power: number, parent: Instance): Part
	local pad = Instance.new("Part")
	pad.Name = "JumpPad"
	pad.Size = Vector3.new(8, 1, 8)
	pad.Position = position
	pad.Anchored = true
	pad.Material = Enum.Material.Neon
	pad.Color = Color3.fromRGB(255, 200, 50)
	pad.Shape = Enum.PartType.Cylinder
	pad.Orientation = Vector3.new(0, 0, 90)
	pad.Parent = parent

	local bodyVelocity = Instance.new("BodyVelocity")
	bodyVelocity.MaxForce = Vector3.new(0, math.huge, 0)
	bodyVelocity.Velocity = Vector3.new(0, power, 0)
	bodyVelocity.P = 10000
	bodyVelocity.Parent = pad

	-- Touch event
	pad.Touched:Connect(function(hit)
		local character = hit.Parent
		local humanoid = character:FindFirstChild("Humanoid")
		if humanoid and humanoid:GetState() ~= Enum.HumanoidStateType.Jumping then
			humanoid.JumpPower = power
			task.wait(0.5)
			humanoid.JumpPower = 50 -- Reset to base
		end
	end)

	-- Visual pulse
	task.spawn(function()
		while pad.Parent do
			for i = 0, 1, 0.02 do
				pad.Transparency = Utils.lerp(0.2, 0.6, i)
				task.wait(0.02)
			end
			for i = 0, 1, 0.02 do
				pad.Transparency = Utils.lerp(0.6, 0.2, i)
				task.wait(0.02)
			end
		end
	end)

	return pad
end

-- Create egg nest
local function createEggNest(position: Vector3, biomeId: number, eggId: string, parent: Instance): Model
	local nest = Instance.new("Model")
	nest.Name = `Nest_{eggId}`
	nest.Parent = parent

	-- Nest base
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Size = Vector3.new(6, 1, 6)
	base.Position = position
	base.Anchored = true
	base.Material = Enum.Material.Rock
	base.Color = BIOMES[biomeId].platformColor
	base.Parent = nest

	-- Egg visual (will be replaced by actual egg when spawned)
	local eggVisual = Instance.new("Part")
	eggVisual.Name = "EggVisual"
	eggVisual.Size = Vector3.new(2, 3, 2)
	eggVisual.Position = position + Vector3.new(0, 2.5, 0)
	eggVisual.Anchored = true
	eggVisual.Material = Enum.Material.Neon
	eggVisual.Shape = Enum.PartType.Ball
	eggVisual.Parent = nest

	-- Rarity color
	local eggInfo = EggData.GetEgg(eggId)
	if eggInfo then
		eggVisual.Color = Constants.RARITY_COLORS[eggInfo.rarity] or Color3.new(1, 1, 1)
	end

	-- Floating animation
	task.spawn(function()
		local startY = eggVisual.Position.Y
		while eggVisual.Parent do
			local t = tick() * 2
			eggVisual.Position = Vector3.new(eggVisual.Position.X, startY + math.sin(t) * 0.5, eggVisual.Position.Z)
			eggVisual.Orientation = Vector3.new(0, tick() * 50 % 360, 0)
			task.wait()
		end
	end)

	-- Proximity prompt for collection
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Collect Egg"
	prompt.ObjectText = eggInfo and eggInfo.name or "Mystery Egg"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 10
	prompt.Parent = base

	prompt.Triggered:Connect(function(player)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local Remotes = ReplicatedStorage.Remotes
		-- Send the unique instanceId from the prompt's InstanceId value
		local instanceIdValue = prompt:FindFirstChild("InstanceId") :: StringValue?
		local instanceId = instanceIdValue and instanceIdValue.Value or eggId
		Remotes.ClaimEgg:FireServer(instanceId)
	end)

	-- Store metadata
	local metadata = Instance.new("Folder")
	metadata.Name = "Metadata"
	metadata.Parent = nest

	local biomeVal = Instance.new("IntValue")
	biomeVal.Name = "BiomeId"
	biomeVal.Value = biomeId
	biomeVal.Parent = metadata

	local eggIdVal = Instance.new("StringValue")
	eggIdVal.Name = "EggId"
	eggIdVal.Value = eggId
	eggIdVal.Parent = metadata

	local respawnTime = Instance.new("NumberValue")
	respawnTime.Name = "RespawnTime"
	respawnTime.Value = 0
	respawnTime.Parent = metadata

	return nest
end

-- Create training area (squat platform)
local function createTrainingArea(position: Vector3, parent: Instance): Model
	local area = Instance.new("Model")
	area.Name = "TrainingArea_Squat"
	area.Parent = parent

	-- Platform
	local platform = Instance.new("Part")
	platform.Name = "Platform"
	platform.Size = Vector3.new(20, 2, 20)
	platform.Position = position
	platform.Anchored = true
	platform.Material = Enum.Material.Neon
	platform.Color = Color3.fromRGB(100, 200, 100)
	platform.Parent = area

	-- Sign
	local sign = Instance.new("Part")
	sign.Name = "Sign"
	sign.Size = Vector3.new(10, 0.5, 4)
	sign.Position = position + Vector3.new(0, 12, 0)
	sign.Anchored = true
	sign.Material = Enum.Material.Neon
	sign.Color = Color3.fromRGB(255, 255, 100)
	sign.Parent = area

	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Face = Enum.NormalId.Top
	surfaceGui.Parent = sign

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.Text = "🏋️ SQUAT TRAINING ZONE 🏋️"
	textLabel.TextColor3 = Color3.fromRGB(0, 100, 0)
	textLabel.TextScaled = true
	textLabel.Font = Enum.Font.GothamBold
	textLabel.Parent = surfaceGui

	-- Weight rack visual
	for i = 1, 5 do
		local rack = Instance.new("Part")
		rack.Name = `WeightRack_{i}`
		rack.Size = Vector3.new(3, 4, 1)
		rack.Position = position + Vector3.new(-12 + (i - 1) * 6, 4, 12)
		rack.Anchored = true
		rack.Material = Enum.Material.Metal
		rack.Color = Color3.fromRGB(80, 80, 80)
		rack.Parent = area

		-- Weight plates
		for j = 1, 3 do
			local plate = Instance.new("Part")
			plate.Name = `Plate_{j}`
			plate.Size = Vector3.new(2.5, 0.3, 2.5)
			plate.Position = rack.Position + Vector3.new(0, 2 + j * 0.5, 0)
			plate.Anchored = true
			plate.Material = Enum.Material.Metal
			plate.Color = Color3.fromRGB(150, 0, 0)
			plate.Parent = area
		end
	end

	return area
end

-- Create player base
local function createPlayerBase(player: Player, position: Vector3): Model
	local base = Instance.new("Model")
	base.Name = `Base_{player.Name}`
	base.Parent = playerBasesFolder

	-- Main platform
	local platform = Instance.new("Part")
	platform.Name = "Platform"
	platform.Size = Vector3.new(30, 3, 30)
	platform.Position = position
	platform.Anchored = true
	platform.Material = Enum.Material.SmoothPlastic
	platform.Color = Color3.fromRGB(100, 150, 255)
	platform.Parent = base

	-- Hatching stations (3)
	for i = 1, 3 do
		local station = Instance.new("Part")
		station.Name = `HatchStation_{i}`
		station.Size = Vector3.new(6, 4, 6)
		station.Position = position + Vector3.new(-12 + (i - 1) * 12, 3.5, -10)
		station.Anchored = true
		station.Material = Enum.Material.Neon
		station.Color = Color3.fromRGB(200, 150, 255)
		station.Parent = base

		-- Particle effect
		local attachment = Instance.new("Attachment")
		attachment.Parent = station

		local particles = Instance.new("ParticleEmitter")
		particles.Color = ColorSequence.new(Color3.fromRGB(200, 150, 255), Color3.fromRGB(100, 50, 200))
		particles.Size = NumberSequence.new(1, 0)
		particles.Lifetime = NumberRange.new(1, 2)
		particles.Rate = 20
		particles.SpreadAngle = Vector2.new(45, 45)
		particles.Parent = attachment
	end

	-- Collection display
	local display = Instance.new("Part")
	display.Name = "CollectionDisplay"
	display.Size = Vector3.new(20, 10, 2)
	display.Position = position + Vector3.new(0, 8, 12)
	display.Anchored = true
	display.Material = Enum.Material.Glass
	display.Transparency = 0.5
	display.Color = Color3.fromRGB(150, 200, 255)
	display.Parent = base

	-- Base owner tag
	local tag = Instance.new("StringValue")
	tag.Name = "Owner"
	tag.Value = player.Name
	tag.Parent = base

	return base
end

-- Build biome platforms
local function buildBiomePlatforms(biomeId: number)
	local biome = BIOMES[biomeId]
	if not biome then return end

	local biomeFolder = Instance.new("Folder")
	biomeFolder.Name = `Biome_{biomeId}_{biome.name}`
	biomeFolder.Parent = mapFolder

	local heightRange = biome.maxHeight - biome.minHeight
	local platformCount = math.ceil(heightRange / 80) -- Platform every ~80 studs

	for i = 1, platformCount do
		local height = biome.minHeight + (i - 1) * 80 + math.random(-20, 20)
		local x = math.random(-200, 200)
		local z = math.random(-200, 200)

		-- Main platform
		local size = Vector3.new(math.random(15, 30), 3, math.random(15, 30))
		createPlatform(Vector3.new(x, height, z), size, biome.platformColor, `Platform_{i}`, biomeFolder)

		-- Jump pads occasionally
		if math.random() < 0.3 then
			local padHeight = height + 40 + math.random(-10, 10)
			createJumpPad(Vector3.new(x + math.random(-10, 10), padHeight, z + math.random(-10, 10)), 120, biomeFolder)
		end

		-- Egg nests at specific heights
		local eggsForBiome = EggData.GetEggsByBiome(biomeId)
		for _, egg in ipairs(eggsForBiome) do
			if egg.minHeight <= height and egg.maxHeight >= height and math.random() < 0.15 then
				createEggNest(Vector3.new(x + math.random(-8, 8), height + 5, z + math.random(-8, 8)), biomeId, egg.id, eggNestsFolder)
			end
		end
	end

	-- Chaser spawn point
	local chaserData = CHASERS[biomeId]
	if chaserData then
		local spawnPart = Instance.new("Part")
		spawnPart.Name = `ChaserSpawn_{chaserData.modelName}`
		spawnPart.Size = Vector3.new(10, 10, 10)
		spawnPart.Position = Vector3.new(0, biome.maxHeight - 50, 0)
		spawnPart.Anchored = true
		spawnPart.Transparency = 1
		spawnPart.Parent = chasersFolder

		local chaserInfo = Instance.new("Folder")
		chaserInfo.Name = "ChaserInfo"
		chaserInfo.Parent = spawnPart

		for key, value in pairs(chaserData) do
			local val
			if type(value) == "number" then
				val = Instance.new("NumberValue")
			else
				val = Instance.new("StringValue")
			end
			val.Name = key
			val.Value = value
			val.Parent = chaserInfo
		end
	end
end

-- Build all biomes
function MapBuilder.BuildMap()
	print("[MapBuilder] Building world...")

	createFolders()

	-- Build each biome
	for biomeId = 1, 4 do
		buildBiomePlatforms(biomeId)
	end

	-- Create training area at ground level
	createTrainingArea(Vector3.new(0, 10, 200), trainingAreaFolder)

	-- Create starter base area
	local starterBase = Instance.new("Model")
	starterBase.Name = "StarterBase"
	starterBase.Parent = playerBasesFolder

	local basePlatform = createPlatform(Vector3.new(0, 10, 0), Vector3.new(50, 4, 50), Color3.fromRGB(100, 200, 100), "StarterPlatform", starterBase)

	-- Welcome sign
	local sign = Instance.new("Part")
	sign.Name = "WelcomeSign"
	sign.Size = Vector3.new(20, 1, 10)
	sign.Position = Vector3.new(0, 20, -20)
	sign.Anchored = true
	sign.Material = Enum.Material.Neon
	sign.Color = Color3.fromRGB(255, 255, 100)
	sign.Parent = starterBase

	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Face = Enum.NormalId.Front
	surfaceGui.Parent = sign

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.Text = "🐸 JUMP TO AN EGG! 🥚\nPule como um sapo, colete ovos, treine agachamento!"
	textLabel.TextColor3 = Color3.fromRGB(0, 100, 0)
	textLabel.TextScaled = true
	textLabel.Font = Enum.Font.GothamBold
	textLabel.Parent = surfaceGui

	-- Set up lighting for each biome height
	MapBuilder.SetupLighting()

	print("[MapBuilder] World build complete")
end

-- Dynamic lighting based on height
function MapBuilder.SetupLighting()
	local lighting = game:GetService("Lighting")
	lighting.GlobalShadows = true
	lighting.ShadowSoftness = 0.3
	lighting.Ambient = Color3.fromRGB(80, 80, 100)
	lighting.OutdoorAmbient = Color3.fromRGB(120, 120, 140)
	lighting.ClockTime = 14
	lighting.GeographicLatitude = 0
	lighting.Brightness = 2
	lighting.EnvironmentDiffuseScale = 0.5
	lighting.EnvironmentSpecularScale = 0.5

	-- Atmosphere
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Offset = 0.25
	atmosphere.Color = Color3.fromRGB(199, 212, 228)
	atmosphere.Decay = Color3.fromRGB(106, 112, 125)
	atmosphere.Glare = 0.1
	atmosphere.Haze = 1.5
	atmosphere.Parent = lighting

	-- Sky
	local sky = Instance.new("Sky")
	sky.SkyboxBk = "rbxassetid://159454299"
	sky.SkyboxDn = "rbxassetid://159454296"
	sky.SkyboxFt = "rbxassetid://159454293"
	sky.SkyboxLf = "rbxassetid://159454286"
	sky.SkyboxRt = "rbxassetid://159454300"
	sky.SkyboxUp = "rbxassetid://159454303"
	sky.StarCount = 3000
	sky.SunAngularSize = 10
	sky.MoonAngularSize = 10
	sky.Parent = lighting
end

-- Get biome at height
function MapBuilder.GetBiomeAtHeight(height: number): Types.BiomeData?
	for _, biome in pairs(BIOMES) do
		if height >= biome.minHeight and height <= biome.maxHeight then
			return biome
		end
	end
	return BIOMES[1]
end

-- Get chaser for biome
function MapBuilder.GetChaserForBiome(biomeId: number)
	return CHASERS[biomeId]
end

-- Get all biomes
function MapBuilder.GetBiomes()
	return BIOMES
end

return MapBuilder