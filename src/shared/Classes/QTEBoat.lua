local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("signal"))


local function damp(current, target, k, dt)
	local alpha = 1 - math.exp(-k * dt)
	return current + (target - current) * alpha
end

local function BuildArc(centerAngleDeg, angleSizeDeg, radius, thickness, zIndex, color, options)
	centerAngleDeg = centerAngleDeg or 0
	angleSizeDeg = math.max(angleSizeDeg or 1, 1)
	radius = radius or 100
	thickness = thickness or 10
	color = color or Color3.fromRGB(43, 26, 14)
	options = options or {}

	local strokeColor = options.StrokeColor or Color3.new(1, 1, 1)
	local strokeThickness = options.StrokeThickness or 1.5
	local strokeTransparency = options.StrokeTransparency or 0.35
	local gradientColor = options.GradientColor
	local gradientRotation = options.GradientRotation or 90

	local half = angleSizeDeg / 2
	local steps = math.max(3, math.ceil(angleSizeDeg / 6))
	local stepAngle = angleSizeDeg / steps

	local children = {}
	for i = 0, steps do
		local deg = centerAngleDeg - half + stepAngle * i
		local rad = math.rad(deg - 90)

		local segLen = 2 * radius * math.abs(math.sin(math.rad(stepAngle / 2))) + thickness

		children["Seg_" .. i] = React.createElement("Frame", {
			Name = "Seg_" .. i,
			Size = UDim2.fromOffset(segLen, thickness),
			Position = UDim2.new(0.5, math.cos(rad) * radius, 0.5, math.sin(rad) * radius),
			AnchorPoint = Vector2.new(0.4, 0.5),
			Rotation = deg,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = zIndex,
		}, {
			Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 0.6) }),

			Gradient = gradientColor and React.createElement("UIGradient", {
				Color = gradientColor,
				Rotation = gradientRotation,
			}) or nil,

			TopBorder = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0, strokeThickness),
				Position = UDim2.new(0, 0, 0, 0),
				AnchorPoint = Vector2.new(0, 0),
				BackgroundColor3 = strokeColor,
				BackgroundTransparency = strokeTransparency,
				BorderSizePixel = 0,
				ZIndex = zIndex + 1,
			}),

			BottomBorder = React.createElement("Frame", {
				Size = UDim2.new(1, 0, 0, strokeThickness),
				Position = UDim2.new(0, 0, 1, 0),
				AnchorPoint = Vector2.new(0, 1),
				BackgroundColor3 = strokeColor,
				BackgroundTransparency = strokeTransparency,
				BorderSizePixel = 0,
				ZIndex = zIndex + 1,
			}),
		})
	end
	return children
end

local function PointerLine(props)
	local circleSize = props.CircleSize or 500
	local image = props.Image or "rbxassetid://125837056470181"
	local tipColor = props.TipColor or Color3.fromRGB(255, 236, 170)

	local tipSize = circleSize * 0.06

	return React.createElement("Frame", {
		Size = UDim2.fromOffset(circleSize, circleSize),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Rotation = props.Angle,
		ZIndex = 10,
	}, {
		Paddle = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(2.5, 2.5),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Image = image,
			ImageRectSize = Vector2.new(3000, 3000),
			ScaleType = Enum.ScaleType.Fit,

			Rotation = -230,
			ZIndex = 11,
		}),

		Tip = React.createElement("Frame", {
			Size = UDim2.fromOffset(tipSize, tipSize),
			Position = UDim2.new(0.5, 0, 0.5, -(circleSize * 0.5)),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = tipColor,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 12,
		}, {
			Corner = React.createElement("UICorner", {
				CornerRadius = UDim.new(1, 0),
			}),
		}),
	})
end

local QTEBoat = React.Component:extend("QTEBoat")

local REFERENCE_WIDTH = 1920
local REFERENCE_HEIGHT = 1080
local MIN_UI_SCALE = 0.4
local MAX_UI_SCALE = 1.35

local TOUCH_EXTRA_SHRINK = 0.8

