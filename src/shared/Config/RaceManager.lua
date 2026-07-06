local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boat = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Classes"):WaitForChild("Boat"))
local BotBoat = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Classes"):WaitForChild("BotBoat"))

local RaceManager = {}
RaceManager.__index = RaceManager

function RaceManager.new()
	local self = setmetatable({}, RaceManager)

	self.playerBoat = nil
	self.bots = {}

	self.isRunning = false
	self.isCountingDown = false

	self._connection = nil

	self.startPosition = nil
	self.finishPosition = nil
	self.moveDirection = nil
	self.finishProgress = 0

	self.finishPart = nil
	self._finishTouchConn = nil

	self.finishedMap = {}
	self.results = {}

	self.startTime = 0
	self.maxRaceTime = nil

	self.onBoatFinished = nil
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

	finishPart.CanCollide = false
	finishPart.CanTouch = true

	self.finishPart = finishPart
	self.finishPosition = finishPart.Position
	self.maxRaceTime = config.MaxRaceTime

	if self._finishTouchConn then
		self._finishTouchConn:Disconnect()
		self._finishTouchConn = nil
	end

	self._finishTouchConn = finishPart.Touched:Connect(function(hit)
		self:OnFinishTouched(hit)
	end)
end

function RaceManager:SetPlayerBoat(boatModel: Model, config)
	if self.playerBoat then
		self.playerBoat:Destroy()
		self.playerBoat = nil
	end

	self.playerBoat = Boat.new(boatModel, config)

	self.startPosition = self.playerBoat.position
	self.moveDirection = self.playerBoat.moveDirection

	if self.finishPosition then
		self.finishProgress = (self.finishPosition - self.startPosition):Dot(self.moveDirection)
	end

	return self.playerBoat
end

function RaceManager:AddBot(boatModel: Model, config)
	local bot = BotBoat.new(boatModel, config)
	table.insert(self.bots, bot)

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
		})
	end

	for index, bot in ipairs(self.bots) do
		table.insert(racers, {
			id = "Bot_" .. index,
			type = "Bot",
			name = "Bot " .. index,
			boat = bot,
		})
	end

	return racers
end

function RaceManager:GetProgress(boat)
	if not self.startPosition or not self.moveDirection then
		return 0
	end

	return (boat.position - self.startPosition):Dot(self.moveDirection)
end

function RaceManager:OnFinishTouched(hit)
	if not self.isRunning then
		return
	end

	for _, racer in ipairs(self:GetAllRacers()) do
		if not self.finishedMap[racer.id] then
			local model = racer.boat and racer.boat.boat

			if model and hit:IsDescendantOf(model) then
				self:AddResult(racer)
				return
			end
		end
	end
end

function RaceManager:AddResult(racer)
	if self.finishedMap[racer.id] then
		return
	end

	self.finishedMap[racer.id] = true

	local result = {
		rank = #self.results + 1,
		id = racer.id,
		type = racer.type,
		name = racer.name,
		time = os.clock() - self.startTime,
		progress = self:GetProgress(racer.boat),
	}

	table.insert(self.results, result)

	if self.onBoatFinished then
		self.onBoatFinished(result)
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
				progress = self:GetProgress(racer.boat),
			})
		end
	end

	table.sort(unfinished, function(a, b)
		return a.progress > b.progress
	end)

	for _, item in ipairs(unfinished) do
		self:AddResult(item.racer)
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

	for _, bot in ipairs(self.bots) do
		bot:Start()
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

	self:CheckFinish()
end

function RaceManager:StopRace()
	self.isRunning = false
	self.isCountingDown = false

	if self.playerBoat then
		self.playerBoat:Stop()
	end

	for _, bot in ipairs(self.bots) do
		bot:Stop()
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

	if self._finishTouchConn then
		self._finishTouchConn:Disconnect()
		self._finishTouchConn = nil
	end

	if self.playerBoat then
		self.playerBoat:Destroy()
		self.playerBoat = nil
	end

	for _, bot in ipairs(self.bots) do
		if bot.Destroy then
			bot:Destroy()
		else
			bot:Stop()
		end
	end

	table.clear(self.bots)
end

return RaceManager
