local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PlaceRouterService = require(game.ServerScriptService.Server.Services.Module.PlaceRouterService)
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

local MainMenuService = {}

MainMenuService.networker = nil
MainMenuService._initialized = false
MainMenuService._activeDummyAnimationTrack = nil

local MENU_FOLDER_NAME = "PlayerMenu"
local MENU_DUMMY_NAME = "PlayerDummy"
local MENU_DUMMY_ANIMATION_ID = "rbxassetid://110021104195913"

local function getMenuDummy()
	return Workspace:WaitForChild(MENU_FOLDER_NAME):WaitForChild(MENU_DUMMY_NAME)
end

local function setupDummyParts(dummy)
	for _, descendant in ipairs(dummy:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		elseif descendant:IsA("Script") or descendant:IsA("LocalScript") then
			descendant:Destroy()
		end
	end

	local humanoidRootPart = dummy:FindFirstChild("HumanoidRootPart")

	if humanoidRootPart then
		humanoidRootPart.Anchored = true
	end
end

local function getAnimator(humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")

	if animator then
		return animator
	end

	animator = Instance.new("Animator")
	animator.Parent = humanoid

	return animator
end

function MainMenuService:PlayDummyMenuAnimation(dummy)
	local humanoid = dummy:WaitForChild("Humanoid")
	local animator = getAnimator(humanoid)

	if self._activeDummyAnimationTrack then
		self._activeDummyAnimationTrack:Stop(0)
		self._activeDummyAnimationTrack:Destroy()
		self._activeDummyAnimationTrack = nil
	end

	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		track:Stop(0)
	end

	local animation = Instance.new("Animation")
	animation.AnimationId = MENU_DUMMY_ANIMATION_ID

	local animationTrack = animator:LoadAnimation(animation)
	animation:Destroy()

	animationTrack.Looped = true
	animationTrack.Priority = Enum.AnimationPriority.Action
	animationTrack:Play(0.25, 1, 1)

	self._activeDummyAnimationTrack = animationTrack
end

function MainMenuService:ApplyPlayerAvatarToDummy(player)
	local dummy = getMenuDummy()
	local humanoid = dummy:WaitForChild("Humanoid")

	setupDummyParts(dummy)

	local description = Players:GetHumanoidDescriptionFromUserId(player.UserId)
	humanoid:ApplyDescription(description)

	dummy:SetAttribute("AvatarAppliedUserId", player.UserId)
	dummy:SetAttribute("AvatarAppliedName", player.Name)

	task.defer(function()
		task.wait(0.15)
		self:PlayDummyMenuAnimation(dummy)
	end)
end

function MainMenuService:RequestApplyMenuAvatar(player)
	self:ApplyPlayerAvatarToDummy(player)
end

function MainMenuService:StartMatch(player)
	if not player or not player:IsA("Player") then
		warn("[MainMenuService] StartMatch player tidak valid:", player)
		return
	end

	local success, message = PlaceRouterService:TeleportToRace(player)

	if not success then
		warn("[MainMenuService] Teleport gagal:", message)
		if self.networker then
			self.networker:fire(player, "TeleportFailed", message)
		end

		return
	end

	if self.networker then
		self.networker:fire(player, "TeleportStarted", "Masuk ke race...")
	end
end

function MainMenuService:OpenStore(player)
	self.networker:fire(player, "OpenStore", "Store dibuka.")
end

function MainMenuService:OpenCustomize(player)
	self.networker:fire(player, "OpenCustomize", "Customize dibuka.")
end

function MainMenuService:Init()
	if self._initialized then
		warn("[MainMenuService] Init skipped, already initialized")
		return
	end

	self._initialized = true

	self.networker = Net.channel("MainMenu"):GetServer(self, {
		"StartMatch",
		"OpenStore",
		"OpenCustomize",
		"RequestApplyMenuAvatar",
	})

	Players.PlayerAdded:Connect(function(player)
		task.defer(function()
			self:ApplyPlayerAvatarToDummy(player)
		end)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		task.defer(function()
			self:ApplyPlayerAvatarToDummy(player)
		end)
	end
end

return MainMenuService