local function ComputeUIScale(isTouchDevice)
	local camera = workspace.CurrentCamera
	if not camera then
		return 1
	end
	local viewport = camera.ViewportSize
	if viewport.X <= 0 or viewport.Y <= 0 then
		return 1
	end

	local widthScale = viewport.X / REFERENCE_WIDTH
	local heightScale = viewport.Y / REFERENCE_HEIGHT
	local scale = math.min(widthScale, heightScale)

	if isTouchDevice then
		scale *= TOUCH_EXTRA_SHRINK
	end

	return math.clamp(scale, MIN_UI_SCALE, MAX_UI_SCALE)
end

function QTEBoat:init()
	self.Hit = signal.new()
	self.Miss = signal.new()
	self.Completed = signal.new()
	self.Failed = signal.new()
	self.Closed = signal.new()


	self.sfx = {
		Great = self.props.GreatSoundId or "rbxassetid://106212958625152",
		Perfect = self.props.PerfectSoundId or "rbxassetid://72794455188268",
		Miss = self.props.MissSoundId or "rbxassetid://103513770863046",
	}
	self.sfxVolume = self.props.SFXVolume or 0.6

	self.isTouchDevice = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

	self.gameMode = self.props.Mode or "Random"

	self.angle = self.props.StartAngle or 0
	self.baseSpeed = self.props.Speed or 220
	self.currentSpeed = self.baseSpeed

	self.currentSpeedTarget = self.baseSpeed
	self.speedResponse = self.props.SpeedResponse or 10
	self.rotDir = self.props.RotationDirection or 1

	self.defaultZoneSize = self.props.ZoneSize or 70
	self.zoneAngleSize = self.defaultZoneSize
	self.zoneCenter = self.props.ZoneCenter or 180

	if self.gameMode ~= "Stay" and self.props.RandomizeZonePosition ~= false then
		self.zoneCenter = math.random(0, 359)
	end

	-- NOTE: speed/maxSpeed here are the *boat's* movement speed used to
	-- drive the SpeedMeter fill (RenderSpeedMeter/alphaBinding below).
	-- They are unrelated to self.currentSpeed, which only drives the QTE
	-- needle. They stay at these defaults (0 / SpeedMeterMax) until
	-- BindSpeed() successfully attaches to workspace.Boats.PlayerBoat.
	self.speed = 0
	self.maxSpeed = self.props.SpeedMeterMax or 90

	self.currentHits = 0
	self.isClosing = false
	self.lastInputTime = 0
	self.inputCooldown = self.props.InputCooldown or 0.08

	self.scaleRef = React.createRef()
	self.groupRef = React.createRef()

	-- RenderStepped dt smoothing, same approach as Boat.lua/CameraBoat: a
	-- single spiked mobile frame can no longer cause a visible needle stutter.
	self._smoothedDt = 1 / 60
	self._dtSmoothing = self.props.DtSmoothing or 10
	self._maxDt = self.props.MaxDt or (1 / 20)

	self.angleBinding, self.setAngle = React.createBinding(self.angle)
	self.speedBinding, self.setSpeed = React.createBinding(self.speed)
	self.maxSpeedBinding, self.setMaxSpeed = React.createBinding(self.maxSpeed)

	self.alphaBinding = React.joinBindings({ self.speedBinding, self.maxSpeedBinding }):map(function(vals)
		local s = vals[1] or 0
		local m = math.max(vals[2] or 1, 1)
		return math.clamp(s / m, 0, 1)
	end)

	self.uiScale = ComputeUIScale(self.isTouchDevice)
	self.uiScaleBinding, self.setUIScale = React.createBinding(self.uiScale)

	-- ============================================================
	-- SPEED TEXT GRADIENT SPIN
	-- Drives the UIGradient.Rotation on the SPEED value text. Sits at 0
	-- (effectively still) while speed/maxSpeed is under
	-- HighSpeedGradientThreshold, and spins continuously once over it.
	-- _textGradientSpin is a 0..1 factor eased with the same damp() used
	-- for the needle, so the spin ramps up/down instead of snapping on
	-- the instant the threshold is crossed.
	-- ============================================================
	self._textGradientSpin = 0
	self._textGradientAngle = 0
	self.gradientRotationBinding, self.setGradientRotation = React.createBinding(0)

	-- Binding turunan dari angleBinding: true kalau posisi jarum saat
	-- ini sedang berada di dalam zona hit (Great/Perfect), false kalau
	-- di luar zona. Dihitung ulang otomatis tiap frame (mengikuti
	-- angleBinding) tanpa memicu re-render, dan selalu membaca
	-- self.zoneCenter/self.zoneAngleSize TERBARU (bukan snapshot lama)
	-- karena keduanya dibaca langsung dari self di dalam closure.
	self.inZoneBinding = self.angleBinding:map(function(currentAngle)
		local diff = self:GetAngleDiff(currentAngle, self.zoneCenter)
		return diff <= self.zoneAngleSize / 2
	end)

	self:setState({
		zoneCenter = self.zoneCenter,
		zoneAngleSize = self.zoneAngleSize,
		running = true,
		paused = false,
		visible = true,
		flashResult = nil,
	})
