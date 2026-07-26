local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileService = require(game.ServerScriptService.ServerPackages.profileservice)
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
			},
			Equipped = "DefaultBoat",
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

return PlayerDataService
