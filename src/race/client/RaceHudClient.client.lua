local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")

local React = require(ReplicatedStorage.Packages.react)
local ReactRoblox = require(ReplicatedStorage.Packages.reactroblox)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RaceProgress = require(ReplicatedStorage.Shared.UI.RaceProgress)
local QTEResultPopup = require(ReplicatedStorage.Shared.UI.QTEResultPopup)
local RaceResult = require(ReplicatedStorage.Shared.UI.RaceResult)
local LoadingScreenController = require(ReplicatedFirst:WaitForChild("LoadingScreen"))

local GROUP = "BoatRace"
local RaceProgressUpdatedRemote = Remotes.GetEvent(GROUP, "RaceProgressUpdated")
local RaceProgressHiddenRemote = Remotes.GetEvent(GROUP, "RaceProgressHidden")
local QTEResultPopupRemote = Remotes.GetEvent(GROUP, "QTEResultPopup")
local RaceFinishedRemote = Remotes.GetEvent(GROUP, "RaceFinished")
local ReturnToMenuRemote = Remotes.GetEvent(GROUP, "ReturnToMenu")
local FindMatchRequestRemote = Remotes.GetEvent(GROUP, "FindMatchRequest")
local RestartRaceRemote = Remotes.GetEvent(GROUP, "RestartRace")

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
local resultPayload = nil
local resultVisible = false
local showRecap = false

local render
local isTeleportRequested = false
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

local function applyThumbnailsToList(list)
	if not list then
		return list
	end

	local newList = table.clone(list)

	for index, entry in ipairs(newList) do
		local userId = entry.UserId

		if userId then
			requestThumbnail(userId)

			local resolved = thumbnailCache[userId]
				or ("rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=420&h=420")

			local entryCopy = table.clone(entry)
			entryCopy.CharacterIcon = resolved
			newList[index] = entryCopy
		end
	end

	return newList
end

local function applyThumbnailsToPayload(payload)
	if not payload or not payload.Boats then
		return payload
	end

	local newPayload = table.clone(payload)
	newPayload.Boats = applyThumbnailsToList(payload.Boats)

	return newPayload
end

local function applyThumbnailsToResultPayload(payload)
	if not payload or not payload.results then
		return payload
	end

	local newPayload = table.clone(payload)
	newPayload.results = applyThumbnailsToList(payload.results)

	return newPayload
end

local function requestTeleport(remote, loadingText)
	if isTeleportRequested then
		return
	end

	isTeleportRequested = true

	LoadingScreenController.Start({ BaseText = loadingText })
	LoadingScreenController.PrepareTeleportGui()

	remote:FireServer()
end

local function RaceHud()
	local resolvedPayload = applyThumbnailsToPayload(rawProgressPayload)
	local resolvedResultPayload = applyThumbnailsToResultPayload(resultPayload or {})

	return e(React.Fragment, nil, {
		RaceProgress = e(RaceProgress, {
			Payload = resolvedPayload,
		}),

		QTEResultPopup = e(QTEResultPopup, {
			Result = popupResult,
			Token = popupToken,
		}),

		ResultRace = e(RaceResult, {
			Visible = resultVisible,
			Payload = resolvedResultPayload,
			ShowRecap = showRecap,
			OnMenu = function()
				requestTeleport(ReturnToMenuRemote, "Kembali ke menu")
			end,
			OnFindMatch = function()
				requestTeleport(FindMatchRequestRemote, "Mencari pertandingan")
			end,
			OnTryAgain = function()
				requestTeleport(RestartRaceRemote, "Memulai ulang map")
			end,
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

function Client:RaceFinished(payload)
	if not payload then
		return
	end

	resultPayload = payload
	resultVisible = true
	render()
end

function _G.RevealRaceRecap()
	showRecap = true
	render()
end

RaceProgressUpdatedRemote.OnClientEvent:Connect(function(payload)
	Client:RaceProgressUpdated(payload)
end)

RaceProgressHiddenRemote.OnClientEvent:Connect(function()
	Client:RaceProgressHidden()
end)

QTEResultPopupRemote.OnClientEvent:Connect(function(data)
	Client:QTEResultPopup(data)
end)

RaceFinishedRemote.OnClientEvent:Connect(function(payload)
	Client:RaceFinished(payload)
end)

render()
