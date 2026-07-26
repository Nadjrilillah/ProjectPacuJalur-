local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlaceRouterService = require(game.ServerScriptService.Server.Services.Module.PlaceRouterService)
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local MenuBoatDisplayService = require(script.Parent:WaitForChild("MenuBoatDisplayService"))

local GROUP = "MainMenu"

local StartMatchRequestRemote = Remotes.GetEvent(GROUP, "StartMatchRequest")
local OpenStoreRequestRemote = Remotes.GetEvent(GROUP, "OpenStoreRequest")
local RequestApplyMenuAvatarRemote = Remotes.GetEvent(GROUP, "RequestApplyMenuAvatar")

local TeleportStartedRemote = Remotes.GetEvent(GROUP, "TeleportStarted")
local TeleportFailedRemote = Remotes.GetEvent(GROUP, "TeleportFailed")
local OpenStoreRemote = Remotes.GetEvent(GROUP, "OpenStore")

local MainMenuService = {}

MainMenuService._initialized = false
MainMenuService._activeDummyAnimationTrack = nil

local MENU_DUMMY_ANIMATION_ID = "rbxassetid://110021104195913"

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

-- Avatar/skin karakter menu dummy dimiliki sepenuhnya oleh MenuBoatDisplayService
-- (satu-satunya sumber kebenaran, sudah pakai cache + live Character
-- description). Di sini cuma memutar animasi idle-nya setelah avatar ter-apply
-- -- JANGAN fetch/apply description sendiri di sini, itu yang dulu menimpa
-- hasil yang sudah benar dari MenuBoatDisplayService.
function MainMenuService:StartMenuIdleAnimation(player)
	local dummy = MenuBoatDisplayService:GetMenuDummy()

	if not dummy then
		return
	end

	task.wait(0.15)
	self:PlayDummyMenuAnimation(dummy)
end

function MainMenuService:RequestApplyMenuAvatar(player)
	MenuBoatDisplayService:ApplyForPlayer(player, false)
	self:StartMenuIdleAnimation(player)
end

function MainMenuService:StartMatch(player)
	if not player or not player:IsA("Player") then
		warn("[MainMenuService] StartMatch player tidak valid:", player)
		return
	end

	local success, message = PlaceRouterService:TeleportToRace(player)

	if not success then
		warn("[MainMenuService] Teleport gagal:", message)
		TeleportFailedRemote:FireClient(player, message)
		return
	end

	TeleportStartedRemote:FireClient(player, "Masuk ke race...")
end

function MainMenuService:OpenStore(player)
	OpenStoreRemote:FireClient(player, "Store dibuka.")
end

function MainMenuService:Init()
	if self._initialized then
		warn("[MainMenuService] Init skipped, already initialized")
		return
	end

	self._initialized = true

	StartMatchRequestRemote.OnServerEvent:Connect(function(player)
		self:StartMatch(player)
	end)

	OpenStoreRequestRemote.OnServerEvent:Connect(function(player)
		self:OpenStore(player)
	end)

	RequestApplyMenuAvatarRemote.OnServerEvent:Connect(function(player)
		self:RequestApplyMenuAvatar(player)
	end)

	Players.PlayerAdded:Connect(function(player)
		task.defer(function()
			self:StartMenuIdleAnimation(player)
		end)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		task.defer(function()
			self:StartMenuIdleAnimation(player)
		end)
	end
end

return MainMenuService
