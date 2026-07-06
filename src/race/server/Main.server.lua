local servicesFolder = script.Parent

local PlayerDataService = require(servicesFolder:WaitForChild("Module"):WaitForChild("PlayerDataService"))
local RaceService = require(servicesFolder:WaitForChild("Module"):WaitForChild("RaceService"))

PlayerDataService:Init()
RaceService:Init()

print("[Race Main] Started")
