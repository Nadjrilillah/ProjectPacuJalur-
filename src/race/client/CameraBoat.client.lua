local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local camera = workspace.CurrentCamera

local boatsFolder = workspace:WaitForChild("Boats")

local boat = boatsFolder:WaitForChild("PlayerBoat", 15)

if not boat then
	warn("PlayerBoat not found")
	return
end

local cameraPoint = boat:WaitForChild("CameraPoint", 15)

if not cameraPoint then
	warn("CameraPoint not found")
	return
end

local dummy = boat:FindFirstChild("PlayerDummy")
local rootPart = boat:FindFirstChild("BoatRoot") or boat.PrimaryPart or boat:FindFirstChildWhichIsA("BasePart")

-- Same exponential-damp shape used in Boat.lua: frame-rate independent,
-- unlike CFrame:Lerp(target, fixedFraction) which implicitly assumes a
-- fixed dt per call. Rates below are "how fast per second", not "how much
-- per frame" — that's what makes this stable across 30fps/60fps/120fps.
local function damp(current, target, k, dt)
	local alpha = 1 - math.exp(-k * dt)
	return current + (target - current) * alpha
end

local BASE_LERP_RATE = 8 -- was 6.5 — slightly tighter position follow
local MAX_LERP_RATE = 20 -- was 17.5
local ROTATION_RATE_MULTIPLIER = 2.2 -- rotation tracks ~2.2x faster than position
local SENSITIVITY = 0.25

local BASE_FOV = 70
local MAX_FOV = 95
local FOV_LERP_RATE = 5 -- was FOV_LERP_SPEED = 0.08 per-frame @ ~60fps

local SPEED_FOR_MAX_EFFECT = 120

local CAMERA_OFFSET = Vector3.new(0, 4, -12)

local MAX_EXTRA_HEIGHT = 3
local MAX_EXTRA_DISTANCE = -8

local MAX_SHAKE_AMOUNT = 0.18
local SHAKE_SPEED_X = 20
local SHAKE_SPEED_Y = 25

-- Mobile's RenderStepped dt is noisier than desktop's (variable refresh,
-- thermal throttling, app-switch hitches). Smooth it the same way Boat.lua
-- does, or a single spiked frame produces a visible camera stutter.
local smoothedDt = 1 / 60
local DT_SMOOTHING = 10
local MAX_DT = 1 / 20

-- rootPart.AssemblyLinearVelocity carries small noise from the boat's own
-- bob/roll motion, not just true forward speed. Smoothing it stops that
-- noise from leaking into the FOV/shake/height effects below, which were
-- otherwise reacting to it every single frame.
local smoothedSpeed = 0
local SPEED_SMOOTHING = 6

local yaw = 0

-- mobile
local draggingTouch = false
local lastTouchX = 0

-- pc
local draggingMouse = false
local lastMouseX = 0

camera.CameraType = Enum.CameraType.Scriptable
camera.FieldOfView = BASE_FOV
camera:SetAttribute("CutscenePlaying", false)
camera:SetAttribute("NeedBoatCameraSnap", true)

UserInputService.TouchStarted:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end

	local screenSize = camera.ViewportSize

	if input.Position.X <= screenSize.X * 0.5 then
		draggingTouch = true
		lastTouchX = input.Position.X
	end
end)

UserInputService.TouchMoved:Connect(function(input)
	if not draggingTouch then
		return
	end

	local deltaX = input.Position.X - lastTouchX
	lastTouchX = input.Position.X

	yaw -= deltaX * SENSITIVITY
end)

UserInputService.TouchEnded:Connect(function()
	draggingTouch = false
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		draggingMouse = true
		lastMouseX = UserInputService:GetMouseLocation().X
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		draggingMouse = false
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not draggingMouse then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseMovement then
		local mouseX = UserInputService:GetMouseLocation().X

		local deltaX = mouseX - lastMouseX
		lastMouseX = mouseX

		yaw -= deltaX * SENSITIVITY
	end
end)

local function resolveRefs()
	if not boat or not boat.Parent then
		boat = boatsFolder:FindFirstChild("PlayerBoat")
	end

	if not boat then
		return false
	end

	if not cameraPoint or not cameraPoint:IsDescendantOf(boat) then
		cameraPoint = boat:FindFirstChild("CameraPoint")
	end

	if not rootPart or not rootPart:IsDescendantOf(boat) then
		rootPart = boat:FindFirstChild("BoatRoot") or boat.PrimaryPart or boat:FindFirstChildWhichIsA("BasePart")
	end

	if not dummy or not dummy:IsDescendantOf(boat) then
		dummy = boat:FindFirstChild("PlayerDummy")
	end

	return cameraPoint ~= nil and rootPart ~= nil
end

