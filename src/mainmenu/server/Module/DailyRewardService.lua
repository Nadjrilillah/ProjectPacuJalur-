local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local GROUP = "DailySystem"

local DailyRewardService = {}

DailyRewardService._initialized = false

function DailyRewardService:Init()
	if self._initialized then
		return
	end

	self._initialized = true

	local GetDailyRewardRemote = Remotes.GetFunction(GROUP, "GetDailyReward")
	local ClaimDailyRewardRemote = Remotes.GetFunction(GROUP, "ClaimDailyReward")

	GetDailyRewardRemote.OnServerInvoke = function(player, requestData)
		return self:GetDailyReward(player, requestData)
	end

	ClaimDailyRewardRemote.OnServerInvoke = function(player, requestData)
		return self:ClaimDailyReward(player, requestData)
	end
end

function DailyRewardService:BuildStatePayload(player)
	local state = PlayerDataService:GetDailyRewardState(player)

	if not state then
		return {
			Success = false,
			Error = "DATA_NOT_READY",
			Message = "Data player belum selesai dimuat.",

			Streak = 0,
			ClaimedToday = false,
			NextStreakDay = 1,
			Cycle = {},
		}
	end

	return {
		Success = true,
		Message = "Daily reward berhasil dimuat.",

		Streak = state.Streak,
		ClaimedToday = state.ClaimedToday,
		NextStreakDay = state.NextStreakDay,
		Cycle = state.Cycle,
	}
end

function DailyRewardService:GetDailyReward(player, requestData)
	return self:BuildStatePayload(player)
end

function DailyRewardService:ClaimDailyReward(player, requestData)
	if not PlayerDataService:GetData(player) then
		return {
			Success = false,
			Message = "Data player belum selesai dimuat.",
			State = self:BuildStatePayload(player),
		}
	end

	local success, message = PlayerDataService:ClaimDailyReward(player)

	return {
		Success = success,
		Message = message,
		State = self:BuildStatePayload(player),
	}
end

return DailyRewardService
