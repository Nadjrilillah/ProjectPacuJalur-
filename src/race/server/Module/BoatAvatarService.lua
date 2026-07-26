local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SkinConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkinConfig"))
local AnimationPlayer = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Classes"):WaitForChild("AnimationPlayer")
)

-- Nama folder di dalam model boat yang berisi rig/NPC pendayung. Boat yang tidak
-- punya folder ini tetap aman (dilewati tanpa error).
local ROWER_FOLDER_NAME = "Pendayung"

-- Semua model/part di dalam rig yang namanya diawali ini dianggap dayung.
-- Jadi "Dayung", "DayungKiri", "DayungKanan" dst. semuanya ikut terdeteksi.
local PADDLE_NAME_PREFIX = "Dayung"

-- Kandidat part tangan tempat dayung di-weld, dicari berurutan per sisi.
local GRIP_PART_NAMES_RIGHT = { "RightHandGrip", "HandGrip", "RightHand", "Right Arm" }
local GRIP_PART_NAMES_LEFT = { "LeftHandGrip", "LeftHand", "Left Arm" }

-- Folder berisi template dayung per skin, mis. ServerStorage.PaddleSkins.DayungNaga.
-- Skin kapal memilih dayungnya lewat field PaddleModel di SkinConfig.
local PADDLE_TEMPLATES_FOLDER_NAME = "PaddleSkins"

local BoatAvatarService = {}

BoatAvatarService._spawnPool = nil
BoatAvatarService._spawnIndex = 0
BoatAvatarService._descriptionCache = {}

-- Track animasi pendayung per nama model kapal, dipakai untuk mempercepat
-- gerakan mendayung saat kapal melaju kencang.
BoatAvatarService._rowerTracks = {}

-- Kecepatan pemutaran animasi mendayung dipetakan dari kecepatan kapal.
-- ROWER_RATE_MIN dipakai saat kapal diam, ROWER_RATE_MAX saat kapal mencapai
-- ROWER_SPEED_REFERENCE. Atur angka ini kalau gerakannya terasa terlalu
-- pelan/cepat.
local ROWER_RATE_MIN = 0.55
local ROWER_RATE_MAX = 1.9
local ROWER_SPEED_REFERENCE = 90

local function computeRowerRate(boatSpeed)
	local alpha = math.clamp((boatSpeed or 0) / ROWER_SPEED_REFERENCE, 0, 1)
	return ROWER_RATE_MIN + (ROWER_RATE_MAX - ROWER_RATE_MIN) * alpha
end

-- Seberapa acak fase awal tiap pendayung, dalam pecahan panjang animasi.
-- 0 = serempak sempurna, 0.08 = sedikit tidak rapi (lebih hidup),
-- 1 = benar-benar acak (terlihat berantakan untuk balapan).
local ROWER_PHASE_JITTER = 0.08

local function isValidAnimationId(animationId)
	return typeof(animationId) == "string"
		and animationId ~= ""
		and animationId ~= "rbxassetid://0"
end

-- GetHumanoidDescriptionFromUserId dibatasi rate oleh Roblox. Di-cache per
-- UserId supaya dummy utama dan semua rig pendayung (yang butuh description
-- UserId yang sama) tidak masing-masing memanggil API-nya sendiri, dan supaya
-- kegagalan/throttle tidak membuat avatar gagal ter-apply.
local DESCRIPTION_FETCH_RETRIES = 3
local DESCRIPTION_FETCH_RETRY_DELAY = 0.75

-- Ambil description langsung dari karakter player yang sedang live (kalau ada).
-- Ini mencerminkan tampilan ASLI player saat ini di sesi ini, beda dengan
-- GetHumanoidDescriptionFromUserId yang mengambil avatar akun dari web (bisa
-- beda/kosong, terutama saat testing di Studio dengan akun test).
local function getLiveDescription(livePlayer)
	local character = livePlayer and livePlayer.Character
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

-- livePlayer bersifat opsional: kalau diisi dan karakternya ada, description
-- diambil langsung darinya (instan, akurat, tanpa panggilan web). Dipakai untuk
-- player asli; bot tidak punya karakter live jadi selalu fallback ke fetch web.
function BoatAvatarService:GetCachedDescription(userId, livePlayer)
	local cached = self._descriptionCache[userId]

	local liveDescription = getLiveDescription(livePlayer)
	if liveDescription then
		self._descriptionCache[userId] = liveDescription
		return liveDescription
	end

	if cached then
		return cached
	end

	local description, lastErr

	for attempt = 1, DESCRIPTION_FETCH_RETRIES do
		local ok, result = pcall(function()
			return Players:GetHumanoidDescriptionFromUserId(userId)
		end)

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
		self._descriptionCache[userId] = description
		return description
	end

	warn(
		"[BoatAvatarService] GetHumanoidDescriptionFromUserId gagal untuk UserId",
		userId,
		"setelah",
		DESCRIPTION_FETCH_RETRIES,
		"percobaan:",
		lastErr
	)
	return nil
