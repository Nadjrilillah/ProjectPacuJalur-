local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SkinConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkinConfig"))

local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))

local MENU_FOLDER_NAME = "PlayerMenu"
local DISPLAY_MODEL_NAME = "BoatMainMenu"

local SWAP_EFFECT_PATH = { "VFX", "SwapEffect" }

local MenuBoatDisplayService = {}

MenuBoatDisplayService._initialized = false
MenuBoatDisplayService._descriptionCache = {}

-- Cache string ShirtTemplate/PantsTemplate yang SUDAH ter-resolve oleh Roblox.
-- Penting: description.Shirt berisi CATALOG asset id (mis. 382538295), sedangkan
-- ShirtTemplate butuh TEXTURE id (mis. 382538294) -- beda angka. Cuma
-- ApplyDescription yang bisa me-resolve konversi itu, jadi begitu berhasil kita
-- simpan hasilnya untuk dipakai ulang saat restore manual.
MenuBoatDisplayService._clothingTemplateCache = {}

-- GetHumanoidDescriptionFromUserId dibatasi rate oleh Roblox. Kalau dipanggil
-- berulang (mis. player gonta-ganti skin dengan cepat di shop), panggilan bisa
-- gagal/di-throttle. Cache per UserId supaya kegagalan itu tidak membuat
-- avatar player hilang/tidak kembali saat memilih skin Common lagi.
local DESCRIPTION_FETCH_RETRIES = 3
local DESCRIPTION_FETCH_RETRY_DELAY = 0.75

local AVATAR_RIG_CACHE_FOLDER_NAME = "AvatarPlayer"

local function avatarRigName(userId)
	return "AvatarPlayer_" .. userId
end

local function getAvatarRigCacheFolder()
	local folder = ServerStorage:FindFirstChild(AVATAR_RIG_CACHE_FOLDER_NAME)

	if not folder then
		folder = Instance.new("Folder")
		folder.Name = AVATAR_RIG_CACHE_FOLDER_NAME
		folder.Parent = ServerStorage
	end

	return folder
end

-- Simpan clone rig lengkap milik player di ServerStorage.AvatarPlayer. Ini jadi
-- ACUAN UTAMA yang persisten selama server hidup (kelihatan langsung di
-- Explorer), tidak tergantung fetch web atau timing player.Character
-- ada/tidaknya saat player pilih skin "Your Avatar" lagi.
local function storeAvatarRig(player, character)
	local folder = getAvatarRigCacheFolder()
	local rigName = avatarRigName(player.UserId)

	local old = folder:FindFirstChild(rigName)

	-- Jangan biarkan rig kosong (karakter yang belum selesai load appearance-nya)
	-- menimpa rig lama yang sudah lengkap.
	if old then
		local oldHasClothing = old:FindFirstChildOfClass("Shirt") or old:FindFirstChildOfClass("Pants")
		local newHasClothing = character:FindFirstChildOfClass("Shirt")
			or character:FindFirstChildOfClass("Pants")

		if oldHasClothing and not newHasClothing then
			return old
		end

		old:Destroy()
	end

	local clone = character:Clone()
	clone.Name = rigName

	for _, descendant in ipairs(clone:GetDescendants()) do
		if descendant:IsA("Script") or descendant:IsA("LocalScript") then
			descendant:Destroy()
		end
	end

	clone.Parent = folder

	local shirt = clone:FindFirstChildOfClass("Shirt")
	local pants = clone:FindFirstChildOfClass("Pants")

	print(
		"[MenuBoatDisplayService][DEBUG] storeAvatarRig untuk",
		player.Name,
		"-- Shirt:",
		shirt and shirt.ShirtTemplate or "(tidak ada)",
		"Pants:",
		pants and pants.PantsTemplate or "(tidak ada)"
	)

	return clone
end

local function getStoredAvatarRig(userId)
	local folder = ServerStorage:FindFirstChild(AVATAR_RIG_CACHE_FOLDER_NAME)
	return folder and folder:FindFirstChild(avatarRigName(userId))
end

local function getStoredAvatarDescription(userId)
	local rig = getStoredAvatarRig(userId)
	if not rig then
		return nil
	end

	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end

	local ok, description = pcall(function()
		return humanoid:GetAppliedDescription()
	end)

	if ok then
		return description
	end

	return nil
end

