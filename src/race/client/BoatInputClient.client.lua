local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local GROUP = "BoatRace"
local BoatInputRemote = Remotes.GetEvent(GROUP, "BoatInput")
local RaceStartedRemote = Remotes.GetEvent(GROUP, "RaceStarted")
local RaceFinishedRemote = Remotes.GetEvent(GROUP, "RaceFinished")

local BOOST_KEY = Enum.KeyCode.LeftShift

local isRaceActive = false
local isBoosting = false

local function setBoosting(value)
	if isBoosting == value then
		return
	end

	isBoosting = value

	BoatInputRemote:FireServer({
		IsBoosting = isBoosting,
	})
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not isRaceActive then
		return
	end

	if input.KeyCode == BOOST_KEY then
		setBoosting(true)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == BOOST_KEY then
		setBoosting(false)
	end
end)

RaceStartedRemote.OnClientEvent:Connect(function()
	isRaceActive = true
end)

RaceFinishedRemote.OnClientEvent:Connect(function()
	isRaceActive = false
	setBoosting(false)
end)
