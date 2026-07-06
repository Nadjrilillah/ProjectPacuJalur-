local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoatAvatarService = require(script.Parent.BoatAvatarService)
local PlayerDataService = require(game.ServerScriptService.Server.Module.PlayerDataService)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Classes = Shared:WaitForChild("Classes")
local Config = Shared:WaitForChild("Config")

local AnimationPlayer = require(Classes:WaitForChild("AnimationPlayer"))
local Net = require(Shared:WaitForChild("Net"))
local DanceController = require(Config:WaitForChild("DanceController"))
local RaceManager = require(Config:WaitForChild("RaceManager"))
local SkinConfig = require(Config:WaitForChild("SkinConfig"))

local raceFolder = workspace:WaitForChild("Race")

local RaceService = {}

RaceService.race = nil
RaceService.networker = nil

RaceService.playerDance = nil
RaceService.botDances = {}

RaceService.playerCurrentHits = 0
RaceService.hasStartedCountdown = false
RaceService.hasPlayedIntro = false

RaceService.introCutsceneTimeout = 8

RaceService.loadingReadyPlayers = {}
RaceService.loadingReadyMaxWait = 40

RaceService.progressUpdateInterval = 0.1
RaceService.isProgressLoopRunning = false

RaceService.activePlayer = nil
RaceService.racerMeta = {}

function RaceService:HookHidePlayerCharacters()
	local function processCharacter(character)
		BoatAvatarService:HidePlayerCharacter(character)

		local boatsFolder = workspace:FindFirstChild("Boats")
		local boat = boatsFolder and boatsFolder:FindFirstChild("PlayerBoat")

		if boat then
			BoatAvatarService:PositionCharacterAtBoat(character, boat)
		end
	end

	local function attachPlayer(player)
		player.CharacterAdded:Connect(processCharacter)

		if player.Character then
			processCharacter(player.Character)
		end
	end

	Players.PlayerAdded:Connect(attachPlayer)

	for _, player in ipairs(Players:GetPlayers()) do
		attachPlayer(player)
	end
end

function RaceService:PositionExistingCharactersAtBoat()
	local boatsFolder = workspace:FindFirstChild("Boats")
	local boat = boatsFolder and boatsFolder:FindFirstChild("PlayerBoat")

	if not boat then
		return
	end

	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			BoatAvatarService:PositionCharacterAtBoat(player.Character, boat)
		end
	end
end

function RaceService:Init()
	if self.race then
		return
	end

	self.race = RaceManager.new()

	self.playerCurrentHits = 0
	self.hasStartedCountdown = false
	self.hasPlayedIntro = false
	self.isProgressLoopRunning = false
	self.racerMeta = {}
	self.botDances = {}
	self.loadingReadyPlayers = {}

	self.networker = Net.channel("BoatRace"):GetServer(self, {
		"QTE",
		"ClientCutsceneFinished",
		"ClientLoadingReady",
	})

	Players.PlayerRemoving:Connect(function(player)
		self.loadingReadyPlayers[player] = nil
	end)

	self:HookHidePlayerCharacters()
	self:BindRaceEvents()
	self:BootstrapRace()
end
function RaceService:BootstrapRace()
	task.spawn(function()
		local startTime = os.clock()

		while #Players:GetPlayers() <= 0 do
			if os.clock() - startTime >= 10 then
				warn("[RaceService] Tidak ada player setelah 10 detik, tetap lanjut spawn boat default")
				break
			end

			task.wait(0.25)
		end

		self:SetupRace()
		self:PositionExistingCharactersAtBoat()

		self:WaitForLoadingScreensClosed()

		if not self.networker then
			return
		end

		if self.hasPlayedIntro then
			return
		end

		self.hasPlayedIntro = true
		self.networker:fireAll("PlayIntroCutscene", {})

		task.delay(self.introCutsceneTimeout, function()
			self:StartCountdownOnce()
		end)
	end)
end

