local SkinConfig = {}

SkinConfig.DefaultBoatSkinId = "DefaultBoat"
SkinConfig.DefaultCharacterSkinId = "DefaultCharacter"
SkinConfig.DefaultBotIcon = "rbxassetid://0"

-- Dayung yang dipakai kalau skin kapal tidak menentukan PaddleModel sendiri.
-- Nama model di ServerStorage.PaddleSkins.
SkinConfig.DefaultPaddleModel = "Default"

SkinConfig.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Limited" }

SkinConfig.Rarities = {
	Common = { DisplayName = "Common", Color = Color3.fromRGB(214, 214, 214), Weight = 55 },
	Uncommon = { DisplayName = "Uncommon", Color = Color3.fromRGB(62, 217, 78), Weight = 25 },
	Rare = { DisplayName = "Rare", Color = Color3.fromRGB(57, 112, 240), Weight = 13 },
	Epic = { DisplayName = "Epic", Color = Color3.fromRGB(151, 53, 220), Weight = 6 },
	Limited = { DisplayName = "Limited", Color = Color3.fromRGB(246, 214, 53), Weight = 1 },
}

SkinConfig.DefaultRarity = "Common"

-- PaddleModel (opsional) = nama model dayung di ServerStorage.PaddleSkins yang
-- dipakai pendayung kapal ini. Kalau dikosongkan, dayung bawaan rig yang dipakai.
SkinConfig.BoatSkins = {
	DefaultBoat = {
		Id = "DefaultBoat",
		DisplayName = "Default Boat",
		ModelName = "DefaultBoat",
		Icon = "rbxassetid://81875459016737",
		Rarity = "Common",
		PaddleModel = "Default",
	},

	LancangKuning = {
		Id = "LancangKuning",
		DisplayName = "LancangKuning",
		ModelName = "LancangKuning",
		Icon = "rbxassetid://128913760939916",
		Price = 500,
		Rarity = "Rare",
	},

	DragonBoat = {
		Id = "DragonBoat",
		DisplayName = "Dragon Boat",
		ModelName = "DragonBoat",
		Icon = "rbxassetid://131395344602296",
		Price = 50,
		Rarity = "Epic",
	},
	BarongBali = {
		Id = "BarongBali",
		DisplayName = "Barong Bali",
		ModelName = "BarongBali",
		Icon = "rbxassetid://95888045083252",
		Price = 10,
		Rarity = "Epic",
	},
	IdulAdha = {
		Id = "IdulAdha",
		DisplayName = "Idul Adha",
		ModelName = "IdulAdha",
		Icon = "rbxassetid://124165552337642",
		Price = 30,
		Rarity = "Limited",
	},
	Dayak = {
		Id = "Dayak",
		DisplayName = "Dayak",
		ModelName = "Dayak",
		Icon = "rbxassetid://128913760939916",
		Price = 30,
		Rarity = "Epic",
	},
	NyiRoroKidul = {
		Id = "NyiRoroKidul",
		DisplayName = "Nyi Roro Kidul",
		ModelName = "NyiRoroKidul",
		Icon = "rbxassetid://76166272760131",
		Rarity = "Limited",
		NotForSale = true,
		BotEligible = false,
	},
}

SkinConfig.CharacterSkins = {
	DefaultCharacter = {
		DisplayName = "Your Avatar",
		Price = 0,
		UseRobloxAvatar = true,
		Icon = "",
		Rarity = "Common",
	},
	KsatriaReog = {
		Id = "KsatriaReog",
		DisplayName = "Ksatria Reog",
		ModelName = "KsatriaReog",
		Price = 0,
		Icon = "",
		Rarity = "Epic",
	},
}

