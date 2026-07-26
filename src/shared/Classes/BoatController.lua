local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoatController = {}
BoatController.__index = BoatController


local PROGRESS_CORRECTION_RESPONSE = 3
local SPEED_RESPONSE = 18

local function damp(current, target, k, dt)
	local alpha = 1 - math.exp(-k * dt)
	return current + (target - current) * alpha
end

local function setEnabled(emitter, state)
	if emitter and emitter.Enabled ~= state then
		emitter.Enabled = state
	end
end

local function resolveFinishPosition()
	local raceFolder = workspace:FindFirstChild("Race") or workspace:WaitForChild("Race", 5)
	if not raceFolder then
		return nil
	end

	local finishLine = raceFolder:FindFirstChild("FinishLine") or raceFolder:WaitForChild("FinishLine", 5)
	if not finishLine then
		return nil
	end

	if finishLine:IsA("BasePart") then
		return finishLine.Position
	end

	if finishLine:IsA("Model") then
		local part = finishLine.PrimaryPart or finishLine:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.Position
		end
	end

	return nil
end

function BoatController.new(boatModel, config)
	local self = setmetatable({}, BoatController)

	config = config or {}

	self.model = boatModel
	self.boatRoot = boatModel:WaitForChild("BoatRoot")

	local pivot = boatModel:GetPivot()
	self.startPosition = pivot.Position
	self.baseY = pivot.Position.Y

	local dir = nil

	local look = pivot.LookVector
	local spawnDir = Vector3.new(look.X, 0, look.Z)
	if spawnDir.Magnitude > 1e-4 then
		dir = spawnDir.Unit
	end

	if not dir then
		local finishPosition = resolveFinishPosition()
		if finishPosition then
			local toFinish =
				Vector3.new(finishPosition.X - self.startPosition.X, 0, finishPosition.Z - self.startPosition.Z)
			if toFinish.Magnitude > 1e-4 then
				dir = toFinish.Unit
			end
		end
	end

	if not dir then
		dir = Vector3.new(0, 0, -1)
	end

	self.moveDirection = dir

	self.progress = 0
	self.serverProgress = 0
	self.speed = 0
	self.serverSpeed = 0
	self.hasServerState = false

	self.swayTime = 0
	self.floatAmplitude = config.FloatAmplitude or 0.08
	self.floatSpeed = config.VerticalBobSpeed or 1.6

	self.rollAmount = math.clamp(config.RollAmount or 0.018, 0, 0.04)
	self.rollSpeed = config.RollSpeed or 1.4

	self.pitchAmount = math.clamp(config.PitchAmount or 0.012, 0, 0.025)
	self.pitchSpeed = config.PitchSpeed or 1.1

	self.speedlineStartSpeed = config.SpeedlineStartSpeed or 70
	self.speedlineStopSpeed = config.SpeedlineStopSpeed or 55

	self.motorFolder = boatModel:FindFirstChild("Motor")
	self.motorEmitters = {}
	self:CacheMotorEmitters()

	self.speedlineAttachment = nil
	self.speedlineEmitter = nil
	self:SetupSpeedlines()

	self._smoothedDt = 1 / 60
	self._dtSmoothing = config.DtSmoothing or 10
	self._maxDt = config.MaxDt or (1 / 20)

	self.isRunning = false
	self.connection = nil

	local initialCFrame = CFrame.lookAt(self.startPosition, self.startPosition + self.moveDirection)
	boatModel:PivotTo(initialCFrame)

	boatModel:SetAttribute("Speed", 0)

	return self
end

function BoatController:SetupSpeedlines()
	local vfxFolder = ReplicatedStorage:WaitForChild("VFX")
	local speedlineTemplate = vfxFolder:WaitForChild("SpeedLinesAnime")

	local clone = speedlineTemplate:Clone()
	local attachment = clone:FindFirstChildWhichIsA("Attachment", true)

	if not attachment then
		clone:Destroy()
		return
	end

	attachment.Parent = self.boatRoot

	local emitter = attachment:FindFirstChildWhichIsA("ParticleEmitter", true)
	if not emitter then
		attachment:Destroy()
		clone:Destroy()
		return
	end

	emitter.Enabled = false

	self.speedlineAttachment = attachment
	self.speedlineEmitter = emitter

	clone:Destroy()
