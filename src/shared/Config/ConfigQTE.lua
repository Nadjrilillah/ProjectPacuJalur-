local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("reactroblox"))
local QTEBoat = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Classes"):WaitForChild("QTEBoat"))

local ConfigQTE = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local hostFolder = Instance.new("Folder")
hostFolder.Name = "QTERoot"
hostFolder.Parent = playerGui

local root = nil
local isClosing = false

function ConfigQTE:Show(config)
	if root then
		return
	end

	config = config or {}

	isClosing = false

	if config.Mode == nil then
		config.Mode = "Normal"
	end

	if config.RandomizeZonePosition == nil then
		config.RandomizeZonePosition = true
	end

	if config.ZoneCenter == nil then
		config.ZoneCenter = 180
	end

	local originalOnClosed = config.OnClosed

	config.OnClosed = function()
		if originalOnClosed then
			originalOnClosed()
		end

		if root then
			root:unmount()
			root = nil
			isClosing = false
		end
	end

	local element = React.createElement(QTEBoat, config)
	root = ReactRoblox.createRoot(hostFolder)
	root:render(element)
end

function ConfigQTE:Close()
	if not root or isClosing then
		return
	end

	isClosing = true

	local currentElement = React.createElement(QTEBoat, {
		ShouldClose = true,
		Mode = "Normal",
		RandomizeZonePosition = false,

		OnClosed = function()
			if root then
				root:unmount()
				root = nil
				isClosing = false
			end
		end,
	})

	root:render(currentElement)
end

return ConfigQTE
