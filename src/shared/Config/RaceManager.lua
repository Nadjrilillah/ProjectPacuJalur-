local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boat = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Classes"):WaitForChild("Boat"))
local BotBoat = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Classes"):WaitForChild("BotBoat"))

local RaceManager = {}
RaceManager.__index = RaceManager

local FINISH_COAST_DURATION = 1.6

local function flatDirectionAndDistance(fromPosition, toPosition)
	local delta = Vector3.new(toPosition.X - fromPosition.X, 0, toPosition.Z - fromPosition.Z)
	local distance = delta.Magnitude

	if distance < 1e-4 then
		return Vector3.new(0, 0, -1), 0
	end

	return delta.Unit, distance
end

function RaceManager.new()
	local self = setmetatable({}, RaceManager)

	self.playerBoat = nil
	self.playerFinishProgress = 0
	self.bots = {}

	self.isRunning = false
	self.isCountingDown = false

	self._connection = nil

	self.finishPosition = nil
	self.finishPart = nil

	self.finishedMap = {}
	self.results = {}

	self.startTime = 0
	self.maxRaceTime = nil

	self.onBoatFinished = nil
	self.onBoatStopped = nil
	self.onRaceFinished = nil

	return self
end

function RaceManager:SetFinishLine(finishObject, config)
	config = config or {}

	local finishPart

	if finishObject:IsA("BasePart") then
		finishPart = finishObject
	elseif finishObject:IsA("Model") then
		finishPart = finishObject.PrimaryPart or finishObject:FindFirstChildWhichIsA("BasePart", true)
	end

	if not finishPart then
		error("[RaceManager] FinishLine harus punya BasePart di dalamnya")
	end

	self.finishPart = finishPart
	self.finishPosition = finishPart.Position
	self.maxRaceTime = config.MaxRaceTime
end

function RaceManager:SetPlayerBoat(boatModel: Model, config)
	if self.playerBoat then
		self.playerBoat:Destroy()
		self.playerBoat = nil
	end

	local startPosition = boatModel:GetPivot().Position

	if self.finishPosition then
		local _, distance = flatDirectionAndDistance(startPosition, self.finishPosition)
		self.playerFinishProgress = distance
	else
		self.playerFinishProgress = 0
	end

	self.playerBoat = Boat.new(boatModel.Name, config)

	return self.playerBoat
end

function RaceManager:AddBot(boatModel: Model, config)
	local startPosition = boatModel:GetPivot().Position
	local finishProgress = 0

	if self.finishPosition then
		local _, distance = flatDirectionAndDistance(startPosition, self.finishPosition)
		finishProgress = distance
	end

	local bot = BotBoat.new(boatModel.Name, config)
	table.insert(self.bots, { boat = bot, finishProgress = finishProgress })

	return bot
end

function RaceManager:GetAllRacers()
	local racers = {}

	if self.playerBoat then
		table.insert(racers, {
			id = "Player",
			type = "Player",
			name = "Player",
			boat = self.playerBoat,
			finishProgress = self.playerFinishProgress,
		})
	end

	for index, entry in ipairs(self.bots) do
		table.insert(racers, {
			id = "Bot_" .. index,
			type = "Bot",
			name = "Bot " .. index,
			boat = entry.boat,
			finishProgress = entry.finishProgress,
		})
	end

	return racers
end

function RaceManager:GetProgress(racer)
	return racer.boat:GetProgress()
end

function RaceManager:AddResult(racer, didFinish)
	if self.finishedMap[racer.id] then
		return
	end

	if didFinish == nil then
		didFinish = true
	end

	self.finishedMap[racer.id] = true

	local result = {
		rank = #self.results + 1,
		id = racer.id,
		type = racer.type,
		name = racer.name,
		time = os.clock() - self.startTime,
		progress = self:GetProgress(racer),
		didFinish = didFinish,
	}

	table.insert(self.results, result)

	racer.boat:BeginFinishCoast(FINISH_COAST_DURATION, function()
		if self.onBoatStopped then
			self.onBoatStopped(racer.id)
		end
	end)

	if self.onBoatFinished then
		self.onBoatFinished(result)
	end
end

function RaceManager:CheckRacersFinish()
	for _, racer in ipairs(self:GetAllRacers()) do
		if not self.finishedMap[racer.id] then
			if racer.finishProgress > 0 and self:GetProgress(racer) >= racer.finishProgress then
				self:AddResult(racer)
			end
		end
	end
end

function RaceManager:CheckFinish()
	local totalRacers = 1 + #self.bots

	if #self.results >= totalRacers then
		self:FinishRace("AllFinished")
		return
	end

	if self.maxRaceTime and os.clock() - self.startTime >= self.maxRaceTime then
		self:FinishRace("TimeLimit")
	end
end

function RaceManager:FillUnfinishedResults()
	local unfinished = {}

	for _, racer in ipairs(self:GetAllRacers()) do
		if not self.finishedMap[racer.id] then
			table.insert(unfinished, {
				racer = racer,
				progress = self:GetProgress(racer),
			})
		end
	end

	table.sort(unfinished, function(a, b)
		return a.progress > b.progress
	end)

	for _, item in ipairs(unfinished) do
		self:AddResult(item.racer, false)
	end
end

function RaceManager:FinishRace(reason)
	if not self.isRunning then
		return
	end

	self:FillUnfinishedResults()
	self:StopRace()

	if self.onRaceFinished then
		self.onRaceFinished({
			reason = reason,
			results = self.results,
		})
	end
end

function RaceManager:Countdown(seconds: number, onTick, onFinished)
	if self.isCountingDown then
		return
	end

	self.isCountingDown = true

	task.spawn(function()
		for i = seconds, 1, -1 do
			if not self.isCountingDown then
				return
			end

			if onTick then
				onTick(i)
			end

			task.wait(1)
		end

		if not self.isCountingDown then
			return
		end

		if onTick then
			onTick("GO")
		end

		task.wait(0.5)

		self.isCountingDown = false

		if onFinished then
			onFinished()
		end
	end)
end

function RaceManager:StartRace()
	if self.isRunning then
		return
	end

	self.isRunning = true
	self.startTime = os.clock()
	self.results = {}
	self.finishedMap = {}

	if self.playerBoat then
		self.playerBoat:Start()
	end

	for _, entry in ipairs(self.bots) do
		entry.boat:Start()
	end

	if self._connection then
		self._connection:Disconnect()
		self._connection = nil
	end

	self._connection = RunService.Heartbeat:Connect(function(dt)
		self:Update(dt)
	end)
end

function RaceManager:Update(dt)
	if not self.isRunning then
		return
	end

	self:CheckRacersFinish()
	self:CheckFinish()
end

function RaceManager:StopRace()
	self.isRunning = false
	self.isCountingDown = false

	if self.playerBoat then
		self.playerBoat:Stop()
	end

	for _, entry in ipairs(self.bots) do
		entry.boat:Stop()
	end

	if self._connection then
		self._connection:Disconnect()
		self._connection = nil
	end
end

function RaceManager:PlayerHit(amount)
	if not self.isRunning or not self.playerBoat then
		return
	end

	amount = amount or 8
	self.playerBoat:AddSpeed(amount)
end

function RaceManager:PlayerMiss()
	if not self.isRunning or not self.playerBoat then
		return
	end

	self.playerBoat:ReduceSpeed(10)
end

function RaceManager:Destroy()
	self:StopRace()

	if self.playerBoat then
		self.playerBoat:Destroy()
		self.playerBoat = nil
	end

	for _, entry in ipairs(self.bots) do
		entry.boat:Destroy()
	end

	table.clear(self.bots)
end

return RaceManager