-- GetAppliedDescription() ternyata TIDAK bisa diandalkan untuk rig yang duduk
-- diam di ServerStorage (tidak tersimulasi) -- terbukti lewat testing: rig-nya
-- punya Shirt/Pants beneran, tapi GetAppliedDescription() mengembalikan
-- description tanpa data baju. Jadi untuk Shirt/Pants, ambil clone LANGSUNG
-- dari instance yang tersimpan, bukan derive lewat HumanoidDescription.
local function getStoredAvatarClothing(userId)
	local rig = getStoredAvatarRig(userId)
	if not rig then
		return nil, nil
	end

	return rig:FindFirstChildOfClass("Shirt"), rig:FindFirstChildOfClass("Pants")
end

-- Salin SELURUH tampilan (baju, warna kulit tiap bagian, aksesoris, wajah) dari
-- rig tersimpan ke dummy dengan menyalin instance-nya langsung. Ini menggantikan
-- ketergantungan pada ApplyDescription yang terbukti tidak konsisten -- kalau
-- instance-nya disalin apa adanya, hasilnya dijamin identik dengan aslinya.
local function copyAppearanceFromStoredRig(userId, dummy)
	local rig = getStoredAvatarRig(userId)
	if not rig then
		return false
	end

	for _, className in ipairs({ "Shirt", "Pants", "ShirtGraphic" }) do
		local existing = dummy:FindFirstChildOfClass(className)
		while existing do
			existing:Destroy()
			existing = dummy:FindFirstChildOfClass(className)
		end

		local source = rig:FindFirstChildOfClass(className)
		if source then
			source:Clone().Parent = dummy
		end
	end

	for _, accessory in ipairs(dummy:GetChildren()) do
		if accessory:IsA("Accessory") then
			accessory:Destroy()
		end
	end

	local dummyHumanoid = dummy:FindFirstChildOfClass("Humanoid")

	for _, accessory in ipairs(rig:GetChildren()) do
		if accessory:IsA("Accessory") then
			local clone = accessory:Clone()
			clone.Parent = dummy

			if dummyHumanoid then
				pcall(function()
					dummyHumanoid:AddAccessory(clone)
				end)
			end
		end
	end

	local sourceBodyColors = rig:FindFirstChildOfClass("BodyColors")
	if sourceBodyColors then
		local existingBodyColors = dummy:FindFirstChildOfClass("BodyColors")
		if existingBodyColors then
			existingBodyColors:Destroy()
		end
		sourceBodyColors:Clone().Parent = dummy
	end

	local sourceFace = rig:FindFirstChild("face", true)
	local dummyHead = dummy:FindFirstChild("Head")
	if sourceFace and sourceFace:IsA("Decal") and dummyHead then
		local existingFace = dummyHead:FindFirstChild("face")
		if existingFace then
			existingFace.Texture = sourceFace.Texture
		else
			sourceFace:Clone().Parent = dummyHead
		end
	end

	return true
end

local function removeStoredAvatarRig(userId)
	local rig = getStoredAvatarRig(userId)
	if rig then
		rig:Destroy()
	end
end

-- Ambil description langsung dari karakter player yang sedang live (kalau ada).
-- Ini mencerminkan tampilan ASLI player saat ini di sesi ini, beda dengan
-- GetHumanoidDescriptionFromUserId yang mengambil avatar akun dari web (bisa
-- beda/kosong, terutama saat testing di Studio dengan akun test).
local function getLiveDescription(player)
	local character = player.Character
	if not character then
		return nil
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end

	local ok, description = pcall(function()
		return humanoid:GetAppliedDescription()
	end)

	if ok then
		return description
	end

	return nil
end

function MenuBoatDisplayService:GetCachedDescription(player)
	-- Prioritas 1: rig tersimpan di ServerStorage.AvatarPlayer -- acuan utama.
	local storedDescription = getStoredAvatarDescription(player.UserId)
	if storedDescription then
		self._descriptionCache[player.UserId] = storedDescription
		return storedDescription
	end

	-- Prioritas 2: rig belum sempat tersimpan (baru join) -- ambil dari
	-- karakter live sekaligus simpan rig-nya supaya next time pakai prioritas 1.
	local liveDescription = getLiveDescription(player)
	if liveDescription then
		self._descriptionCache[player.UserId] = liveDescription

		if player.Character then
			pcall(storeAvatarRig, player, player.Character)
		end

		return liveDescription
	end

	local cached = self._descriptionCache[player.UserId]
	if cached then
		return cached
	end

	local description, lastErr

	for attempt = 1, DESCRIPTION_FETCH_RETRIES do
		local ok, result = pcall(Players.GetHumanoidDescriptionFromUserId, Players, player.UserId)

		if ok and result then
			description = result
			break
		end

		lastErr = result

		if attempt < DESCRIPTION_FETCH_RETRIES then
			task.wait(DESCRIPTION_FETCH_RETRY_DELAY)
		end
	end

	if description then
		self._descriptionCache[player.UserId] = description
		return description
	end

	warn(
		"[MenuBoatDisplayService] GetHumanoidDescriptionFromUserId gagal untuk UserId",
		player.UserId,
		"setelah",
		DESCRIPTION_FETCH_RETRIES,
		"percobaan:",
		lastErr
	)
	return nil
