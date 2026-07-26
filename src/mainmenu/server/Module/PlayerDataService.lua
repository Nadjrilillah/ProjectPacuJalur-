local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileService = require(game.ServerScriptService.Server.ServerPackages.profileservice)
local SkinConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkinConfig"))
local DailyQuestConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DailyQuestConfig"))
local DailyRewardConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DailyRewardConfig"))

local PROFILE_TEMPLATE = {
	Coins = 0,
	XP = 0,

	Skins = {
		Boat = {
			Owned = {
				DefaultBoat = true,
				LancangKuning = true,
			},
			Equipped = "LancangKuning",
		},

		Dancer = {
			Owned = {
				DefaultCharacter = true,
			},
			Equipped = "DefaultCharacter",
		},
	},

	Settings = {
		MusicVolume = 1,
		SfxVolume = 1,
	},

	DailyQuest = {
		Date = "",
		QuestIds = {},
		Progress = {},
		Claimed = {},
	},

	DailyReward = {
		LastClaimDate = "",
		Streak = 0,
	},
}

local DATASTORE_NAME = "PacuJalur_PlayerData"
local LOAD_TIMEOUT_SECONDS = 20

local PlayerDataService = {}

PlayerDataService.Profiles = {}
PlayerDataService.IsInitialized = false

local profileStore = ProfileService.GetProfileStore(DATASTORE_NAME, PROFILE_TEMPLATE)

local function getProfileKey(player)
	return "Player_" .. player.UserId
end

local function tableEnsure(parent, key)
	if type(parent[key]) ~= "table" then
		parent[key] = {}
	end

	return parent[key]
end

local function normalizeData(data)
	if type(data) ~= "table" then
		return nil
	end

	data.Coins = tonumber(data.Coins) or PROFILE_TEMPLATE.Coins
	data.XP = tonumber(data.XP) or 0
	data.Settings = type(data.Settings) == "table" and data.Settings or table.clone(PROFILE_TEMPLATE.Settings)
	data.Settings.MusicVolume = tonumber(data.Settings.MusicVolume) or PROFILE_TEMPLATE.Settings.MusicVolume
	data.Settings.SfxVolume = tonumber(data.Settings.SfxVolume) or PROFILE_TEMPLATE.Settings.SfxVolume

	local skins = tableEnsure(data, "Skins")
	local boat = tableEnsure(skins, "Boat")
	local dancer = tableEnsure(skins, "Dancer")

	boat.Owned = type(boat.Owned) == "table" and boat.Owned or {}
	dancer.Owned = type(dancer.Owned) == "table" and dancer.Owned or {}

	if type(data.OwnedBoatSkins) == "table" then
		for skinId, owned in pairs(data.OwnedBoatSkins) do
			if owned == true then
				boat.Owned[skinId] = true
			end
		end
	end

	if type(data.OwnedCharacterSkins) == "table" then
		for skinId, owned in pairs(data.OwnedCharacterSkins) do
			if owned == true then
				dancer.Owned[skinId] = true
			end
		end
	end

	boat.Owned[SkinConfig.DefaultBoatSkinId] = true
	dancer.Owned[SkinConfig.DefaultCharacterSkinId] = true

	boat.Equipped = data.EquippedBoatSkin or boat.Equipped or SkinConfig.DefaultBoatSkinId
	dancer.Equipped = data.EquippedCharacterSkin or dancer.Equipped or SkinConfig.DefaultCharacterSkinId

	if not boat.Owned[boat.Equipped] or not SkinConfig.BoatSkins[boat.Equipped] then
		boat.Equipped = SkinConfig.DefaultBoatSkinId
	end

	if not dancer.Owned[dancer.Equipped] or not SkinConfig.CharacterSkins[dancer.Equipped] then
		dancer.Equipped = SkinConfig.DefaultCharacterSkinId
	end

	data.OwnedBoatSkins = boat.Owned
	data.OwnedCharacterSkins = dancer.Owned
	data.EquippedBoatSkin = boat.Equipped
	data.EquippedCharacterSkin = dancer.Equipped

	local dailyQuest = tableEnsure(data, "DailyQuest")
	dailyQuest.Date = type(dailyQuest.Date) == "string" and dailyQuest.Date or ""
	dailyQuest.QuestIds = type(dailyQuest.QuestIds) == "table" and dailyQuest.QuestIds or {}
	dailyQuest.Progress = type(dailyQuest.Progress) == "table" and dailyQuest.Progress or {}
	dailyQuest.Claimed = type(dailyQuest.Claimed) == "table" and dailyQuest.Claimed or {}
	data.DailyQuest = dailyQuest

	local dailyReward = tableEnsure(data, "DailyReward")
	dailyReward.LastClaimDate = type(dailyReward.LastClaimDate) == "string" and dailyReward.LastClaimDate or ""
	dailyReward.Streak = tonumber(dailyReward.Streak) or 0
	data.DailyReward = dailyReward

	return data
