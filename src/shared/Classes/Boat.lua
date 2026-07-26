local RunService = game:GetService("RunService")

local Boat = {}
Boat.__index = Boat

local function damp(current, target, k, dt)
	local alpha = 1 - math.exp(-k * dt)
	return current + (target - current) * alpha
end

function Boat.new(name, config)
	local self = setmetatable({}, Boat)

	config = config or {}

	self.name = name

	self.progress = 0
	self.speed = 0
	self.accelResponse = config.AccelResponse or 6

	self.baseSpeed = config.BaseSpeed or 25
	self.bonusSpeed = 0
	self.bonusSpeedTarget = 0
	self.bonusSpeedResponse = config.BonusSpeedResponse or 8

	self.minSpeed = config.MinSpeed or 0
	self.maxSpeed = config.MaxSpeed or 100

	self.bonusDecay = config.BonusDecay or 5

	self._boostInput = 0
	self.boostRate = config.BoostRate or 40

	self._smoothedDt = 1 / 60
	self._dtSmoothing = config.DtSmoothing or 10
	self._maxDt = config.MaxDt or (1 / 20)

	self.state = "Idle"

	self.isRunning = false
	self.connection = nil

	self.isFinishing = false

	return self
end

function Boat:Start()
	if self.isRunning then
		return
	end

	self.isRunning = true
	self.state = "Racing"
	self._smoothedDt = 1 / 60
	self.progress = 0
	self.speed = 0
	self.bonusSpeed = 0
	self.bonusSpeedTarget = 0
	self._boostInput = 0

	self.connection = RunService.Heartbeat:Connect(function(dt)
		self:Update(dt)
	end)
end

function Boat:Stop()
	self.isRunning = false
	self._boostInput = 0
	self.speed = 0
	self.bonusSpeed = 0
	self.bonusSpeedTarget = 0
	self.state = "Idle"

	if self.connection then
		self.connection:Disconnect()
		self.connection = nil
	end
end

function Boat:BeginFinishCoast(duration, onStopped)
	if self.isFinishing or not self.isRunning then
		if onStopped then
			onStopped()
		end
		return
	end

	self.isFinishing = true
	self._boostInput = 0
	self.bonusSpeedTarget = 0

	local coastDuration = math.max(duration or 1.6, 0.05)
	local startBaseSpeed = self.baseSpeed

	task.spawn(function()
		local elapsed = 0

		while elapsed < coastDuration and self.isRunning do
			elapsed += task.wait()
			local alpha = math.clamp(elapsed / coastDuration, 0, 1)
			self.baseSpeed = startBaseSpeed * (1 - alpha)
		end

		if self.isRunning then
			self.baseSpeed = 0
			self:Stop()
		end

		self.isFinishing = false

		if onStopped then
			onStopped()
		end
	end)
end

function Boat:Update(rawDt)
	if not self.isRunning then
		return
	end

	local dt = math.min(rawDt, self._maxDt)
	local smoothAlpha = 1 - math.exp(-self._dtSmoothing * dt)
	self._smoothedDt += (dt - self._smoothedDt) * smoothAlpha
	dt = self._smoothedDt

	if self._boostInput ~= 0 then
		self.bonusSpeedTarget = math.clamp(
			self.bonusSpeedTarget + self.boostRate * self._boostInput * dt,
			-self.baseSpeed,
			self.maxSpeed - self.baseSpeed
		)
		self.state = self._boostInput > 0 and "Boosting" or "Braking"
	else
		if self.bonusSpeedTarget > 0 then
			self.bonusSpeedTarget = math.max(0, self.bonusSpeedTarget - self.bonusDecay * dt)
		elseif self.bonusSpeedTarget < 0 then
			self.bonusSpeedTarget = math.min(0, self.bonusSpeedTarget + self.bonusDecay * dt)
		end
		self.state = "Racing"
	end

	self.bonusSpeed = damp(self.bonusSpeed, self.bonusSpeedTarget, self.bonusSpeedResponse, dt)

	local targetSpeed = math.clamp(self.baseSpeed + self.bonusSpeed, self.minSpeed, self.maxSpeed)
	self.speed = damp(self.speed, targetSpeed, self.accelResponse, dt)

	self.progress += self.speed * dt
end

function Boat:SetBoostInput(value)
	self._boostInput = math.clamp(value, -1, 1)
end

function Boat:AddSpeed(amount)
	self.bonusSpeedTarget = math.clamp(self.bonusSpeedTarget + amount, -self.baseSpeed, self.maxSpeed - self.baseSpeed)
end

function Boat:ReduceSpeed(amount)
	self.bonusSpeedTarget = math.clamp(self.bonusSpeedTarget - amount, -self.baseSpeed, self.maxSpeed - self.baseSpeed)
end

function Boat:GetSpeed()
	return self.speed
end

function Boat:GetProgress()
	return self.progress
end

function Boat:GetState()
	return self.state
end

function Boat:Destroy()
	self:Stop()
end

return Boat
