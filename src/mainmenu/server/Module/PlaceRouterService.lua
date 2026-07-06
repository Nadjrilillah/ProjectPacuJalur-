local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlaceConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("PlaceConfig"))

local PlaceRouterService = {}

function PlaceRouterService:Init()
	print("[PlaceRouterService] Init as internal service")
end

function PlaceRouterService:TeleportPlayer(player, placeId, teleportData)
	if not player then
		return false, "Player tidak valid."
	end

	if typeof(placeId) ~= "number" or placeId <= 0 then
		return false, "PlaceId tidak valid: " .. tostring(placeId)
	end

	print("[PlaceRouterService] Teleporting:", player.Name, "to placeId:", placeId)

	local teleportOptions = Instance.new("TeleportOptions")
	teleportOptions:SetTeleportData(teleportData or {})

	local success, result = pcall(function()
		return TeleportService:TeleportAsync(placeId, { player }, teleportOptions)
	end)

	if not success then
		warn("[PlaceRouterService] Teleport gagal:", result)
		return false, tostring(result)
	end

	print("[PlaceRouterService] Teleport success request sent")
	return true, nil
end
function PlaceRouterService:TeleportToRace(player)
	local racePlace = PlaceConfig:GetRandomRacePlace()

	if not racePlace then
		return false, "Race place belum tersedia."
	end

	print("[PlaceRouterService] Selected race place:", racePlace.Name, racePlace.PlaceId)

	return self:TeleportPlayer(player, racePlace.PlaceId, {
		From = "MainMenu",
		Mode = "Race",
		MapName = racePlace.Name,
		UserId = player.UserId,
	})
end

return PlaceRouterService
