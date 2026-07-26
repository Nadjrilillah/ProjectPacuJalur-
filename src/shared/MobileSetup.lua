local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local MobileSetup = {}

-- Kunci orientasi ke landscape (LandscapeSensor = boleh landscape kiri/kanan, tapi
-- tidak pernah portrait). Di-pcall biar aman kalau ada versi yang beda.
function MobileSetup.ForceLandscape()
	pcall(function()
		StarterGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
	end)
end

function MobileSetup.HideJumpButton()
	local player = Players.LocalPlayer

	if not player then
		return
	end

	local playerGui = player:WaitForChild("PlayerGui")

	local function hide()
		local touchGui = playerGui:FindFirstChild("TouchGui")

		if not touchGui then
			return
		end

		local frame = touchGui:FindFirstChild("TouchControlFrame")

		if not frame then
			return
		end

		local jumpButton = frame:FindFirstChild("JumpButton")

		if jumpButton then
			jumpButton.Visible = false
		end
	end

	hide()

	playerGui.DescendantAdded:Connect(function(descendant)
		if descendant.Name == "JumpButton" then
			descendant.Visible = false
		end
	end)
end

return MobileSetup
