local ReplicatedStorage = game:GetService("ReplicatedStorage")

local signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("signal"))

return {
	SpeedChanged = signal.new(),
}
