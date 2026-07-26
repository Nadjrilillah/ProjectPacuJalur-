local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))
local MenuBoatDisplayService = require(script.Parent:WaitForChild("MenuBoatDisplayService"))

local SkinConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkinConfig"))

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local GROUP = "SkinSystem"

local SkinShopService = {}

SkinShopService._initialized = false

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
	if self._initialized then
		return
	end

	self._initialized = true

	local GetSkinInventoryRemote = Remotes.GetFunction(GROUP, "GetSkinInventory")
	local BuyBoatSkinRemote = Remotes.GetFunction(GROUP, "BuyBoatSkin")
	local EquipBoatSkinRemote = Remotes.GetFunction(GROUP, "EquipBoatSkin")
	local BuyCharacterSkinRemote = Remotes.GetFunction(GROUP, "BuyCharacterSkin")
	local EquipCharacterSkinRemote = Remotes.GetFunction(GROUP, "EquipCharacterSkin")
	local PreviewBoatSkinRemote = Remotes.GetEvent(GROUP, "PreviewBoatSkin")

	GetSkinInventoryRemote.OnServerInvoke = function(player, requestData)
		return self:GetSkinInventory(player, requestData)
	end

	BuyBoatSkinRemote.OnServerInvoke = function(player, requestData)
		return self:BuyBoatSkin(player, requestData)
	end

	EquipBoatSkinRemote.OnServerInvoke = function(player, requestData)
		return self:EquipBoatSkin(player, requestData)
	end

	BuyCharacterSkinRemote.OnServerInvoke = function(player, requestData)
		return self:BuyCharacterSkin(player, requestData)
	end

	EquipCharacterSkinRemote.OnServerInvoke = function(player, requestData)
		return self:EquipCharacterSkin(player, requestData)
	end

	PreviewBoatSkinRemote.OnServerEvent:Connect(function(player, boatSkinId)
		self:PreviewBoatSkin(player, boatSkinId)
	end)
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

	if success then
		MenuBoatDisplayService:ApplyBoatSkin(boatSkinId, true)
	end

	return {
		Success = success,
		Message = message,
		Inventory = self:BuildInventoryPayload(player),
	}
end

function SkinShopService:PreviewBoatSkin(player, boatSkinId)
	if type(boatSkinId) ~= "string" or boatSkinId == "" then
		return
	end

	if not SkinConfig.BoatSkins[boatSkinId] then
		return
	end

	MenuBoatDisplayService:ApplyBoatSkin(boatSkinId, true)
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

	if success then
		MenuBoatDisplayService:ApplyCharacterSkin(characterSkinId, player)
	end

	return {
		Success = success,
		Message = message,
		Inventory = self:BuildInventoryPayload(player),
	}
end

return SkinShopService
