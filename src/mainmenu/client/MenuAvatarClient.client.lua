local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local MENU_FOLDER_NAME = "PlayerMenu"
local AVATAR_FOLDER_NAME = "MenuAvatars"
local AVATAR_SPAWN_NAME = "AvatarPoint"

local function removeOldAvatar(player)
	local menuFolder = Workspace:FindFirstChild(MENU_FOLDER_NAME)

	if not menuFolder then
		return
	end

	local avatarFolder = menuFolder:FindFirstChild(AVATAR_FOLDER_NAME)

	if not avatarFolder then
		return
	end

	local oldAvatar = avatarFolder:FindFirstChild("MenuAvatar_" .. player.UserId)

	if oldAvatar then
		oldAvatar:Destroy()
	end
end

local function prepareAvatarModel(model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		elseif descendant:IsA("Script") or descendant:IsA("LocalScript") then
			descendant:Destroy()
		end
	end

	local humanoidRootPart = model:FindFirstChild("HumanoidRootPart")

	if humanoidRootPart then
		humanoidRootPart.Anchored = true
	end
end

local function createMenuAvatar(player)
	local menuFolder = Workspace:WaitForChild(MENU_FOLDER_NAME, 15)

	if not menuFolder then
		warn("[MenuAvatarService] Workspace.PlayerMenu tidak ditemukan")
		return
	end

	local avatarFolder = menuFolder:FindFirstChild(AVATAR_FOLDER_NAME)

	if not avatarFolder then
		avatarFolder = Instance.new("Folder")
		avatarFolder.Name = AVATAR_FOLDER_NAME
		avatarFolder.Parent = menuFolder
	end

	removeOldAvatar(player)

	local success, avatarModel = pcall(function()
		return Players:CreateHumanoidModelFromUserId(player.UserId)
	end)

	if not success or not avatarModel then
		warn("[MenuAvatarService] Gagal membuat avatar:", player.Name, avatarModel)
		return
	end

	avatarModel.Name = "MenuAvatar_" .. player.UserId
	prepareAvatarModel(avatarModel)

	local avatarPoint = menuFolder:FindFirstChild(AVATAR_SPAWN_NAME, true)

	if avatarPoint and avatarPoint:IsA("BasePart") then
		avatarModel:PivotTo(avatarPoint.CFrame)
	else
		avatarModel:PivotTo(CFrame.new(0, 5, 0))
		warn("[MenuAvatarService] AvatarPoint tidak ditemukan di Workspace.PlayerMenu")
	end

	avatarModel.Parent = avatarFolder
end

Players.PlayerAdded:Connect(function(player)
	task.defer(function()
		createMenuAvatar(player)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	removeOldAvatar(player)
end)
