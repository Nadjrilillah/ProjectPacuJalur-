local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("reactroblox"))

local SkinConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkinConfig"))
local SkinShopPanel = require(script.Parent:WaitForChild("SkinShopPanel"))

local e = React.createElement

local STARTING_COINS = 850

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

local function SkinShopStory()
	local message, setMessage = React.useState("")

	local coins, setCoins = React.useState(STARTING_COINS)
	local ownedBoat, setOwnedBoat = React.useState(function()
		return cloneOwned(STARTING_OWNED_BOAT)
	end)
	local equippedBoat, setEquippedBoat = React.useState(SkinConfig.DefaultBoatSkinId)
	local ownedDancer, setOwnedDancer = React.useState(function()
		return cloneOwned(STARTING_OWNED_CHARACTER)
	end)
	local equippedDancer, setEquippedDancer = React.useState(SkinConfig.DefaultCharacterSkinId)

	local inventory = {
		Coins = coins,
		XP = 0,

		OwnedBoatSkins = ownedBoat,
		OwnedCharacterSkins = ownedDancer,

		EquippedBoatSkin = equippedBoat,
		EquippedCharacterSkin = equippedDancer,

		BoatSkins = SkinConfig.BoatSkins,
		CharacterSkins = SkinConfig.CharacterSkins,
	}

	return e(React.Fragment, nil, {
		Panel = e(SkinShopPanel, {
			Visible = true,
			Inventory = inventory,
			Message = message,

			OnClose = function()
				setMessage("(story preview) Back ditekan - panel tidak benar-benar ditutup di sini.")
			end,

			OnTabChange = function(tab)
				setMessage("(story preview) Tab kamera pindah ke: " .. tab)
			end,

			OnPreviewBoat = function(boatSkinId)
				setMessage("(story preview) Preview boat: " .. boatSkinId)
			end,

			OnBuyBoat = function(boatSkinId)
				if ownedBoat[boatSkinId] then
					setMessage("Skin sudah dimiliki.")
					return
				end

				local skin = SkinConfig.GetBoatSkin(boatSkinId)
				local price = tonumber(skin.Price) or 0

				if coins < price then
					setMessage("Coin tidak cukup.")
					return
				end

				setCoins(function(previous)
					return previous - price
				end)

				setOwnedBoat(function(previous)
					local next = cloneOwned(previous)
					next[boatSkinId] = true
					return next
				end)

				setMessage("Skin boat berhasil dibeli.")
			end,

			OnEquipBoat = function(boatSkinId)
				if not ownedBoat[boatSkinId] then
					setMessage("Skin boat belum dimiliki.")
					return
				end

				setEquippedBoat(boatSkinId)
				setMessage("Skin boat digunakan.")
			end,

			OnBuyCharacter = function(characterSkinId)
				if ownedDancer[characterSkinId] then
					setMessage("Skin sudah dimiliki.")
					return
				end

				local skin = SkinConfig.GetCharacterSkin(characterSkinId)
				local price = tonumber(skin.Price) or 0

				if coins < price then
					setMessage("Coin tidak cukup.")
					return
				end

				setCoins(function(previous)
					return previous - price
				end)

				setOwnedDancer(function(previous)
					local next = cloneOwned(previous)
					next[characterSkinId] = true
					return next
				end)

				setMessage("Skin karakter berhasil dibeli.")
			end,

			OnEquipCharacter = function(characterSkinId)
				if not ownedDancer[characterSkinId] then
					setMessage("Skin karakter belum dimiliki.")
					return
				end

				setEquippedDancer(characterSkinId)
				setMessage("Skin karakter digunakan.")
			end,
		}),
	})
end

return function(target)
	local root = ReactRoblox.createRoot(target)
	root:render(e(SkinShopStory))

	return function()
		root:unmount()
	end
end
