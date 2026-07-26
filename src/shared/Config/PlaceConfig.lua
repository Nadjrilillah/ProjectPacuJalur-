local PlaceConfig = {}

PlaceConfig.MainMenuPlaceId = 99928258365781

PlaceConfig.RacePlaces = {
	{
		Name = "Map Ampera",
		PlaceId = 78643994023252,
	},
}

local random = Random.new()

function PlaceConfig:GetRandomRacePlace()
	local validPlaces = {}

	for _, placeData in ipairs(self.RacePlaces) do
		if typeof(placeData.PlaceId) == "number" and placeData.PlaceId > 0 then
			table.insert(validPlaces, placeData)
		end
	end

	if #validPlaces <= 0 then
		return nil
	end

	local index = random:NextInteger(1, #validPlaces)
	return validPlaces[index]
end

return PlaceConfig
