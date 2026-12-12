--!strict
-- Egg definitions - 100% Original creatures and eggs

local EggData = {}

-- Egg Types by Biome and Rarity
EggData.Eggs = {
	-- Biome 1: Meadow Hills (Height 0-500)
	{
		id = "meadow_common",
		name = "Speckled Meadow Egg",
		description = "A gentle egg found in rolling hills. Hatches into a Fluffhop.",
		rarity = "Common",
		biome = 1,
		minHeight = 50,
		maxHeight = 150,
		hatchTime = 30,
		creaturePool = { "fluffhop", "meadow_mouse", "dandelion_drifter" },
		coinValue = 10,
		experienceValue = 5,
	},
	{
		id = "meadow_uncommon",
		name = "Glowing Meadow Egg",
		description = "Pulses with a soft light. Contains a Luminous Hopper.",
		rarity = "Uncommon",
		biome = 1,
		minHeight = 150,
		maxHeight = 250,
		hatchTime = 60,
		creaturePool = { "luminous_hopper", "crystal_crick", "breeze_glider" },
		coinValue = 30,
		experienceValue = 15,
	},
	{
		id = "meadow_rare",
		name = "Prismatic Meadow Egg",
		description = "Shimmers with all colors of dawn. Hatches a Prism Sprite.",
		rarity = "Rare",
		biome = 1,
		minHeight = 250,
		maxHeight = 400,
		hatchTime = 120,
		creaturePool = { "prism_sprite", "aurora_leaper", "dewdrop_dancer" },
		coinValue = 100,
		experienceValue = 40,
	},
	{
		id = "meadow_epic",
		name = "Celestial Meadow Egg",
		description = "Falls from shooting stars. Contains a Stardust Stag.",
		rarity = "Epic",
		biome = 1,
		minHeight = 400,
		maxHeight = 500,
		hatchTime = 300,
		creaturePool = { "stardust_stag", "moonlit_marauder", "comet_chaser" },
		coinValue = 300,
		experienceValue = 100,
	},

	-- Biome 2: Crystal Caves (Height 500-1000)
	{
		id = "crystal_common",
		name = "Geode Pebble Egg",
		description = "Rough on the outside, sparkling within. Hatches a Crystal Crawler.",
		rarity = "Common",
		biome = 2,
		minHeight = 550,
		maxHeight = 650,
		hatchTime = 45,
		creaturePool = { "crystal_crawler", "shard_scuttler", "gem_grub" },
		coinValue = 25,
		experienceValue = 12,
	},
	{
		id = "crystal_uncommon",
		name = "Amethyst Cluster Egg",
		description = "Deep purple crystals adorn this egg. Contains an Amethyst Guardian.",
		rarity = "Uncommon",
		biome = 2,
		minHeight = 650,
		maxHeight = 750,
		hatchTime = 90,
		creaturePool = { "amethyst_guardian", "quartz_quake", "geode_golem" },
		coinValue = 75,
		experienceValue = 35,
	},
	{
		id = "crystal_rare",
		name = "Diamond Core Egg",
		description = "The hardest egg known. Hatches a Diamond Drake.",
		rarity = "Rare",
		biome = 2,
		minHeight = 750,
		maxHeight = 900,
		hatchTime = 180,
		creaturePool = { "diamond_drake", "emerald_empler", "ruby_raptor" },
		coinValue = 250,
		experienceValue = 90,
	},
	{
		id = "crystal_epic",
		name = "Prismatic Heart Egg",
		description = "Beats with the rhythm of the earth. Contains a Prismatic Basilisk.",
		rarity = "Epic",
		biome = 2,
		minHeight = 900,
		maxHeight = 1000,
		hatchTime = 450,
		creaturePool = { "prismatic_basilisk", "opal_overlord", "sapphire_sovereign" },
		coinValue = 750,
		experienceValue = 250,
	},

	-- Biome 3: Cloud Kingdom (Height 1000-1500)
	{
		id = "cloud_common",
		name = "Fluffy Cloud Egg",
		description = "Light as air, drifts on breezes. Hatches a Cumulus Cub.",
		rarity = "Common",
		biome = 3,
		minHeight = 1050,
		maxHeight = 1150,
		hatchTime = 60,
		creaturePool = { "cumulus_cub", "cirrus_kit", "stratus_sprout" },
		coinValue = 50,
		experienceValue = 20,
	},
	{
		id = "cloud_uncommon",
		name = "Storm Charged Egg",
		description = "Crackles with static electricity. Contains a Thunder Thrasher.",
		rarity = "Uncommon",
		biome = 3,
		minHeight = 1150,
		maxHeight = 1250,
		hatchTime = 120,
		creaturePool = { "thunder_thrasher", "bolt_bounder", "spark_spiral" },
		coinValue = 150,
		experienceValue = 60,
	},
	{
		id = "cloud_rare",
		name = "Golden Sunray Egg",
		description = "Warmed by eternal sunlight. Hatches a Solar Seraph.",
		rarity = "Rare",
		biome = 3,
		minHeight = 1250,
		maxHeight = 1400,
		hatchTime = 240,
		creaturePool = { "solar_seraph", "dawn_diver", "radiant_roamer" },
		coinValue = 500,
		experienceValue = 180,
	},
	{
		id = "cloud_epic",
		name = "Celestial Nimbus Egg",
		description = "The clouds themselves bow to this egg. Contains a Nimbus Monarch.",
		rarity = "Epic",
		biome = 3,
		minHeight = 1400,
		maxHeight = 1500,
		hatchTime = 600,
		creaturePool = { "nimbus_monarch", "stratus_sovereign", "cirrus_celestial" },
		coinValue = 1500,
		experienceValue = 500,
	},

	-- Biome 4: Molten Peaks (Height 1500-2000)
	{
		id = "molten_common",
		name = "Cinder Spark Egg",
		description = "Warm to the touch, embers glow within. Hatches an Ember Eft.",
		rarity = "Common",
		biome = 4,
		minHeight = 1550,
		maxHeight = 1650,
		hatchTime = 90,
		creaturePool = { "ember_eft", "cinder_cub", "ash_ampler" },
		coinValue = 100,
		experienceValue = 35,
	},
	{
		id = "molten_uncommon",
		name = "Lava Flow Egg",
		description = "Molten rock slowly cools around it. Contains a Magma Maw.",
		rarity = "Uncommon",
		biome = 4,
		minHeight = 1650,
		maxHeight = 1750,
		hatchTime = 180,
		creaturePool = { "magma_maw", "obsidian_ox", "pyro_prowler" },
		coinValue = 300,
		experienceValue = 120,
	},
	{
		id = "molten_rare",
		name = "Volcanic Heart Egg",
		description = "Beats with the fury of the mountain. Hatches a Volcanic Vanguard.",
		rarity = "Rare",
		biome = 4,
		minHeight = 1750,
		maxHeight = 1900,
		hatchTime = 360,
		creaturePool = { "volcanic_vanguard", "eruption_emperor", "inferno_iguana" },
		coinValue = 1000,
		experienceValue = 350,
	},
	{
		id = "molten_epic",
		name = "Phoenix Ashen Egg",
		description = "Reborn from flames eternal. Contains an Ashen Phoenix.",
		rarity = "Epic",
		biome = 4,
		minHeight = 1900,
		maxHeight = 2000,
		hatchTime = 900,
		creaturePool = { "ashen_phoenix", "flare_falcon", "blaze_behemoth" },
		coinValue = 3000,
		experienceValue = 1000,
	},

	-- Biome 5: Frozen Wastes (Height 2000-2500)
	{
		id = "frozen_common",
		name = "Frost Crystal Egg",
		description = "Chilled to the core, beautiful ice patterns. Hatches an Ice Imp.",
		rarity = "Common",
		biome = 5,
		minHeight = 2050,
		maxHeight = 2150,
		hatchTime = 120,
		creaturePool = { "ice_imp", "frost_fawn", "glacier_grub" },
		coinValue = 200,
		experienceValue = 60,
	},
	{
		id = "frozen_uncommon",
		name = "Blizzard Bound Egg",
		description = "Swirling snow trapped in ice. Contains a Blizzard Beast.",
		rarity = "Uncommon",
		biome = 5,
		minHeight = 2150,
		maxHeight = 2250,
		hatchTime = 240,
		creaturePool = { "blizzard_beast", "hail_harrier", "sleet_stalker" },
		coinValue = 600,
		experienceValue = 200,
	},
	{
		id = "frozen_rare",
		name = "Aurora Ice Egg",
		description = "Northern lights frozen in time. Hatches an Aurora Alpha.",
		rarity = "Rare",
		biome = 5,
		minHeight = 2250,
		maxHeight = 2400,
		hatchTime = 480,
		creaturePool = { "aurora_alpha", "polar_phantom", "frost_fang" },
		coinValue = 2000,
		experienceValue = 700,
	},
	{
		id = "frozen_epic",
		name = "Permafrost Prime Egg",
		description = "Never melts, never cracks. Contains a Permafrost Patriarch.",
		rarity = "Epic",
		biome = 5,
		minHeight = 2400,
		maxHeight = 2500,
		hatchTime = 1200,
		creaturePool = { "permafrost_patriarch", "winter_wyrm", "glacial_guardian" },
		coinValue = 6000,
		experienceValue = 2000,
	},

	-- Biome 6: Neon City (Height 2500-3000)
	{
		id = "neon_common",
		name = "Pixel Pulse Egg",
		description = "Digital rhythms emanate from within. Hatches a Data Drifter.",
		rarity = "Common",
		biome = 6,
		minHeight = 2550,
		maxHeight = 2650,
		hatchTime = 150,
		creaturePool = { "data_drifter", "code_cub", "binary_bounder" },
		coinValue = 400,
		experienceValue = 100,
	},
	{
		id = "neon_uncommon",
		name = "Cyber Core Egg",
		description = "Advanced tech encases this egg. Contains a Cyber Stalker.",
		rarity = "Uncommon",
		biome = 6,
		minHeight = 2650,
		maxHeight = 2750,
		hatchTime = 300,
		creaturePool = { "cyber_stalker", "neon_ninja", "tech_titan" },
		coinValue = 1200,
		experienceValue = 350,
	},
	{
		id = "neon_rare",
		name = "Hologram Heart Egg",
		description = "Projects impossible geometries. Hatches a Hologram Harbinger.",
		rarity = "Rare",
		biome = 6,
		minHeight = 2750,
		maxHeight = 2900,
		hatchTime = 600,
		creaturePool = { "hologram_harbinger", "virtual_vanguard", "synth_sovereign" },
		coinValue = 4000,
		experienceValue = 1200,
	},
	{
		id = "neon_epic",
		name = "Singularity Seed Egg",
		description = "Contains a universe in miniature. Hatches a Singularity Sovereign.",
		rarity = "Epic",
		biome = 6,
		minHeight = 2900,
		maxHeight = 3000,
		hatchTime = 1500,
		creaturePool = { "singularity_sovereign", "quantum_queen", "cyber_celestial" },
		coinValue = 12000,
		experienceValue = 4000,
	},

	-- Biome 7: Mystic Forest (Height 3000-3500)
	{
		id = "mystic_common",
		name = "Mossy Mystery Egg",
		description = "Ancient moss covers a magical shell. Hatches a Spore Sprite.",
		rarity = "Common",
		biome = 7,
		minHeight = 3050,
		maxHeight = 3150,
		hatchTime = 180,
		creaturePool = { "spore_sprite", "moss_munchkin", "fern_frolicker" },
		coinValue = 800,
		experienceValue = 180,
	},
	{
		id = "mystic_uncommon",
		name = "Enchanted Grove Egg",
		description = "Vines lovingly embrace this egg. Contains a Grove Guardian.",
		rarity = "Uncommon",
		biome = 7,
		minHeight = 3150,
		maxHeight = 3250,
		hatchTime = 360,
		creaturePool = { "grove_guardian", "vine_vassal", "root_warden" },
		coinValue = 2400,
		experienceValue = 600,
	},
	{
		id = "mystic_rare",
		name = "Ancient Wisdom Egg",
		description = "Runes glow with forgotten knowledge. Hatches an Elder Ent.",
		rarity = "Rare",
		biome = 7,
		minHeight = 3250,
		maxHeight = 3400,
		hatchTime = 720,
		creaturePool = { "elder_ent", "sage_sylph", "lore_keeper" },
		coinValue = 8000,
		experienceValue = 2200,
	},
	{
		id = "mystic_epic",
		name = "World Tree Seed Egg",
		description = "A fragment of the world tree itself. Contains an Yggdrasil Youth.",
		rarity = "Epic",
		biome = 7,
		minHeight = 3400,
		maxHeight = 3500,
		hatchTime = 1800,
		creaturePool = { "yggdrasil_youth", "forest_father", "nature_nemesis" },
		coinValue = 24000,
		experienceValue = 7000,
	},

	-- Biome 8: Void Rift (Height 3500-4000)
	{
		id = "void_common",
		name = "Shadow Shard Egg",
		description = "Absorbs all light around it. Hatches a Voidling.",
		rarity = "Common",
		biome = 8,
		minHeight = 3550,
		maxHeight = 3650,
		hatchTime = 240,
		creaturePool = { "voidling", "shade_scamp", "darkness_drifter" },
		coinValue = 1600,
		experienceValue = 300,
	},
	{
		id = "void_uncommon",
		name = "Abyssal Anchor Egg",
		description = "Heavy with the weight of nothingness. Contains an Abyss Walker.",
		rarity = "Uncommon",
		biome = 8,
		minHeight = 3650,
		maxHeight = 3750,
		hatchTime = 480,
		creaturePool = { "abyss_walker", "null_knight", "void_vanguard" },
		coinValue = 4800,
		experienceValue = 1000,
	},
	{
		id = "void_rare",
		name = "Event Horizon Egg",
		description = "Time and space bend around it. Hatches a Horizon Herald.",
		rarity = "Rare",
		biome = 8,
		minHeight = 3750,
		maxHeight = 3900,
		hatchTime = 960,
		creaturePool = { "horizon_herald", "singularity_seeker", "entropy_emissary" },
		coinValue = 16000,
		experienceValue = 3500,
	},
	{
		id = "void_epic",
		name = "Void Monarch Egg",
		description = "The void itself kneels. Contains a Void Monarch.",
		rarity = "Epic",
		biome = 8,
		minHeight = 3900,
		maxHeight = 4000,
		hatchTime = 2400,
		creaturePool = { "void_monarch", "nothingness_nemesis", "oblivion_overlord" },
		coinValue = 48000,
		experienceValue = 12000,
	},

	-- Biome 9: Celestial Spire (Height 4000-4500)
	{
		id = "celestial_common",
		name = "Star Dust Egg",
		description = "Born from dying stars. Hatches a Stellar Sprout.",
		rarity = "Common",
		biome = 9,
		minHeight = 4050,
		maxHeight = 4150,
		hatchTime = 300,
		creaturePool = { "stellar_sprout", "comet_cub", "galaxy_grub" },
		coinValue = 3200,
		experienceValue = 500,
	},
	{
		id = "celestial_uncommon",
		name = "Nebula Nest Egg",
		description = "Gas clouds swirl in miniature. Contains a Nebula Navigator.",
		rarity = "Uncommon",
		biome = 9,
		minHeight = 4150,
		maxHeight = 4250,
		hatchTime = 600,
		creaturePool = { "nebula_navigator", "astral_archer", "cosmic_crusader" },
		coinValue = 9600,
		experienceValue = 1800,
	},
	{
		id = "celestial_rare",
		name = "Supernova Shell Egg",
		description = "Explosive energy contained. Hatches a Supernova Sentinel.",
		rarity = "Rare",
		biome = 9,
		minHeight = 4250,
		maxHeight = 4400,
		hatchTime = 1200,
		creaturePool = { "supernova_sentinel", "quasar_queen", "pulsar_prince" },
		coinValue = 32000,
		experienceValue = 6000,
	},
	{
		id = "celestial_epic",
		name = "Galaxy Core Egg",
		description = "A galaxy in an eggshell. Contains a Galactic Guardian.",
		rarity = "Epic",
		biome = 9,
		minHeight = 4400,
		maxHeight = 4500,
		hatchTime = 3000,
		creaturePool = { "galactic_guardian", "universe_usher", "cosmos_keeper" },
		coinValue = 96000,
		experienceValue = 20000,
	},

	-- Biome 10: Apex Realm (Height 4500-5000)
	{
		id = "apex_common",
		name = "Primal Peak Egg",
		description = "The first egg, the last egg. Hatches an Apex Alpha.",
		rarity = "Common",
		biome = 10,
		minHeight = 4550,
		maxHeight = 4650,
		hatchTime = 360,
		creaturePool = { "apex_alpha", "primeval_progeny", "origin_offspring" },
		coinValue = 6400,
		experienceValue = 800,
	},
	{
		id = "apex_uncommon",
		name = "Titan's Treasure Egg",
		description = "Gift from the titans themselves. Contains a Titan's Herald.",
		rarity = "Uncommon",
		biome = 10,
		minHeight = 4650,
		maxHeight = 4750,
		hatchTime = 720,
		creaturePool = { "titan_herald", "colossus_cub", "giant_guardian" },
		coinValue = 19200,
		experienceValue = 2800,
	},
	{
		id = "apex_rare",
		name = "Olympian Orb Egg",
		description = "Blessed by gods. Hatches an Olympian Offspring.",
		rarity = "Rare",
		biome = 10,
		minHeight = 4750,
		maxHeight = 4900,
		hatchTime = 1440,
		creaturePool = { "olympian_offspring", "deity_descendant", "divine_dragon" },
		coinValue = 64000,
		experienceValue = 10000,
	},
	{
		id = "apex_legendary",
		name = "Creator's Crown Egg",
		description = "The ultimate egg. Contains the Creator's Champion.",
		rarity = "Legendary",
		biome = 10,
		minHeight = 4900,
		maxHeight = 5000,
		hatchTime = 3600,
		creaturePool = { "creator_champion", "omega_origin", "alpha_apex" },
		coinValue = 200000,
		experienceValue = 50000,
	},
}

