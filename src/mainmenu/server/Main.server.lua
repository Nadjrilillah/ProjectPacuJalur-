local ServerScriptService = game:GetService("ServerScriptService")

local serverFolder = ServerScriptService:WaitForChild("Server")
local servicesFolder = serverFolder:WaitForChild("Services"):WaitForChild("Module")

local PlayerDataService = require(servicesFolder:WaitForChild("PlayerDataService"))
local PlaceRouterService = require(servicesFolder:WaitForChild("PlaceRouterService"))
local MainMenuService = require(servicesFolder.MainMenuService)
local SkinShopService = require(servicesFolder:WaitForChild("SkinShopService"))

PlayerDataService:Init()
PlaceRouterService:Init()
SkinShopService:Init()
MainMenuService:Init()

print("[Server Main] Started")
