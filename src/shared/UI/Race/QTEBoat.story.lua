local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("reactroblox"))

local QTEBoat = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Classes"):WaitForChild("QTEBoat"))

local e = React.createElement

-- ============================================================
-- QTEBoat reads its SpeedMeter fill from workspace.Boats.PlayerBoat's
-- Speed/MaxSpeed attributes (see BindSpeed() in QTEBoat.lua). That rig
-- only exists during real gameplay, not in this isolated story, so
-- without a stand-in the meter has nothing to read and stays empty
-- forever. CreateMockPlayerBoat() creates a throwaway Instance in the
-- exact spot QTEBoat expects it, and StartMockSpeedLoop() drives its
-- Speed attribute up and down on a sine wave so the meter (and its
-- speed-based color) keep animating the whole time you're previewing.
-- ============================================================
local function CreateMockPlayerBoat()
	local boatsFolder = workspace:FindFirstChild("Boats")
	if not boatsFolder then
		boatsFolder = Instance.new("Folder")
		boatsFolder.Name = "Boats"
		boatsFolder.Parent = workspace
	end

	local playerBoat = boatsFolder:FindFirstChild("PlayerBoat")
	if not playerBoat then
		-- Configuration is a good pick here: it's a plain, non-visual
		-- Instance that exists purely to hold attributes, so we don't
		-- need to worry about Anchored/CanCollide/Transparency like we
		-- would with a Part.
		playerBoat = Instance.new("Configuration")
		playerBoat.Name = "PlayerBoat"
		playerBoat.Parent = boatsFolder
	end

	playerBoat:SetAttribute("Speed", 0)
	playerBoat:SetAttribute("MaxSpeed", 520)

	return playerBoat
end

local function StartMockSpeedLoop(playerBoat)
	local running = true

	task.spawn(function()
		while running and playerBoat.Parent do
			local t = os.clock()
			local speed = 320 + math.sin(t * 0.6) * 200
			playerBoat:SetAttribute("Speed", speed)
			RunService.Heartbeat:Wait()
		end
	end)

	return function()
		running = false
	end
end

local function QTEStory()
	return e(React.Fragment, nil, {
		Boat = e(QTEBoat, {
			Title = "Dayung!",
			Mode = "EndlessPenalty",
			RandomizeZonePosition = true,
			AllowDirectionChange = false,
			Speed = 220,
			ZoneSize = 70,
			ZoneShrinkAmount = 8,
			MinZoneSize = 18,
			RequiredHits = 10,
			SpeedIncreaseOnHit = 35,
			SpeedIncreaseOnPerfect = 55,
			SpeedDecreaseOnMiss = 45,
			MinSpeed = 120,
			MaxSpeed = 520,

			OnHit = function(payload)
				print("[QTEBoat.story] Hit:", payload.Result, "speed:", math.floor(payload.speed))
			end,

			OnMiss = function(payload)
				print("[QTEBoat.story] Miss | speed:", math.floor(payload.speed))
			end,
		}),
	})
end

return function(target)
	local playerBoat = CreateMockPlayerBoat()
	local stopMockSpeedLoop = StartMockSpeedLoop(playerBoat)

	local root = ReactRoblox.createRoot(target)
	root:render(e(QTEStory))

	return function()
		stopMockSpeedLoop()
		root:unmount()

		if playerBoat and playerBoat.Parent then
			playerBoat:Destroy()
		end
	end
end