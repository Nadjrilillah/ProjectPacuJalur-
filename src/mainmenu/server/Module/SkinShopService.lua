local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))

local SkinConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkinConfig"))

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

local SkinShopService = {}

SkinShopService.networker = nil

local EMPTY_INVENTORY = {
	Boat = {
		Owned = {},
		Equipped = nil,
	},

	Dancer = {
		Owned = {},
		Equipped = nil,
	},
}

local function cloneEmptyInventory()
	return {
		Boat = {
			Owned = {},
			Equipped = nil,
		},

		Dancer = {
			Owned = {},
			Equipped = nil,
		},
	}
end

local function normalizeData(data)
	if not data then
		return nil
	end

	data.Coins = data.Coins or 0
	data.XP = data.XP or 0

	data.Skins = data.Skins or cloneEmptyInventory()

	data.Skins.Boat = data.Skins.Boat or {
		Owned = {},
		Equipped = nil,
	}

	data.Skins.Dancer = data.Skins.Dancer or {
		Owned = {},
		Equipped = nil,
	}

	data.Skins.Boat.Owned = data.Skins.Boat.Owned or {}
	data.Skins.Dancer.Owned = data.Skins.Dancer.Owned or {}

	if data.Skins.Boat.Equipped == nil then
		data.Skins.Boat.Equipped = "DefaultBoat"
	end

	if data.Skins.Dancer.Equipped == nil then
		data.Skins.Dancer.Equipped = "RobloxAvatar"
	end

	return data
end

function SkinShopService:Init()
	if self.networker then
		return
	end

	self.networker = Net.channel("SkinSystem"):GetServer(self, {
		"GetSkinInventory",
		"BuyBoatSkin",
		"EquipBoatSkin",
		"BuyCharacterSkin",
		"EquipCharacterSkin",
	})
end

function SkinShopService:BuildInventoryPayload(player)
	local data = PlayerDataService:GetData(player)

	if not data then
		return {
			Success = false,
			Error = "DATA_NOT_READY",
			Message = "Data player belum selesai dimuat.",

			Coins = 0,
			XP = 0,

			OwnedBoatSkins = EMPTY_INVENTORY.Boat.Owned,
			OwnedCharacterSkins = EMPTY_INVENTORY.Dancer.Owned,

			EquippedBoatSkin = nil,
			EquippedCharacterSkin = nil,

			BoatSkins = SkinConfig.BoatSkins or {},
			CharacterSkins = SkinConfig.CharacterSkins or {},
		}
	end

	data = normalizeData(data)

	return {
		Success = true,
		Message = "Inventory berhasil dimuat.",

		Coins = data.Coins,
		XP = data.XP,

		OwnedBoatSkins = data.Skins.Boat.Owned,
		OwnedCharacterSkins = data.Skins.Dancer.Owned,

		EquippedBoatSkin = data.Skins.Boat.Equipped,
		EquippedCharacterSkin = data.Skins.Dancer.Equipped,

		BoatSkins = SkinConfig.BoatSkins or {},
		CharacterSkins = SkinConfig.CharacterSkins or {},
	}
end

function SkinShopService:GetSkinInventory(player, requestData)
	return self:BuildInventoryPayload(player)
end

function SkinShopService:BuyBoatSkin(player, requestData)
	if type(requestData) ~= "table" then
		return {
			Success = false,
			Message = "Data tidak valid.",
			Inventory = self:BuildInventoryPayload(player),
		}
	end

	if not PlayerDataService:GetData(player) then
		return {
			Success = false,
			Message = "Data player belum selesai dimuat.",
			Inventory = self:BuildInventoryPayload(player),
		}
	end

	local boatSkinId = requestData.BoatSkinId

	if type(boatSkinId) ~= "string" or boatSkinId == "" then
		return {
			Success = false,
			Message = "BoatSkinId tidak valid.",
			Inventory = self:BuildInventoryPayload(player),
		}
	end

	local success, message = PlayerDataService:BuyBoatSkin(player, boatSkinId)

	return {
		Success = success,
		Message = message,
		Inventory = self:BuildInventoryPayload(player),
	}
end

function SkinShopService:EquipBoatSkin(player, requestData)
	if type(requestData) ~= "table" then
		return {
			Success = false,
			Message = "Data tidak valid.",
			Inventory = self:BuildInventoryPayload(player),
		}
	end

	if not PlayerDataService:GetData(player) then
		return {
			Success = false,
			Message = "Data player belum selesai dimuat.",
			Inventory = self:BuildInventoryPayload(player),
		}
	end

	local boatSkinId = requestData.BoatSkinId

	if type(boatSkinId) ~= "string" or boatSkinId == "" then
		return {
			Success = false,
			Message = "BoatSkinId tidak valid.",
			Inventory = self:BuildInventoryPayload(player),
		}
	end

	local success, message = PlayerDataService:EquipBoatSkin(player, boatSkinId)

	return {
		Success = success,
		Message = message,
		Inventory = self:BuildInventoryPayload(player),
	}
end

function SkinShopService:BuyCharacterSkin(player, requestData)
	if type(requestData) ~= "table" then
		return {
			Success = false,
			Message = "Data tidak valid.",
			Inventory = self:BuildInventoryPayload(player),
		}
	end

	if not PlayerDataService:GetData(player) then
		return {
			Success = false,
			Message = "Data player belum selesai dimuat.",
			Inventory = self:BuildInventoryPayload(player),
		}
	end

	local characterSkinId = requestData.CharacterSkinId

	if type(characterSkinId) ~= "string" or characterSkinId == "" then
		return {
			Success = false,
			Message = "CharacterSkinId tidak valid.",
			Inventory = self:BuildInventoryPayload(player),
		}
	end

	local success, message = PlayerDataService:BuyCharacterSkin(player, characterSkinId)

	return {
		Success = success,
		Message = message,
		Inventory = self:BuildInventoryPayload(player),
	}
end

function SkinShopService:EquipCharacterSkin(player, requestData)
	if type(requestData) ~= "table" then
		return {
			Success = false,
			Message = "Data tidak valid.",
			Inventory = self:BuildInventoryPayload(player),
		}
	end

	if not PlayerDataService:GetData(player) then
		return {
			Success = false,
			Message = "Data player belum selesai dimuat.",
			Inventory = self:BuildInventoryPayload(player),
		}
	end

	local characterSkinId = requestData.CharacterSkinId

	if type(characterSkinId) ~= "string" or characterSkinId == "" then
		return {
			Success = false,
			Message = "CharacterSkinId tidak valid.",
			Inventory = self:BuildInventoryPayload(player),
		}
	end

	local success, message = PlayerDataService:EquipCharacterSkin(player, characterSkinId)

	return {
		Success = success,
		Message = message,
		Inventory = self:BuildInventoryPayload(player),
	}
end

return SkinShopService
