local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local BoatAvatarService = require(script.Parent.BoatAvatarService)
local PlayerDataService = require(game.ServerScriptService.Server.Module.PlayerDataService)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Classes = Shared:WaitForChild("Classes")
local Config = Shared:WaitForChild("Config")

local AnimationPlayer = require(Classes:WaitForChild("AnimationPlayer"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local DanceController = require(Config:WaitForChild("DanceController"))
local RaceManager = require(Config:WaitForChild("RaceManager"))
local SkinConfig = require(Config:WaitForChild("SkinConfig"))
local PlaceConfig = require(Config:WaitForChild("PlaceConfig"))
local RaceRewardConfig = require(Config:WaitForChild("RaceRewardConfig"))

local raceFolder = workspace:WaitForChild("Race")

local GROUP = "BoatRace"
local PlayIntroCutsceneRemote = Remotes.GetEvent(GROUP, "PlayIntroCutscene")
local CountdownRemote = Remotes.GetEvent(GROUP, "Countdown")
local RaceStartedRemote = Remotes.GetEvent(GROUP, "RaceStarted")
local RaceProgressUpdatedRemote = Remotes.GetEvent(GROUP, "RaceProgressUpdated")
local RaceProgressHiddenRemote = Remotes.GetEvent(GROUP, "RaceProgressHidden")
local BoatFinishedRemote = Remotes.GetEvent(GROUP, "BoatFinished")
local RaceFinishedRemote = Remotes.GetEvent(GROUP, "RaceFinished")
local QTEResultPopupRemote = Remotes.GetEvent(GROUP, "QTEResultPopup")
local QTERemote = Remotes.GetEvent(GROUP, "QTE")
local ClientCutsceneFinishedRemote = Remotes.GetEvent(GROUP, "ClientCutsceneFinished")
local ClientLoadingReadyRemote = Remotes.GetEvent(GROUP, "ClientLoadingReady")
local ReturnToMenuRemote = Remotes.GetEvent(GROUP, "ReturnToMenu")
local FindMatchRequestRemote = Remotes.GetEvent(GROUP, "FindMatchRequest")
local RestartRaceRemote = Remotes.GetEvent(GROUP, "RestartRace")

local BoatKinematicsRemote = Remotes.GetEvent(GROUP, "BoatKinematics")
local BoatInputRemote = Remotes.GetEvent(GROUP, "BoatInput")

local RaceService = {}

RaceService.race = nil

RaceService.playerDance = nil
RaceService.botDances = {}

RaceService.playerCurrentHits = 0
RaceService.playerPerfectCount = 0
RaceService.playerGreatCount = 0
RaceService.playerMissCount = 0
RaceService.hasStartedCountdown = false
RaceService.hasPlayedIntro = false

RaceService.introCutsceneTimeout = 8

RaceService.loadingReadyPlayers = {}
RaceService.loadingReadyMaxWait = 40

RaceService.progressUpdateInterval = 0.1
RaceService.isProgressLoopRunning = false

RaceService.boatKinematicsInterval = 0.1
RaceService.isBoatKinematicsLoopRunning = false

RaceService.activePlayer = nil
RaceService.racerMeta = {}
RaceService.hasRequestedTeleportAway = false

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
	self.playerPerfectCount = 0
	self.playerGreatCount = 0
	self.playerMissCount = 0
	self.hasStartedCountdown = false
	self.hasPlayedIntro = false
	self.isProgressLoopRunning = false
	self.racerMeta = {}
	self.botDances = {}
	self.loadingReadyPlayers = {}

	QTERemote.OnServerEvent:Connect(function(player, data)
		self:QTE(player, data)
	end)

	ClientCutsceneFinishedRemote.OnServerEvent:Connect(function(player, data)
		self:ClientCutsceneFinished(player, data)
	end)

	ClientLoadingReadyRemote.OnServerEvent:Connect(function(player, data)
		self:ClientLoadingReady(player, data)
	end)

	BoatInputRemote.OnServerEvent:Connect(function(player, data)
		self:BoatInput(player, data)
	end)

	ReturnToMenuRemote.OnServerEvent:Connect(function(player)
		self:ReturnToMenu(player)
	end)

	FindMatchRequestRemote.OnServerEvent:Connect(function(player)
		self:FindNewMatch(player)
	end)

	RestartRaceRemote.OnServerEvent:Connect(function(player)
		self:RestartRace(player)
	end)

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

		for _, player in ipairs(Players:GetPlayers()) do
			if not PlayerDataService:IsDataLoaded(player) then
				PlayerDataService:WaitForData(player)
			end
		end

		self:SetupRace()
		self:PositionExistingCharactersAtBoat()

		self:WaitForLoadingScreensClosed()

		if self.hasPlayedIntro then
			return
		end

		self.hasPlayedIntro = true
		PlayIntroCutsceneRemote:FireAllClients({})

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

	race:SetFinishLine(finishLine, {
		MaxRaceTime = nil,
	})

	race:SetPlayerBoat(playerBoat, {
		BaseSpeed = 25,
		MinSpeed = 0,
		MaxSpeed = 90,
		BonusDecay = 5,
	})

	self.racerMeta.Player = {
		DisplayName = player and player.DisplayName or "Player",
		UserId = player and player.UserId or nil,
		BoatSkinId = loadout.BoatSkinId,
		CharacterSkinId = loadout.CharacterSkinId,
		BoatIcon = SkinConfig.GetBoatSkin(loadout.BoatSkinId).Icon,
		CharacterIcon = SkinConfig.GetCharacterSkin(loadout.CharacterSkinId).Icon,
		ModelName = playerBoat.Name,
	}

	for index, botConfig in ipairs(SkinConfig.RaceBots) do
		local resolvedBoatSkinId = botConfig.BoatSkinId or SkinConfig.RollBoatSkinId()
		local resolvedCharacterSkinId = botConfig.CharacterSkinId or SkinConfig.RollCharacterSkinId()

		local resolvedConfig = table.clone(botConfig)
		resolvedConfig.BoatSkinId = resolvedBoatSkinId
		resolvedConfig.CharacterSkinId = resolvedCharacterSkinId

		local botModel = BoatAvatarService:SpawnBotBoat(resolvedConfig)

		race:AddBot(botModel, resolvedConfig)

		local racerId = "Bot_" .. index

		self.botDances[racerId] = DanceController.new(botModel, AnimationPlayer.Default)
		self.botDances[racerId]:PlayGameplayDance(1, true)

		self.racerMeta[racerId] = {
			DisplayName = botConfig.DisplayName or botConfig.Name,
			UserId = botConfig.UserId,
			BoatSkinId = resolvedBoatSkinId,
			CharacterSkinId = resolvedCharacterSkinId,
			BoatIcon = SkinConfig.GetBoatSkin(resolvedBoatSkinId).Icon,
			CharacterIcon = SkinConfig.GetCharacterSkin(resolvedCharacterSkinId).Icon,
			ModelName = botModel.Name,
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

	local boats = {}

	for _, racer in ipairs(self.race:GetAllRacers()) do
		local rawProgress = self.race:GetProgress(racer)
		local normalizedProgress = 0
		local meta = self.racerMeta[racer.id] or {}

		if racer.finishProgress and racer.finishProgress > 0 then
			normalizedProgress = math.clamp(rawProgress / racer.finishProgress, 0, 1)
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

			if payload then
				RaceProgressUpdatedRemote:FireAllClients(payload)
			end

			task.wait(self.progressUpdateInterval)
		end

		self.isProgressLoopRunning = false
	end)
end

function RaceService:StopProgressLoop()
	self.isProgressLoopRunning = false
	RaceProgressHiddenRemote:FireAllClients({})
end

function RaceService:BuildBoatKinematicsPayload()
	if not self.race then
		return nil
	end

	local states = {}

	for _, racer in ipairs(self.race:GetAllRacers()) do
		local meta = self.racerMeta[racer.id]
		local modelName = meta and meta.ModelName

		if modelName then
			states[modelName] = {
				P = self.race:GetProgress(racer),
				S = racer.boat:GetSpeed(),
			}
		end
	end

	return states
end

function RaceService:StartBoatKinematicsLoop()
	if self.isBoatKinematicsLoopRunning then
		return
	end

	self.isBoatKinematicsLoopRunning = true

	task.spawn(function()
		while self.isBoatKinematicsLoopRunning do
			if not self.race then
				break
			end

			if not self.race.isRunning then
				break
			end

			local payload = self:BuildBoatKinematicsPayload()

			if payload then
				BoatKinematicsRemote:FireAllClients(payload)
				BoatAvatarService:UpdateRowerSpeeds(payload)
			end

			task.wait(self.boatKinematicsInterval)
		end

		self.isBoatKinematicsLoopRunning = false
	end)
end

function RaceService:StopBoatKinematicsLoop()
	self.isBoatKinematicsLoopRunning = false
end

function RaceService:BoatInput(player, data)
	if not self.race or not self.race.playerBoat then
		return
	end

	if player ~= self:GetRacePlayer() then
		return
	end

	if type(data) ~= "table" then
		return
	end

	local isBoosting = data.IsBoosting == true
	self.race.playerBoat:SetBoostInput(isBoosting and 1 or 0)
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

function RaceService:ReturnToMenu(player)
	if not player or not player.Parent then
		return
	end

	if self.hasRequestedTeleportAway then
		return
	end

	self.hasRequestedTeleportAway = true

	local placeId = PlaceConfig.MainMenuPlaceId

	if typeof(placeId) ~= "number" or placeId <= 0 then
		warn("[RaceService] PlaceConfig.MainMenuPlaceId belum diisi, tidak bisa teleport balik ke menu")
		self.hasRequestedTeleportAway = false
		return
	end

	local teleportOptions = Instance.new("TeleportOptions")
	teleportOptions:SetTeleportData({
		From = "Race",
		Mode = "Menu",
		UserId = player.UserId,
	})

	local success, result = pcall(function()
		return TeleportService:TeleportAsync(placeId, { player }, teleportOptions)
	end)

	if not success then
		warn("[RaceService] Teleport ke menu gagal:", result)
		self.hasRequestedTeleportAway = false
	end
end

function RaceService:FindNewMatch(player)
	if not player or not player.Parent then
		return
	end

	if self.hasRequestedTeleportAway then
		return
	end

	self.hasRequestedTeleportAway = true

	local racePlace = PlaceConfig:GetRandomRacePlace()

	if not racePlace then
		warn("[RaceService] Tidak ada race place valid, tidak bisa cari match baru")
		self.hasRequestedTeleportAway = false
		return
	end

	local teleportOptions = Instance.new("TeleportOptions")
	teleportOptions:SetTeleportData({
		From = "Race",
		Mode = "Race",
		MapName = racePlace.Name,
		UserId = player.UserId,
	})

	local success, result = pcall(function()
		return TeleportService:TeleportAsync(racePlace.PlaceId, { player }, teleportOptions)
	end)

	if not success then
		warn("[RaceService] Teleport ke race baru gagal:", result)
		self.hasRequestedTeleportAway = false
	end
end

function RaceService:RestartRace(player)
	if not player or not player.Parent then
		return
	end

	if self.hasRequestedTeleportAway then
		return
	end

	self.hasRequestedTeleportAway = true

	local teleportOptions = Instance.new("TeleportOptions")
	teleportOptions:SetTeleportData({
		From = "Race",
		Mode = "Restart",
		UserId = player.UserId,
	})

	local success, result = pcall(function()
		return TeleportService:TeleportAsync(game.PlaceId, { player }, teleportOptions)
	end)

	if not success then
		warn("[RaceService] Teleport restart map gagal:", result)
		self.hasRequestedTeleportAway = false
	end
end

function RaceService:BindRaceEvents()
	if not self.race then
		return
	end

	self.race.onBoatFinished = function(result)
		print("[RaceService] Finished:", result.rank, result.name, result.time)

		BoatFinishedRemote:FireAllClients(result)
	end

	self.race.onBoatStopped = function(racerId)
		if racerId == "Player" and self.playerDance then
			self.playerDance:PlayFinishDance()
		else
			self:PlayBotFinishDance(racerId)
		end
	end

	self.race.onRaceFinished = function(payload)
		print("[RaceService] Race Ended:", payload.reason)

		local enrichedResults = {}
		local playerRank = nil

		for _, result in ipairs(payload.results) do
			local meta = self.racerMeta[result.id] or {}

			if result.id == "Player" then
				playerRank = result.rank
			end

			table.insert(enrichedResults, {
				Id = result.id,
				Type = result.type,
				Rank = result.rank,
				Time = result.time,
				Progress = result.progress,
				DidFinish = result.didFinish ~= false,
				IsPlayer = result.id == "Player",
				DisplayName = meta.DisplayName or result.name,
				UserId = meta.UserId,
				BoatSkinId = meta.BoatSkinId,
				CharacterSkinId = meta.CharacterSkinId,
				BoatIcon = meta.BoatIcon,
				CharacterIcon = meta.CharacterIcon,
			})
		end

		local perfectCount = self.playerPerfectCount
		local greatCount = self.playerGreatCount
		local missCount = self.playerMissCount

		local perfectScore = perfectCount * RaceRewardConfig.QTEPoints.Perfect
		local greatScore = greatCount * RaceRewardConfig.QTEPoints.Great
		local missScore = missCount * RaceRewardConfig.QTEPoints.Miss
		local totalScore = perfectScore + greatScore + missScore

		local totalAttempts = perfectCount + greatCount + missCount
		local accuracy = totalAttempts > 0 and ((perfectCount + greatCount) / totalAttempts) or 0
		local grade = RaceRewardConfig.GetGrade(accuracy)

		local reward = RaceRewardConfig.GetRankReward(playerRank or 99)
		local player = self:GetRacePlayer()

		if player then
			PlayerDataService:AddCoins(player, reward.Coins)
			PlayerDataService:AddXP(player, reward.EXP)

			PlayerDataService:IncrementQuestProgress(player, "PlayRace", 1)

			if playerRank == 1 then
				PlayerDataService:IncrementQuestProgress(player, "WinRace", 1)
			end
		end

		RaceFinishedRemote:FireAllClients({
			reason = payload.reason,
			results = enrichedResults,

			performance = {
				Perfect = perfectCount,
				Great = greatCount,
				Miss = missCount,
				PerfectScore = perfectScore,
				GreatScore = greatScore,
				MissScore = missScore,
				TotalScore = totalScore,
				Grade = grade,
			},

			rewards = {
				EXP = reward.EXP,
				Coins = reward.Coins,
				Rank = playerRank,
			},
		})

		local finalKinematics = self:BuildBoatKinematicsPayload()

		if finalKinematics then
			BoatKinematicsRemote:FireAllClients(finalKinematics)
		end

		self:StopProgressLoop()
		self:StopBoatKinematicsLoop()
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
			self.playerPerfectCount += 1
			self.race:PlayerHit(35)
		else
			self.playerGreatCount += 1
			self.race:PlayerHit(20)
		end

		QTEResultPopupRemote:FireClient(player, {
			Result = result,
		})

		if self.playerDance then
			local danceLevel = self:GetDanceLevel(self.playerCurrentHits, data.requiredHits or 9)
			self.playerDance:PlayGameplayDance(danceLevel, false)
		end

		return
	end

	if data.Action == "Miss" then
		self.playerMissCount += 1

		QTEResultPopupRemote:FireClient(player, {
			Result = "Miss",
		})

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
		CountdownRemote:FireAllClients({
			Value = value,
		})
	end, function()
		self.playerCurrentHits = 0
		self.playerPerfectCount = 0
		self.playerGreatCount = 0
		self.playerMissCount = 0

		if self.race then
			self.race:StartRace()
			self:StartProgressLoop()
			self:StartBoatKinematicsLoop()
		end

		RaceStartedRemote:FireAllClients({
			PlayerMaxSpeed = self.race.playerBoat and self.race.playerBoat.maxSpeed or nil,
		})

		local payload = self:BuildProgressPayload()
		if payload then
			RaceProgressUpdatedRemote:FireAllClients(payload)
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
	self.isBoatKinematicsLoopRunning = false
	self.playerCurrentHits = 0
	self.playerPerfectCount = 0
	self.playerGreatCount = 0
	self.playerMissCount = 0
	self.racerMeta = {}
end

return RaceService