end

local function getOrCreateFolder(parent, folderName)
	local folder = parent:FindFirstChild(folderName)
	if folder then
		return folder
	end
	folder = Instance.new("Folder")
	folder.Name = folderName
	folder.Parent = parent
	return folder
end

local function findRigRoot(rig)
	if rig.PrimaryPart then
		return rig.PrimaryPart
	end
	return rig:FindFirstChild("HumanoidRootPart") or rig:FindFirstChildWhichIsA("BasePart")
end

-- Tentukan pendayung ini duduk di sisi mana kapal.
--
-- Prioritas 1: nama rig ("RigKiri" / "RigKanan") kalau kamu mau menentukan manual.
-- Prioritas 2: otomatis dari posisi rig relatif terhadap titik tengah kapal --
-- rig di sebelah kiri lambung otomatis mendayung ke kiri. Jadi kalau kamu
-- menggeser rig di Studio, sisinya ikut menyesuaikan sendiri.
local function getRigSide(boat, rig)
	local name = string.lower(rig.Name)

	if string.find(name, "kiri", 1, true) or string.find(name, "left", 1, true) then
		return "Left"
	end

	if string.find(name, "kanan", 1, true) or string.find(name, "right", 1, true) then
		return "Right"
	end

	local root = findRigRoot(rig)

	if root then
		local ok, boatPivot = pcall(function()
			return boat:GetPivot()
		end)

		if ok then
			local localPosition = boatPivot:PointToObjectSpace(root.Position)

			if localPosition.X < 0 then
				return "Left"
			end

			return "Right"
		end
	end

	return "Right"
end

local function findGripPart(rig, gripNames)
	for _, name in ipairs(gripNames) do
		local part = rig:FindFirstChild(name, true)
		if part and part:IsA("BasePart") then
			return part
		end
	end
	return nil
end

-- Tentukan sisi dayung dari namanya: "DayungKiri" -> kiri, sisanya -> kanan.
local function isLeftPaddle(paddle)
	return string.find(string.lower(paddle.Name), "kiri", 1, true) ~= nil
		or string.find(string.lower(paddle.Name), "left", 1, true) ~= nil
end

local function collectPaddleParts(paddle)
	local parts = {}
	if paddle:IsA("BasePart") then
		table.insert(parts, paddle)
	else
		for _, descendant in ipairs(paddle:GetDescendants()) do
			if descendant:IsA("BasePart") then
				table.insert(parts, descendant)
			end
		end
	end
	return parts
end

