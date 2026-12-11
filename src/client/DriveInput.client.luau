local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local drive = ReplicatedStorage:WaitForChild("TrainMiner"):WaitForChild("Drive")
local held = {}
local driving = false

local function controlFor(input)
	if input.KeyCode == Enum.KeyCode.Space then
		return Enum.KeyCode.Space
	end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		return Enum.UserInputType.MouseButton1
	end

	if input.UserInputType == Enum.UserInputType.Touch then
		return input
	end
	return nil
end

local function updateDrive()
	local holding = next(held) ~= nil
	if holding ~= driving then
		driving = holding
		drive:FireServer(holding)
		script.Parent:SetAttribute("TrainMinerDriving", holding)
	end
end

local function release(control)
	local connection = held[control]
	if connection then
		connection:Disconnect()
		held[control] = nil
		updateDrive()
	end
end

local function releaseAll()
	for _, connection in pairs(held) do
		connection:Disconnect()
	end
	table.clear(held)
	updateDrive()
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then
		return
	end
	local control = controlFor(input)
	if control and not held[control] then
		held[control] = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if input.UserInputState == Enum.UserInputState.Cancel then
				release(control)
			end
		end)
		updateDrive()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local control = controlFor(input)
	if control then
		release(control)
	end
end)

UserInputService.WindowFocusReleased:Connect(releaseAll)
UserInputService.TextBoxFocused:Connect(releaseAll)
GuiService.MenuOpened:Connect(releaseAll)