function RaceService:WaitForLoadingScreensClosed()
	local players = Players:GetPlayers()

	if #players <= 0 then
		return
	end

	local startTime = os.clock()

	while os.clock() - startTime < self.loadingReadyMaxWait do
		local allReady = true

		for _, player in ipairs(Players:GetPlayers()) do
			if not self.loadingReadyPlayers[player] then
				allReady = false
				break
			end
		end

		if allReady then
			print(
				string.format(
					"[RaceService] Semua loading screen sudah konfirmasi selesai (%.1fs), lanjut cutscene",
					os.clock() - startTime
				)
			)
			return
		end

		task.wait(0.1)
	end

	warn(
		string.format(
			"[RaceService] Belum semua loading screen konfirmasi selesai setelah %ds, tetap lanjut mulai cutscene",
			self.loadingReadyMaxWait
		)
	)
end

function RaceService:ClientLoadingReady(player, data)
	if player then
		print(("[RaceService] ClientLoadingReady diterima dari %s"):format(player.Name))
		self.loadingReadyPlayers[player] = true
	end
end

function RaceService:GetRacePlayer()
	local players = Players:GetPlayers()

	if self.activePlayer and self.activePlayer.Parent then
		return self.activePlayer
	end

	if #players <= 0 then
		return nil
	end

	self.activePlayer = players[1]

	return self.activePlayer
end

function RaceService:GetPlayerLoadout(player)
	if not player then
		return {
			BoatSkinId = SkinConfig.DefaultBoatSkinId,
			CharacterSkinId = SkinConfig.DefaultCharacterSkinId,
		}
	end

	local data = PlayerDataService:GetData(player)

	if not data then
		return {
			BoatSkinId = SkinConfig.DefaultBoatSkinId,
			CharacterSkinId = SkinConfig.DefaultCharacterSkinId,
		}
	end

	return {
		BoatSkinId = data.EquippedBoatSkin or SkinConfig.DefaultBoatSkinId,
		CharacterSkinId = data.EquippedCharacterSkin or SkinConfig.DefaultCharacterSkinId,
	}
end

function RaceService:StartCountdownOnce()
	if self.hasStartedCountdown then
		return
	end

	if not self.race then
		return
	end

	self.hasStartedCountdown = true
	self:StartCountdown()
end

function RaceService:SetupRace()
	local race = self.race

	if not race then
		return
	end

	BoatAvatarService:ClearSpawnedBoats()

	local player = self:GetRacePlayer()
	local loadout = self:GetPlayerLoadout(player)

	local playerBoat = BoatAvatarService:SpawnPlayerBoat(player, loadout)
	local finishLine = raceFolder:WaitForChild("FinishLine")

	self.playerDance = DanceController.new(playerBoat, AnimationPlayer.Default)
	self.playerDance:PlayGameplayDance(1, true)

	local pivot = playerBoat:GetPivot()
	local raceDirection = pivot.LookVector.Unit
	local raceRotation = pivot.Rotation

	race:SetFinishLine(finishLine, {

		MaxRaceTime = nil,
	})

	race:SetPlayerBoat(playerBoat, {
		BaseSpeed = 25,
		MinSpeed = 0,
		MaxSpeed = 90,
		BonusDecay = 5,

		MoveDirection = raceDirection,
		BaseRotation = raceRotation,

		SwayEnabled = true,
		RollAmount = 0.35,
		PitchAmount = 0.15,
		VerticalBobAmount = 0.006,

		RollSpeed = 2.2,
		PitchSpeed = 3.2,
		VerticalBobSpeed = 3,

		SpeedlineStartSpeed = 70,
		SpeedlineStopSpeed = 55,
	})

	self.racerMeta.Player = {
		DisplayName = player and player.DisplayName or "Player",
		UserId = player and player.UserId or nil,
		BoatSkinId = loadout.BoatSkinId,
		CharacterSkinId = loadout.CharacterSkinId,
		BoatIcon = SkinConfig.GetBoatSkin(loadout.BoatSkinId).Icon,
		CharacterIcon = SkinConfig.GetCharacterSkin(loadout.CharacterSkinId).Icon,
	}

	for index, botConfig in ipairs(SkinConfig.RaceBots) do
		local botModel = BoatAvatarService:SpawnBotBoat(botConfig)

		local raceBotConfig = table.clone(botConfig)
		raceBotConfig.MoveDirection = raceDirection
		raceBotConfig.BaseRotation = raceRotation
		raceBotConfig.SwayEnabled = true
		raceBotConfig.RollAmount = 0.25
		raceBotConfig.PitchAmount = 0.12
		raceBotConfig.VerticalBobAmount = 0.005

		race:AddBot(botModel, raceBotConfig)

		local racerId = "Bot_" .. index

		self.botDances[racerId] = DanceController.new(botModel, AnimationPlayer.Default)
		self.botDances[racerId]:PlayGameplayDance(1, true)

		self.racerMeta[racerId] = {
			DisplayName = botConfig.DisplayName or botConfig.Name,
			UserId = botConfig.UserId,
			BoatSkinId = botConfig.BoatSkinId,
			CharacterSkinId = botConfig.CharacterSkinId,
			BoatIcon = SkinConfig.GetBoatSkin(botConfig.BoatSkinId).Icon,
			CharacterIcon = SkinConfig.GetCharacterSkin(botConfig.CharacterSkinId).Icon,
		}
	end
