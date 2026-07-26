local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WAIT_TIMEOUT = 15

local Remotes = {}

local function getOrCreateFolder(parent, name)
	local folder = parent:FindFirstChild(name)
	if folder then
		return folder
	end

	if RunService:IsServer() then
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = parent
		return folder
	end

	return parent:WaitForChild(name, WAIT_TIMEOUT)
end

local remotesRoot = getOrCreateFolder(ReplicatedStorage, "Remotes")

local function getOrCreate(className, group, name)
	if not remotesRoot then
		error(("[Remotes] Folder 'Remotes' tidak ditemukan di ReplicatedStorage (grup '%s')"):format(group))
	end

	local groupFolder = getOrCreateFolder(remotesRoot, group)

	if not groupFolder then
		error(("[Remotes] Grup '%s' tidak ditemukan/timeout menunggu server membuatnya"):format(group))
	end

	local remote = groupFolder:FindFirstChild(name)
	if remote then
		return remote
	end

	if RunService:IsServer() then
		remote = Instance.new(className)
		remote.Name = name
		remote.Parent = groupFolder
		return remote
	end

	remote = groupFolder:WaitForChild(name, WAIT_TIMEOUT)

	if not remote then
		warn(("[Remotes] '%s/%s' tidak muncul setelah %ds - server belum membuatnya?"):format(group, name, WAIT_TIMEOUT))
	end

	return remote
end

function Remotes.GetEvent(group, name)
	return getOrCreate("RemoteEvent", group, name)
end

function Remotes.GetFunction(group, name)
	return getOrCreate("RemoteFunction", group, name)
end

return Remotes