end

function BoatController:CacheMotorEmitters()
	if not self.motorFolder then
		return
	end

	for _, obj in ipairs(self.motorFolder:GetChildren()) do
		local emitter = obj:FindFirstChildOfClass("ParticleEmitter")
		if emitter then
			self.motorEmitters[obj.Name] = emitter
		end
	end
end

function BoatController:SetMaxSpeedAttribute(value)
	self.model:SetAttribute("MaxSpeed", value)
end

function BoatController:Start()
	if self.isRunning then
		return
	end

	self.isRunning = true
	self._smoothedDt = 1 / 60
	self.progress = 0
	self.serverProgress = 0
	self.speed = 0
	self.serverSpeed = 0
	self.swayTime = 0
	self.hasServerState = false
	self.serverStateTime = os.clock()

	self.connection = RunService.Heartbeat:Connect(function(dt)
		self:Update(dt)
	end)
end

function BoatController:Stop()
	self.isRunning = false

	if self.connection then
		self.connection:Disconnect()
		self.connection = nil
	end

	setEnabled(self.speedlineEmitter, false)
end

function BoatController:ReceiveServerState(progress, speed)
	self.serverProgress = progress
	self.serverSpeed = speed
	self.serverStateTime = os.clock()

	if not self.hasServerState then
		self.hasServerState = true
		self.progress = progress
		self.speed = speed
	end
end

function BoatController:UpdateParticles(speed)
	local e = self.motorEmitters
	setEnabled(e.Front, speed > 30)
	setEnabled(e.Particles, speed > 1)
	setEnabled(e.Speed, speed > 50)
	setEnabled(e.LeftSwerve, false)
	setEnabled(e.RightSwerve, false)
end

function BoatController:UpdateSpeedlines(speed)
	local emitter = self.speedlineEmitter
	if not emitter then
		return
	end

	if speed >= self.speedlineStartSpeed then
		setEnabled(emitter, true)
	elseif speed <= self.speedlineStopSpeed then
		setEnabled(emitter, false)
	end
end

function BoatController:Update(rawDt)
	if not self.isRunning then
		return
	end

	local dt = math.min(rawDt, self._maxDt)
	local smoothAlpha = 1 - math.exp(-self._dtSmoothing * dt)
	self._smoothedDt += (dt - self._smoothedDt) * smoothAlpha
	dt = self._smoothedDt

	self.swayTime += dt

	self.speed = damp(self.speed, self.serverSpeed, SPEED_RESPONSE, dt)
	self.progress += self.speed * dt

	local elapsedSinceSnapshot = math.max(0, os.clock() - (self.serverStateTime or os.clock()))
	local predictedServerProgress = self.serverProgress + self.serverSpeed * elapsedSinceSnapshot
	self.progress = damp(self.progress, predictedServerProgress, PROGRESS_CORRECTION_RESPONSE, dt)

	local worldPosition = self.startPosition + self.moveDirection * self.progress

	local phase = self.swayTime * self.floatSpeed
	local desiredY = self.baseY + math.sin(phase) * self.floatAmplitude

	local renderPosition = Vector3.new(worldPosition.X, desiredY, worldPosition.Z)

	local roll = math.sin(self.swayTime * self.rollSpeed) * self.rollAmount
	local pitch = math.sin(self.swayTime * self.pitchSpeed + 1.3) * self.pitchAmount

	local headingCFrame = CFrame.lookAt(renderPosition, renderPosition + self.moveDirection)
	local cframe = headingCFrame * CFrame.Angles(pitch, 0, roll)

	self.model:PivotTo(cframe)
	self.model:SetAttribute("Speed", self.speed)

	self:UpdateParticles(self.speed)
	self:UpdateSpeedlines(self.speed)
end

function BoatController:Destroy()
	self:Stop()

	if self.speedlineAttachment then
		self.speedlineAttachment:Destroy()
	end
end

return BoatController
