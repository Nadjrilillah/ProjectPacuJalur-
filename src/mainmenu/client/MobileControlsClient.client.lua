local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MobileSetup = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MobileSetup"))

MobileSetup.HideJumpButton()
MobileSetup.ForceLandscape()