end

local function findSwapEffectTemplate()
	local current = ReplicatedStorage

	for _, name in ipairs(SWAP_EFFECT_PATH) do
		current = current and current:FindFirstChild(name)

		if not current then
			return nil
		end
	end

	return current
end

function MenuBoatDisplayService:GetMenuFolder()
	return Workspace:WaitForChild(MENU_FOLDER_NAME, 15)
end

function MenuBoatDisplayService:GetDisplayModel()
	local menuFolder = self:GetMenuFolder()

	if not menuFolder then
		return nil
	end

	return menuFolder:FindFirstChild(DISPLAY_MODEL_NAME)
end

function MenuBoatDisplayService:GetBoatTemplatesFolder()
	return ServerStorage:FindFirstChild("BoatSkins")
end

function MenuBoatDisplayService:GetBoatTemplate(boatSkinId)
	local skin = SkinConfig.GetBoatSkin(boatSkinId)
	local templatesFolder = self:GetBoatTemplatesFolder()

	if not templatesFolder then
		warn("[MenuBoatDisplayService] ServerStorage.BoatSkins tidak ditemukan")
		return nil, skin
	end

	local template = templatesFolder:FindFirstChild(skin.ModelName)

	if template then
		return template, skin
	end

	local defaultSkin = SkinConfig.GetBoatSkin(SkinConfig.DefaultBoatSkinId)
	local defaultTemplate = templatesFolder:FindFirstChild(defaultSkin.ModelName)

	warn("[MenuBoatDisplayService] Boat model tidak ditemukan:", skin.ModelName, "fallback ke", defaultSkin.ModelName)

	return defaultTemplate, defaultSkin
end

function MenuBoatDisplayService:GetCharacterTemplatesFolder()
	return ServerStorage:FindFirstChild("CharacterSkins")
end

function MenuBoatDisplayService:GetCharacterTemplate(characterSkinId)
	local skin = SkinConfig.GetCharacterSkin(characterSkinId)

	if skin.UseRobloxAvatar then
		return nil, skin
	end

	local templatesFolder = self:GetCharacterTemplatesFolder()

	if not templatesFolder then
		warn("[MenuBoatDisplayService] ServerStorage.CharacterSkins tidak ditemukan")
		return nil, skin
	end

	local template = templatesFolder:FindFirstChild(skin.ModelName)

	if template then
		return template, skin
	end

	warn("[MenuBoatDisplayService] Character model tidak ditemukan:", skin.ModelName)

	return nil, skin
end

function MenuBoatDisplayService:PrepareDisplayModel(model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		elseif descendant:IsA("Script") or descendant:IsA("LocalScript") then
			descendant:Destroy()
		end
	end
end

function MenuBoatDisplayService:PlaySwapEffect(cframe)
	local attachment = Instance.new("Attachment")
	attachment.WorldCFrame = cframe
	attachment.Parent = Workspace.Terrain

	local template = findSwapEffectTemplate()
	local emitter

	if template and template:IsA("ParticleEmitter") then
		emitter = template:Clone()
		emitter.Parent = attachment
		emitter:Emit(emitter:GetAttribute("EmitCount") or 45)
	else
		if not template then
			warn(
				("[MenuBoatDisplayService] Template FX tidak ditemukan di ReplicatedStorage.%s, pakai efek default"):format(
					table.concat(SWAP_EFFECT_PATH, ".")
				)
			)
		end

		emitter = Instance.new("ParticleEmitter")
		emitter.Rate = 0
		emitter.Lifetime = NumberRange.new(0.5, 0.9)
		emitter.Speed = NumberRange.new(8, 14)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Acceleration = Vector3.new(0, 8, 0)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.7),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Color = ColorSequence.new(Color3.fromRGB(255, 221, 120))
		emitter.LightEmission = 0.7
		emitter.Parent = attachment

		emitter:Emit(45)
	end

	task.delay(1.5, function()
		if attachment.Parent then
			attachment:Destroy()
		end
	end)
end

