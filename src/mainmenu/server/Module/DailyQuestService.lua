local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local GROUP = "DailySystem"

local DailyQuestService = {}

DailyQuestService._initialized = false

function DailyQuestService:Init()
	if self._initialized then
		return
	end

	self._initialized = true

	local GetDailyQuestsRemote = Remotes.GetFunction(GROUP, "GetDailyQuests")
	local ClaimQuestRewardRemote = Remotes.GetFunction(GROUP, "ClaimQuestReward")

	GetDailyQuestsRemote.OnServerInvoke = function(player, requestData)
		return self:GetDailyQuests(player, requestData)
	end

	ClaimQuestRewardRemote.OnServerInvoke = function(player, requestData)
		return self:ClaimQuestReward(player, requestData)
	end
end

function DailyQuestService:BuildStatePayload(player)
	local state = PlayerDataService:GetDailyQuestState(player)

	if not state then
		return {
			Success = false,
			Error = "DATA_NOT_READY",
			Message = "Data player belum selesai dimuat.",
			Date = "",
			Quests = {},
		}
	end

	return {
		Success = true,
		Message = "Daily quest berhasil dimuat.",
		Date = state.Date,
		Quests = state.Quests,
	}
end

function DailyQuestService:GetDailyQuests(player, requestData)
	return self:BuildStatePayload(player)
end

function DailyQuestService:ClaimQuestReward(player, requestData)
	if type(requestData) ~= "table" then
		return {
			Success = false,
			Message = "Data tidak valid.",
			State = self:BuildStatePayload(player),
		}
	end

	if not PlayerDataService:GetData(player) then
		return {
			Success = false,
			Message = "Data player belum selesai dimuat.",
			State = self:BuildStatePayload(player),
		}
	end

	local questId = requestData.QuestId

	if type(questId) ~= "string" or questId == "" then
		return {
			Success = false,
			Message = "QuestId tidak valid.",
			State = self:BuildStatePayload(player),
		}
	end

	local success, message = PlayerDataService:ClaimQuestReward(player, questId)

	return {
		Success = success,
		Message = message,
		State = self:BuildStatePayload(player),
	}
end

return DailyQuestService
