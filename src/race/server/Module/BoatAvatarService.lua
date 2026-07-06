local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SkinConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkinConfig"))

local BoatAvatarService = {}

BoatAvatarService._spawnPool = nil
BoatAvatarService._spawnIndex = 0

local function getOrCreateFolder(parent, folderName)
	local folder = parent:FindFirstChild(folderName)
	if folder then
		return folder
	end
	folder = Instance.new("Folder")
	folder.Name = folderName
	folder.Parent = parent
	return folder
end

function BoatAvatarService:GetBoatsFolder()
	return getOrCreateFolder(Workspace, "Boats")
end

function BoatAvatarService:GetSpawnFolder()
	return Workspace:WaitForChild("RaceSpawnPoints")
end

function BoatAvatarService:GetBoatTemplatesFolder()
	return ServerStorage:WaitForChild("BoatSkins")
end

function BoatAvatarService:GetCharacterTemplatesFolder()
	return ServerStorage:WaitForChild("CharacterSkins")
end

function BoatAvatarService:GetSpawnParts()
	local spawnFolder = self:GetSpawnFolder()
	local parts = {}
	for _, child in ipairs(spawnFolder:GetChildren()) do
		if child:IsA("BasePart") then
			table.insert(parts, child)
		end
	end
	return parts
end

function BoatAvatarService:ResetSpawnPool()
	local parts = self:GetSpawnParts()
	for i = #parts, 2, -1 do
		local j = math.random(1, i)
		parts[i], parts[j] = parts[j], parts[i]
	end
	self._spawnPool = parts
	self._spawnIndex = 0
end

