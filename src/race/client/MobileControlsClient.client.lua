local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MobileSetup = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MobileSetup"))

local player = Players.LocalPlayer
local playerScripts = player:WaitForChild("PlayerScripts")
local playerModule = require(playerScripts:WaitForChild("PlayerModule"))

MobileSetup.HideJumpButton()
MobileSetup.ForceLandscape()

local function disableMovementControls()
	local ok, controls = pcall(function()
		return playerModule:GetControls()
	end)

	if ok and controls then
		controls:Disable()
	end
end

if player.Character then
	disableMovementControls()
end

player.CharacterAdded:Connect(function()
	task.defer(disableMovementControls)
end)
