local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(game.ReplicatedStorage.Packages.react)
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("reactroblox"))

local MainMenuApp = require(script.Parent:WaitForChild("MainMenuApp"))
local e = React.createElement

local function StoryCanvas()
	local statusText, setStatusText = React.useState("Story Preview")
	local busy, setBusy = React.useState(false)

	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, {

		MainMenu = e(MainMenuApp, {
			Busy = busy,
			StatusText = statusText,

			OnStart = function()
				setBusy(true)
				setStatusText("Start clicked - loading preview")
				task.delay(1.5, function()
					setBusy(false)
					setStatusText("Story Preview")
				end)
			end,

			OnStore = function()
				setStatusText("Store clicked")
			end,

			OnCustomize = function()
				setStatusText("Customize clicked")
			end,

			OnSettings = function()
				setStatusText("Settings clicked")
			end,
		}),
	})
end

return function(target)
	local root = ReactRoblox.createRoot(target)
	root:render(e(StoryCanvas))

	return function()
		root:unmount()
	end
end