end

function PlayerDataService:Init()
	if self.IsInitialized then
		return
	end

	self.IsInitialized = true

	Players.PlayerAdded:Connect(function(player)
		task.spawn(function()
			self:LoadProfile(player)
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		self:ReleaseProfile(player)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(function()
			self:LoadProfile(player)
		end)
	end
end

function PlayerDataService:LoadProfile(player)
	if self.Profiles[player] then
		return self.Profiles[player]
	end

	player:SetAttribute("DataLoaded", false)

	local profile = profileStore:LoadProfileAsync(getProfileKey(player), "ForceLoad")

	if not profile then
		if player.Parent == Players then
			player:Kick("Data gagal dimuat. Silakan masuk lagi.")
		end
		return nil
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()
	normalizeData(profile.Data)

	profile:ListenToRelease(function()
		self.Profiles[player] = nil
		player:SetAttribute("DataLoaded", false)

		if player.Parent == Players then
			player:Kick("Data kamu sedang dibuka di server lain. Silakan masuk lagi.")
		end
	end)

	if player.Parent ~= Players then
		profile:Release()
		return nil
	end

	self.Profiles[player] = profile
	player:SetAttribute("DataLoaded", true)

	return profile
end

function PlayerDataService:ReleaseProfile(player)
	local profile = self.Profiles[player]

	if profile then
		profile:Release()
	end

	self.Profiles[player] = nil
end

function PlayerDataService:GetProfile(player)
	return self.Profiles[player]
end

function PlayerDataService:GetData(player)
	local profile = self:GetProfile(player)

	if not profile then
		return nil
	end

	return normalizeData(profile.Data)
end

function PlayerDataService:IsDataLoaded(player)
	return self.Profiles[player] ~= nil
end

function PlayerDataService:WaitForData(player, timeout)
	timeout = timeout or LOAD_TIMEOUT_SECONDS
	local startedAt = os.clock()

	while player.Parent == Players do
		local profile = self:GetProfile(player)

		if profile then
			return profile
		end

		if os.clock() - startedAt >= timeout then
			return nil
		end

		task.wait(0.1)
	end

	return nil
end

function PlayerDataService:AddCoins(player, amount)
	local data = self:GetData(player)
	amount = tonumber(amount) or 0

	if not data or amount <= 0 then
		return false
	end

	data.Coins += amount
	self:IncrementQuestProgress(player, "EarnCoins", amount)
	return true
end

function PlayerDataService:AddXP(player, amount)
	local data = self:GetData(player)
	amount = tonumber(amount) or 0

	if not data or amount <= 0 then
		return false
	end

	data.XP += amount
	self:IncrementQuestProgress(player, "EarnXP", amount)
	return true
end

function PlayerDataService:GetSettings(player)
	local data = self:GetData(player)

	if not data then
		return nil
	end

	return {
		MusicEnabled = data.Settings.MusicVolume > 0,
		SfxEnabled = data.Settings.SfxVolume > 0,
	}
end

function PlayerDataService:SetMusicEnabled(player, enabled)
	local data = self:GetData(player)

	if not data then
		return false
	end

	data.Settings.MusicVolume = enabled and 1 or 0
	return true
end

function PlayerDataService:SetSfxEnabled(player, enabled)
	local data = self:GetData(player)

	if not data then
		return false
	end

	data.Settings.SfxVolume = enabled and 1 or 0
	return true
end

function PlayerDataService:SpendCoins(player, amount)
	local data = self:GetData(player)
	amount = tonumber(amount) or 0

	if not data then
		return false
	end

	if amount <= 0 then
		return true
	end

	if data.Coins < amount then
		return false
	end

	data.Coins -= amount
	return true
end

function PlayerDataService:BuyBoatSkin(player, skinId)
	local data = self:GetData(player)
	local skin = SkinConfig.GetBoatSkin(skinId)

	if not data or not skin or not SkinConfig.BoatSkins[skinId] then
		return false, "Skin boat tidak ditemukan."
	end

	if data.Skins.Boat.Owned[skinId] then
		return true, "Skin sudah dimiliki."
	end

	if skin.NotForSale then
		return false, "Kapal ini tidak bisa dibeli, hanya didapat dari hadiah login harian."
	end

	local price = tonumber(skin.Price) or 0

	if not self:SpendCoins(player, price) then
		return false, "Coin tidak cukup."
	end

	data.Skins.Boat.Owned[skinId] = true
	data.OwnedBoatSkins = data.Skins.Boat.Owned
	self:IncrementQuestProgress(player, "BuySkin", 1)
	return true, "Skin boat berhasil dibeli."
end

function PlayerDataService:EquipBoatSkin(player, skinId)
	local data = self:GetData(player)

	if not data or not SkinConfig.BoatSkins[skinId] then
		return false, "Skin boat tidak ditemukan."
	end

	if not data.Skins.Boat.Owned[skinId] then
		return false, "Skin boat belum dimiliki."
	end

	local changed = data.Skins.Boat.Equipped ~= skinId

	data.Skins.Boat.Equipped = skinId
	data.EquippedBoatSkin = skinId

	if changed then
		self:IncrementQuestProgress(player, "EquipSkin", 1)
	end

	return true, "Skin boat digunakan."
end

function PlayerDataService:BuyCharacterSkin(player, skinId)
	local data = self:GetData(player)
	local skin = SkinConfig.GetCharacterSkin(skinId)

	if not data or not skin or not SkinConfig.CharacterSkins[skinId] then
		return false, "Skin karakter tidak ditemukan."
	end

	if data.Skins.Dancer.Owned[skinId] then
		return true, "Skin sudah dimiliki."
	end

	local price = tonumber(skin.Price) or 0

	if not self:SpendCoins(player, price) then
		return false, "Coin tidak cukup."
	end

	data.Skins.Dancer.Owned[skinId] = true
	data.OwnedCharacterSkins = data.Skins.Dancer.Owned
	self:IncrementQuestProgress(player, "BuySkin", 1)
	return true, "Skin karakter berhasil dibeli."
end

function PlayerDataService:EquipCharacterSkin(player, skinId)
	local data = self:GetData(player)

	if not data or not SkinConfig.CharacterSkins[skinId] then
		return false, "Skin karakter tidak ditemukan."
	end

	if not data.Skins.Dancer.Owned[skinId] then
		return false, "Skin karakter belum dimiliki."
	end

	local changed = data.Skins.Dancer.Equipped ~= skinId

	data.Skins.Dancer.Equipped = skinId
	data.EquippedCharacterSkin = skinId

	if changed then
		self:IncrementQuestProgress(player, "EquipSkin", 1)
	end

	return true, "Skin karakter digunakan."
end

function PlayerDataService:SetEquippedBoatSkin(player, skinId)
	local success = self:EquipBoatSkin(player, skinId)
	return success
end

function PlayerDataService:SetEquippedCharacterSkin(player, skinId)
	local success = self:EquipCharacterSkin(player, skinId)
	return success
end


function PlayerDataService:EnsureDailyQuestFresh(player)
	local data = self:GetData(player)

	if not data then
		return nil
	end

	local dailyQuest = data.DailyQuest
	local todayKey = DailyQuestConfig.GetTodayKey()

	if dailyQuest.Date ~= todayKey then
		dailyQuest.Date = todayKey
		dailyQuest.QuestIds = DailyQuestConfig.PickQuestsForPlayer(todayKey, player.UserId)
		dailyQuest.Progress = {}
		dailyQuest.Claimed = {}
	end

	return dailyQuest
end

function PlayerDataService:GetDailyQuestState(player)
	local dailyQuest = self:EnsureDailyQuestFresh(player)

	if not dailyQuest then
		return nil
	end

	local quests = {}

	for _, questId in ipairs(dailyQuest.QuestIds) do
		local def = DailyQuestConfig.GetQuestById(questId)

		if def then
			table.insert(quests, {
				Id = def.Id,
				Type = def.Type,
				Target = def.Target,
				Icon = def.Icon,
				Title = def.Title,
				Description = def.Description,
				RewardCoins = def.RewardCoins,
				RewardXP = def.RewardXP,
				Progress = math.min(dailyQuest.Progress[def.Id] or 0, def.Target),
				Claimed = dailyQuest.Claimed[def.Id] == true,
			})
		end
	end

	return {
		Date = dailyQuest.Date,
		Quests = quests,
	}
end

function PlayerDataService:IncrementQuestProgress(player, questType, amount)
	amount = tonumber(amount) or 0

	if amount <= 0 then
		return
	end

	local dailyQuest = self:EnsureDailyQuestFresh(player)

	if not dailyQuest then
		return
	end

	for _, questId in ipairs(dailyQuest.QuestIds) do
		local def = DailyQuestConfig.GetQuestById(questId)

		if def and def.Type == questType and not dailyQuest.Claimed[questId] then
			local current = dailyQuest.Progress[questId] or 0
			dailyQuest.Progress[questId] = math.min(def.Target, current + amount)
		end
	end
end

function PlayerDataService:ClaimQuestReward(player, questId)
	local dailyQuest = self:EnsureDailyQuestFresh(player)

	if not dailyQuest then
		return false, "Data player belum siap."
	end

	local isActiveToday = false

	for _, id in ipairs(dailyQuest.QuestIds) do
		if id == questId then
			isActiveToday = true
			break
		end
	end

	if not isActiveToday then
		return false, "Quest ini tidak aktif hari ini."
	end

	if dailyQuest.Claimed[questId] then
		return false, "Reward quest ini sudah diklaim."
	end

	local def = DailyQuestConfig.GetQuestById(questId)

	if not def then
		return false, "Quest tidak valid."
	end

	local progress = dailyQuest.Progress[questId] or 0

	if progress < def.Target then
		return false, "Progress quest belum selesai."
	end

	dailyQuest.Claimed[questId] = true

	self:AddCoins(player, def.RewardCoins or 0)
	self:AddXP(player, def.RewardXP or 0)

	return true, "Reward quest berhasil diklaim!"
end


function PlayerDataService:EnsureDailyRewardFresh(player)
	local data = self:GetData(player)

	if not data then
		return nil
	end

	local dailyReward = data.DailyReward
	local todayKey = DailyRewardConfig.GetTodayKey()

	if dailyReward.LastClaimDate ~= "" and dailyReward.LastClaimDate ~= todayKey then
		local gap = DailyRewardConfig.DaysBetween(dailyReward.LastClaimDate, todayKey)

		if gap > 1 then
			dailyReward.Streak = 0
		end
	end

	return dailyReward
end

function PlayerDataService:GetDailyRewardState(player)
	local dailyReward = self:EnsureDailyRewardFresh(player)

	if not dailyReward then
		return nil
	end

	local todayKey = DailyRewardConfig.GetTodayKey()
	local claimedToday = dailyReward.LastClaimDate == todayKey
	local nextStreakDay = claimedToday and dailyReward.Streak or (dailyReward.Streak + 1)

	local cycle = {}

	for _, entry in ipairs(DailyRewardConfig.Cycle) do
		local boatSkin = entry.BoatSkinId and SkinConfig.BoatSkins[entry.BoatSkinId]

		table.insert(cycle, {
			Day = entry.Day,
			Coins = entry.Coins,
			XP = entry.XP,
			Icon = entry.Icon,
			BoatSkinId = entry.BoatSkinId,
			BoatSkinName = boatSkin and boatSkin.DisplayName or nil,
			BoatSkinIcon = boatSkin and boatSkin.Icon or nil,
		})
	end

	return {
		Streak = dailyReward.Streak,
		ClaimedToday = claimedToday,
		NextStreakDay = nextStreakDay,
		Cycle = cycle,
	}
end

function PlayerDataService:ClaimDailyReward(player)
	local dailyReward = self:EnsureDailyRewardFresh(player)

	if not dailyReward then
		return false, "Data player belum siap."
	end

	local todayKey = DailyRewardConfig.GetTodayKey()

	if dailyReward.LastClaimDate == todayKey then
		return false, "Reward harian sudah diklaim hari ini."
	end

	dailyReward.Streak += 1
	dailyReward.LastClaimDate = todayKey

	local reward = DailyRewardConfig.GetRewardForStreak(dailyReward.Streak)

	self:AddCoins(player, reward.Coins)
	self:AddXP(player, reward.XP)

	if reward.BoatSkinId and SkinConfig.BoatSkins[reward.BoatSkinId] then
		local data = self:GetData(player)
		data.Skins.Boat.Owned[reward.BoatSkinId] = true
		data.OwnedBoatSkins = data.Skins.Boat.Owned

		return true, ("Reward hari ke-%d diklaim! Kamu mendapatkan kapal %s!"):format(
			reward.Day,
			SkinConfig.BoatSkins[reward.BoatSkinId].DisplayName
		)
	end

	return true, ("Reward hari ke-%d diklaim!"):format(reward.Day)
end

return PlayerDataService
