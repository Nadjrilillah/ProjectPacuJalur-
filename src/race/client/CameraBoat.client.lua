local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local camera = workspace.CurrentCamera

local boatsFolder = workspace:WaitForChild("Boats")

local function resolveRootPart(model)
	if not model then
		return nil
	end

	local root = model:FindFirstChild("BoatRoot")

	if root then
		return root
	end

	if model:IsA("Model") and model.PrimaryPart then
		return model.PrimaryPart
	end

	return model:FindFirstChildWhichIsA("BasePart", true)
end

local boat = boatsFolder:FindFirstChild("PlayerBoat")
local cameraPoint = boat and boat:FindFirstChild("CameraPoint")
local rootPart = resolveRootPart(boat)

local function damp(current, target, k, dt)
	local alpha = 1 - math.exp(-k * dt)
	return current + (target - current) * alpha
end

local BASE_LERP_RATE = 8
local MAX_LERP_RATE = 20
local ROTATION_RATE_MULTIPLIER = 1.5
local SENSITIVITY = 0.25
local YAW_SMOOTHING = 14

local BASE_FOV = 70
local MIN_FOV = 58
local FOV_LERP_RATE = 3.5

local SPEED_FOR_MAX_EFFECT = 95

local SPEEDLINE_SPEED_THRESHOLD = 70

local CAMERA_OFFSET = Vector3.new(0, 4, -12)

local MAX_EXTRA_HEIGHT = 3
local MAX_EXTRA_DISTANCE = -8

local MAX_SHAKE_AMOUNT = 0.18
local SHAKE_SPEED_X = 20
local SHAKE_SPEED_Y = 25

local smoothedDt = 1 / 60
local DT_SMOOTHING = 10
local MAX_DT = 1 / 20

local smoothedSpeed = 0
local SPEED_SMOOTHING = 6

local yaw = 0
local targetYaw = 0

local draggingTouch = false
local lastTouchX = 0

local draggingMouse = false
local lastMouseX = 0

camera.CameraType = Enum.CameraType.Scriptable
camera.FieldOfView = BASE_FOV
camera:SetAttribute("CutscenePlaying", false)
camera:SetAttribute("NeedBoatCameraSnap", false)
camera:SetAttribute("CameraShakeEnabled", false)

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

	targetYaw -= deltaX * SENSITIVITY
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

		targetYaw -= deltaX * SENSITIVITY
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
		rootPart = resolveRootPart(boat)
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

	yaw = damp(yaw, targetYaw, YAW_SMOOTHING, dt)

	local lookVector = cameraPoint.CFrame.LookVector
	local flatLook = Vector3.new(lookVector.X, 0, lookVector.Z)
	if flatLook.Magnitude < 1e-4 then
		flatLook = Vector3.new(0, 0, -1)
	end
	local levelCameraPointCFrame = CFrame.lookAt(cameraPoint.Position, cameraPoint.Position + flatLook.Unit)

	local lookTarget = levelCameraPointCFrame:PointToWorldSpace(Vector3.new(0, 1.5, 3))

	local speed = boat:GetAttribute("Speed") or 0
	smoothedSpeed = damp(smoothedSpeed, speed, SPEED_SMOOTHING, dt)
	local speedAlpha = math.clamp(smoothedSpeed / SPEED_FOR_MAX_EFFECT, 0, 1)

	local targetFOV = BASE_FOV - ((BASE_FOV - MIN_FOV) * speedAlpha)
	camera.FieldOfView = damp(camera.FieldOfView, targetFOV, FOV_LERP_RATE, dt)

	local extraHeight = MAX_EXTRA_HEIGHT * speedAlpha
	local extraDistance = MAX_EXTRA_DISTANCE * speedAlpha

	local dynamicOffset = CAMERA_OFFSET + Vector3.new(0, extraHeight, extraDistance)

	local rotatedCameraCFrame = levelCameraPointCFrame * CFrame.Angles(0, math.rad(yaw), 0)
	local targetPosition = rotatedCameraCFrame:PointToWorldSpace(dynamicOffset)

	local shakeOffset = Vector3.new(0, 0, 0)

	if camera:GetAttribute("CameraShakeEnabled") then
		local currentTime = tick()
		local shakeAmount = MAX_SHAKE_AMOUNT * speedAlpha

		shakeOffset = Vector3.new(
			math.sin(currentTime * SHAKE_SPEED_X) * shakeAmount,
			math.cos(currentTime * SHAKE_SPEED_Y) * shakeAmount,
			0
		)
	end

	targetPosition += shakeOffset

	local targetCFrame = CFrame.lookAt(targetPosition, lookTarget)

	if camera:GetAttribute("NeedBoatCameraSnap") then
		camera.CFrame = targetCFrame
		camera.FieldOfView = targetFOV
		camera:SetAttribute("NeedBoatCameraSnap", false)
		return
	end

	local positionLerpRate = BASE_LERP_RATE + ((MAX_LERP_RATE - BASE_LERP_RATE) * speedAlpha)
	local rotationLerpRate = positionLerpRate * ROTATION_RATE_MULTIPLIER

	local positionAlpha = 1 - math.exp(-positionLerpRate * dt)
	local rotationAlpha = 1 - math.exp(-rotationLerpRate * dt)

	local currentCFrame = camera.CFrame
	local newPosition = currentCFrame.Position:Lerp(targetCFrame.Position, positionAlpha)
	local newRotation = currentCFrame.Rotation:Lerp(targetCFrame.Rotation, rotationAlpha)

	camera.CFrame = newRotation + newPosition
end)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SPEEDLINE_TEMPLATE_NAME = "Speedlines"
-- Jarak emitter di depan kamera (stud). Kecilkan biar partikel lebih dekat/besar
-- di layar; besarkan biar lebih jauh. LockToParticles = true bikin partikel nempel
-- ngikut kamera (aman kalau kamera teleport tiap frame) - matiin kalau mau efek streak.
local SPEEDLINE_FORWARD_OFFSET = 3
local SPEEDLINE_LOCK_TO_PART = true

local vfx = ReplicatedStorage:WaitForChild("VFX")
local speedlinesTemplate = vfx:WaitForChild(SPEEDLINE_TEMPLATE_NAME)

local clone = speedlinesTemplate:Clone()
local emitter = clone:FindFirstChildWhichIsA("ParticleEmitter", true)
local emitterPart = emitter and emitter:FindFirstAncestorWhichIsA("BasePart")

if emitterPart then
	emitterPart.Anchored = true
	emitterPart.CanCollide = false
	emitterPart.CanQuery = false
	emitterPart.CanTouch = false
	emitterPart.Transparency = 1
	emitterPart.Massless = true
	emitterPart.Parent = workspace

	if clone ~= emitterPart then
		clone:Destroy()
	end
end

if emitter then
	emitter.LockedToPart = SPEEDLINE_LOCK_TO_PART
	emitter.Enabled = false
end

RunService.RenderStepped:Connect(function()
	if emitterPart then
		emitterPart.CFrame = camera.CFrame * CFrame.new(0, 0, -SPEEDLINE_FORWARD_OFFSET)
	end

	if emitter then
		emitter.Enabled = smoothedSpeed >= SPEEDLINE_SPEED_THRESHOLD
	end
end)
