local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local CutsceneController = {}

CutsceneController._isPlaying = false

local DEFAULTS = {
	FramesName = "Frames",
	FOVName = "FOV",
	FrameRate = 60,
	AssetWaitTime = 5,
	CharacterWaitTime = 10,
}

CutsceneController.Registry = {
	Intro = {
		FolderName = "CutsceneIntro",
	},
	Finished = {
		FolderName = "CutsceneFinish",
	},
}

function CutsceneController.Register(name, definition)
	if type(name) ~= "string" or type(definition) ~= "table" then
		warn("[CutsceneController] Register butuh (name: string, definition: table)")
		return
	end

	CutsceneController.Registry[name] = definition
end

local function resolveDefinition(name, options)
	return options.Definition or (name and CutsceneController.Registry[name]) or nil
end

local function getOption(definition, options, key)
	if options[key] ~= nil then
		return options[key]
	end

	if definition and definition[key] ~= nil then
		return definition[key]
	end

	return DEFAULTS[key]
end

local function getCharacter()
	return player.Character or player.CharacterAdded:Wait()
end

function CutsceneController.Play(name, options)
	options = options or {}

	local onFinished = options.OnFinished
	local skip = options.Skip == true

	if CutsceneController._isPlaying then
		if onFinished then
			task.spawn(onFinished, true)
		end
		return
	end

	CutsceneController._isPlaying = true

	local camera = workspace.CurrentCamera
	local finished = false
	local connection = nil

	local function finish(wasSkipped)
		if finished then
			return
		end

		finished = true

		if connection then
			connection:Disconnect()
			connection = nil
		end

		local character = player.Character
		local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")

		if humanoid then
			humanoid.AutoRotate = true
		end

		if camera then
			camera:SetAttribute("CutscenePlaying", false)
			camera:SetAttribute("NeedBoatCameraSnap", true)
		end

		CutsceneController._isPlaying = false

		if onFinished then
			task.spawn(onFinished, wasSkipped == true)
		end
	end

	if skip then
		finish(true)
		return
	end

	local definition = resolveDefinition(name, options)

	if not definition then
		warn(string.format("[CutsceneController] Cutscene '%s' tidak terdaftar, dilewati", tostring(name)))
		finish(true)
		return
	end

	local folderName = options.FolderName or definition.FolderName

	if not folderName then
		warn(string.format("[CutsceneController] Cutscene '%s' tidak punya FolderName, dilewati", tostring(name)))
		finish(true)
		return
	end

	local framesName = getOption(definition, options, "FramesName")
	local fovName = getOption(definition, options, "FOVName")
	local frameRate = getOption(definition, options, "FrameRate")
	local assetWaitTime = getOption(definition, options, "AssetWaitTime")
	local characterWaitTime = getOption(definition, options, "CharacterWaitTime")

	local cinematicsFolder = ReplicatedStorage:WaitForChild(folderName, assetWaitTime)
	local framesFolder = cinematicsFolder and cinematicsFolder:WaitForChild(framesName, assetWaitTime)

	if not cinematicsFolder or not framesFolder then
		warn(
			string.format(
				"[CutsceneController] %s/%s tidak ditemukan, cutscene '%s' dilewati",
				tostring(folderName),
				tostring(framesName),
				tostring(name)
			)
		)
		finish(true)
		return
	end

	local character = getCharacter()
	local humanoid = character:WaitForChild("Humanoid", characterWaitTime)
	local rootPart = character:WaitForChild("HumanoidRootPart", characterWaitTime)

	if not humanoid or not rootPart then
		warn("[CutsceneController] Humanoid/HumanoidRootPart tidak ditemukan, cutscene dilewati")
		finish(true)
		return
	end

	local fovFolder = cinematicsFolder:FindFirstChild(fovName)

	camera:SetAttribute("CutscenePlaying", true)
	camera:SetAttribute("NeedBoatCameraSnap", false)
	camera.CameraType = Enum.CameraType.Scriptable

	humanoid.AutoRotate = false

	local frameTime = 0

	connection = RunService.RenderStepped:Connect(function(dt)
		frameTime += dt * frameRate

		local frameIndex = math.ceil(frameTime)
		local neededFrame = framesFolder:FindFirstChild(tostring(frameIndex))

		if neededFrame then
			camera.CFrame = rootPart.CFrame * neededFrame.Value

			if fovFolder then
				local fovFrame = fovFolder:FindFirstChild(tostring(frameIndex))

				if fovFrame then
					camera.FieldOfView = fovFrame.Value
				end
			end

			return
		end

		finish(false)
	end)
end

function CutsceneController.PlayIntro(options)
	CutsceneController.Play("Intro", options)
end

function CutsceneController.PlayFinished(options)
	CutsceneController.Play("Finished", options)
end

function CutsceneController.IsPlaying()
	return CutsceneController._isPlaying
end

function CutsceneController.IsAvailable(name, options)
	options = options or {}

	local definition = resolveDefinition(name, options)

	if not definition then
		return false
	end

	local folderName = options.FolderName or definition.FolderName

	if not folderName then
		return false
	end

	local folder = ReplicatedStorage:FindFirstChild(folderName)

	if not folder then
		return false
	end

	local framesName = getOption(definition, options, "FramesName")

	return folder:FindFirstChild(framesName) ~= nil
end

return CutsceneController