end

function QTEBoat:GetBasePosition()
	if self.props.Position then
		return self.props.Position
	end
	local verticalOffset = self.props.VerticalOffset or 40
	return UDim2.new(0.5, 0, 0.75, verticalOffset)
end

function QTEBoat:UpdateUIScale()
	local newScale = ComputeUIScale(self.isTouchDevice)
	if math.abs(newScale - self.uiScale) > 0.001 then
		self.uiScale = newScale
		self.setUIScale(newScale)
	end
end

function QTEBoat:didMount()
	self:PlayShowTween()

	self.renderConn = RunService.RenderStepped:Connect(function(rawDt)
		if not self.state.running or self.state.paused then
			return
		end

		local dt = math.min(rawDt, self._maxDt)
		local smoothAlpha = 1 - math.exp(-self._dtSmoothing * dt)
		self._smoothedDt += (dt - self._smoothedDt) * smoothAlpha
		dt = self._smoothedDt

		self.currentSpeed = damp(self.currentSpeed, self.currentSpeedTarget, self.speedResponse, dt)

		self.angle = (self.angle + self.currentSpeed * dt * self.rotDir) % 360
		self.setAngle(self.angle)

		-- Drive the SPEED text's gradient spin off the *boat* speed meter
		-- (self.speed/self.maxSpeed), not the QTE needle speed - "high
		-- speed" here means the boat is actually going fast.
		local speedAlpha = 0
		if self.maxSpeed and self.maxSpeed > 0 then
			speedAlpha = math.clamp(self.speed / self.maxSpeed, 0, 1)
		end
		local highSpeedThreshold = self.props.HighSpeedGradientThreshold or 0.75
		local spinTarget = speedAlpha >= highSpeedThreshold and 1 or 0
		self._textGradientSpin = damp(self._textGradientSpin, spinTarget, 8, dt)
		self._textGradientAngle = (
			self._textGradientAngle + dt * (self.props.GradientSpinSpeed or 260) * self._textGradientSpin
		) % 360
		self.setGradientRotation(self._textGradientAngle)
	end)

	self.inputConn = UserInputService.InputBegan:Connect(function(input, gp)
		if gp or not self.state.running or self.state.paused or self.isClosing then
			return
		end
		local kc = self.props.KeyCode or Enum.KeyCode.Space
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
			or input.KeyCode == kc
		then
			self:CheckHit()
		end
	end)

	local camera = workspace.CurrentCamera
	if camera then
		self.viewportConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			self:UpdateUIScale()
		end)
	end
	self.cameraConn = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		if self.viewportConn then
			self.viewportConn:Disconnect()
			self.viewportConn = nil
		end
		local newCamera = workspace.CurrentCamera
		if newCamera then
			self.viewportConn = newCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				self:UpdateUIScale()
			end)
		end
		self:UpdateUIScale()
	end)

	self:BindSpeed()
end

