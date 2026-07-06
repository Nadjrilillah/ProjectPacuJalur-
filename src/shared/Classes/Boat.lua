local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boat = {}
Boat.__index = Boat

local function damp(current, target, k, dt)
	local alpha = 1 - math.exp(-k * dt)
	return current + (target - current) * alpha
end

local function setEnabled(emitter, state)
	if emitter and emitter.Enabled ~= state then
		emitter.Enabled = state
	end
end

function Boat.new(boatModel, config)
	local self = setmetatable({}, Boat)

	config = config or {}

	self.boat = boatModel
	self.boatRoot = boatModel:WaitForChild("BoatRoot")

	self.position = self.boatRoot.Position
	self.baseY = self.boatRoot.Position.Y

	local dir = config.MoveDirection or Vector3.new(0, 0, -1)
	dir = Vector3.new(dir.X, 0, dir.Z)
	if dir.Magnitude < 1e-4 then
		dir = Vector3.new(0, 0, -1)
	end
	self.moveDirection = dir.Unit

	self.baseSpeed = config.BaseSpeed or 25
	self.bonusSpeed = 0
	self.bonusSpeedTarget = 0
	self.bonusSpeedResponse = config.BonusSpeedResponse or 8

	self._boostInput = 0
	self.boostRate = config.BoostRate or 40

	self.minSpeed = config.MinSpeed or 0
	self.maxSpeed = config.MaxSpeed or 100

	self.bonusDecay = config.BonusDecay or 5

	self.speed = 0
	self.accelResponse = config.AccelResponse or 6

	self.swayTime = 0

	self.floatAmplitude = config.FloatAmplitude or 0.08 -- was 0.12
	self.floatSpeed = config.VerticalBobSpeed or 1.6
	self.verticalStiffness = config.VerticalStiffness or 6

	self.rollAmount = math.clamp(config.RollAmount or 0.018, 0, 0.04) -- was 0.03
	self.rollSpeed = config.RollSpeed or 1.4

	self.pitchAmount = math.clamp(config.PitchAmount or 0.012, 0, 0.025) -- was 0.02
	self.pitchSpeed = config.PitchSpeed or 1.1

	self.alignResponsiveness = config.AlignResponsiveness or 35

	self.speedlineStartSpeed = config.SpeedlineStartSpeed or 70
	self.speedlineStopSpeed = config.SpeedlineStopSpeed or 55

	self.motorFolder = self.boat:FindFirstChild("Motor")
	self.motorEmitters = nil

	self.speedlineAttachment = nil
	self.speedlineEmitter = nil

	self._attrAccum = 0
	self._attrInterval = config.AttributeInterval or 0.1

	self._smoothedDt = 1 / 60
	self._dtSmoothing = config.DtSmoothing or 10 -- higher = smooths faster
	self._maxDt = config.MaxDt or (1 / 20) -- was 0.1; tighter cap = less overshoot

	self.isRunning = false
	self.connection = nil

	self:SetupPhysics(config)
	self:SetupSpeedlines()
	self:CacheMotorEmitters()

	self.boat:SetAttribute("Speed", 0)
	self.boat:SetAttribute("MaxSpeed", self.maxSpeed)

	return self
end

function Boat:SetupPhysics(config)
	config = config or {}

	local attachment = Instance.new("Attachment")
	attachment.Name = "BoatAttachment"
	attachment.Parent = self.boatRoot
	self.attachment = attachment
	local mass = self.boatRoot.AssemblyMass
	if not mass or mass <= 0 then
		mass = 1
	end

	local maxForce = config.MaxForce or (mass * (config.MaxAcceleration or 60))
	local maxTorque = config.MaxTorque or (mass * (config.MaxAngularAcceleration or 400))

	local velocity = Instance.new("LinearVelocity")
	velocity.Name = "BoatVelocity"
	velocity.Attachment0 = attachment
	velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	velocity.MaxForce = maxForce
	velocity.VectorVelocity = Vector3.zero
	velocity.Parent = self.boatRoot
	self.linearVelocity = velocity

	local align = Instance.new("AlignOrientation")
	align.Name = "BoatAlign"
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.Responsiveness = self.alignResponsiveness
	align.MaxTorque = maxTorque
	align.RigidityEnabled = false
	align.Parent = self.boatRoot
	self.alignOrientation = align
end

function Boat:SetupSpeedlines()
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

