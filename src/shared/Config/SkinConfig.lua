local SkinConfig = {}

SkinConfig.DefaultBoatSkinId = "DefaultBoat"
SkinConfig.DefaultCharacterSkinId = "DefaultCharacter"
SkinConfig.DefaultBotIcon = "rbxassetid://0"

SkinConfig.BoatSkins = {
	DefaultBoat = {
		Id = "DefaultBoat",
		DisplayName = "Default Boat",
		ModelName = "DefaultBoat",
		Icon = "rbxassetid://0",
	},

	BlueBoat = {
		Id = "BlueBoat",
		DisplayName = "Blue Boat",
		ModelName = "BlueBoat",
		Icon = "rbxassetid://0",
		Price = 500,
	},

	DragonBoat = {
		Id = "DragonBoat",
		DisplayName = "Dragon Boat",
		ModelName = "DragonBoat",
		Icon = "rbxassetid://0",
		Price = 1200,
	},
}

SkinConfig.CharacterSkins = {
	DefaultCharacter = {
		DisplayName = "Your Avatar",
		Price = 0,
		UseRobloxAvatar = true,
		Icon = "",
	},

	Captain = {
		Id = "Captain",
		DisplayName = "Captain",
		ModelName = "CaptainDummy",
		Icon = "rbxassetid://0",
		Price = 700,
		UseRobloxAvatar = false,
	},

	Warrior = {
		Id = "Warrior",
		DisplayName = "Warrior",
		ModelName = "WarriorDummy",
		Icon = "rbxassetid://0",
		Price = 900,
		UseRobloxAvatar = false,
	},
}

SkinConfig.RaceBots = {
	{
		Name = "BotBoat_1",
		DisplayName = "Bot 1",
		SpawnName = "BotSpawn_1",
		BoatSkinId = "DefaultBoat",
		CharacterSkinId = "DefaultCharacter",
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
		BoatSkinId = "DefaultBoat",
		CharacterSkinId = "DefaultCharacter",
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
		BoatSkinId = "DefaultBoat",
		CharacterSkinId = "DefaultCharacter",
		UserId = 1,
		BaseSpeed = 27,
		MaxSpeed = 82,
		SpeedVariance = 1.5,
		ChangeInterval = 1.2,
	},

	{
		Name = "BotBoat_4",
		DisplayName = "Bot 4",
		SpawnName = "BotSpawn_4",
		BoatSkinId = "DefaultBoat",
		CharacterSkinId = "DefaultCharacter",
		UserId = 7733466,
		BaseSpeed = 27,
		MaxSpeed = 82,
		SpeedVariance = 1.5,
		ChangeInterval = 1.2,
	},
}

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