-- ============================================================
-- FIX: speed meter fill was permanently stuck invisible whenever
-- workspace.Boats or Boats.PlayerBoat took longer than 10s to exist
-- (slow join, late boat spawn, character respawn timing, etc). The
-- old code used WaitForChild(name, 10) and simply gave up on timeout,
-- which meant self.speed/self.maxSpeed never left their init defaults
-- and alphaBinding stayed at 0 forever - so the Fill ImageLabel (which
-- is sized as 100% of the alpha-driven Mask) rendered at zero height
-- for the rest of the session, even though the asset itself was fine.
--
-- Since this whole function already runs inside task.spawn (off the
-- main render thread), there's no real reason to cap the wait - it
-- can safely wait indefinitely without blocking anything else. Added
-- warn() calls too, so a missing rig or missing attribute shows up in
-- the output window instead of failing completely silently.
-- ============================================================
function QTEBoat:BindSpeed()
	task.spawn(function()
		local boatsFolder = workspace:WaitForChild("Boats")
		if self.isClosing then
			return
		end

		local playerBoat = boatsFolder:WaitForChild("PlayerBoat")
		if self.isClosing then
			return
		end

		self.playerBoat = playerBoat

		local warnedMissingSpeed = false

		local function update()
			if self.isClosing then
				return
			end

			local speedAttr = playerBoat:GetAttribute("Speed")
			local maxSpeedAttr = playerBoat:GetAttribute("MaxSpeed")

			if speedAttr == nil and not warnedMissingSpeed then
				warnedMissingSpeed = true
				warn(
					"[QTEBoat] PlayerBoat has no 'Speed' attribute set - speed meter fill will stay empty until it does"
				)
			end

			self.speed = speedAttr or 0
			self.maxSpeed = maxSpeedAttr or self.maxSpeed
			self.setSpeed(self.speed)
			self.setMaxSpeed(self.maxSpeed)
		end

		self.speedConn = playerBoat:GetAttributeChangedSignal("Speed"):Connect(update)
		self.maxSpeedConn = playerBoat:GetAttributeChangedSignal("MaxSpeed"):Connect(update)

		update()
	end)
end

function QTEBoat:didUpdate(prevProps)
	if self.props.ShouldClose and not prevProps.ShouldClose then
		self:Close()
	end
end

function QTEBoat:willUnmount()
	if self.renderConn then
		self.renderConn:Disconnect()
	end
	if self.inputConn then
		self.inputConn:Disconnect()
	end
	if self.speedConn then
		self.speedConn:Disconnect()
	end
	if self.maxSpeedConn then
		self.maxSpeedConn:Disconnect()
	end
	if self.viewportConn then
		self.viewportConn:Disconnect()
	end
	if self.cameraConn then
		self.cameraConn:Disconnect()
	end
	for _, tw in ipairs({ self.showTween, self.hideTween, self.popTween, self.popBackTween, self.shakeTween }) do
		if tw then
			tw:Cancel()
		end
	end
	self.Hit:Destroy()
	self.Miss:Destroy()
	self.Completed:Destroy()
	self.Failed:Destroy()
	self.Closed:Destroy()
end

function QTEBoat:PlayShowTween()
	local scale = self.scaleRef.current
	local group = self.groupRef.current
	if not scale or not group then
		return
	end

	scale.Scale = 0.65
	group.GroupTransparency = 1

	self.showTween =
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	TweenService
		:Create(group, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 0 })
		:Play()
	self.showTween:Play()
end

function QTEBoat:Close()
	self:PlayHideTween()
end

function QTEBoat:PlayHideTween(callback)
	if self.isClosing then
		return
	end
	self.isClosing = true
	self:setState({ running = false })

	local scale = self.scaleRef.current
	local group = self.groupRef.current
	if not scale or not group then
		self.Closed:Fire()
		if self.props.OnClosed then
			self.props.OnClosed()
		end
		return
	end

	self.hideTween = TweenService:Create(
		scale,
		TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Scale = 0.65 }
	)
	TweenService
		:Create(group, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { GroupTransparency = 1 })
		:Play()

	self.hideTween.Completed:Connect(function()
		self:setState({ visible = false })
		self.Closed:Fire()
		if self.props.OnClosed then
			self.props.OnClosed()
		end
		if callback then
			callback()
		end
	end)
	self.hideTween:Play()
end

function QTEBoat:PlayPopTween()
	local scale = self.scaleRef.current
	if not scale or self.isClosing then
		return
	end
	if self.popTween then
		self.popTween:Cancel()
	end
	if self.popBackTween then
		self.popBackTween:Cancel()
	end

	self.popTween = TweenService:Create(
		scale,
		TweenInfo.new(0.08, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1.12 }
	)
	self.popBackTween =
		TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
	self.popTween.Completed:Connect(function()
		if not self.isClosing and self.popBackTween then
			self.popBackTween:Play()
		end
	end)
	self.popTween:Play()
end

