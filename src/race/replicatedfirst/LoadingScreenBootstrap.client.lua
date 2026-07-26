local ReplicatedFirst = game:GetService("ReplicatedFirst")
local LoadingScreenController = require(ReplicatedFirst:WaitForChild("LoadingScreen"))

LoadingScreenController.Run({
	BaseText = "Memuat",
})
