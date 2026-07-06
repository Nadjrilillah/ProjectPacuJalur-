local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local ConfigQTE = require(ReplicatedStorage.Shared.Config.ConfigQTE)
local CutsceneController = require(ReplicatedStorage.Shared.Classes.CutsceneController)
local LoadingScreenController = require(ReplicatedFirst.LoadingScreen)

local SKIP_INTRO_CUTSCENE = false
local SKIP_FINISH_CUTSCENE = false

local Client = {}
local networker

local function notifyServerCutsceneFinished(name)
	if networker then
		networker:fire("ClientCutsceneFinished", {
			Cutscene = name,
		})
	end
end

local function notifyServerLoadingReady()
	if networker then
		networker:fire("ClientLoadingReady", {})
	end
end

function Client:PlayIntroCutscene(data)
	print("[QTEClient] PlayIntroCutscene diterima | Skip =", SKIP_INTRO_CUTSCENE)
	print("[QTEClient] CutsceneController.IsAvailable('Intro') =", CutsceneController.IsAvailable("Intro"))
	print(
		"[QTEClient] ReplicatedStorage.CutsceneIntro ada? =",
		game:GetService("ReplicatedStorage"):FindFirstChild("CutsceneIntro") ~= nil
	)

	CutsceneController.PlayIntro({
		Skip = SKIP_INTRO_CUTSCENE,
		OnFinished = function()
			print("[QTEClient] Intro cutscene selesai")
			notifyServerCutsceneFinished("Intro")
		end,
	})
end

function Client:RaceStarted(data)
	print("Race Started")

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
			networker:fire("QTE", {
				Action = "Hit",
				currentHits = hitData.currentHits,
				requiredHits = hitData.requiredHits,
				angle = hitData.angle,
				zoneSize = hitData.zoneSize,
				speed = hitData.speed,
			})
		end,

		OnMiss = function(missData)
			networker:fire("QTE", {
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
	ConfigQTE.Close()
	print("Boat Finished:", result.rank, result.name)
end

function Client:RaceFinished(payload)
	if not payload then
		return
	end

	ConfigQTE.Close()

	CutsceneController.PlayFinished({
		Skip = SKIP_FINISH_CUTSCENE,
		OnFinished = function() end,
	})

	print("Race Finished:", payload.reason)
end

networker = Net.channel("BoatRace"):GetClient(Client)

if LoadingScreenController.IsRunning() then
	LoadingScreenController.Closed:Connect(notifyServerLoadingReady)
else
	-- Loading screen sudah ketutup duluan sebelum script ini sempat connect
	-- (mis. race place-nya ringan) -- langsung kasih tahu server saja.
	notifyServerLoadingReady()
end