function QTEBoat:PlayShakeTween()
	local group = self.groupRef.current
	if not group or self.isClosing then
		return
	end
	if self.shakeTween then
		self.shakeTween:Cancel()
	end

	local base = self:GetBasePosition()
	local offsets = {
		base + UDim2.fromOffset(-10, 0),
		base + UDim2.fromOffset(10, 0),
		base + UDim2.fromOffset(-6, 0),
		base + UDim2.fromOffset(6, 0),
		base,
	}
	local idx = 1
	local function playNext()
		if self.isClosing or idx > #offsets then
			group.Position = base
			return
		end
		self.shakeTween = TweenService:Create(group, TweenInfo.new(0.035), { Position = offsets[idx] })
		idx += 1
		self.shakeTween.Completed:Connect(playNext)
		self.shakeTween:Play()
	end
	playNext()
end

function QTEBoat:FlashResult(result)
	self:setState({ flashResult = result })
	task.delay(0.7, function()
		if not self.isClosing then
			self:setState({ flashResult = nil })
		end
	end)
end

function QTEBoat:GetAngleDiff(a, b)
	return math.abs((a - b + 180) % 360 - 180)
end

function QTEBoat:GetHitResult()
	local diff = self:GetAngleDiff(self.angle, self.zoneCenter)
	local half = self.zoneAngleSize / 2
	local perfRatio = self.props.PerfectZoneRatio or 0.35
	local perfHalf = half * perfRatio
	if diff <= perfHalf then
		return "Perfect", diff
	end
	if diff <= half then
		return "Great", diff
	end
	return "Miss", diff
end

function QTEBoat:CheckHit()
	local now = os.clock()
	if now - self.lastInputTime < self.inputCooldown then
		return
	end
	self.lastInputTime = now
	local result, diff = self:GetHitResult()
	if result == "Miss" then
		self:OnMiss(diff)
	else
		self:OnHit(result, diff)
	end
end

function QTEBoat:ShrinkZone()
	self.zoneAngleSize = math.max(self.props.MinZoneSize or 18, self.zoneAngleSize - (self.props.ZoneShrinkAmount or 8))
end

function QTEBoat:ResetZone()
	self.zoneAngleSize = self.defaultZoneSize
end

function QTEBoat:RandomizeZone()
	if self.gameMode == "Stay" then
		return
	end
	if self.props.RandomizeZonePosition == false then
		return
	end
	self.zoneCenter = math.random(0, 359)
end

function QTEBoat:RandomizeDirection()
	if not self.props.AllowDirectionChange then
		return
	end
	self.rotDir = math.random(0, 1) == 0 and -1 or 1
end

function QTEBoat:IncreaseSpeed(amount)
	self.currentSpeedTarget =
		math.clamp(self.currentSpeedTarget + amount, self.props.MinSpeed or 120, self.props.MaxSpeed or 520)
end

function QTEBoat:DecreaseSpeed()
	self.currentSpeedTarget = math.clamp(
		self.currentSpeedTarget - (self.props.SpeedDecreaseOnMiss or 45),
		self.props.MinSpeed or 120,
		self.props.MaxSpeed or 520
	)
end

function QTEBoat:BuildPayload(result, diff)
	return {
		result = result,
		Result = result,
		difference = diff,
		currentHits = self.currentHits,
		requiredHits = self.props.RequiredHits or 5,
		angle = self.angle,
		zoneSize = self.zoneAngleSize,
		zoneCenter = self.zoneCenter,
		speed = self.currentSpeed,
		mode = self.gameMode,
	}
end

-- ============================================================
-- QTE SFX
-- Fire-and-forget Sound instances rather than persistent refs: each call
-- spins up its own Sound, plays it, and destroys it once finished. This
-- means overlapping hits don't cut each other off, and playback survives
-- even if the QTE ScreenGui closes/unmounts right after (e.g. SuddenFail
-- hides the UI immediately on Miss). pitchVariancePercent adds a small
-- random PlaybackSpeed offset so repeated hits don't sound identical.
-- ============================================================
function QTEBoat:PlaySFX(soundId, pitchVariancePercent)
	if not soundId or soundId == "" then
		return
	end

	local variance = pitchVariancePercent or 0

	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.Volume = self.sfxVolume
	sound.PlaybackSpeed = 1 + (math.random(-variance, variance) / 100)
	sound.Parent = SoundService

	sound.Ended:Once(function()
		sound:Destroy()
	end)
	-- Fallback cleanup in case Ended never fires (bad id, streaming failure).
	task.delay(6, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)

	sound:Play()