-- Kumpulkan SEMUA dayung di rig (kiri & kanan). Model/part apa pun yang namanya
-- diawali "Dayung" dianggap dayung.
local function collectPaddles(rig)
	local paddles = {}

	for _, descendant in ipairs(rig:GetDescendants()) do
		if string.sub(descendant.Name, 1, #PADDLE_NAME_PREFIX) == PADDLE_NAME_PREFIX then
			local isPaddleRoot = descendant:IsA("BasePart") or descendant:IsA("Model")

			-- Lewati kalau ini cuma part di DALAM model dayung yang sudah didata.
			local alreadyCovered = false
			for _, existing in ipairs(paddles) do
				if descendant:IsDescendantOf(existing) then
					alreadyCovered = true
					break
				end
			end

			if isPaddleRoot and not alreadyCovered then
				table.insert(paddles, descendant)
			end
		end
	end

	return paddles
end

-- Cek apakah dayung SUDAH punya weld ke rig (mis. dibuat lewat Easy Weld di
-- Studio). Kalau sudah, jangan bikin weld baru -- biarkan setup buatan tangan.
local function paddleAlreadyWelded(paddle, parts)
	for _, part in ipairs(parts) do
		for _, child in ipairs(part:GetChildren()) do
			if child:IsA("WeldConstraint") or child:IsA("Weld") or child:IsA("Motor6D") then
				local other = (child.Part0 == part) and child.Part1 or child.Part0

				if other and not other:IsDescendantOf(paddle) then
					return true
				end
			end
		end
	end

	return false
end

function BoatAvatarService:GetBoatsFolder()
	return getOrCreateFolder(Workspace, "Boats")
end

function BoatAvatarService:GetSpawnFolder()
	return Workspace:WaitForChild("RaceSpawnPoints")
end

function BoatAvatarService:GetBoatTemplatesFolder()
	return ServerStorage:WaitForChild("BoatSkins")
end

function BoatAvatarService:GetCharacterTemplatesFolder()
	return ServerStorage:WaitForChild("CharacterSkins")
end

function BoatAvatarService:GetSpawnParts()
	local spawnFolder = self:GetSpawnFolder()
	local parts = {}
	for _, child in ipairs(spawnFolder:GetChildren()) do
		if child:IsA("BasePart") then
			table.insert(parts, child)
		end
	end
	return parts
end

function BoatAvatarService:ResetSpawnPool()
	local parts = self:GetSpawnParts()
	for i = #parts, 2, -1 do
		local j = math.random(1, i)
		parts[i], parts[j] = parts[j], parts[i]
	end
	self._spawnPool = parts
	self._spawnIndex = 0
end

function BoatAvatarService:TakeSpawnPart()
	if not self._spawnPool then
		self:ResetSpawnPool()
	end
	if self._spawnIndex < #self._spawnPool then
		self._spawnIndex = self._spawnIndex + 1
		return self._spawnPool[self._spawnIndex]
	end
	local parts = self:GetSpawnParts()
	if #parts == 0 then
		warn("[BoatAvatarService] Tidak ada spawn point di RaceSpawnPoints")
		return nil
	end
	return parts[math.random(1, #parts)]
end

function BoatAvatarService:GetSpawnCFrameFromPart(spawnPart)
	if not spawnPart then
		return CFrame.new()
	end
	local look = spawnPart.CFrame.LookVector
	return CFrame.lookAt(spawnPart.Position, spawnPart.Position + look)
end

function BoatAvatarService:GetBoatTemplate(boatSkinId)
	local skin = SkinConfig.GetBoatSkin(boatSkinId)
	local templatesFolder = self:GetBoatTemplatesFolder()
	local template = templatesFolder:FindFirstChild(skin.ModelName)
	if template then
		return template, skin
	end
	local defaultSkin = SkinConfig.GetBoatSkin(SkinConfig.DefaultBoatSkinId)
	local defaultTemplate = templatesFolder:WaitForChild(defaultSkin.ModelName)
	warn("[BoatAvatarService] Boat model tidak ditemukan:", skin.ModelName, "fallback ke", defaultSkin.ModelName)
	return defaultTemplate, defaultSkin
end

function BoatAvatarService:GetCharacterTemplate(characterSkinId)
	local skin = SkinConfig.GetCharacterSkin(characterSkinId)
	local templatesFolder = self:GetCharacterTemplatesFolder()
	local template = templatesFolder:FindFirstChild(skin.ModelName)
	if template then
		return template, skin
	end
	local defaultSkin = SkinConfig.GetCharacterSkin(SkinConfig.DefaultCharacterSkinId)
	local defaultTemplate = templatesFolder:WaitForChild(defaultSkin.ModelName)
	warn("[BoatAvatarService] Character model tidak ditemukan:", skin.ModelName, "fallback ke", defaultSkin.ModelName)
	return defaultTemplate, defaultSkin
end

function BoatAvatarService:SetupModelPhysics(model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.Massless = true
		end
	end
end

function BoatAvatarService:WeldDummyToBoat(boat, dummy)
	local avatarPoint = boat:FindFirstChild("PlayerAvatarPoint", true)
	if not avatarPoint then
		warn("[BoatAvatarService] PlayerAvatarPoint tidak ditemukan di boat:", boat.Name)
		return
	end

	local rootPart = dummy:FindFirstChild("HumanoidRootPart")
	if not rootPart then
		warn("[BoatAvatarService] HumanoidRootPart tidak ditemukan di dummy:", dummy.Name)
		return
	end

	rootPart.CFrame = avatarPoint.CFrame * CFrame.new(0, 3, 0)

	local oldWeld = rootPart:FindFirstChild("BoatDummyWeld")
	if oldWeld then
		oldWeld:Destroy()
	end

	local weld = Instance.new("WeldConstraint")
	weld.Name = "BoatDummyWeld"
	weld.Part0 = rootPart
	weld.Part1 = avatarPoint
	weld.Parent = rootPart
end

function BoatAvatarService:FreezeDummyHumanoid(dummy)
	local humanoid = dummy:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	humanoid.PlatformStand = true
	humanoid.EvaluateStateMachine = false
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	if not humanoid:FindFirstChildOfClass("Animator") then
		local animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
end

function BoatAvatarService:HidePlayerCharacter(character)
	if character:GetAttribute("HiddenForRace") then
		return
	end

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Transparency = 1
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		elseif descendant:IsA("Decal") then
			descendant.Transparency = 1
		end
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.PlatformStand = true
	end

	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if rootPart then
		rootPart.Anchored = true
	end

	character:SetAttribute("HiddenForRace", true)
end

function BoatAvatarService:PositionCharacterAtBoat(character, boat)
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	local avatarPoint = boat and boat:FindFirstChild("PlayerAvatarPoint", true)
	if not rootPart or not avatarPoint then
		return
	end
	rootPart.CFrame = avatarPoint.CFrame + Vector3.new(0, 3, 0)
end

function BoatAvatarService:ApplyRobloxAvatarByUserId(userId, dummy, livePlayer)
	if not userId or userId <= 0 then
		return
	end

	local humanoid = dummy:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		warn("[BoatAvatarService] Humanoid TIDAK DITEMUKAN di dummy:", dummy:GetFullName())
		return
	end

	local description = self:GetCachedDescription(userId, livePlayer)

	if not description then
		return
	end

	local applyOk, applyErr = pcall(function()
		humanoid:ApplyDescription(description)
	end)

	if not applyOk then
		warn("[BoatAvatarService] ApplyDescription GAGAL untuk UserId", userId, ":", applyErr)
		return
	end

end

function BoatAvatarService:ApplyRobloxAvatar(player, dummy)
	if not player then
		warn("[BoatAvatarService] ApplyRobloxAvatar dipanggil tanpa player, dilewati")
		return
	end
	self:ApplyRobloxAvatarByUserId(player.UserId, dummy, player)
end

local CLOTHING_CLASSES = { "Shirt", "Pants" }

-- Ganti HANYA Shirt & Pants pada dummy dari template skin. Body, wajah, warna
-- kulit, dan aksesoris milik player/bot TIDAK disentuh sama sekali.
function BoatAvatarService:ApplyClothingFromTemplate(dummy, template)
	if not template then
		return
	end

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

function BoatAvatarService:ApplyCharacterSkin(boat, characterSkinId, player, botUserId)
	local skin = SkinConfig.CharacterSkins[characterSkinId]
	if not skin then
		warn("[BoatAvatarService] Character skin tidak ditemukan:", characterSkinId)
		return nil
	end

	local dummy = boat:FindFirstChild("PlayerDummy", true)
	if not dummy then
		warn("[BoatAvatarService] PlayerDummy tidak ditemukan pada boat:", boat.Name)
		return nil
	end

	boat:SetAttribute("CharacterSkinId", skin.Id or "DefaultCharacter")
	boat:SetAttribute("CharacterIcon", skin.Icon)

	-- Selalu mulai dari avatar asli player/bot (badan, wajah, warna kulit,
	-- aksesoris) supaya skin custom yang cuma baju+celana tidak menghapus
	-- aksesoris asli milik player.
	if player then
		self:ApplyRobloxAvatar(player, dummy)
	elseif botUserId then
		self:ApplyRobloxAvatarByUserId(botUserId, dummy)
	end

	if not skin.UseRobloxAvatar then
		local template = self:GetCharacterTemplate(characterSkinId)
		self:ApplyClothingFromTemplate(dummy, template)
	end

	self:FreezeDummyHumanoid(dummy)
	self:SetupModelPhysics(dummy)
	self:WeldDummyToBoat(boat, dummy)

	return dummy
end

function BoatAvatarService:GetRowerFolder(boat)
	return boat:FindFirstChild(ROWER_FOLDER_NAME)
end

function BoatAvatarService:GetRigAnimator(rig)
	local humanoid = rig:FindFirstChildWhichIsA("Humanoid", true)
	if humanoid then
		humanoid.PlatformStand = true
		humanoid.EvaluateStateMachine = false
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		local animator = humanoid:FindFirstChildWhichIsA("Animator")
		if not animator then
			animator = Instance.new("Animator")
			animator.Parent = humanoid
		end
		return animator
	end

	local controller = rig:FindFirstChildWhichIsA("AnimationController", true)
	if not controller then
		controller = Instance.new("AnimationController")
		controller.Parent = rig
	end
	local animator = controller:FindFirstChildWhichIsA("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = controller
	end
	return animator
end

-- Anchor hanya root rig; sisanya un-anchor + massless supaya animasi bisa
-- menggerakkannya. Boat digerakkan lewat PivotTo, jadi root yang di-anchor
-- tetap ikut bergerak bersama boat (pola yang sama dengan PlayerDummy).
function BoatAvatarService:PrepareRowerRig(rig)
	local root = findRigRoot(rig)

	for _, descendant in ipairs(rig:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = (descendant == root)
			descendant.CanCollide = false
			descendant.Massless = (descendant ~= root)
		elseif descendant:IsA("Humanoid") then
			descendant.PlatformStand = true
			descendant.EvaluateStateMachine = false
		end
	end

	return root
end

function BoatAvatarService:GetPaddleTemplatesFolder()
	return ServerStorage:FindFirstChild(PADDLE_TEMPLATES_FOLDER_NAME)
end

function BoatAvatarService:GetPaddleTemplate(paddleModelName)
	if not paddleModelName then
		return nil
	end

	local folder = self:GetPaddleTemplatesFolder()

	if not folder then
		warn(
			("[BoatAvatarService] ServerStorage.%s tidak ditemukan, dayung bawaan rig dipakai"):format(
				PADDLE_TEMPLATES_FOLDER_NAME
			)
		)
		return nil
	end

	local template = folder:FindFirstChild(paddleModelName)

	if not template then
		warn("[BoatAvatarService] Template dayung tidak ditemukan:", paddleModelName)
		return nil
	end

	return template
end

-- Tukar dayung bawaan rig dengan template dari ServerStorage.PaddleSkins.
--
-- Yang dipertahankan: NAMA model dayung, NAMA part pegangan, NAMA + C0/C1 dari
-- Motor6D-nya, dan posisi/orientasi dayung relatif terhadap tangan. Ini krusial
-- karena animasi menggerakkan Motor6D berdasarkan NAMA -- kalau namanya berubah,
-- dayung tidak akan ikut teranimasi.
local function swapPaddleModel(rig, oldPaddle, template)
	if not oldPaddle:IsA("Model") then
		warn("[BoatAvatarService] Dayung bukan Model, swap dilewati:", oldPaddle.Name)
		return nil
	end

	local oldRoot = oldPaddle.PrimaryPart or oldPaddle:FindFirstChildWhichIsA("BasePart")

	if not oldRoot then
		warn("[BoatAvatarService] Dayung lama tanpa BasePart:", oldPaddle.Name)
		return nil
	end

	-- Rekam joint yang menyambungkan dayung lama ke rig, supaya bisa dibuat ulang
	-- persis sama untuk dayung baru.
	local jointInfo = nil

	for _, part in ipairs(collectPaddleParts(oldPaddle)) do
		for _, child in ipairs(part:GetChildren()) do
			if child:IsA("Motor6D") or child:IsA("Weld") or child:IsA("WeldConstraint") then
				local other = (child.Part0 == part) and child.Part1 or child.Part0

				if other and not other:IsDescendantOf(oldPaddle) then
					jointInfo = {
						ClassName = child.ClassName,
						Name = child.Name,
						RigPart = other,
						PaddlePartName = part.Name,
						PaddleIsPart0 = (child.Part0 == part),
						C0 = (child:IsA("Motor6D") or child:IsA("Weld")) and child.C0 or nil,
						C1 = (child:IsA("Motor6D") or child:IsA("Weld")) and child.C1 or nil,
					}
					break
				end
			end
		end

		if jointInfo then
			break
		end
	end

	local oldName = oldPaddle.Name
	local oldPivot = oldPaddle:GetPivot()

	local newPaddle = template:Clone()
	newPaddle.Name = oldName
	newPaddle.Parent = rig
	newPaddle:PivotTo(oldPivot)

	for _, descendant in ipairs(newPaddle:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.Massless = true
		end
	end

	if jointInfo then
		-- Cari part pegangan dengan nama sama di dayung baru; kalau tidak ada,
		-- pakai PrimaryPart-nya.
		local newPaddlePart = newPaddle:FindFirstChild(jointInfo.PaddlePartName, true)

		if not (newPaddlePart and newPaddlePart:IsA("BasePart")) then
			newPaddlePart = newPaddle.PrimaryPart or newPaddle:FindFirstChildWhichIsA("BasePart")
		end

		if newPaddlePart then
			local joint = Instance.new(jointInfo.ClassName)
			joint.Name = jointInfo.Name

			if jointInfo.PaddleIsPart0 then
				joint.Part0 = newPaddlePart
				joint.Part1 = jointInfo.RigPart
			else
				joint.Part0 = jointInfo.RigPart
				joint.Part1 = newPaddlePart
			end

			if jointInfo.C0 then
				joint.C0 = jointInfo.C0
				joint.C1 = jointInfo.C1
			end

			joint.Parent = newPaddlePart
		else
			warn("[BoatAvatarService] Dayung baru tanpa BasePart, joint tidak dibuat:", template.Name)
		end
	end

	oldPaddle:Destroy()

	return newPaddle
end

-- Nama attachment di tangan rig (bawaan R15) dan di dayung, dipakai untuk
-- menentukan titik genggaman saat dayung dipasang dari nol.
local HAND_GRIP_ATTACHMENT_NAMES = { "RightGripAttachment", "GripAttachment" }
local PADDLE_GRIP_ATTACHMENT_NAMES = { "GripAttachment", "RightGripAttachment" }

-- Koreksi posisi/rotasi dayung terhadap titik genggaman tangan.
-- HANYA dipakai saat dayung dipasang dari template ke rig yang belum punya
-- dayung. Kalau rig sudah bawa dayung sendiri, offset aslinya yang dipakai.
--
-- Vector3 = geser (studs) sumbu X/Y/Z, angles = putar (derajat) X/Y/Z.
-- Atur angka-angka ini sampai dayungnya pas di tangan.
local PADDLE_GRIP_OFFSET = CFrame.new(0, 0, 0)
	* CFrame.Angles(math.rad(0), math.rad(0), math.rad(0))

local function findAttachment(instance, names)
	for _, name in ipairs(names) do
		local attachment = instance:FindFirstChild(name, true)
		if attachment and attachment:IsA("Attachment") then
			return attachment
		end
	end
	return nil
end

-- Pasang dayung baru ke rig yang belum punya dayung sama sekali.
--
-- Motor6D dibuat dengan Part0 = tangan, Part1 = part pegangan dayung. Nama part
-- pegangan itulah yang dicari animasi, jadi harus sama dengan yang dipakai waktu
-- bikin animasi di Moon Animator (defaultnya "Handle").
local function attachNewPaddle(rig, template, handPart)
	local paddle = template:Clone()
	paddle.Name = PADDLE_NAME_PREFIX
	paddle.Parent = rig

	local handle = paddle:FindFirstChild("Handle", true) or paddle.PrimaryPart

	if not (handle and handle:IsA("BasePart")) then
		handle = paddle:FindFirstChildWhichIsA("BasePart")
	end

	if not handle then
		warn("[BoatAvatarService] Template dayung tanpa BasePart:", template.Name)
		paddle:Destroy()
		return nil
	end

	for _, descendant in ipairs(paddle:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.Massless = true
		end
	end

	-- Satukan sisa part dayung ke handle supaya kaku.
	for _, descendant in ipairs(paddle:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant ~= handle then
			local innerWeld = Instance.new("WeldConstraint")
			innerWeld.Part0 = handle
			innerWeld.Part1 = descendant
			innerWeld.Parent = handle
		end
	end

	local handAttachment = findAttachment(handPart, HAND_GRIP_ATTACHMENT_NAMES)
	local paddleAttachment = findAttachment(paddle, PADDLE_GRIP_ATTACHMENT_NAMES)

	local joint = Instance.new("Motor6D")
	joint.Name = handPart.Name
	joint.Part0 = handPart
	joint.Part1 = handle
	joint.C0 = (handAttachment and handAttachment.CFrame or CFrame.new()) * PADDLE_GRIP_OFFSET
	joint.C1 = paddleAttachment and paddleAttachment.CFrame or CFrame.new()
	joint.Parent = handle

	return paddle
end

function BoatAvatarService:ApplyPaddleSkin(rig, paddleModelName, side)
	local template = self:GetPaddleTemplate(paddleModelName)

	if not template then
		return
	end

	local paddles = collectPaddles(rig)

	if #paddles > 0 then
		for _, paddle in ipairs(paddles) do
			swapPaddleModel(rig, paddle, template)
		end
		return
	end

	-- Rig belum punya dayung: pasang baru dari template, ke tangan sesuai sisi.
	local gripNames = (side == "Left") and GRIP_PART_NAMES_LEFT or GRIP_PART_NAMES_RIGHT
	local handPart = findGripPart(rig, gripNames)

	if not handPart then
		handPart = findGripPart(rig, GRIP_PART_NAMES_RIGHT)
	end

	if not handPart then
		warn("[BoatAvatarService] Part tangan tidak ditemukan, dayung tidak dipasang di rig:", rig.Name)
		return
	end

	attachNewPaddle(rig, template, handPart)
end

-- Menempelkan model dayung ke tangan rig. Karena animasi menggerakkan lengan,
-- dayung yang di-weld rigid ke tangan otomatis ikut bergerak. Posisi pegangan
-- diambil dari posisi dayung saat ini di Studio (letakkan dulu di tangan).
function BoatAvatarService:WeldPaddleToRig(rig)
	local paddles = collectPaddles(rig)

	if #paddles == 0 then
		return
	end

	for _, paddle in ipairs(paddles) do
		local paddleRoot
		if paddle:IsA("BasePart") then
			paddleRoot = paddle
		else
			paddleRoot = paddle.PrimaryPart or paddle:FindFirstChildWhichIsA("BasePart")
		end

		if not paddleRoot then
			warn("[BoatAvatarService] Dayung tanpa BasePart di rig:", rig.Name, paddle.Name)
			continue
		end

		-- Dayung harus un-anchor & massless supaya bisa ikut gerakan tangan.
		local parts = collectPaddleParts(paddle)
		for _, part in ipairs(parts) do
			part.Anchored = false
			part.CanCollide = false
			part.Massless = true
		end

		-- Kalau sudah di-weld manual di Studio (Easy Weld), jangan diutak-atik.
		if paddleAlreadyWelded(paddle, parts) then
			continue
		end

		-- Satukan semua part dayung ke paddleRoot supaya kaku.
		for _, part in ipairs(parts) do
			if part ~= paddleRoot then
				local innerWeld = Instance.new("WeldConstraint")
				innerWeld.Part0 = paddleRoot
				innerWeld.Part1 = part
				innerWeld.Parent = paddleRoot
			end
		end

		local gripNames = isLeftPaddle(paddle) and GRIP_PART_NAMES_LEFT or GRIP_PART_NAMES_RIGHT
		local gripPart = findGripPart(rig, gripNames)

		if not gripPart then
			warn(
				"[BoatAvatarService] Part tangan untuk dayung tidak ditemukan di rig:",
				rig.Name,
				paddle.Name
			)
			continue
		end

		local oldWeld = paddleRoot:FindFirstChild("PaddleGripWeld")
		if oldWeld then
			oldWeld:Destroy()
		end

		local weld = Instance.new("WeldConstraint")
		weld.Name = "PaddleGripWeld"
		weld.Part0 = gripPart
		weld.Part1 = paddleRoot
		weld.Parent = paddleRoot
	end
end

function BoatAvatarService:PlayRowerAnimation(rig, side)
	local config = AnimationPlayer.Default
	local animationId = config.RowerAnimation

	if side == "Left" and isValidAnimationId(config.RowerAnimationLeft) then
		animationId = config.RowerAnimationLeft
	end

	if not isValidAnimationId(animationId) then
		return nil
	end

	local animator = self:GetRigAnimator(rig)
	if not animator then
		return nil
	end

	local animation = Instance.new("Animation")
	animation.AnimationId = animationId

	local track = animator:LoadAnimation(animation)
	track.Looped = true
	track.Priority = Enum.AnimationPriority.Idle
	track:Play()

	-- Pacu jalur asli mendayung SEREMPAK, jadi fase awalnya sengaja dibuat
	-- hampir sama. Jitter kecil cuma supaya tidak terlihat kaku seperti robot.
	if ROWER_PHASE_JITTER > 0 then
		task.spawn(function()
			for _ = 1, 30 do
				if track.Length > 0 then
					break
				end
				task.wait()
			end

			if track.Length > 0 then
				track.TimePosition = math.random() * ROWER_PHASE_JITTER * track.Length
			end
		end)
	end

	return track
end

-- Terapkan baju/avatar (HumanoidDescription) ke satu rig pendayung.
function BoatAvatarService:ApplyDescriptionToRig(rig, description)
	if not description then
		return
	end

	local humanoid = rig:FindFirstChildWhichIsA("Humanoid", true)
	if not humanoid then
		warn(
			"[BoatAvatarService] Rig pendayung",
			rig.Name,
			"tidak punya Humanoid, tidak bisa ApplyDescription (baju/warna avatar dilewati)"
		)
		return
	end

	local ok, err = pcall(function()
		local copy = description:Clone()

		-- Netralkan skala tubuh. Kalau skala player ikut diterapkan, rig R15 akan
		-- berubah ukuran, sementara C0/C1 Motor6D dayung dikalibrasi untuk ukuran
		-- tangan asli di Studio -- dayung jadi melenceng dari genggaman.
		copy.BodyTypeScale = 1
		copy.DepthScale = 1
		copy.HeadScale = 1
		copy.HeightScale = 1
		copy.ProportionScale = 1
		copy.WidthScale = 1

		-- Jangan tukar MeshPart tubuh dengan bundle avatar (Rthro dll). Kalau
		-- RightHand diganti instance baru, Motor6D dayung kehilangan Part0-nya
		-- dan dayung lepas dari tangan. Baju, warna, wajah & aksesoris tetap ikut.
		copy.Head = 0
		copy.Torso = 0
		copy.LeftArm = 0
		copy.RightArm = 0
		copy.LeftLeg = 0
		copy.RightLeg = 0

		humanoid:ApplyDescription(copy)
	end)

	if not ok then
		warn("[BoatAvatarService] ApplyDescription pendayung gagal di rig:", rig.Name, err)
	end
end

-- Dipanggil per-boat. Aman kalau boat tidak punya folder pendayung.
-- userId = UserId player pemilik boat, atau UserId bot; semua pendayung
-- akan memakai baju/avatar yang sama dengan itu.
function BoatAvatarService:SetupRowers(boat, userId, livePlayer, paddleModelName)
	local folder = self:GetRowerFolder(boat)
	if not folder then
		return
	end

	local description = nil
	if userId and userId > 0 then
		description = self:GetCachedDescription(userId, livePlayer)
	end

	local tracks = {}

	for _, rig in ipairs(folder:GetChildren()) do
		if rig:IsA("Model") then
			local side = getRigSide(boat, rig)

			self:ApplyDescriptionToRig(rig, description)
			self:ApplyPaddleSkin(rig, paddleModelName, side)
			self:PrepareRowerRig(rig)
			self:WeldPaddleToRig(rig)

			local track = self:PlayRowerAnimation(rig, side)

			if track then
				table.insert(tracks, track)
			end
		end
	end

	self._rowerTracks[boat.Name] = tracks
end

-- Sesuaikan kecepatan animasi mendayung dengan kecepatan kapal.
-- states = { [namaModelKapal] = { S = kecepatan } }, sama dengan payload
-- kinematics yang sudah dikirim RaceService tiap 0.1 detik.
function BoatAvatarService:UpdateRowerSpeeds(states)
	if type(states) ~= "table" then
		return
	end

	for modelName, data in pairs(states) do
		local tracks = self._rowerTracks[modelName]

		if tracks and type(data) == "table" then
			local rate = computeRowerRate(data.S)

			for _, track in ipairs(tracks) do
				if track.IsPlaying then
					track:AdjustSpeed(rate)
				end
			end
		end
	end
end

function BoatAvatarService:PrepareKinematic(boat)
	local dummy = boat:FindFirstChild("PlayerDummy", true)
	local dummyRoot = dummy and dummy:FindFirstChild("HumanoidRootPart")
	local rowerFolder = self:GetRowerFolder(boat)

	for _, descendant in ipairs(boat:GetDescendants()) do
		if descendant:IsA("BasePart") then
			if dummy and descendant:IsDescendantOf(dummy) then
				descendant.Anchored = (descendant == dummyRoot)
			elseif rowerFolder and descendant:IsDescendantOf(rowerFolder) then
				-- Rig pendayung diurus SetupRowers; jangan di-anchor semua di sini.
			else
				descendant.Anchored = true
			end
		elseif descendant:IsA("Humanoid") then
			if not (rowerFolder and descendant:IsDescendantOf(rowerFolder)) then
				descendant.PlatformStand = true
			end
		end
	end
end

function BoatAvatarService:SpawnBoat(data)
	local boatTemplate, boatSkin = self:GetBoatTemplate(data.BoatSkinId)
	local boat = boatTemplate:Clone()

	boat.Name = data.Name
	boat.Parent = self:GetBoatsFolder()
	boat:PivotTo(data.SpawnCFrame)

	boat:SetAttribute("BoatSkinId", boatSkin.Id)
	boat:SetAttribute("BoatIcon", boatSkin.Icon)
	boat:SetAttribute("DisplayName", data.DisplayName or data.Name)

	if data.Owner then
		boat:SetAttribute("OwnerUserId", data.Owner.UserId)
		boat:SetAttribute("OwnerName", data.Owner.Name)
	end

	self:ApplyCharacterSkin(boat, data.CharacterSkinId, data.Owner, data.UserId)
	self:PrepareKinematic(boat)

	local rowerUserId = (data.Owner and data.Owner.UserId) or data.UserId
	local paddleModel = boatSkin.PaddleModel or SkinConfig.DefaultPaddleModel
	self:SetupRowers(boat, rowerUserId, data.Owner, paddleModel)

	return boat
end

function BoatAvatarService:SpawnPlayerBoat(player, loadout)
	loadout = loadout or {}
	local spawnPart = self:TakeSpawnPart()
	return self:SpawnBoat({
		Name = "PlayerBoat",
		DisplayName = player and player.DisplayName or "Player",
		BoatSkinId = loadout.BoatSkinId or SkinConfig.DefaultBoatSkinId,
		CharacterSkinId = loadout.CharacterSkinId or SkinConfig.DefaultCharacterSkinId,
		SpawnCFrame = self:GetSpawnCFrameFromPart(spawnPart),
		Owner = player,
	})
end

function BoatAvatarService:SpawnBotBoat(config)
	local spawnPart = self:TakeSpawnPart()
	return self:SpawnBoat({
		Name = config.Name,
		DisplayName = config.DisplayName or config.Name,
		BoatSkinId = config.BoatSkinId or SkinConfig.DefaultBoatSkinId,
		CharacterSkinId = config.CharacterSkinId or SkinConfig.DefaultCharacterSkinId,
		SpawnCFrame = self:GetSpawnCFrameFromPart(spawnPart),
		Owner = nil,
		UserId = config.UserId,
	})
end

function BoatAvatarService:ClearSpawnedBoats()
	local boatsFolder = self:GetBoatsFolder()
	for _, boat in ipairs(boatsFolder:GetChildren()) do
		boat:Destroy()
	end
	self._rowerTracks = {}
	self:ResetSpawnPool()
end

return BoatAvatarService
