local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer

local LoadingTipsConfig = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("TipsConfig")
)

local LoadingScreen = {}

local closedBindable = Instance.new("BindableEvent")
LoadingScreen.Closed = closedBindable.Event

local screenGui = nil
local frame = nil
local viewportFrame = nil
local loadingDummy = nil
local humanoid = nil
local animator = nil
local animObject = nil
local animTrack = nil
local loadingText = nil
local canvasGroup = nil
local tipsLabels = {}

local isRunning = false
local runToken = 0
local currentBaseText = "Memuat"
local currentProgress = nil

local ENSURE_GUI_TIMEOUT = 5

local function safeWait(parent, childName)
	local child = parent:FindFirstChild(childName)
	if child then
		return child
	end

	child = parent:WaitForChild(childName, ENSURE_GUI_TIMEOUT)

	if not child then
		error(
			string.format(
				"[LoadingScreen] '%s' tidak ditemukan di bawah '%s' dalam %d detik",
				childName,
				parent:GetFullName(),
				ENSURE_GUI_TIMEOUT
			),
			0
		)
	end

	return child
end

local function ensureGui()
	if screenGui and screenGui.Parent then
		return
	end

	local playerGui = LocalPlayer:WaitForChild("PlayerGui")
	local screenGuiTemplate = ReplicatedFirst:WaitForChild("LoadingUI", ENSURE_GUI_TIMEOUT)

	if not screenGuiTemplate then
		error("[LoadingScreen] ReplicatedFirst.LoadingUI tidak ditemukan dalam " .. ENSURE_GUI_TIMEOUT .. " detik", 0)
	end

	screenGui = screenGuiTemplate:Clone()
	screenGui.ResetOnSpawn = false
	screenGui.Enabled = false
	screenGui.Parent = playerGui

	frame = safeWait(screenGui, "Frame")
	viewportFrame = safeWait(frame, "ViewportFrame")

	local worldModel = safeWait(viewportFrame, "WorldModel")
	loadingDummy = safeWait(worldModel, "LoadingDummy")

	humanoid = safeWait(loadingDummy, "Humanoid")
	animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	animObject = script:FindFirstChild("Animation")
	loadingText = safeWait(frame, "LoadingText")
	canvasGroup = safeWait(frame, "CanvasGroup")

	table.clear(tipsLabels)

	local firstTip = safeWait(canvasGroup, "TipsLabelDynamic")
	table.insert(tipsLabels, firstTip)

	for _, child in ipairs(canvasGroup:GetChildren()) do
		if child.Name == "TipsLabelDynamic" and child ~= firstTip then
			table.insert(tipsLabels, child)
			break
		end
	end

	if not tipsLabels[2] then
		local clone = firstTip:Clone()
		clone.Parent = canvasGroup
		table.insert(tipsLabels, clone)
	end
end

local function resetVisual()
	if not screenGui then
		return
	end

	frame.BackgroundTransparency = 0

	pcall(function()
		viewportFrame.ImageTransparency = 0
	end)

	loadingText.TextTransparency = 0

	pcall(function()
		canvasGroup.GroupTransparency = 0
	end)

	for _, label in ipairs(tipsLabels) do
		label.TextTransparency = 1
		label.Visible = false
	end
end

local function applyPlayerAppearance()
	if not humanoid then
		return
	end

	local description = nil

	local ok, err = pcall(function()
		description = Players:GetHumanoidDescriptionFromUserIdAsync(LocalPlayer.UserId)
	end)

	if not ok or not description then
		warn("[LoadingScreen] Gagal ambil HumanoidDescription:", err)
		return
	end

	local applyOk, applyErr = pcall(function()
		humanoid:ApplyDescription(description)
	end)

	if not applyOk then
		local asyncOk, asyncErr = pcall(function()
			humanoid:ApplyDescriptionAsync(description)
		end)

		if not asyncOk then
			warn("[LoadingScreen] ApplyDescription gagal:", applyErr, asyncErr)
		end
	end
end

local function playAnimation()
	if not animObject then
		return
	end

	if not animTrack then
		local ok, err = pcall(function()
			animTrack = animator:LoadAnimation(animObject)
		end)

		if not ok then
			warn("[LoadingScreen] Gagal load animasi:", err)
			return
		end
	end

	if animTrack and not animTrack.IsPlaying then
		animTrack:Play()
	end
end

local function stopAnimation()
	if animTrack and animTrack.IsPlaying then
		animTrack:Stop()
	end
end

local function composeBaseWithProgress()
	if currentProgress then
		return string.format("%s %d%%", currentBaseText, math.floor(currentProgress * 100 + 0.5))
	end

	return currentBaseText
end

