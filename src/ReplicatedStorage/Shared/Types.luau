--!strict
-- Type definitions shared between client and server

export type PlayerData = {
	userId: number,
	name: string,

	-- Core Stats
	level: number,
	experience: number,
	strength: number,
	speed: number,
	coins: number,
	gems: number,

	-- Rebirth
	rebirths: number,
	rebirthMultiplier: number,

	-- Training
	strengthLevel: number,
	speedLevel: number,

	-- Eggs & Creatures
	currentEggs: { EggData },
	creatures: { CreatureData },
	eggSlots: number,
	maxEggSlots: number,

	-- Biome Progress
	currentBiome: number,
	unlockedBiomes: { number },
	highestHeightReached: number,

	-- Gamepasses
	ownedGamepasses: { string },

	-- Shields & Cooldowns
	shieldActive: boolean,
	shieldEndTime: number,
	stealCooldownEnd: number,

	-- Statistics
	totalEggsCollected: number,
	totalCreaturesHatched: number,
	totalStealsSuccessful: number,
	totalStealsFailed: number,
	playTime: number,

	-- Settings
	musicEnabled: boolean,
	sfxEnabled: boolean,
	notificationsEnabled: boolean,
}

export type EggData = {
	id: string, -- Unique instance ID for this spawn
	name: string,
	rarity: Rarity,
	biome: number,
	height: number,
	spawnTime: number,
	hatchTime: number,
	hatchProgress: number,
	isHatching: boolean,
	creatureId: string?,
	ownerId: number?,
	isStolen: boolean,
	stolenFrom: number?,
	typeId: string?, -- EggData ID (e.g., "meadow_common") for reliable hatch lookup
}

export type CreatureData = {
	id: string,
	name: string,
	rarity: Rarity,
	baseHealth: number,
	baseDamage: number,
	baseIncome: number,
	currentHealth: number,
	currentDamage: number,
	currentIncome: number,
	level: number,
	experience: number,
	generation: number,
	mutations: { string },
	ownerId: number,
	hatchedFrom: string, -- egg id
}

export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Divine"

export type BiomeData = {
	id: number,
	name: string,
	description: string,
	minHeight: number,
	maxHeight: number,
	platformColor: Color3,
	skyColor: Color3,
	fogColor: Color3,
	eggRarityWeights: { [Rarity]: number },
	creatureTypes: { string },
	requiredStrength: number,
	requiredSpeed: number,
	disasterTypes: { string },
}

export type DisasterData = {
	id: string,
	name: string,
	description: string,
	duration: number,
	warningTime: number,
	effect: "MeteorShower" | "PushWind" | "RisingLava" | "Earthquake" | "GravityShift" | "ToxicRain",
	parameters: { [string]: any },
}

export type GamepassData = {
	id: string,
	name: string,
	description: string,
	price: number, -- Robux
	iconId: number,
	benefits: { string },
}

export type TrainingData = {
	type: "Strength" | "Speed",
	currentProgress: number,
	maxProgress: number,
	isTraining: boolean,
	nextReward: number,
	cost: number,
}

export type FusionRecipe = {
	inputRarity: Rarity,
	outputRarity: Rarity,
	requiredCount: number,
	cost: number,
	successRate: number, -- 1.0 = deterministic
}

export type NotificationData = {
	id: string,
	type: "Info" | "Success" | "Warning" | "Error" | "Achievement",
	title: string,
	message: string,
	duration: number,
	icon: string?,
}

export type LeaderboardEntry = {
	userId: number,
	name: string,
	value: number,
	rank: number,
	statType: "Coins" | "Height" | "Creatures" | "Rebirths" | "Level",
}

export type RemoteEvents = {
	GetPlayerData: RemoteFunction,
	TrainStrength: RemoteEvent,
	TrainSpeed: RemoteEvent,
	ClaimEgg: RemoteEvent,
	StealEgg: RemoteEvent,
	ActivateShield: RemoteEvent,
	FuseCreatures: RemoteEvent,
	Rebirth: RemoteEvent,
	PurchaseGamepass: RemoteEvent,
	DataUpdated: RemoteEvent,
	DisasterStarted: RemoteEvent,
	DisasterEnded: RemoteEvent,
	ShowNotification: RemoteEvent,
	RequestLeaderboard: RemoteFunction,
}

return nil