end

function QTEBoat:OnHit(result, diff)
	if self.isClosing then
		return
	end
	self.currentHits += 1

	self:IncreaseSpeed(
		result == "Perfect" and (self.props.SpeedIncreaseOnPerfect or 55) or (self.props.SpeedIncreaseOnHit or 35)
	)
	self:ShrinkZone()
	self:RandomizeZone()
	self:RandomizeDirection()
	self:PlayPopTween()
	self:FlashResult(result)
	self:PlaySFX(result == "Perfect" and self.sfx.Perfect or self.sfx.Great, 6)

	local payload = self:BuildPayload(result, diff)
	self.Hit:Fire(payload)
	if self.props.OnHit then
		self.props.OnHit(payload)
	end

	self:setState({
		zoneCenter = self.zoneCenter,
		zoneAngleSize = self.zoneAngleSize,
	})

	if self.props.Mode ~= "EndlessPenalty" and self.currentHits >= (self.props.RequiredHits or 5) then
		local cp = { totalHits = self.currentHits, speed = self.currentSpeed }
		self.Completed:Fire(cp)
		if self.props.OnCompleted then
			self.props.OnCompleted(cp)
		end
		self:PlayHideTween()
	end
end

function QTEBoat:OnMiss(diff)
	if self.isClosing then
		return
	end
	self:PlayShakeTween()
	self:FlashResult("Miss")
	self:PlaySFX(self.sfx.Miss, 4)

	local payload = self:BuildPayload("Miss", diff)
	self.Miss:Fire(payload)
	if self.props.OnMiss then
		self.props.OnMiss(payload)
	end

	local failMode = self.props.FailMode or "Normal"
	if failMode == "SuddenFail" then
		self.Failed:Fire(payload)
		if self.props.OnFailed then
			self.props.OnFailed(payload)
		end
		self:PlayHideTween()
		return
	end

	self:DecreaseSpeed()
	self:ResetZone()
	self:RandomizeZone()
	self:RandomizeDirection()

	self:setState({
		zoneCenter = self.zoneCenter,
		zoneAngleSize = self.zoneAngleSize,
	})
end

