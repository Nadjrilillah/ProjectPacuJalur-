local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.react)
local ReactRoblox = require(ReplicatedStorage.Packages.reactroblox)

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Countdown = require(ReplicatedStorage.Shared.UI.Countdown)

local CountdownRemote = Remotes.GetEvent("BoatRace", "Countdown")

local e = React.createElement
local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local hostFolder = Instance.new("Folder")
hostFolder.Name = "CountdownRoot"
hostFolder.Parent = playerGui

local root = ReactRoblox.createRoot(hostFolder)

local currentValue = nil
local token = 0
local hideToken = 0

local function render()
	root:render(e(Countdown, {
		Value = currentValue,
		Token = token,
	}))
end

local function onCountdown(data)
	if not data then
		return
	end

	hideToken += 1

	currentValue = data.Value
	token += 1
	render()

	if data.Value == "GO" then
		local myHideToken = hideToken

		task.delay(1, function()
			if myHideToken ~= hideToken then
				return
			end

			currentValue = nil
			render()
		end)
	end
end

CountdownRemote.OnClientEvent:Connect(onCountdown)

render()