function Boat:CacheMotorEmitters()
	self.motorEmitters = {}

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

function Boat:Start()
	if self.isRunning then
		return
	end

	self.boatRoot.Anchored = false
	if self.linearVelocity then
		self.linearVelocity.VectorVelocity = Vector3.zero
	end

	self.isRunning = true
	self._smoothedDt = 1 / 60
	self.bonusSpeed = 0
	self.bonusSpeedTarget = 0
	self._boostInput = 0
	self.connection = RunService.PreSimulation:Connect(function(dt)
		self:Update(dt)
	end)
end

function Boat:Stop()
	self.isRunning = false
	self._boostInput = 0

	if self.connection then
		self.connection:Disconnect()
		self.connection = nil
	end

	if self.linearVelocity then
		self.linearVelocity.VectorVelocity = Vector3.zero
	end

	if self.boatRoot then
		self.boatRoot.Anchored = true
	end

	setEnabled(self.speedlineEmitter, false)
end

function Boat:UpdateParticles(speed)
	local e = self.motorEmitters
	if not e then
		return
	end

	setEnabled(e.Front, speed > 30)
	setEnabled(e.Particles, speed > 1)
	setEnabled(e.Speed, speed > 50)
	setEnabled(e.LeftSwerve, false)
	setEnabled(e.RightSwerve, false)
end

function Boat:UpdateSpeedlines(speed)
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

function Boat:Update(rawDt)
	if not self.isRunning then
		return
	end

	local dt = math.min(rawDt, self._maxDt)
	local smoothAlpha = 1 - math.exp(-self._dtSmoothing * dt)
	self._smoothedDt += (dt - self._smoothedDt) * smoothAlpha
	dt = self._smoothedDt

	self.swayTime += dt
	if self._boostInput ~= 0 then
		self.bonusSpeedTarget = math.clamp(
			self.bonusSpeedTarget + self.boostRate * self._boostInput * dt,
			-self.baseSpeed,
			self.maxSpeed - self.baseSpeed
		)
	elseif self.bonusSpeedTarget > 0 then
		self.bonusSpeedTarget = math.max(0, self.bonusSpeedTarget - self.bonusDecay * dt)
	elseif self.bonusSpeedTarget < 0 then
		self.bonusSpeedTarget = math.min(0, self.bonusSpeedTarget + self.bonusDecay * dt)
	end
	self.bonusSpeed = damp(self.bonusSpeed, self.bonusSpeedTarget, self.bonusSpeedResponse, dt)

	local targetSpeed = math.clamp(self.baseSpeed + self.bonusSpeed, self.minSpeed, self.maxSpeed)
	self.speed = damp(self.speed, targetSpeed, self.accelResponse, dt)

	local forward = self.moveDirection * self.speed

	local w = self.floatSpeed
	local phase = self.swayTime * w
	local desiredY = self.baseY + math.sin(phase) * self.floatAmplitude
	local feedforward = self.floatAmplitude * w * math.cos(phase)
	local feedback = (desiredY - self.boatRoot.Position.Y) * self.verticalStiffness
	local verticalVel = math.clamp(feedforward + feedback, -10, 10)

	self.linearVelocity.VectorVelocity = Vector3.new(forward.X, verticalVel, forward.Z)

	local position = self.boatRoot.Position
	self.position = position

	local roll = math.sin(self.swayTime * self.rollSpeed) * self.rollAmount
	local pitch = math.sin(self.swayTime * self.pitchSpeed + 1.3) * self.pitchAmount

	local headingCFrame = CFrame.lookAt(position, position + self.moveDirection)
	self.alignOrientation.CFrame = headingCFrame * CFrame.Angles(pitch, 0, roll)

	self._attrAccum += dt
	if self._attrAccum >= self._attrInterval then
		self._attrAccum = 0
		self.boat:SetAttribute("Speed", self.speed)
	end

	self:UpdateParticles(self.speed)
	self:UpdateSpeedlines(self.speed)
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

function Boat:Destroy()
	self:Stop()

	if self.speedlineAttachment then
		self.speedlineAttachment:Destroy()
	end
	if self.linearVelocity then
		self.linearVelocity:Destroy()
	end
	if self.alignOrientation then
		self.alignOrientation:Destroy()
	end
	if self.attachment then
		self.attachment:Destroy()
	end
end

return Boat