end

function RaceService:BuildProgressPayload()
	if not self.race then
		return nil
	end

	if not self.race.isRunning then
		return nil
	end

	local finishProgress = self.race.finishProgress or 0
	local boats = {}

	for _, racer in ipairs(self.race:GetAllRacers()) do
		local rawProgress = self.race:GetProgress(racer.boat)
		local normalizedProgress = 0
		local meta = self.racerMeta[racer.id] or {}

		if finishProgress > 0 then
			normalizedProgress = math.clamp(rawProgress / finishProgress, 0, 1)
		end

		table.insert(boats, {
			Id = racer.id,
			Name = racer.name,
			DisplayName = meta.DisplayName or racer.name,
			ShortName = racer.type == "Player" and "P" or string.gsub(racer.id, "Bot_", "B"),
			IsPlayer = racer.type == "Player",
			UserId = meta.UserId,
			BoatSkinId = meta.BoatSkinId or SkinConfig.DefaultBoatSkinId,
			CharacterSkinId = meta.CharacterSkinId or SkinConfig.DefaultCharacterSkinId,
			BoatIcon = meta.BoatIcon,
			CharacterIcon = meta.CharacterIcon,
			Progress = normalizedProgress,
			RawProgress = rawProgress,
			Finished = self.race.finishedMap[racer.id] == true,
		})
	end

	table.sort(boats, function(a, b)
		if a.Progress == b.Progress then
			return a.Name < b.Name
		end

		return a.Progress > b.Progress
	end)

	for index, boatData in ipairs(boats) do
		boatData.Rank = index
	end

	local elapsed = os.clock() - (self.race.startTime or os.clock())
	local playerRank = nil

	for _, boatData in ipairs(boats) do
		if boatData.IsPlayer then
			playerRank = boatData.Rank
			break
		end
	end

	return {
		Visible = true,
		TimeElapsed = elapsed,
		PlayerRank = playerRank,
		Boats = boats,
	}
end

function RaceService:StartProgressLoop()
	if self.isProgressLoopRunning then
		return
	end

	self.isProgressLoopRunning = true

	task.spawn(function()
		while self.isProgressLoopRunning do
			if not self.race then
				break
			end

			if not self.race.isRunning then
				break
			end

			local payload = self:BuildProgressPayload()

			if payload and self.networker then
				self.networker:fireAll("RaceProgressUpdated", payload)
			end

			task.wait(self.progressUpdateInterval)
		end

		self.isProgressLoopRunning = false
	end)
end

function RaceService:StopProgressLoop()
	self.isProgressLoopRunning = false

	if self.networker then
		self.networker:fireAll("RaceProgressHidden", {})
	end
end

function RaceService:ClientCutsceneFinished(player, data)
	self:StartCountdownOnce()
end

function RaceService:GetDanceLevel(currentHits, requiredHits)
	requiredHits = requiredHits or 9
	currentHits = currentHits or 0

	if requiredHits <= 0 then
		return 1
	end

	local progress = currentHits / requiredHits

	if progress >= 0.66 then
		return 3
	end

	if progress >= 0.33 then
		return 2
	end

	return 1
