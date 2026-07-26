local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ConfigQTE = require(ReplicatedStorage.Shared.Config.ConfigQTE)
local CutsceneController = require(ReplicatedStorage.Shared.Classes.CutsceneController)
local LoadingScreenController = require(ReplicatedFirst.LoadingScreen)

local SKIP_INTRO_CUTSCENE = false
local SKIP_FINISH_CUTSCENE = true

local GROUP = "BoatRace"
local PlayIntroCutsceneRemote = Remotes.GetEvent(GROUP, "PlayIntroCutscene")
local RaceStartedRemote = Remotes.GetEvent(GROUP, "RaceStarted")
local BoatFinishedRemote = Remotes.GetEvent(GROUP, "BoatFinished")
local RaceFinishedRemote = Remotes.GetEvent(GROUP, "RaceFinished")
local QTERemote = Remotes.GetEvent(GROUP, "QTE")
local ClientCutsceneFinishedRemote = Remotes.GetEvent(GROUP, "ClientCutsceneFinished")
local ClientLoadingReadyRemote = Remotes.GetEvent(GROUP, "ClientLoadingReady")

local Client = {}

local ORBIT_RADIUS = 9
local ORBIT_HEIGHT = 4.5
local ORBIT_LOOK_HEIGHT = 0
local ORBIT_ANGULAR_SPEED = math.rad(30)

local orbitConnection = nil

local function findPlayerHead()
	local boatsFolder = workspace:FindFirstChild("Boats")
	local boat = boatsFolder and boatsFolder:FindFirstChild("PlayerBoat")

	if not boat then
		return nil
	end

	local dummy = boat:FindFirstChild("PlayerDummy", true)
	local head = dummy and dummy:FindFirstChild("Head")

	if head then
		return head
	end

	local dummyRoot = dummy and dummy:FindFirstChild("HumanoidRootPart")

	if dummyRoot then
		return dummyRoot
	end

	local boatRoot = boat:FindFirstChild("BoatRoot")

	if boatRoot then
		return boatRoot
	end

	if boat:IsA("Model") and boat.PrimaryPart then
		return boat.PrimaryPart
	end

	return boat:FindFirstChildWhichIsA("BasePart", true)
end

local function playFinishOrbitCamera()
	if orbitConnection then
		return
	end

	local camera = workspace.CurrentCamera
	local subject = findPlayerHead()

	if not camera or not subject then
		return
	end

	camera:SetAttribute("CutscenePlaying", true)
	camera.CameraType = Enum.CameraType.Scriptable

	local angle = 0
	local lastCenter = subject.Position

	orbitConnection = RunService.RenderStepped:Connect(function(dt)
		angle += ORBIT_ANGULAR_SPEED * dt

		camera.CameraType = Enum.CameraType.Scriptable
		camera:SetAttribute("CutscenePlaying", true)

		if subject.Parent then
			lastCenter = subject.Position
		end

		local center = lastCenter
		local offset = Vector3.new(math.sin(angle), 0, math.cos(angle)) * ORBIT_RADIUS
		local cameraPosition = center + offset + Vector3.new(0, ORBIT_HEIGHT, 0)
		local lookAt = center + Vector3.new(0, ORBIT_LOOK_HEIGHT, 0)

		camera.CFrame = CFrame.lookAt(cameraPosition, lookAt)
	end)
end

local function notifyServerCutsceneFinished(name)
	ClientCutsceneFinishedRemote:FireServer({
		Cutscene = name,
	})
end

local function notifyServerLoadingReady()
	ClientLoadingReadyRemote:FireServer({})
end

function Client:PlayIntroCutscene(data)
	CutsceneController.PlayIntro({
		Skip = SKIP_INTRO_CUTSCENE,
		OnFinished = function()
			notifyServerCutsceneFinished("Intro")
		end,
	})
end

function Client:RaceStarted(data)
	ConfigQTE:Show({

		Mode = "EndlessPenalty",
		RandomizeZonePosition = true,
		AllowDirectionChange = false,
		ZoneCenter = math.random(0, 359),
		StartAngle = math.random(0, 359),
		RotationDirection = (math.random(0, 1) == 0) and -1 or 1,
		RequiredHits = 10,
		Speed = 240,
		SpeedIncreaseOnHit = 35,
		SpeedDecreaseOnMiss = 45,
		MinSpeed = 120,
		MaxSpeed = 520,

		ZoneSize = 70,
		ZoneShrinkAmount = 10,
		MinZoneSize = 15,

		OnHit = function(hitData)
			QTERemote:FireServer({
				Action = "Hit",
				Result = hitData.Result,
				currentHits = hitData.currentHits,
				requiredHits = hitData.requiredHits,
				angle = hitData.angle,
				zoneSize = hitData.zoneSize,
				speed = hitData.speed,
			})
		end,

		OnMiss = function(missData)
			QTERemote:FireServer({
				Action = "Miss",
				currentHits = missData.currentHits,
				requiredHits = missData.requiredHits,
				angle = missData.angle,
				zoneSize = missData.zoneSize,
				speed = missData.speed,
			})
		end,
	})
end

function Client:BoatFinished(result)
	if not result then
		return
	end

	if result.id ~= "Player" then
		print("Boat Finished (bukan player, QTE tetap jalan):", result.rank, result.name)
		return
	end

	ConfigQTE.Close()
	playFinishOrbitCamera()
	print("Boat Finished:", result.rank, result.name)
end

local RECAP_DELAY_AFTER_SKIP = 3

function Client:RaceFinished(payload)
	if not payload then
		return
	end

	ConfigQTE.Close()

	CutsceneController.PlayFinished({
		Skip = SKIP_FINISH_CUTSCENE,
		OnFinished = function(wasSkipped)
			if wasSkipped then
				task.wait(RECAP_DELAY_AFTER_SKIP)
			end

			if _G.RevealRaceRecap then
				_G.RevealRaceRecap()
			end
		end,
	})

	print("Race Finished:", payload.reason)
end

PlayIntroCutsceneRemote.OnClientEvent:Connect(function(data)
	Client:PlayIntroCutscene(data)
end)

RaceStartedRemote.OnClientEvent:Connect(function(data)
	Client:RaceStarted(data)
end)

BoatFinishedRemote.OnClientEvent:Connect(function(result)
	Client:BoatFinished(result)
end)

RaceFinishedRemote.OnClientEvent:Connect(function(payload)
	Client:RaceFinished(payload)
end)

if LoadingScreenController.IsRunning() then
	LoadingScreenController.Closed:Connect(notifyServerLoadingReady)
else
	notifyServerLoadingReady()
end
