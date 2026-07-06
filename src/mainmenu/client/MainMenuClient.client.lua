local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local ReactRoblox = require(ReplicatedStorage.Packages.reactroblox)
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

local MainMenuApp = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UI"):WaitForChild("MainMenu"):WaitForChild("MainMenuApp")
)
local LoadingScreenController = require(ReplicatedFirst:WaitForChild("LoadingScreen"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local oldGui = playerGui:FindFirstChild("MainMenuGui")

if oldGui then
	oldGui:Destroy()
end

Players.CharacterAutoLoads = false

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MainMenuGui"
screenGui.IgnoreGuiInset = true
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local root = ReactRoblox.createRoot(screenGui)
local e = React.createElement

local busy = false
local statusText = ""
local cameraConnection = nil
local networker = nil

local MainMenuClient = {}

local function getCurrentCamera()
	local camera = Workspace.CurrentCamera

	if camera then
		return camera
	end

	Workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
	return Workspace.CurrentCamera
end

local function stopMenuCamera()
	if cameraConnection then
		cameraConnection:Disconnect()
		cameraConnection = nil
	end
end

local function setupMenuCamera()
	local menuFolder = Workspace:WaitForChild("PlayerMenu", 15)

	if not menuFolder then
		warn("[MainMenuClient] Workspace.PlayerMenu tidak ditemukan")
		return
	end

	local cameraPoint = menuFolder:WaitForChild("CameraPoint", 15)

	if not cameraPoint then
		warn("[MainMenuClient] Workspace.PlayerMenu.CameraPoint tidak ditemukan")
		return
	end

	local camera = getCurrentCamera()

	if not camera then
		warn("[MainMenuClient] CurrentCamera tidak tersedia")
		return
	end

	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = cameraPoint.CFrame

	stopMenuCamera()

	local MENU_CAMERA_LERP_RATE = 8 -- was a fixed 0.12-per-frame fraction (mobile-jittery)

	cameraConnection = RunService.RenderStepped:Connect(function(dt)
		if not cameraPoint.Parent then
			return
		end

		local currentCamera = Workspace.CurrentCamera

		if not currentCamera then
			return
		end

		currentCamera.CameraType = Enum.CameraType.Scriptable
		local alpha = 1 - math.exp(-MENU_CAMERA_LERP_RATE * math.min(dt, 1 / 20))
		currentCamera.CFrame = currentCamera.CFrame:Lerp(cameraPoint.CFrame, alpha)
	end)
end

local function render()
	root:render(e(MainMenuApp, {
		Busy = busy,
		StatusText = statusText,

		OnStart = function()
			if busy then
				return
			end

			busy = true
			statusText = "Menyiapkan match..."
			render()

			LoadingScreenController.Start({
				BaseText = "Mencari arena",
			})

			networker:fire("StartMatch")
		end,

		OnStore = function()
			if busy then
				return
			end

			statusText = "Membuka Store..."
			render()

			networker:fire("OpenStore")
		end,

		OnCustomize = function()
			if busy then
				return
			end

			statusText = "Membuka Customize..."
			render()

			networker:fire("OpenCustomize")
		end,

		OnSettings = function()
			if busy then
				return
			end

			statusText = "Settings belum dibuat."
			render()
		end,
	}))
end

function MainMenuClient:TeleportStarted(message)
	statusText = message or "Teleport dimulai..."
	render()
end

function MainMenuClient:TeleportFailed(message)
	busy = false
	statusText = message or "Teleport gagal."
	render()

	LoadingScreenController.Stop()
end

function MainMenuClient:DataNotReady(message)
	busy = false
	statusText = message or "Data belum selesai dimuat."
	render()

	LoadingScreenController.Stop()
end

function MainMenuClient:OpenStore(message)
	busy = false
	statusText = message or "Store dibuka."
	render()
end

function MainMenuClient:OpenCustomize(message)
	busy = false
	statusText = message or "Customize dibuka."
	render()
end

networker = Net.channel("MainMenu"):GetClient(MainMenuClient)

setupMenuCamera()
render()