SkinConfig.RaceBots = {
	{
		Name = "BotBoat_1",
		DisplayName = "Bot 1",
		SpawnName = "BotSpawn_1",
		UserId = 156,
		BaseSpeed = 26,
		MaxSpeed = 85,
		SpeedVariance = 2,
		ChangeInterval = 1.5,
	},

	{
		Name = "BotBoat_2",
		DisplayName = "Bot 2",
		SpawnName = "BotSpawn_2",
		UserId = 261,
		BaseSpeed = 24,
		MaxSpeed = 88,
		SpeedVariance = 3,
		ChangeInterval = 2,
	},

	{
		Name = "BotBoat_3",
		DisplayName = "Bot 3",
		SpawnName = "BotSpawn_3",
		UserId = 156,
		BaseSpeed = 27,
		MaxSpeed = 82,
		SpeedVariance = 1.5,
		ChangeInterval = 1.2,
	},

	{
		Name = "BotBoat_4",
		DisplayName = "Speedzer",
		SpawnName = "BotSpawn_4",
		UserId = 7733466,
		BaseSpeed = 27,
		MaxSpeed = 82,
		SpeedVariance = 1.5,
		ChangeInterval = 1.2,
	},
}

function SkinConfig.GetRarityInfo(rarityId)
	return SkinConfig.Rarities[rarityId] or SkinConfig.Rarities[SkinConfig.DefaultRarity]
end

local DEFAULT_DESCRIPTIONS = {
	Common = "Kapal andalan untuk mulai berlayar di jalur.",
	Uncommon = "Kapal dengan sentuhan warna yang lebih mencolok.",
	Rare = "Kapal incaran para pelaut jalur berpengalaman.",
	Epic = "Kapal istimewa dengan detail ukiran yang megah.",
	Limited = "Kapal legendaris yang melambangkan keberanian dan kekuatan jalur.",
}

function SkinConfig.GetDescriptionForSkin(skinData)
	if skinData and skinData.Description then
		return skinData.Description
	end

	local rarity = (skinData and skinData.Rarity) or SkinConfig.DefaultRarity
	return DEFAULT_DESCRIPTIONS[rarity] or DEFAULT_DESCRIPTIONS[SkinConfig.DefaultRarity]
end

local function groupSkinsByRarity(skinTable)
	local groups = {}

	for skinId, skinData in pairs(skinTable) do
		local rarity = skinData.Rarity or SkinConfig.DefaultRarity
		groups[rarity] = groups[rarity] or {}
		table.insert(groups[rarity], skinId)
	end

	return groups
end

local function rollRarityTier(eligibleWeights)
	local totalWeight = 0

	for _, weight in pairs(eligibleWeights) do
		totalWeight += weight
	end

	if totalWeight <= 0 then
		return nil
	end

	local roll = math.random() * totalWeight
	local cumulative = 0

	for rarity, weight in pairs(eligibleWeights) do
		cumulative += weight

		if roll <= cumulative then
			return rarity
		end
	end

	return nil
end

local function rollSkinId(skinTable, defaultId)
	local groups = groupSkinsByRarity(skinTable)
	local eligibleWeights = {}

	for rarity, skinIds in pairs(groups) do
		local hasEligible = false

		for _, skinId in ipairs(skinIds) do
			if skinTable[skinId].BotEligible ~= false then
				hasEligible = true
				break
			end
		end

		if hasEligible then
			local rarityInfo = SkinConfig.Rarities[rarity]
			eligibleWeights[rarity] = rarityInfo and rarityInfo.Weight or 1
		end
	end

	local chosenRarity = rollRarityTier(eligibleWeights)

	if not chosenRarity then
		return defaultId
	end

	local pool = {}

	for _, skinId in ipairs(groups[chosenRarity]) do
		if skinTable[skinId].BotEligible ~= false then
			table.insert(pool, skinId)
		end
	end

	if #pool == 0 then
		return defaultId
	end

	return pool[math.random(1, #pool)]
end

function SkinConfig.RollBoatSkinId()
	return rollSkinId(SkinConfig.BoatSkins, SkinConfig.DefaultBoatSkinId)
end

function SkinConfig.RollCharacterSkinId()
	return rollSkinId(SkinConfig.CharacterSkins, SkinConfig.DefaultCharacterSkinId)
end

function SkinConfig.GetBoatSkin(boatSkinId)
	local skin = SkinConfig.BoatSkins[boatSkinId]

	if skin then
		return skin
	end

	return SkinConfig.BoatSkins[SkinConfig.DefaultBoatSkinId]
end

function SkinConfig.GetCharacterSkin(characterSkinId)
	local skin = SkinConfig.CharacterSkins[characterSkinId]

	if skin then
		return skin
	end

	return SkinConfig.CharacterSkins[SkinConfig.DefaultCharacterSkinId]
end

return SkinConfig