function QTEBoat:RenderSpeedMeter(groupSize)
	local base = self:GetBasePosition()
	groupSize = groupSize or self.props.GroupSize or 280

	local meterWidth = groupSize * 1.5
	local meterHeight = groupSize * 0.95

	return React.createElement("Frame", {
		Name = "SpeedMeterRoot",

		Size = UDim2.fromOffset(meterWidth, meterHeight),

		Rotation = -1,
		Position = UDim2.new(0.38, 0, base.Y.Scale, base.Y.Offset),

		AnchorPoint = Vector2.new(0.5, 0.5),

		BackgroundTransparency = 1,

		ZIndex = 20,
	}, {

		UIScale = React.createElement("UIScale", {

			Scale = self.uiScaleBinding,
		}),

		Background = React.createElement("ImageLabel", {

			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0.01, 0.005),

			BackgroundTransparency = 1,

			Image = "rbxassetid://131896283710296",

			ScaleType = Enum.ScaleType.Stretch,

			ZIndex = 20,
		}),

		Fill = React.createElement("ImageLabel", {

			Size = UDim2.fromScale(0.7, 0.7),

			Position = UDim2.fromScale(0.17, 0.19),
			Rotation = 7,

			BackgroundTransparency = 1,

			Image = "rbxassetid://84049643292494",

			ScaleType = Enum.ScaleType.Stretch,

			ZIndex = 22,
		}, {

			Gradient = React.createElement("UIGradient", {

				Rotation = 90,

				Color = self.alphaBinding:map(function(a)
					local slow = self.props.SpeedColorSlow or Color3.fromRGB(87, 199, 255)
					local mid = self.props.SpeedColorMid or Color3.fromRGB(255, 221, 87)
					local fast = self.props.SpeedColorFast or Color3.fromRGB(255, 76, 76)

					local color
					if a < 0.5 then
						color = slow:Lerp(mid, a / 0.5)
					else
						color = mid:Lerp(fast, (a - 0.5) / 0.5)
					end

					return ColorSequence.new(color)
				end),

				Transparency = self.alphaBinding:map(function(a)
					local epsilon = 0.001
					local cut = math.clamp(1 - a, 2 * epsilon, 1 - epsilon)
					local preCut = cut - epsilon

					return NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(preCut, 1),
						NumberSequenceKeypoint.new(cut, 0),
						NumberSequenceKeypoint.new(1, 0),
					})
				end),
			}),
		}),

		Frame = React.createElement("ImageLabel", {

			Size = UDim2.fromScale(1, 1),

			BackgroundTransparency = 1,

			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(0, -30, 64, 24),

			ZIndex = 30,
		}),

		Value = React.createElement("TextLabel", {

			Size = UDim2.new(1.4, 0, 0.2, 0),

			Position = UDim2.new(0.5, 0, -0.12, 0),

			Rotation = 30,

			AnchorPoint = Vector2.new(0.5, 0),

			BackgroundTransparency = 1,

			Text = self.speedBinding:map(function(s)
				return string.format("%d km/h", s)
			end),

			TextScaled = true,

			FontFace = Font.new(
				"rbxasset://fonts/families/Fondamento.json",
				Enum.FontWeight.Bold,
				Enum.FontStyle.Italic
			),

			TextColor3 = Color3.new(1, 1, 1),

			ZIndex = 31,
		}, {
			Gradient = React.createElement("UIGradient", {
				Rotation = self.gradientRotationBinding,

				Color = self.alphaBinding:map(function(a)
					local slow = self.props.SpeedColorSlow or Color3.fromRGB(87, 199, 255)
					local mid = self.props.SpeedColorMid or Color3.fromRGB(255, 221, 87)
					local fast = self.props.SpeedColorFast or Color3.fromRGB(255, 76, 76)

					local color
					if a < 0.5 then
						color = slow:Lerp(mid, a / 0.5)
					else
						color = mid:Lerp(fast, (a - 0.5) / 0.5)
					end

					local lightened = color:Lerp(Color3.new(1, 1, 1), 0.7)

					return ColorSequence.new({
						ColorSequenceKeypoint.new(0, color),
						ColorSequenceKeypoint.new(1, lightened),
					})
				end),
			}),
		}),

		Caption = React.createElement("TextLabel", {

			Size = UDim2.new(1.2, 0, 0.15, 0),

			Position = UDim2.new(0.5, 0, 0.13, 0),

			AnchorPoint = Vector2.new(0.5, 0),
			Rotation = 30,

			BackgroundTransparency = 1,

			Text = "SPEED",

			TextScaled = true,

			FontFace = Font.new(
				"rbxasset://fonts/families/Fondamento.json",
				Enum.FontWeight.Bold,
				Enum.FontStyle.Italic
			),

			TextColor3 = Color3.fromRGB(255, 221, 87),

			ZIndex = 31,
		}),
	})
end