function MenuBoatDisplayService:ApplyBoatSkin(boatSkinId, playEffect)
	local menuFolder = self:GetMenuFolder()

	if not menuFolder then
		return
	end

	local oldModel = menuFolder:FindFirstChild(DISPLAY_MODEL_NAME)
	local pivot = oldModel and oldModel:GetPivot()

	local template, skin = self:GetBoatTemplate(boatSkinId)

	if not template then
		return
	end

	if oldModel and oldModel:GetAttribute("BoatSkinId") == skin.Id then
		return
	end

	local newModel = template:Clone()
	newModel.Name = DISPLAY_MODEL_NAME
	newModel:SetAttribute("BoatSkinId", skin.Id)

	self:PrepareDisplayModel(newModel)

	newModel.Parent = menuFolder

	if pivot then
		newModel:PivotTo(pivot)
	end

	if oldModel then
		oldModel:Destroy()
	end

	if self._lastCharacterSkinId then
		self:ApplyCharacterSkin(self._lastCharacterSkinId, self._lastCharacterPlayer)
	end

	if playEffect then
		self:PlaySwapEffect(newModel:GetPivot())
	end
end

function MenuBoatDisplayService:GetMenuDummy()
	local menuFolder = self:GetMenuFolder()

	if not menuFolder then
		return nil
	end

	return menuFolder:FindFirstChild("PlayerDummy")
end

local CLOTHING_CLASSES = { "Shirt", "Pants" }

function MenuBoatDisplayService:ApplyClothingFromTemplate(dummy, template)
	for _, className in ipairs(CLOTHING_CLASSES) do
		local oldItem = dummy:FindFirstChildOfClass(className)

		if oldItem then
			oldItem:Destroy()
		end

		local templateItem = template:FindFirstChildOfClass(className)

		if templateItem then
			local newItem = templateItem:Clone()
			newItem.Parent = dummy
		end
	end
end

function MenuBoatDisplayService:ApplyCharacterSkin(characterSkinId, player)
	self._lastCharacterSkinId = characterSkinId
	self._lastCharacterPlayer = player or self._lastCharacterPlayer

	local dummy = self:GetMenuDummy()

	if not dummy then
		return
	end

	local skin = SkinConfig.GetCharacterSkin(characterSkinId)

	if skin.UseRobloxAvatar then
		local humanoid = dummy:FindFirstChildWhichIsA("Humanoid", true)
		local activePlayer = player or self._lastCharacterPlayer

		if not humanoid then
			warn("[MenuBoatDisplayService] Humanoid tidak ditemukan di menu dummy:", dummy:GetFullName())
		elseif not activePlayer then
			warn("[MenuBoatDisplayService] Tidak ada player aktif untuk apply avatar ke menu dummy")
		else
			-- Bersihkan dulu Shirt/Pants yang ditambahkan MANUAL oleh
			-- ApplyClothingFromTemplate (skin custom seperti Ksatria Reog).
			-- ApplyDescription cuma rebuild item yang dia sendiri pasang
			-- sebelumnya -- item manual seperti ini tidak ikut dihapus, jadi
			-- baju lama bisa numpuk & tetap kelihatan kalau tidak dibersihkan
			-- dulu di sini.
			for _, className in ipairs(CLOTHING_CLASSES) do
				local existing = dummy:FindFirstChildOfClass(className)

				while existing do
					existing:Destroy()
					existing = dummy:FindFirstChildOfClass(className)
				end
			end

			-- Cara paling andal: salin langsung SEMUA instance tampilan (baju,
			-- BodyColors, aksesoris, wajah) dari rig player yang tersimpan di
			-- ServerStorage.AvatarPlayer. ApplyDescription terbukti tidak
			-- konsisten untuk kasus ini, jadi dipakai hanya sebagai fallback
			-- kalau rig belum sempat tersimpan.
			copyAppearanceFromStoredRig(activePlayer.UserId, dummy)

			local description = self:GetCachedDescription(activePlayer)

			if description then
				local applyOk, applyErr = pcall(function()
					humanoid:ApplyDescription(description)
				end)

				if not applyOk then
					warn("[MenuBoatDisplayService] ApplyDescription GAGAL:", applyErr)
				end
			end

			-- Kalau baju masih belum terpasang juga, pakai template string yang
			-- sudah ter-resolve dari cache (texture id yang benar, bukan catalog
			-- id -- pemasangan manual dari description.Shirt tidak akan bekerja).
			local cachedTemplates = self._clothingTemplateCache[activePlayer.UserId]

			if cachedTemplates then
				if not dummy:FindFirstChildOfClass("Shirt") and cachedTemplates.Shirt then
					local shirt = Instance.new("Shirt")
					shirt.Name = "Shirt"
					shirt.ShirtTemplate = cachedTemplates.Shirt
					shirt.Parent = dummy
				end

				if not dummy:FindFirstChildOfClass("Pants") and cachedTemplates.Pants then
					local pants = Instance.new("Pants")
					pants.Name = "Pants"
					pants.PantsTemplate = cachedTemplates.Pants
					pants.Parent = dummy
				end
			end

			-- Simpan template hasil apply yang berhasil supaya restore berikutnya
			-- punya acuan texture id yang benar.
			local appliedShirt = dummy:FindFirstChildOfClass("Shirt")
			local appliedPants = dummy:FindFirstChildOfClass("Pants")

			if appliedShirt or appliedPants then
				local cached = self._clothingTemplateCache[activePlayer.UserId] or {}

				if appliedShirt and appliedShirt.ShirtTemplate ~= "" then
					cached.Shirt = appliedShirt.ShirtTemplate
				end

				if appliedPants and appliedPants.PantsTemplate ~= "" then
					cached.Pants = appliedPants.PantsTemplate
				end

				self._clothingTemplateCache[activePlayer.UserId] = cached
			end
		end

		dummy:SetAttribute("CharacterSkinId", skin.Id)
		return
	end

	if dummy:GetAttribute("CharacterSkinId") == skin.Id then
		return
	end

	local template = self:GetCharacterTemplate(characterSkinId)

	if not template then
		return
	end

	self:ApplyClothingFromTemplate(dummy, template)
	dummy:SetAttribute("CharacterSkinId", skin.Id)
