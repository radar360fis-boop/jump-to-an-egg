--!strict
-- Constants shared between client and server

local Constants = {}

-- Game Info
Constants.GAME_NAME = "Jump to an Egg!"
Constants.VERSION = "1.0.0"

-- Physics
Constants.BASE_JUMP_POWER = 50
Constants.BASE_WALK_SPEED = 16
Constants.MAX_JUMP_POWER = 500
Constants.MAX_WALK_SPEED = 100

-- Training
Constants.STRENGTH_TRAIN_TIME = 3 -- seconds
Constants.SPEED_TRAIN_TIME = 3 -- seconds
Constants.STRENGTH_GAIN_PER_TRAIN = 2
Constants.SPEED_GAIN_PER_TRAIN = 1
Constants.STRENGTH_COST_BASE = 10
Constants.SPEED_COST_BASE = 10
Constants.STRENGTH_COST_MULTIPLIER = 1.5
Constants.SPEED_COST_MULTIPLIER = 1.5

-- Egg System
Constants.EGG_HATCH_TIME_BASE = 30 -- seconds
Constants.EGG_HATCH_TIME_MAX = 3600 -- 1 hour
Constants.MAX_EGGS_CARRIED = 3
Constants.EGG_SPAWN_INTERVAL = 60 -- seconds
Constants.MAX_EGGS_PER_BIOME = 10

-- Stealing
Constants.STEAL_CHANNEL_TIME = 5 -- seconds
Constants.STEAL_COOLDOWN = 30 -- seconds
Constants.SHIELD_DURATION = 10 -- seconds
Constants.SHIELD_COOLDOWN = 60 -- seconds
Constants.STEAL_SUCCESS_BASE_CHANCE = 0.7

-- Fusion
Constants.FUSION_REQUIRED_COUNT = 3
Constants.FUSION_COST_BASE = 100

-- Rebirth
Constants.REBIRTH_MIN_LEVEL = 50
Constants.REBIRTH_COST_MULTIPLIER = 1000
Constants.REBIRTH_STRENGTH_MULTIPLIER = 1.5
Constants.REBIRTH_SPEED_MULTIPLIER = 1.5
Constants.REBIRTH_EGG_LUCK_MULTIPLIER = 1.2

-- Biomes
Constants.BIOME_HEIGHT_STEP = 500 -- studs per biome
Constants.START_BIOME = 1
Constants.MAX_BIOME = 10

-- Disasters
Constants.DISASTER_INTERVAL_MIN = 120 -- 2 minutes
Constants.DISASTER_INTERVAL_MAX = 300 -- 5 minutes
Constants.DISASTER_DURATION_MIN = 30 -- seconds
Constants.DISASTER_DURATION_MAX = 60 -- seconds
Constants.DISASTER_WARNING_TIME = 10 -- seconds

-- DataStore
Constants.DATASTORE_NAME = "JumpToAnEggData"
Constants.DATASTORE_KEY_PREFIX = "Player_"
Constants.AUTO_SAVE_INTERVAL = 30 -- seconds

-- UI
Constants.UI_BUTTON_MIN_SIZE = 100 -- pixels
Constants.UI_CORNER_RADIUS = 12
Constants.NOTIFICATION_DURATION = 3 -- seconds

-- Gamepasses (Placeholder IDs 79-499 Robux)
Constants.GAMEPASS_IDS = {
	DOUBLE_TRAIN = 1000001,
	DOUBLE_SPEED = 1000002,
	VIP = 1000003,
	EXTRA_EGG_SLOT = 1000004,
	SHIELD_MASTER = 1000005,
	LUCKY_FINDER = 1000006,
	REBIRTH_BOOST = 1000007,
}

Constants.GAMEPASS_PRICES = {
	DOUBLE_TRAIN = 79,
	DOUBLE_SPEED = 149,
	VIP = 499,
	EXTRA_EGG_SLOT = 199,
	SHIELD_MASTER = 249,
	LUCKY_FINDER = 299,
	REBIRTH_BOOST = 399,
}

-- Rarity Colors
Constants.RARITY_COLORS = {
	Common = Color3.fromRGB(180, 180, 180),
	Uncommon = Color3.fromRGB(76, 175, 80),
	Rare = Color3.fromRGB(33, 150, 243),
	Epic = Color3.fromRGB(156, 39, 176),
	Legendary = Color3.fromRGB(255, 152, 0),
	Mythic = Color3.fromRGB(244, 67, 54),
	Divine = Color3.fromRGB(255, 215, 0),
}

-- Rarity Odds (Brazil regulation - must display)
Constants.RARITY_ODDS = {
	Common = 0.50,    -- 50%
	Uncommon = 0.25,  -- 25%
	Rare = 0.15,      -- 15%
	Epic = 0.07,      -- 7%
	Legendary = 0.02, -- 2%
	Mythic = 0.008,   -- 0.8%
	Divine = 0.002,   -- 0.2%
}

-- Creature Base Stats by Rarity
Constants.CREATURE_BASE_STATS = {
	Common = { health = 50, damage = 5, income = 1 },
	Uncommon = { health = 100, damage = 12, income = 3 },
	Rare = { health = 200, damage = 25, income = 8 },
	Epic = { health = 400, damage = 50, income = 20 },
	Legendary = { health = 800, damage = 100, income = 50 },
	Mythic = { health = 1600, damage = 200, income = 120 },
	Divine = { health = 3200, damage = 400, income = 300 },
}

return Constants