function QTEBoat:render()
	if not self.state.visible then
		return nil
	end

	local circleSize = self.props.CircleSize or 250
	local groupSize = self.props.GroupSize or 300
	local ringThick = self.props.RingThickness or 25

	local ringRadius = (circleSize / 2) - ringThick / 2 - 2

	local perfectRatio = self.props.PerfectZoneRatio or 0.35
	local greatAngle = self.state.zoneAngleSize
	local perfectAngle = self.state.zoneAngleSize * perfectRatio
	local pointerColor = self.props.PointerColor or Color3.fromRGB(255, 255, 255)

	local greatColor = self.props.GreatColor or Color3.fromRGB(74, 94, 225)
	local perfectColor = self.props.PerfectColor or Color3.fromRGB(255, 236, 170)

	local function Lighten(c, factor)
		return c:Lerp(Color3.new(1, 1, 1), factor)
	end

	local greatGradient = ColorSequence.new({
		ColorSequenceKeypoint.new(0, greatColor),
		ColorSequenceKeypoint.new(1, Lighten(greatColor, 0.45)),
	})
	local perfectGradient = ColorSequence.new({
		ColorSequenceKeypoint.new(0, perfectColor),
		ColorSequenceKeypoint.new(1, Lighten(perfectColor, 0.4)),
	})

	local greatArc = BuildArc(self.state.zoneCenter, greatAngle, ringRadius, ringThick - 2, 7, greatColor, {
		StrokeColor = self.props.GreatStrokeColor or Color3.fromRGB(43, 26, 14),
		StrokeThickness = self.props.ZoneStrokeThickness or 1,
		StrokeTransparency = self.props.ZoneStrokeTransparency or 0.35,
		GradientColor = self.props.GreatGradientColor or greatGradient,
		GradientRotation = self.props.ZoneGradientRotation or 90,
	})

	local perfectArc = BuildArc(self.state.zoneCenter, perfectAngle, ringRadius, ringThick - 6, 8, perfectColor, {
		StrokeColor = self.props.PerfectStrokeColor or Color3.fromRGB(43, 26, 14),
		StrokeThickness = self.props.ZoneStrokeThickness or 1.5,
		StrokeTransparency = self.props.ZoneStrokeTransparency or 0.35,
		GradientColor = self.props.PerfectGradientColor or perfectGradient,
		GradientRotation = self.props.ZoneGradientRotation or 90,
	})

	return React.createElement("ScreenGui", {
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
	}, {
		Group = React.createElement("CanvasGroup", {
			ref = self.groupRef,
			Size = UDim2.fromOffset(groupSize, groupSize),
			Position = self:GetBasePosition(),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			GroupTransparency = 1,
		}, {
			ResponsiveScale = React.createElement("UIScale", {
				Scale = self.uiScaleBinding,
			}),

			AnimRoot = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 1,
			}, {
				UIScaleAnim = React.createElement("UIScale", {
					ref = self.scaleRef,
					Scale = 1,
				}),

				Title = React.createElement("TextLabel", {
					Size = UDim2.fromOffset(groupSize, 46),
					Position = UDim2.fromScale(0.5, -0.1),
					AnchorPoint = Vector2.new(0.5, 0),
					BackgroundTransparency = 1,
					Visible = self.inZoneBinding,
					Text = self.props.Title or "Dayung!",
					TextScaled = true,
					Font = Enum.Font.Fantasy,
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextStrokeTransparency = 0.35,
					ZIndex = 20,
				}, {
					Gradient = React.createElement("UIGradient", {
						Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, Color3.fromRGB(223, 203, 138)),
							ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 157, 82)),
						}),
						Rotation = 90,
					}),
				}),

				CircleContainer = React.createElement("Frame", {
					Size = UDim2.fromOffset(circleSize, circleSize),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					ZIndex = 1,
				}, {

					RingBg = React.createElement("Frame", {
						Size = UDim2.fromOffset(ringRadius * 2, ringRadius * 2),
						Position = UDim2.fromScale(0.5, 0.5),
						AnchorPoint = Vector2.new(0.5, 0.5),
						BackgroundTransparency = 1,
						ZIndex = 3,
					}, {
						Corner = React.createElement("UICorner", { CornerRadius = UDim.new(1, 0) }),

						ImageRing = React.createElement("ImageLabel", {
							Size = UDim2.fromScale(2.5, 2.5),
							Position = UDim2.fromScale(0.5, 0.5),
							AnchorPoint = Vector2.new(0.49, 0.5),
							BackgroundTransparency = 1,
							Image = "rbxassetid://90035809594510",
							ScaleType = Enum.ScaleType.Fit,
							ZIndex = 2,
						}),
					}),

					GreatZone = React.createElement("Frame", {
						Size = UDim2.fromOffset(circleSize, circleSize),
						Position = UDim2.fromScale(0.5, 0.5),
						AnchorPoint = Vector2.new(0.5, 0.5),
						BackgroundTransparency = 1,
						ZIndex = 5,
					}, greatArc),

					PerfectZone = React.createElement("Frame", {
						Size = UDim2.fromOffset(circleSize, circleSize),
						Position = UDim2.fromScale(0.5, 0.5),
						AnchorPoint = Vector2.new(0.5, 0.5),
						BackgroundTransparency = 1,
						ZIndex = 6,
					}, perfectArc),

					PointerPivot = PointerLine({
						CircleSize = circleSize,
						Angle = self.angleBinding,
						Radius = ringRadius,
						Thickness = 5,
						Color = pointerColor,
					}),

					CenterDot = React.createElement("Frame", {
						Size = UDim2.fromOffset(16, 16),
						Position = UDim2.fromScale(0.5, 0.5),
						AnchorPoint = Vector2.new(0.5, 0.5),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						ZIndex = 14,
					}),
				}),
			}),
		}),

		SpeedMeter = self:RenderSpeedMeter(groupSize),
	})
end

return QTEBoat