end

function MenuBoatDisplayService:ApplyForPlayer(player, playEffect)
	local data = PlayerDataService:GetData(player)

	if not data then
		return
	end

	self:ApplyBoatSkin(data.EquippedBoatSkin or SkinConfig.DefaultBoatSkinId, playEffect)
	self:ApplyCharacterSkin(data.EquippedCharacterSkin or SkinConfig.DefaultCharacterSkinId, player)
end

-- Simpan rig + HumanoidDescription player begitu avatarnya SELESAI dimuat
-- (event ini paling bisa diandalkan, tidak tergantung timing shop/Character
-- ada-atau-tidak). Rig-nya disimpan ke ServerStorage.AvatarPlayer sebagai acuan
-- utama yang dipakai ulang tiap kali player memilih skin Common ("Your
-- Avatar"), termasuk setelah gonta-ganti ke skin lain.
local function captureDescriptionFromCharacter(service, character)
	local player = Players:GetPlayerFromCharacter(character)

	if not player then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")

	if not humanoid then
		return
	end

	local ok, description = pcall(function()
		return humanoid:GetAppliedDescription()
	end)

	if ok and description then
		service._descriptionCache[player.UserId] = description
	end

	-- Ambil ShirtTemplate/PantsTemplate yang sudah ter-resolve dari karakter
	-- asli player -- ini sumber paling akurat untuk texture id-nya.
	local shirt = character:FindFirstChildOfClass("Shirt")
	local pants = character:FindFirstChildOfClass("Pants")

	if shirt or pants then
		local cached = service._clothingTemplateCache[player.UserId] or {}

		if shirt and shirt.ShirtTemplate ~= "" then
			cached.Shirt = shirt.ShirtTemplate
		end

		if pants and pants.PantsTemplate ~= "" then
			cached.Pants = pants.PantsTemplate
		end

		service._clothingTemplateCache[player.UserId] = cached
	end

	pcall(storeAvatarRig, player, character)
end

function MenuBoatDisplayService:Init()
	if self._initialized then
		return
	end

	self._initialized = true

	local function hookDescriptionCapture(player)
		player.CharacterAppearanceLoaded:Connect(function(character)
			captureDescriptionFromCharacter(self, character)
		end)

		if player.Character then
			captureDescriptionFromCharacter(self, player.Character)
		end
	end

	local function applyInitial(player)
		local profile = PlayerDataService:WaitForData(player)

		if not profile or player.Parent ~= Players then
			return
		end

		self:ApplyForPlayer(player, false)
	end

	Players.PlayerAdded:Connect(function(player)
		hookDescriptionCapture(player)
		task.spawn(applyInitial, player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		self._descriptionCache[player.UserId] = nil
		self._clothingTemplateCache[player.UserId] = nil
		removeStoredAvatarRig(player.UserId)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		hookDescriptionCapture(player)
		task.spawn(applyInitial, player)
	end
end

return MenuBoatDisplayService