local function animateLoadingDots(token)
	local dots = { ".", "..", "..." }
	local index = 1

	task.spawn(function()
		while isRunning and runToken == token do
			loadingText.Text = composeBaseWithProgress() .. dots[index]
			index = (index % #dots) + 1
			task.wait(0.5)
		end
	end)
end

local function getTips()
	local tips = LoadingTipsConfig.Tips

	if typeof(tips) ~= "table" or #tips == 0 then
		return {
			"Menyiapkan arena Pacu Jalur...",
			"Tekan timing QTE dengan tepat untuk mendapatkan Perfect.",
		}
	end

	return tips
end

local function shuffleIndexes(count)
	local shuffled = {}

	for i = 1, count do
		shuffled[i] = i
	end

	for i = count, 2, -1 do
		local j = math.random(1, i)
		shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
	end

	return shuffled
end

local function tweenTip(labelActive, labelStandby, text)
	labelStandby.Text = text
	labelStandby.TextTransparency = 1
	labelStandby.Visible = true

	local tweenInfo = TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

	local tweenOut = TweenService:Create(labelActive, tweenInfo, {
		TextTransparency = 1,
	})

	local tweenIn = TweenService:Create(labelStandby, tweenInfo, {
		TextTransparency = 0,
	})

	tweenOut:Play()
	tweenIn:Play()

	tweenOut.Completed:Connect(function()
		labelActive.Visible = false
	end)
end

local function startTipsRotation(token)
	task.spawn(function()
		local tips = getTips()
		local tipsCount = #tips
		local shuffled = shuffleIndexes(tipsCount)

		local activeSlot = 1
		local standbySlot = 2

		tipsLabels[activeSlot].Text = tips[shuffled[1]]
		tipsLabels[activeSlot].TextTransparency = 0
		tipsLabels[activeSlot].Visible = true
		tipsLabels[standbySlot].Visible = false

		local tipIndex = 2
		local changeInterval = LoadingTipsConfig.ChangeInterval or 4

		while isRunning and runToken == token do
			task.wait(changeInterval)

			if not isRunning or runToken ~= token then
				break
			end

			tweenTip(
				tipsLabels[activeSlot],
				tipsLabels[standbySlot],
				tips[shuffled[tipIndex]]
			)

			activeSlot, standbySlot = standbySlot, activeSlot
			tipIndex = tipIndex + 1

			if tipIndex > tipsCount then
				tipIndex = 1
				shuffled = shuffleIndexes(tipsCount)
			end
		end
	end)
end

function LoadingScreen.Start(options)
	local ok, err = pcall(ensureGui)

	if not ok then
		warn("[LoadingScreen] Gagal setup GUI, loading screen dilewati:", err)
		return
	end

	if isRunning then
		return
	end

	options = options or {}
	currentBaseText = options.BaseText or "Memuat"
	currentProgress = nil

	isRunning = true
	runToken = runToken + 1

	resetVisual()
	screenGui.Enabled = true

	task.spawn(applyPlayerAppearance)
	playAnimation()
	animateLoadingDots(runToken)
	startTipsRotation(runToken)
end

function LoadingScreen.SetProgress(alpha)
	if typeof(alpha) ~= "number" then
		return
	end

	currentProgress = math.clamp(alpha, 0, 1)
end

function LoadingScreen.Stop()
	if not screenGui then
		return
	end

	if not isRunning then
		screenGui.Enabled = false
		return
	end

	isRunning = false
	runToken = runToken + 1
	currentProgress = nil

	stopAnimation()

	local tweenInfo = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

	local tweens = {
		TweenService:Create(frame, tweenInfo, {
			BackgroundTransparency = 1,
		}),
		TweenService:Create(loadingText, tweenInfo, {
			TextTransparency = 1,
		}),
	}

	pcall(function()
		table.insert(tweens, TweenService:Create(viewportFrame, tweenInfo, {
			ImageTransparency = 1,
		}))
	end)

	pcall(function()
		table.insert(tweens, TweenService:Create(canvasGroup, tweenInfo, {
			GroupTransparency = 1,
		}))
	end)

	for _, tween in ipairs(tweens) do
		tween:Play()
	end

	tweens[1].Completed:Wait()
	screenGui.Enabled = false

	closedBindable:Fire()
end

function LoadingScreen.IsRunning()
	return isRunning
end

function LoadingScreen.Run(options)
	options = options or {}

	pcall(function()
		ReplicatedFirst:RemoveDefaultLoadingScreen()
	end)

	LoadingScreen.Start(options)

	local finished = false
	local finishEvent = Instance.new("BindableEvent")

	local function finish()
		if finished then
			return
		end

		finished = true
		finishEvent:Fire()
	end

	task.spawn(function()
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end

		local assetsToPreload = Workspace:GetDescendants()

		for _, instance in ipairs(ReplicatedStorage:GetDescendants()) do
			table.insert(assetsToPreload, instance)
		end

		local totalCount = #assetsToPreload

		if totalCount > 0 then
			local loadedCount = 0

			ContentProvider:PreloadAsync(assetsToPreload, function(_assetId, _status)
				loadedCount += 1
				LoadingScreen.SetProgress(loadedCount / totalCount)
			end)
		end

		finish()
	end)

	local maxWaitTime = options.MaxWaitTime or 30
	task.delay(maxWaitTime, finish)

	finishEvent.Event:Wait()
	LoadingScreen.Stop()
	finishEvent:Destroy()
end

return LoadingScreen
