local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local GROUP = "SettingsSystem"

local SettingsService = {}

SettingsService._initialized = false

function SettingsService:Init()
	if self._initialized then
		return
	end

	self._initialized = true

	local GetSettingsRemote = Remotes.GetFunction(GROUP, "GetSettings")
	local SetMusicEnabledRemote = Remotes.GetFunction(GROUP, "SetMusicEnabled")
	local SetSfxEnabledRemote = Remotes.GetFunction(GROUP, "SetSfxEnabled")

	GetSettingsRemote.OnServerInvoke = function(player)
		return self:GetSettings(player)
	end

	SetMusicEnabledRemote.OnServerInvoke = function(player, requestData)
		return self:SetMusicEnabled(player, requestData)
	end

	SetSfxEnabledRemote.OnServerInvoke = function(player, requestData)
		return self:SetSfxEnabled(player, requestData)
	end
end

function SettingsService:GetSettings(player)
	local settings = PlayerDataService:GetSettings(player)

	if not settings then
		return {
			Success = false,
			MusicEnabled = true,
			SfxEnabled = true,
		}
	end

	return {
		Success = true,
		MusicEnabled = settings.MusicEnabled,
		SfxEnabled = settings.SfxEnabled,
	}
end

function SettingsService:SetMusicEnabled(player, requestData)
	local enabled = requestData and requestData.Enabled == true
	local success = PlayerDataService:SetMusicEnabled(player, enabled)

	return {
		Success = success,
		Settings = self:GetSettings(player),
	}
end

function SettingsService:SetSfxEnabled(player, requestData)
	local enabled = requestData and requestData.Enabled == true
	local success = PlayerDataService:SetSfxEnabled(player, enabled)

	return {
		Success = success,
		Settings = self:GetSettings(player),
	}
end

return SettingsService
