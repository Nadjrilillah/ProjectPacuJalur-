local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))
local SkinConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkinConfig"))

local DevToolsService = {}

DevToolsService._initialized = false

local function listBoatSkinIds()
	local ids = {}

	for skinId in pairs(SkinConfig.BoatSkins) do
		table.insert(ids, skinId)
	end

	table.sort(ids)
	return ids
end

local function handleGiveBoatCommand(player, skinId)
	task.spawn(function()
		PlayerDataService:WaitForData(player)

		local success, message = PlayerDataService:ForceGiveBoatSkin(player, skinId)

		if success then
			print(("[DevTools] %s sekarang pakai boat '%s' (%s)"):format(player.Name, skinId, message))
		else
			warn(("[DevTools] Gagal memberi boat '%s' ke %s: %s"):format(skinId, player.Name, message))
			print("[DevTools] SkinId yang tersedia:", table.concat(listBoatSkinIds(), ", "))
		end
	end)
end

function DevToolsService:Init()
	if self._initialized then
		return
	end

	if not RunService:IsStudio() then
		return
	end

	self._initialized = true

	Players.PlayerAdded:Connect(function(player)
		player.Chatted:Connect(function(message)
			local skinId = message:match("^/giveboat%s+(%S+)$")

			if not skinId then
				return
			end

			handleGiveBoatCommand(player, skinId)
		end)
	end)

	print("[DevTools] Aktif (Studio only). Ketik /giveboat <SkinId> di chat, contoh SkinId:", table.concat(listBoatSkinIds(), ", "))
end

return DevToolsService