end

function RaceService:PlayBotGameplayDances()
	for _, danceController in pairs(self.botDances) do
		danceController:PlayGameplayDance(1, true)
	end
end

function RaceService:PlayBotFinishDance(racerId)
	local danceController = self.botDances[racerId]

	if not danceController then
		return
	end

	danceController:PlayFinishDance()
end

function RaceService:BindRaceEvents()
	if not self.race then
		return
	end

	self.race.onBoatFinished = function(result)
		print("[RaceService] Finished:", result.rank, result.name, result.time)

		if result.id == "Player" and self.playerDance then
			self.playerDance:PlayFinishDance()
		else
			self:PlayBotFinishDance(result.id)
		end

		if self.networker then
			self.networker:fireAll("BoatFinished", result)
		end
	end

	self.race.onRaceFinished = function(payload)
		print("[RaceService] Race Ended:", payload.reason)

		if self.playerDance then
			self.playerDance:PlayFinishDance()
		end

		for racerId, danceController in pairs(self.botDances) do
			if not self.race.finishedMap[racerId] then
				danceController:PlayFinishDance()
			end
		end

		if self.networker then
			self.networker:fireAll("RaceFinished", payload)
		end

		self:StopProgressLoop()
	end
end

function RaceService:QTE(player, data)
	if not self.race then
		return
	end

	if not self.race.isRunning then
		return
	end

	if not data then
		return
	end

	if data.Action == "Perfect" or data.Action == "Great" or data.Action == "Hit" then
		local result = data.Action

		if result == "Hit" then
			result = data.Result or data.result or "Great"
		end

		self.playerCurrentHits = data.currentHits or (self.playerCurrentHits + 1)

		if result == "Perfect" then
			self.race:PlayerHit(35)
		else
			self.race:PlayerHit(20)
		end

		if self.networker then
			self.networker:fire(player, "QTEResultPopup", {
				Result = result,
			})
		end

		if self.playerDance then
			local danceLevel = self:GetDanceLevel(self.playerCurrentHits, data.requiredHits or 9)
			self.playerDance:PlayGameplayDance(danceLevel, false)
		end

		return
	end

	if data.Action == "Miss" then
		if self.networker then
			self.networker:fire(player, "QTEResultPopup", {
				Result = "Miss",
			})
		end

		self.race:PlayerMiss()

		if self.playerDance then
			self.playerDance:PlayFailDance()

			task.delay(0.45, function()
				if not self.race then
					return
				end

				if not self.race.isRunning then
					return
				end

				if not self.playerDance then
					return
				end

				local danceLevel = self:GetDanceLevel(self.playerCurrentHits, data.requiredHits or 9)
				self.playerDance:PlayGameplayDance(danceLevel, true)
			end)
		end
	end
end

function RaceService:StartCountdown()
	if not self.race then
		return
	end

	self.race:Countdown(3, function(value)
		if self.networker then
			self.networker:fireAll("Countdown", {
				Value = value,
			})
		end
	end, function()
		self.playerCurrentHits = 0

		if self.race then
			self.race:StartRace()
			self:StartProgressLoop()
		end

		if self.networker then
			self.networker:fireAll("RaceStarted", {})

			local payload = self:BuildProgressPayload()
			if payload then
				self.networker:fireAll("RaceProgressUpdated", payload)
			end
		end

		if self.playerDance then
			self.playerDance:PlayStartDance()
		end

		self:PlayBotGameplayDances()
	end)
end

function RaceService:Destroy()
	if self.playerDance then
		self.playerDance:Destroy()
		self.playerDance = nil
	end

	for _, danceController in pairs(self.botDances) do
		danceController:Destroy()
	end

	self.botDances = {}

	if self.race then
		self.race:Destroy()
		self.race = nil
	end

	self.hasStartedCountdown = false
	self.hasPlayedIntro = false
	self.isProgressLoopRunning = false
	self.playerCurrentHits = 0
	self.racerMeta = {}
end

return RaceService