RunService.RenderStepped:Connect(function(rawDt)
	if camera:GetAttribute("CutscenePlaying") then
		return
	end

	camera.CameraType = Enum.CameraType.Scriptable

	if not resolveRefs() then
		return
	end

	local dt = math.min(rawDt, MAX_DT)
	local smoothAlpha = 1 - math.exp(-DT_SMOOTHING * dt)
	smoothedDt += (dt - smoothedDt) * smoothAlpha
	dt = smoothedDt

	local lookTarget
	local head = dummy and dummy:FindFirstChild("Head")
	if head then
		lookTarget = head.Position
	else
		lookTarget = cameraPoint.Position
	end

	-- Boat.lua already computes a smoothed, dt-damped speed on the server and
	-- publishes it as the "Speed" attribute (updated ~10x/sec). Reading that
	-- instead of raw AssemblyLinearVelocity avoids the network-replication
	-- jitter: velocity doesn't replicate to the client as smoothly as
	-- position does, and since the chase camera sits close to the boat, any
	-- jump in that raw reading is far more visible than it would be to a
	-- distant spectator watching the boat's (smoothly interpolated) position.
	local speed = boat:GetAttribute("Speed") or rootPart.AssemblyLinearVelocity.Magnitude
	smoothedSpeed = damp(smoothedSpeed, speed, SPEED_SMOOTHING, dt)
	local speedAlpha = math.clamp(smoothedSpeed / SPEED_FOR_MAX_EFFECT, 0, 1)

	local targetFOV = BASE_FOV + ((MAX_FOV - BASE_FOV) * speedAlpha)
	camera.FieldOfView = damp(camera.FieldOfView, targetFOV, FOV_LERP_RATE, dt)

	local extraHeight = MAX_EXTRA_HEIGHT * speedAlpha
	local extraDistance = MAX_EXTRA_DISTANCE * speedAlpha

	local dynamicOffset = CAMERA_OFFSET + Vector3.new(0, extraHeight, extraDistance)

	-- Only take CameraPoint's heading (yaw). If we used its full CFrame, the
	-- hull's roll/pitch sway (intentional, cosmetic) would tilt this base
	-- frame too — and with a -12 stud offset, even a tiny hull tilt turns
	-- into a large swing in the computed camera position (lever-arm effect).
	-- Leveling it here keeps the boat's rocking purely visual on the hull
	-- mesh without shaking the camera.
	local lookVector = cameraPoint.CFrame.LookVector
	local flatLook = Vector3.new(lookVector.X, 0, lookVector.Z)
	if flatLook.Magnitude < 1e-4 then
		flatLook = Vector3.new(0, 0, -1)
	end
	local levelCameraPointCFrame = CFrame.lookAt(cameraPoint.Position, cameraPoint.Position + flatLook.Unit)

	local rotatedCameraCFrame = levelCameraPointCFrame * CFrame.Angles(0, math.rad(yaw), 0)
	local targetPosition = rotatedCameraCFrame:PointToWorldSpace(dynamicOffset)

	local currentTime = tick()
	local shakeAmount = MAX_SHAKE_AMOUNT * speedAlpha

	local shakeOffset = Vector3.new(
		math.sin(currentTime * SHAKE_SPEED_X) * shakeAmount,
		math.cos(currentTime * SHAKE_SPEED_Y) * shakeAmount,
		0
	)

	targetPosition += shakeOffset

	local targetCFrame = CFrame.lookAt(targetPosition, lookTarget)

	if camera:GetAttribute("NeedBoatCameraSnap") then
		camera.CFrame = targetCFrame
		camera.FieldOfView = targetFOV
		camera:SetAttribute("NeedBoatCameraSnap", false)
		return
	end

	-- Frame-rate independent camera follow. Position and rotation now use
	-- DIFFERENT rates: if both lag at the same speed, the camera's look
	-- direction lags right along with its position, which reads as the
	-- camera "struggling to catch up" (chasing) instead of feeling locked
	-- onto the boat. Rotation now catches up much faster than position, so
	-- the camera always looks at the right place immediately while still
	-- keeping a light, smooth trailing weight on position only.
	local positionLerpRate = BASE_LERP_RATE + ((MAX_LERP_RATE - BASE_LERP_RATE) * speedAlpha)
	local rotationLerpRate = positionLerpRate * ROTATION_RATE_MULTIPLIER

	local positionAlpha = 1 - math.exp(-positionLerpRate * dt)
	local rotationAlpha = 1 - math.exp(-rotationLerpRate * dt)

	local currentCFrame = camera.CFrame
	local newPosition = currentCFrame.Position:Lerp(targetCFrame.Position, positionAlpha)
	local newRotation = currentCFrame.Rotation:Lerp(targetCFrame.Rotation, rotationAlpha) -- rotation-only CFrame, slerp

	camera.CFrame = newRotation + newPosition -- keeps newRotation's rotation, sets position to newPosition
end)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local vfx = ReplicatedStorage:WaitForChild("VFX")
local speedlinesTemplate = vfx:WaitForChild("Speedlines")

local clone = speedlinesTemplate:Clone()
clone.Parent = camera

local attachment = clone:FindFirstChildWhichIsA("Attachment", true)
local emitter = attachment:FindFirstChildWhichIsA("ParticleEmitter", true)

attachment.Parent = camera
attachment.Position = Vector3.new(0, 0, -8)

emitter.Enabled = false

RunService.RenderStepped:Connect(function()
	local speed = 100
	if speed >= 70 then
		emitter.Enabled = true
	else
		emitter.Enabled = false
	end

	attachment.CFrame = CFrame.new(0, 0, -10)
end)