function BoatAvatarService:TakeSpawnPart()
	if not self._spawnPool then
		self:ResetSpawnPool()
	end
	if self._spawnIndex < #self._spawnPool then
		self._spawnIndex = self._spawnIndex + 1
		return self._spawnPool[self._spawnIndex]
	end
	local parts = self:GetSpawnParts()
	if #parts == 0 then
		warn("[BoatAvatarService] Tidak ada spawn point di RaceSpawnPoints")
		return nil
	end
	return parts[math.random(1, #parts)]
end

function BoatAvatarService:GetSpawnCFrameFromPart(spawnPart)
	if not spawnPart then
		return CFrame.new()
	end
	local look = spawnPart.CFrame.LookVector
	return CFrame.lookAt(spawnPart.Position, look.Unit)
end

function BoatAvatarService:GetBoatTemplate(boatSkinId)
	local skin = SkinConfig.GetBoatSkin(boatSkinId)
	local templatesFolder = self:GetBoatTemplatesFolder()
	local template = templatesFolder:FindFirstChild(skin.ModelName)
	if template then
		return template, skin
	end
	local defaultSkin = SkinConfig.GetBoatSkin(SkinConfig.DefaultBoatSkinId)
	local defaultTemplate = templatesFolder:WaitForChild(defaultSkin.ModelName)
	warn("[BoatAvatarService] Boat model tidak ditemukan:", skin.ModelName, "fallback ke", defaultSkin.ModelName)
	return defaultTemplate, defaultSkin
end

function BoatAvatarService:GetCharacterTemplate(characterSkinId)
	local skin = SkinConfig.GetCharacterSkin(characterSkinId)
	local templatesFolder = self:GetCharacterTemplatesFolder()
	local template = templatesFolder:FindFirstChild(skin.ModelName)
	if template then
		return template, skin
	end
	local defaultSkin = SkinConfig.GetCharacterSkin(SkinConfig.DefaultCharacterSkinId)
	local defaultTemplate = templatesFolder:WaitForChild(defaultSkin.ModelName)
	warn("[BoatAvatarService] Character model tidak ditemukan:", skin.ModelName, "fallback ke", defaultSkin.ModelName)
	return defaultTemplate, defaultSkin
end

function BoatAvatarService:SetupModelPhysics(model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.Massless = true
		end
	end
end

function BoatAvatarService:WeldDummyToBoat(boat, dummy)
	local avatarPoint = boat:FindFirstChild("PlayerAvatarPoint", true)
	if not avatarPoint then
		warn("[BoatAvatarService] PlayerAvatarPoint tidak ditemukan di boat:", boat.Name)
		return
	end

	local rootPart = dummy:FindFirstChild("HumanoidRootPart")
	if not rootPart then
		warn("[BoatAvatarService] HumanoidRootPart tidak ditemukan di dummy:", dummy.Name)
		return
	end

	rootPart.CFrame = avatarPoint.CFrame * CFrame.new(0, 3, 0)

	local oldWeld = rootPart:FindFirstChild("BoatDummyWeld")
	if oldWeld then
		oldWeld:Destroy()
	end

	local weld = Instance.new("WeldConstraint")
	weld.Name = "BoatDummyWeld"
	weld.Part0 = rootPart
	weld.Part1 = avatarPoint
	weld.Parent = rootPart
end

function BoatAvatarService:FreezeDummyHumanoid(dummy)
	local humanoid = dummy:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	humanoid.PlatformStand = true
	humanoid.EvaluateStateMachine = false
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	if not humanoid:FindFirstChildOfClass("Animator") then
		local animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
end

function BoatAvatarService:HidePlayerCharacter(character)
	if character:GetAttribute("HiddenForRace") then
		return
	end

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Transparency = 1
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		elseif descendant:IsA("Decal") then
			descendant.Transparency = 1
		end
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.PlatformStand = true
	end

	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if rootPart then
		rootPart.Anchored = true
	end

	character:SetAttribute("HiddenForRace", true)
end

function BoatAvatarService:PositionCharacterAtBoat(character, boat)
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	local avatarPoint = boat and boat:FindFirstChild("PlayerAvatarPoint", true)
	if not rootPart or not avatarPoint then
		return
	end
	rootPart.CFrame = avatarPoint.CFrame + Vector3.new(0, 3, 0)
end

function BoatAvatarService:ApplyRobloxAvatarByUserId(userId, dummy)
	if not userId or userId <= 0 then
		return
	end

	local humanoid = dummy:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		warn("[BoatAvatarService] Humanoid TIDAK DITEMUKAN di dummy:", dummy:GetFullName())
		return
	end

	local success, description = pcall(function()
		return Players:GetHumanoidDescriptionFromUserId(userId)
	end)

	if not success or not description then
		warn("[BoatAvatarService] GetHumanoidDescriptionFromUserId GAGAL untuk UserId", userId, ":", description)
		return
	end

	local applyOk, applyErr = pcall(function()
		humanoid:ApplyDescription(description)
	end)

	if not applyOk then
		warn("[BoatAvatarService] ApplyDescription GAGAL untuk UserId", userId, ":", applyErr)
		return
	end

	print("[BoatAvatarService] Avatar berhasil diapply ke", dummy:GetFullName(), "(UserId", userId, ")")
end

function BoatAvatarService:ApplyRobloxAvatar(player, dummy)
	if not player then
		warn("[BoatAvatarService] ApplyRobloxAvatar dipanggil tanpa player, dilewati")
		return
	end
	self:ApplyRobloxAvatarByUserId(player.UserId, dummy)
end

function BoatAvatarService:ReplaceDummyWithPlayerAvatar(boat, dummy, player)
	self:ApplyRobloxAvatar(player, dummy)
	self:FreezeDummyHumanoid(dummy)
	self:SetupModelPhysics(dummy)
	self:WeldDummyToBoat(boat, dummy)
	return dummy
end

function BoatAvatarService:ApplyCharacterSkin(boat, characterSkinId, player, botUserId)
	local ownerLabel
	if player then
		ownerLabel = player.Name
	elseif botUserId then
		ownerLabel = "bot(UserId=" .. tostring(botUserId) .. ")"
	else
		ownerLabel = "nil"
	end
	print("[BoatAvatarService] ApplyCharacterSkin | skin:", characterSkinId, "| owner:", ownerLabel)

	local skin = SkinConfig.CharacterSkins[characterSkinId]
	if not skin then
		warn("[BoatAvatarService] Character skin tidak ditemukan:", characterSkinId)
		return nil
	end

	local dummy = boat:FindFirstChild("PlayerDummy", true)
	if not dummy then
		warn("[BoatAvatarService] PlayerDummy tidak ditemukan pada boat:", boat.Name)
		return nil
	end

	if skin.UseRobloxAvatar then
		boat:SetAttribute("CharacterSkinId", skin.Id or "DefaultCharacter")
		boat:SetAttribute("CharacterIcon", skin.Icon)

		if player then
			print("[BoatAvatarService] Player boat: apply avatar untuk", player.Name)
			return self:ReplaceDummyWithPlayerAvatar(boat, dummy, player)
		end

		if botUserId then
			print("[BoatAvatarService] Bot boat: apply avatar UserId", botUserId)
			self:ApplyRobloxAvatarByUserId(botUserId, dummy)
		else
			print("[BoatAvatarService] Bot boat tanpa UserId, pakai dummy default:", boat.Name)
		end

		self:FreezeDummyHumanoid(dummy)
		self:SetupModelPhysics(dummy)
		self:WeldDummyToBoat(boat, dummy)
		return dummy
	end

	local dummyPivot = dummy:GetPivot()
	dummy:Destroy()

	local template = self:GetCharacterTemplate(characterSkinId)
	local newDummy = template:Clone()
	newDummy.Name = "PlayerDummy"
	newDummy.Parent = boat
	newDummy:PivotTo(dummyPivot)

	self:FreezeDummyHumanoid(newDummy)
	self:SetupModelPhysics(newDummy)
	self:WeldDummyToBoat(boat, newDummy)

	boat:SetAttribute("CharacterSkinId", skin.Id)
	boat:SetAttribute("CharacterIcon", skin.Icon)

	return newDummy
end

function BoatAvatarService:PreparePhysics(boat)
	for _, descendant in ipairs(boat:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
		elseif descendant:IsA("Humanoid") then
			descendant.PlatformStand = true
		end
	end

	local boatRoot = boat:FindFirstChild("BoatRoot")
	if not boatRoot then
		warn("[BoatAvatarService] BoatRoot tidak ditemukan di boat:", boat.Name)
		return
	end

	pcall(function()
		boatRoot:SetNetworkOwner(nil)
	end)
end

function BoatAvatarService:SpawnBoat(data)
	local boatTemplate, boatSkin = self:GetBoatTemplate(data.BoatSkinId)
	local boat = boatTemplate:Clone()

	boat.Name = data.Name
	boat.Parent = self:GetBoatsFolder()
	boat:PivotTo(data.SpawnCFrame)

	boat:SetAttribute("BoatSkinId", boatSkin.Id)
	boat:SetAttribute("BoatIcon", boatSkin.Icon)
	boat:SetAttribute("DisplayName", data.DisplayName or data.Name)

	if data.Owner then
		boat:SetAttribute("OwnerUserId", data.Owner.UserId)
		boat:SetAttribute("OwnerName", data.Owner.Name)
	end

	self:ApplyCharacterSkin(boat, data.CharacterSkinId, data.Owner, data.UserId)
	self:PreparePhysics(boat)

	return boat
end

function BoatAvatarService:SpawnPlayerBoat(player, loadout)
	loadout = loadout or {}
	local spawnPart = self:TakeSpawnPart()
	return self:SpawnBoat({
		Name = "PlayerBoat",
		DisplayName = player and player.DisplayName or "Player",
		BoatSkinId = loadout.BoatSkinId or SkinConfig.DefaultBoatSkinId,
		CharacterSkinId = loadout.CharacterSkinId or SkinConfig.DefaultCharacterSkinId,
		SpawnCFrame = self:GetSpawnCFrameFromPart(spawnPart),
		Owner = player,
	})
end

function BoatAvatarService:SpawnBotBoat(config)
	local spawnPart = self:TakeSpawnPart()
	return self:SpawnBoat({
		Name = config.Name,
		DisplayName = config.DisplayName or config.Name,
		BoatSkinId = config.BoatSkinId or SkinConfig.DefaultBoatSkinId,
		CharacterSkinId = config.CharacterSkinId or SkinConfig.DefaultCharacterSkinId,
		SpawnCFrame = self:GetSpawnCFrameFromPart(spawnPart),
		Owner = nil,
		UserId = config.UserId,
	})
end

function BoatAvatarService:ClearSpawnedBoats()
	local boatsFolder = self:GetBoatsFolder()
	for _, boat in ipairs(boatsFolder:GetChildren()) do
		boat:Destroy()
	end
	self:ResetSpawnPool()
end

return BoatAvatarService
