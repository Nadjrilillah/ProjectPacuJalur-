local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
local SkinShopPanel = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UI"):WaitForChild("SkinShopPanel"))
local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react-roblox"))

local player = Players.LocalPlayer

local Client = {}
local networker = nil
local root = ReactRoblox.createRoot(player:WaitForChild("PlayerGui"))
local inventory = nil
local visible = false
local message = ""
local mode = "Shop"

local function Render()
	local element = React.createElement(SkinShopPanel, {
		Visible = visible,
		Inventory = inventory or {},
		Message = message,
		Mode = mode,

		OnClose = function()
			visible = false
			Render()

			if _G.OpenMainMenu then
				_G.OpenMainMenu()
			end
		end,

		OnBuyBoat = function(boatSkinId)
			local result = networker:fetch("BuyBoatSkin", {
				BoatSkinId = boatSkinId,
			})

			if result then
				message = result.Message or ""
				inventory = result.Inventory or inventory
			end

			Render()
		end,

		OnEquipBoat = function(boatSkinId)
			local result = networker:fetch("EquipBoatSkin", {
				BoatSkinId = boatSkinId,
			})

			if result then
				message = result.Message or ""
				inventory = result.Inventory or inventory
			end

			Render()
		end,

		OnBuyCharacter = function(characterSkinId)
			local result = networker:fetch("BuyCharacterSkin", {
				CharacterSkinId = characterSkinId,
			})

			if result then
				message = result.Message or ""
				inventory = result.Inventory or inventory
			end

			Render()
		end,

		OnEquipCharacter = function(characterSkinId)
			local result = networker:fetch("EquipCharacterSkin", {
				CharacterSkinId = characterSkinId,
			})

			if result then
				message = result.Message or ""
				inventory = result.Inventory or inventory
			end

			Render()
		end,
	})

	root:render(element)
end

local function RefreshInventory()
	inventory = networker:fetch("GetSkinInventory", {})

	if not inventory then
		inventory = {}
		message = "Inventory gagal dimuat"
	end
end

function _G.OpenSkinShop(openMode)
	mode = openMode or "Shop"
	message = ""
	RefreshInventory()
	visible = true
	Render()
end

function _G.CloseSkinShop()
	visible = false
	Render()
end

networker = Net.channel("SkinSystem"):GetClient(Client)
RefreshInventory()
Render()

print("[SkinShopClient] Ready. Test dengan command: _G.OpenSkinShop()")
