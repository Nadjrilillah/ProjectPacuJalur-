local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local React = require(Packages:WaitForChild("react"))
local ReactRoblox = require(Packages:WaitForChild("reactroblox"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local MainMenuApp = require(Shared:WaitForChild("UI"):WaitForChild("MainMenu"):WaitForChild("MainMenuApp"))
local SkinShopPanel = require(Shared:WaitForChild("UI"):WaitForChild("SkinShopPanel"))
local QuestPanel = require(Shared:WaitForChild("UI"):WaitForChild("QuestPanel"))
local RewardPanel = require(Shared:WaitForChild("UI"):WaitForChild("RewardPanel"))
local SettingsPanel = require(Shared:WaitForChild("UI"):WaitForChild("SettingsPanel"))
local MusicPlayer = require(Shared:WaitForChild("MusicPlayer"))

local LoadingScreenController = require(ReplicatedFirst:WaitForChild("LoadingScreen"))

local MENU_GROUP = "MainMenu"
local StartMatchRequestRemote = Remotes.GetEvent(MENU_GROUP, "StartMatchRequest")
local OpenStoreRequestRemote = Remotes.GetEvent(MENU_GROUP, "OpenStoreRequest")

local TeleportStartedRemote = Remotes.GetEvent(MENU_GROUP, "TeleportStarted")
local TeleportFailedRemote = Remotes.GetEvent(MENU_GROUP, "TeleportFailed")
local OpenStoreRemote = Remotes.GetEvent(MENU_GROUP, "OpenStore")

local SKIN_GROUP = "SkinSystem"
local GetSkinInventoryRemote = Remotes.GetFunction(SKIN_GROUP, "GetSkinInventory")
local BuyBoatSkinRemote = Remotes.GetFunction(SKIN_GROUP, "BuyBoatSkin")
local EquipBoatSkinRemote = Remotes.GetFunction(SKIN_GROUP, "EquipBoatSkin")
local BuyCharacterSkinRemote = Remotes.GetFunction(SKIN_GROUP, "BuyCharacterSkin")
local EquipCharacterSkinRemote = Remotes.GetFunction(SKIN_GROUP, "EquipCharacterSkin")
local PreviewBoatSkinRemote = Remotes.GetEvent(SKIN_GROUP, "PreviewBoatSkin")

local DAILY_GROUP = "DailySystem"
local GetDailyQuestsRemote = Remotes.GetFunction(DAILY_GROUP, "GetDailyQuests")
local ClaimQuestRewardRemote = Remotes.GetFunction(DAILY_GROUP, "ClaimQuestReward")
local GetDailyRewardRemote = Remotes.GetFunction(DAILY_GROUP, "GetDailyReward")
local ClaimDailyRewardRemote = Remotes.GetFunction(DAILY_GROUP, "ClaimDailyReward")

local SETTINGS_GROUP = "SettingsSystem"
local GetSettingsRemote = Remotes.GetFunction(SETTINGS_GROUP, "GetSettings")
local SetMusicEnabledRemote = Remotes.GetFunction(SETTINGS_GROUP, "SetMusicEnabled")
local SetSfxEnabledRemote = Remotes.GetFunction(SETTINGS_GROUP, "SetSfxEnabled")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

for _, name in ipairs({ "MainMenuGui", "MenuGui" }) do
	local oldGui = playerGui:FindFirstChild(name)

	if oldGui then
		oldGui:Destroy()
	end
end

Players.CharacterAutoLoads = false

local playerScripts = player:WaitForChild("PlayerScripts")
local playerModule = require(playerScripts:WaitForChild("PlayerModule"))
playerModule:GetControls():Disable()

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MenuGui"
screenGui.IgnoreGuiInset = true
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local root = ReactRoblox.createRoot(screenGui)
local e = React.createElement

local state = {
	Panel = "MainMenu",
	Busy = false,
	StatusText = "",

	Inventory = nil,
	PanelMessage = "",
	PanelRequestPending = false,

	QuestState = nil,
	QuestMessage = "",
	QuestBadge = false,

	RewardState = nil,
	RewardMessage = "",
	RewardBadge = false,

	SettingsState = nil,
	SettingsMessage = "",
}

local function recomputeQuestBadge()
	local hasReadyQuest = false
	local quests = state.QuestState and state.QuestState.Quests or {}

	for _, quest in ipairs(quests) do
		if not quest.Claimed and (quest.Progress or 0) >= (quest.Target or 1) then
			hasReadyQuest = true
			break
		end
	end

	state.QuestBadge = hasReadyQuest
end

local function recomputeRewardBadge()
	state.RewardBadge = state.RewardState ~= nil and state.RewardState.ClaimedToday == false
end

local cameraConnection = nil
local activeCameraPoint = nil
local render


local CAMERA_POINT_MAIN = "CameraPoint"
local CAMERA_POINT_BOAT = "CameraPointBoat"
local CAMERA_POINT_SKIN = "CameraPointSkin"

local MENU_BOAT_MODEL_NAME = "BoatMainMenu"

-- Kamera mengitari kapal saat tab KAPAL dibuka.
local ORBIT_POINTS = {
	[CAMERA_POINT_BOAT] = true,
}

-- Kecepatan putar (radian per detik). Negatifkan kalau mau arah sebaliknya.
local ORBIT_SPEED = 0.35

-- Dipakai kalau model kapal tidak ketemu: titik pusat orbit ditebak dari arah
-- pandang camera point sejauh jarak ini.
local ORBIT_FALLBACK_DISTANCE = 40

local orbitAngle = 0
local orbitPointName = nil

local function getCurrentCamera()
	local camera = Workspace.CurrentCamera

	if camera then
		return camera
	end

	Workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
	return Workspace.CurrentCamera
end

local function stopMenuCamera()
	if cameraConnection then
		cameraConnection:Disconnect()
		cameraConnection = nil
	end
end

local function getOrbitCenter(cameraPoint)
	local menuFolder = Workspace:FindFirstChild("PlayerMenu")
	local boat = menuFolder and menuFolder:FindFirstChild(MENU_BOAT_MODEL_NAME)

	if boat then
		local ok, pivot = pcall(function()
			return boat:GetPivot()
		end)

		if ok then
			return pivot.Position
		end
	end

	return cameraPoint.CFrame.Position + (cameraPoint.CFrame.LookVector * ORBIT_FALLBACK_DISTANCE)
end

-- CFrame kamera hasil orbit: pertahankan radius & tinggi asli dari camera point,
-- cuma sudut horizontalnya yang berputar, lalu selalu menghadap ke kapal.
local function getOrbitCFrame(cameraPoint)
	local center = getOrbitCenter(cameraPoint)
	local offset = cameraPoint.CFrame.Position - center

	local radius = Vector3.new(offset.X, 0, offset.Z).Magnitude

	if radius < 0.1 then
		return cameraPoint.CFrame
	end

	local baseAngle = math.atan2(offset.Z, offset.X)
	local angle = baseAngle + orbitAngle

	local position = center
		+ Vector3.new(math.cos(angle) * radius, offset.Y, math.sin(angle) * radius)

	return CFrame.lookAt(position, center)
end

local function setCameraPointByName(pointName)
	local menuFolder = Workspace:FindFirstChild("PlayerMenu")

	if not menuFolder then
		return
	end

	local cameraPoint = menuFolder:FindFirstChild(pointName)

	if not cameraPoint and pointName ~= CAMERA_POINT_MAIN then
		warn(
			("[MenuClient] Workspace.PlayerMenu.%s tidak ditemukan, fallback ke %s"):format(
				pointName,
				CAMERA_POINT_MAIN
			)
		)
		cameraPoint = menuFolder:FindFirstChild(CAMERA_POINT_MAIN)
	end

	if cameraPoint then
		activeCameraPoint = cameraPoint

		if orbitPointName ~= cameraPoint.Name then
			orbitPointName = cameraPoint.Name
			orbitAngle = 0
		end
	end
end

local function setupMenuCamera()
	local menuFolder = Workspace:WaitForChild("PlayerMenu", 15)

	if not menuFolder then
		warn("[MenuClient] Workspace.PlayerMenu tidak ditemukan")
		return
	end

	local cameraPoint = menuFolder:WaitForChild(CAMERA_POINT_MAIN, 15)

	if not cameraPoint then
		warn(("[MenuClient] Workspace.PlayerMenu.%s tidak ditemukan"):format(CAMERA_POINT_MAIN))
		return
	end

	local camera = getCurrentCamera()

	if not camera then
		warn("[MenuClient] CurrentCamera tidak tersedia")
		return
	end

	activeCameraPoint = cameraPoint
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = cameraPoint.CFrame

	stopMenuCamera()

	local MENU_CAMERA_LERP_RATE = 8

	cameraConnection = RunService.RenderStepped:Connect(function(dt)
		local target = activeCameraPoint

		if not target or not target.Parent then
			return
		end

		local currentCamera = Workspace.CurrentCamera

		if not currentCamera then
			return
		end

		currentCamera.CameraType = Enum.CameraType.Scriptable

		local targetCFrame = target.CFrame

		if ORBIT_POINTS[target.Name] then
			orbitAngle += ORBIT_SPEED * dt
			targetCFrame = getOrbitCFrame(target)
		end

		local alpha = 1 - math.exp(-MENU_CAMERA_LERP_RATE * math.min(dt, 1 / 20))
		currentCamera.CFrame = currentCamera.CFrame:Lerp(targetCFrame, alpha)
	end)
end

local function onShopTabChange(tab)
	if tab == "Dancer" then
		setCameraPointByName(CAMERA_POINT_SKIN)
	else
		setCameraPointByName(CAMERA_POINT_BOAT)
	end
end


local function refreshInventory()
	task.spawn(function()
		local ok, result = pcall(function()
			return GetSkinInventoryRemote:InvokeServer({})
		end)

		if ok and result then
			state.Inventory = result
		else
			state.Inventory = state.Inventory or {}
			state.PanelMessage = "Inventory gagal dimuat"
		end

		render()
	end)
end


local function refreshQuest()
	task.spawn(function()
		local ok, result = pcall(function()
			return GetDailyQuestsRemote:InvokeServer({})
		end)

		if ok and result and result.Success then
			state.QuestState = { Date = result.Date, Quests = result.Quests }
		end

		recomputeQuestBadge()
		render()
	end)
end

local function refreshReward()
	task.spawn(function()
		local ok, result = pcall(function()
			return GetDailyRewardRemote:InvokeServer({})
		end)

		if ok and result and result.Success then
			state.RewardState = {
				Streak = result.Streak,
				ClaimedToday = result.ClaimedToday,
				NextStreakDay = result.NextStreakDay,
				Cycle = result.Cycle,
			}
		end

		recomputeRewardBadge()
		render()
	end)
end

local function refreshDaily()
	refreshQuest()
	refreshReward()
end

local function claimQuestReward(questId)
	task.spawn(function()
		local ok, result = pcall(function()
			return ClaimQuestRewardRemote:InvokeServer({ QuestId = questId })
		end)

		if ok and result then
			state.QuestMessage = result.Message or ""

			if result.State and result.State.Success then
				state.QuestState = { Date = result.State.Date, Quests = result.State.Quests }
			end
		end

		recomputeQuestBadge()
		render()
	end)
end

local function claimDailyReward()
	task.spawn(function()
		local ok, result = pcall(function()
			return ClaimDailyRewardRemote:InvokeServer({})
		end)

		if ok and result then
			state.RewardMessage = result.Message or ""

			if result.State and result.State.Success then
				state.RewardState = {
					Streak = result.State.Streak,
					ClaimedToday = result.State.ClaimedToday,
					NextStreakDay = result.State.NextStreakDay,
					Cycle = result.State.Cycle,
				}
			end
		end

		recomputeRewardBadge()
		render()
	end)
end

local function refreshSettings()
	task.spawn(function()
		local ok, result = pcall(function()
			return GetSettingsRemote:InvokeServer({})
		end)

		if ok and result and result.Success then
			state.SettingsState = {
				MusicEnabled = result.MusicEnabled,
				SfxEnabled = result.SfxEnabled,
			}
			MusicPlayer.SetEnabled(result.MusicEnabled)
		end

		render()
	end)
end

local function setMusicEnabled(enabled)
	task.spawn(function()
		local ok, result = pcall(function()
			return SetMusicEnabledRemote:InvokeServer({ Enabled = enabled })
		end)

		if ok and result and result.Settings then
			state.SettingsState = {
				MusicEnabled = result.Settings.MusicEnabled,
				SfxEnabled = result.Settings.SfxEnabled,
			}
			MusicPlayer.SetEnabled(result.Settings.MusicEnabled)
		end

		render()
	end)
end

local function setSfxEnabled(enabled)
	task.spawn(function()
		local ok, result = pcall(function()
			return SetSfxEnabledRemote:InvokeServer({ Enabled = enabled })
		end)

		if ok and result and result.Settings then
			state.SettingsState = {
				MusicEnabled = result.Settings.MusicEnabled,
				SfxEnabled = result.Settings.SfxEnabled,
			}
		end

		render()
	end)
end

local function openPanel(panel)
	state.Panel = panel
	state.PanelMessage = ""
	state.QuestMessage = ""
	state.RewardMessage = ""
	state.SettingsMessage = ""

	if panel == "Shop" then
		setCameraPointByName(CAMERA_POINT_BOAT)
	else
		setCameraPointByName(CAMERA_POINT_MAIN)
	end

	render()

	if panel == "Shop" then
		refreshInventory()
	elseif panel == "Quest" then
		refreshQuest()
	elseif panel == "Reward" then
		refreshReward()
	elseif panel == "Settings" then
		refreshSettings()
	end
end

local function closePanel()
	local wasShop = state.Panel == "Shop"

	state.Panel = "MainMenu"
	setCameraPointByName(CAMERA_POINT_MAIN)
	render()

	if wasShop then
		local equippedBoatSkin = state.Inventory and state.Inventory.EquippedBoatSkin

		if equippedBoatSkin then
			PreviewBoatSkinRemote:FireServer(equippedBoatSkin)
		end
	end
end

local function callSkinRemote(remote, payload)
	task.spawn(function()
		local ok, result = pcall(function()
			return remote:InvokeServer(payload)
		end)

		if ok and result then
			state.PanelMessage = result.Message or ""
			state.Inventory = result.Inventory or state.Inventory
		end

		render()
	end)
end


render = function()
	local children = {}

	children.MainMenu = e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = state.Panel == "MainMenu",
		ZIndex = 1,
	}, {
		App = e(MainMenuApp, {
			Busy = state.Busy,
			QuestBadge = state.QuestBadge,
			RewardBadge = state.RewardBadge,

			OnQuest = function()
				if state.Busy or state.PanelRequestPending then
					return
				end

				openPanel("Quest")
			end,

			OnReward = function()
				if state.Busy or state.PanelRequestPending then
					return
				end

				openPanel("Reward")
			end,

			OnStart = function()
				if state.Busy then
					return
				end

				state.Busy = true
				state.StatusText = "Menyiapkan match..."
				render()

				LoadingScreenController.Start({
					BaseText = "Mencari arena",
				})

				StartMatchRequestRemote:FireServer()
			end,

			OnStore = function()
				if state.Busy or state.PanelRequestPending then
					return
				end

				state.PanelRequestPending = true
				state.StatusText = "Membuka Store..."
				render()

				OpenStoreRequestRemote:FireServer()
			end,

			OnSettings = function()
				if state.Busy or state.PanelRequestPending then
					return
				end

				openPanel("Settings")
			end,
		}),
	})

	children.Shop = e(SkinShopPanel, {
		Visible = state.Panel == "Shop",
		Inventory = state.Inventory or {},
		Message = state.PanelMessage,

		OnClose = closePanel,

		OnTabChange = onShopTabChange,

		OnPreviewBoat = function(boatSkinId)
			PreviewBoatSkinRemote:FireServer(boatSkinId)
		end,

		OnBuyBoat = function(boatSkinId)
			callSkinRemote(BuyBoatSkinRemote, { BoatSkinId = boatSkinId })
		end,

		OnEquipBoat = function(boatSkinId)
			callSkinRemote(EquipBoatSkinRemote, { BoatSkinId = boatSkinId })
		end,

		OnBuyCharacter = function(characterSkinId)
			callSkinRemote(BuyCharacterSkinRemote, { CharacterSkinId = characterSkinId })
		end,

		OnEquipCharacter = function(characterSkinId)
			callSkinRemote(EquipCharacterSkinRemote, { CharacterSkinId = characterSkinId })
		end,
	})

	children.Quest = e(QuestPanel, {
		Visible = state.Panel == "Quest",
		QuestState = state.QuestState,
		Message = state.QuestMessage,

		OnClose = closePanel,

		OnClaimQuest = function(questId)
			claimQuestReward(questId)
		end,
	})

	children.Reward = e(RewardPanel, {
		Visible = state.Panel == "Reward",
		RewardState = state.RewardState,
		Message = state.RewardMessage,

		OnClose = closePanel,

		OnClaimDailyReward = function()
			claimDailyReward()
		end,
	})

	children.Settings = e(SettingsPanel, {
		Visible = state.Panel == "Settings",
		Settings = state.SettingsState,
		Message = state.SettingsMessage,

		OnClose = closePanel,

		OnToggleMusic = function(enabled)
			setMusicEnabled(enabled)
		end,

		OnToggleSfx = function(enabled)
			setSfxEnabled(enabled)
		end,
	})

	root:render(e("Frame", {
		Name = "MenuRoot",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, children))
end



TeleportStartedRemote.OnClientEvent:Connect(function(message)
	state.StatusText = message or "Teleport dimulai..."
	render()
end)

TeleportFailedRemote.OnClientEvent:Connect(function(message)
	state.Busy = false
	state.StatusText = message or "Teleport gagal."
	render()

	LoadingScreenController.Stop()
end)

OpenStoreRemote.OnClientEvent:Connect(function(message)
	state.Busy = false
	state.PanelRequestPending = false
	state.StatusText = message or "Store dibuka."
	openPanel("Shop")
end)



setupMenuCamera()
render()
refreshDaily()
refreshSettings()
