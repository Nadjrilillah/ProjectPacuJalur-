local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimationPlayer = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Classes"):WaitForChild("AnimationPlayer")
)

local DanceController = {}
DanceController.__index = DanceController

function DanceController.new(boatModel, config)
	local self = setmetatable({}, DanceController)

	self.boatModel = boatModel
	self.config = config or AnimationPlayer.Default

	self.animator = nil
	self.currentTrack = nil
	self.animationCache = {}

	self.currentGameplayLevel = nil

	self:FindAnimator()

	return self
end

function DanceController:FindAnimator()
	-- Utamakan Humanoid milik PlayerDummy supaya animasi dance tidak nyasar ke
	-- rig di folder Pendayung (yang juga punya Humanoid).
	local dummy = self.boatModel:FindFirstChild("PlayerDummy", true)
	local humanoid = dummy and dummy:FindFirstChildWhichIsA("Humanoid", true)

	if not humanoid then
		humanoid = self.boatModel:FindFirstChildWhichIsA("Humanoid", true)
	end

	if humanoid then
		self.animator = humanoid:FindFirstChildWhichIsA("Animator")

		if not self.animator then
			self.animator = Instance.new("Animator")
			self.animator.Parent = humanoid
		end

		return
	end

	local animationController = self.boatModel:FindFirstChildWhichIsA("AnimationController", true)

	if animationController then
		self.animator = animationController:FindFirstChildWhichIsA("Animator")

		if not self.animator then
			self.animator = Instance.new("Animator")
			self.animator.Parent = animationController
		end

		return
	end

	warn("[DanceController] Tidak ada Humanoid / AnimationController di:", self.boatModel.Name)
end

function DanceController:GetRandomFromList(list)
	if not list or #list <= 0 then
		return nil
	end

	return list[math.random(1, #list)]
end

function DanceController:GetAnimation(animationId)
	if not animationId then
		return nil
	end

	if self.animationCache[animationId] then
		return self.animationCache[animationId]
	end

	local animation = Instance.new("Animation")
	animation.AnimationId = animationId

	self.animationCache[animationId] = animation

	return animation
end

function DanceController:StopCurrent(fadeTime)
	if self.currentTrack then
		self.currentTrack:Stop(fadeTime or 0.15)
		self.currentTrack = nil
	end
end

function DanceController:Play(animationId, looped, fadeTime)
	if not self.animator then
		return nil
	end

	local animation = self:GetAnimation(animationId)

	if not animation then
		return nil
	end

	self:StopCurrent(fadeTime)

	local track = self.animator:LoadAnimation(animation)
	track.Looped = looped == true
	track.Priority = Enum.AnimationPriority.Action
	track:Play(fadeTime or 0.15)

	self.currentTrack = track

	return track
end

function DanceController:PlayStartDance()
	self.currentGameplayLevel = nil

	local animationId = self:GetRandomFromList(self.config.StartDances)
	self:Play(animationId, true, 0.2)
end

function DanceController:PlayFinishDance()
	self.currentGameplayLevel = nil

	local animationId = self:GetRandomFromList(self.config.FinishDances)
	self:Play(animationId, true, 0.15)
end

function DanceController:PlayFailDance()
	local animationId = self:GetRandomFromList(self.config.FailDances)
	self:Play(animationId, false, 0.08)
end

function DanceController:PlayGameplayDance(level, forceReplay)
	level = math.clamp(level or 1, 1, 3)

	if not forceReplay and self.currentGameplayLevel == level then
		return
	end

	self.currentGameplayLevel = level

	local animationList = self.config.GameplayDances[level]
	local animationId = self:GetRandomFromList(animationList)

	self:Play(animationId, true, 0.15)
end

function DanceController:ReplayCurrentGameplayDance()
	if not self.currentGameplayLevel then
		self:PlayGameplayDance(1, true)
		return
	end

	self:PlayGameplayDance(self.currentGameplayLevel, true)
end

function DanceController:Destroy()
	self:StopCurrent(0)

	for _, animation in pairs(self.animationCache) do
		animation:Destroy()
	end

	self.animationCache = {}
	self.animator = nil
	self.boatModel = nil
end

return DanceController
