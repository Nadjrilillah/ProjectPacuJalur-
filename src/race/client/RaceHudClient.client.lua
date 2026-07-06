local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.react)
local ReactRoblox = require(ReplicatedStorage.Packages.reactroblox)
local Net = require(ReplicatedStorage.Shared.Net)
local RaceProgress = require(ReplicatedStorage.Shared.UI.RaceProgress)
local QTEResultPopup = require(ReplicatedStorage.Shared.UI.QTEResultPopup)

local DEBUG = false

local e = React.createElement
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local hostFolder = Instance.new("Folder")
hostFolder.Name = "RaceHudRoot"
hostFolder.Parent = playerGui

local root = ReactRoblox.createRoot(hostFolder)

local Client = {}
local rawProgressPayload = {
	Visible = false,
	Boats = {},
}
local popupResult = nil
local popupToken = 0

local render
local thumbnailCache = {}
local pendingThumbnailFetches = {}
local THUMB_TYPE = Enum.ThumbnailType.HeadShot
local THUMB_SIZE = Enum.ThumbnailSize.Size420x420

local function requestThumbnail(userId)
	if not userId then
		return
	end

	if thumbnailCache[userId] then
		return
	end

	if pendingThumbnailFetches[userId] then
		return
	end

	pendingThumbnailFetches[userId] = true

	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(userId, THUMB_TYPE, THUMB_SIZE)
		end)

		pendingThumbnailFetches[userId] = nil

		if ok and content then
			thumbnailCache[userId] = content
			if render then
				render()
			end
		else
			warn("[RaceHudClient] GetUserThumbnailAsync gagal untuk UserId", userId, "err:", content)
		end
	end)
end

local function applyThumbnailsToPayload(payload)
	if not payload or not payload.Boats then
		return payload
	end

	local newBoats = table.clone(payload.Boats)

	for index, boatData in ipairs(newBoats) do
		local userId = boatData.UserId

		if userId then
			requestThumbnail(userId)

			local resolved = thumbnailCache[userId]
				or ("rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=420&h=420")

			local boatCopy = table.clone(boatData)
			boatCopy.CharacterIcon = resolved
			newBoats[index] = boatCopy
		end
	end

	local newPayload = table.clone(payload)
	newPayload.Boats = newBoats

	return newPayload
end

local function RaceHud()
	local resolvedPayload = applyThumbnailsToPayload(rawProgressPayload)

	return e(React.Fragment, nil, {
		RaceProgress = e(RaceProgress, {
			Payload = resolvedPayload,
		}),

		QTEResultPopup = e(QTEResultPopup, {
			Result = popupResult,
			Token = popupToken,
		}),
	})
end

render = function()
	local ok, err = pcall(function()
		root:render(e(RaceHud))
	end)

	if not ok then
		warn("[RaceHudClient] render gagal:", err)
	end
end

function Client:RaceProgressUpdated(payload)
	if DEBUG then
		print(
			"[RaceHudClient] RaceProgressUpdated | Visible =",
			payload and payload.Visible,
			"| #Boats =",
			payload and payload.Boats and #payload.Boats
		)
	end

	rawProgressPayload = payload or {
		Visible = false,
		Boats = {},
	}
	render()
end

function Client:RaceProgressHidden()
	rawProgressPayload = {
		Visible = false,
		Boats = rawProgressPayload.Boats or {},
	}
	render()
end

function Client:QTEResultPopup(data)
	if not data then
		return
	end

	popupResult = data.Result
	popupToken += 1
	render()
end

Net.channel("BoatRace"):GetClient(Client)

render()