-- Lookup by ID
EggData.ById = {}
for _, egg in ipairs(EggData.Eggs) do
	EggData.ById[egg.id] = egg
end

-- Lookup by Biome
EggData.ByBiome = {}
for _, egg in ipairs(EggData.Eggs) do
	if not EggData.ByBiome[egg.biome] then
		EggData.ByBiome[egg.biome] = {}
	end
	table.insert(EggData.ByBiome[egg.biome], egg)
end

-- Rarity Order for Sorting
EggData.RarityOrder = {
	Common = 1,
	Uncommon = 2,
	Rare = 3,
	Epic = 4,
	Legendary = 5,
	Mythic = 6,
	Divine = 7,
}

function EggData.GetEgg(id: string)
	return EggData.ById[id]
end

function EggData.GetEggsByBiome(biome: number)
	return EggData.ByBiome[biome] or {}
end

function EggData.GetEggsByRarity(rarity: string)
	local result = {}
	for _, egg in ipairs(EggData.Eggs) do
		if egg.rarity == rarity then
			table.insert(result, egg)
		end
	end
	return result
end

function EggData.GetRandomEggForBiome(biome: number, luckMultiplier: number?): string?
	local eggs = EggData.GetEggsByBiome(biome)
	if #eggs == 0 then return nil end

	local luck = luckMultiplier or 1
	local weights = {}
	for _, egg in ipairs(eggs) do
		local baseWeight = 1 / EggData.RarityOrder[egg.rarity]
		weights[egg.id] = baseWeight * luck
	end

	local Utils = require(script.Parent.Utils)
	return Utils.weightedRandom(weights)
end

return EggData