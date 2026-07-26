local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("reactroblox"))

local SkinConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkinConfig"))
local LevelConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("LevelConfig"))
local CustomizePanel = require(script.Parent:WaitForChild("CustomizePanel"))

local e = React.createElement

local function cloneOwned(source)
	local owned = {}

	for skinId in pairs(source) do
		owned[skinId] = true
	end

	return owned
end

local STARTING_OWNED_BOAT = cloneOwned({
	[SkinConfig.DefaultBoatSkinId] = true,
	BlueBoat = true,
})

local STARTING_OWNED_CHARACTER = cloneOwned({
	[SkinConfig.DefaultCharacterSkinId] = true,
})

local function CustomizeStory()
	local message, setMessage = React.useState("")

	local ownedBoat = STARTING_OWNED_BOAT
	local equippedBoat, setEquippedBoat = React.useState(SkinConfig.DefaultBoatSkinId)
	local ownedDancer = STARTING_OWNED_CHARACTER
	local equippedDancer, setEquippedDancer = React.useState(SkinConfig.DefaultCharacterSkinId)

	local inventory = {
		Coins = 850,
		XP = 0,
		Level = LevelConfig.GetLevelForXP(0).Level,
		LevelName = LevelConfig.GetLevelForXP(0).LevelName,

		OwnedBoatSkins = ownedBoat,
		OwnedCharacterSkins = ownedDancer,

		EquippedBoatSkin = equippedBoat,
		EquippedCharacterSkin = equippedDancer,

		BoatSkins = SkinConfig.BoatSkins,
		CharacterSkins = SkinConfig.CharacterSkins,
	}

	return e(CustomizePanel, {
		Visible = true,
		Inventory = inventory,
		Message = message,

		OnClose = function()
			setMessage("(story preview) Back ditekan - panel tidak benar-benar ditutup di sini.")
		end,

		OnEquipBoat = function(boatSkinId)
			if not ownedBoat[boatSkinId] then
				setMessage("Skin boat belum dimiliki - beli dulu di Store.")
				return
			end

			setEquippedBoat(boatSkinId)
			setMessage("Skin boat digunakan.")
		end,

		OnEquipCharacter = function(characterSkinId)
			if not ownedDancer[characterSkinId] then
				setMessage("Skin karakter belum dimiliki - beli dulu di Store.")
				return
			end

			setEquippedDancer(characterSkinId)
			setMessage("Skin karakter digunakan.")
		end,
	})
end

return function(target)
	local root = ReactRoblox.createRoot(target)
	root:render(e(CustomizeStory))

	return function()
		root:unmount()
	end
end
