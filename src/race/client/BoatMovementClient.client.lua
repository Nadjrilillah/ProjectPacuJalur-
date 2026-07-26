local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local BoatController = require(ReplicatedStorage.Shared.Classes.BoatController)

local GROUP = "BoatRace"
local BoatKinematicsRemote = Remotes.GetEvent(GROUP, "BoatKinematics")
local RaceStartedRemote = Remotes.GetEvent(GROUP, "RaceStarted")

local boatsFolder = workspace:WaitForChild("Boats")

local PLAYER_VISUAL_CONFIG = {
	RollAmount = 0.35,
	PitchAmount = 0.15,
	RollSpeed = 2.2,
	PitchSpeed = 3.2,
	VerticalBobSpeed = 3,
	SpeedlineStartSpeed = 70,
	SpeedlineStopSpeed = 55,
}

local BOT_VISUAL_CONFIG = {
	RollAmount = 0.25,
	PitchAmount = 0.12,
}

local controllers = {}

local function visualConfigFor(model)
	if model.Name == "PlayerBoat" then
		return PLAYER_VISUAL_CONFIG
	end

	return BOT_VISUAL_CONFIG
end

local function registerBoat(model)
	if not model:IsA("Model") then
		return
	end

	if controllers[model.Name] then
		return
	end

	controllers[model.Name] = BoatController.new(model, visualConfigFor(model))
end

local function unregisterBoat(model)
	local controller = controllers[model.Name]

	if not controller then
		return
	end

	controller:Destroy()
	controllers[model.Name] = nil
end

for _, model in ipairs(boatsFolder:GetChildren()) do
	registerBoat(model)
end

boatsFolder.ChildAdded:Connect(registerBoat)
boatsFolder.ChildRemoved:Connect(unregisterBoat)

BoatKinematicsRemote.OnClientEvent:Connect(function(states)
	if type(states) ~= "table" then
		return
	end

	for modelName, data in pairs(states) do
		local controller = controllers[modelName]

		if controller and type(data) == "table" then
			controller:ReceiveServerState(data.P or 0, data.S or 0)
		end
	end
end)

RaceStartedRemote.OnClientEvent:Connect(function(data)
	for _, controller in pairs(controllers) do
		controller:Start()
	end

	local playerController = controllers["PlayerBoat"]

	if playerController and type(data) == "table" and data.PlayerMaxSpeed then
		playerController:SetMaxSpeedAttribute(data.PlayerMaxSpeed)
	end
end)
