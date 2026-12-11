local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local package = ReplicatedStorage:WaitForChild("TrainMiner")
local shared = package:WaitForChild("Shared")
local Config = require(shared:WaitForChild("GameConfig"))
local DesktopHud = require(shared:WaitForChild("DesktopHud"))
local remotes = package:WaitForChild("Remotes")
local request = remotes:WaitForChild("Request")
local stateUpdate = remotes:WaitForChild("StateUpdate")
local gui = Instance.new("ScreenGui")
gui.Name = "TrainMinerHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

local desktop = not UserInputService.TouchEnabled or UserInputService.KeyboardEnabled
local desktopHud = desktop and DesktopHud.create(gui, {
	Panel = script:GetAttribute("DesktopPanelImage"),
	Action = script:GetAttribute("DesktopActionImage"),
}) or nil

local palette = {
	Ink = Color3.fromRGB(20, 54, 76), Teal = Color3.fromRGB(34, 132, 163),
	Sky = Color3.fromRGB(71, 193, 224), Gold = Color3.fromRGB(255, 190, 61),
	Cream = Color3.fromRGB(255, 247, 218), White = Color3.fromRGB(255, 255, 255),
}

local function round(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 14)
	corner.Parent = object
	local stroke = Instance.new("UIStroke")
	stroke.Color = palette.Ink
	stroke.Thickness = 2.5
	stroke.Transparency = 0.12
	stroke.Parent = object
end

local function label(parent, text, size, position, dimensions, fontSize)
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Text = text
	item.TextColor3 = palette.White
	item.TextStrokeTransparency = 0.75
	item.Font = Enum.Font.GothamBold
	item.TextSize = fontSize or 20
	item.Size = dimensions
	item.Position = position
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.Parent = parent
	return item
end

local header = Instance.new("Frame")
header.Name = "ResourceHeader"
header.Size = UDim2.new(0, 360, 0, 72)
header.Position = UDim2.new(0.025, 0, 0.035, 0)
header.BackgroundColor3 = palette.Teal
header.Parent = gui
round(header, 18)
header.Visible = not desktop
local stats = label(header, "🪙 0      ⭐ LEVEL 1", UDim2.fromScale(1, 1), UDim2.fromOffset(18, 0), UDim2.new(1, -30, 0.55, 0), 19)
local plankLabel = label(header, "📦 Ladung 0     🪵 Bretter 0", UDim2.fromScale(1, 1), UDim2.fromOffset(18, 36), UDim2.new(1, -30, 0.34, 0), 14)

local toast = Instance.new("TextLabel")
toast.Name = "Toast"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0.04, 0)
toast.Size = UDim2.new(0, 360, 0, 42)
toast.BackgroundColor3 = palette.Ink
toast.TextColor3 = palette.White
toast.Font = Enum.Font.GothamBold
toast.TextSize = 17
toast.Visible = false
toast.ZIndex = 10
toast.Parent = gui
round(toast, 13)

local panel = Instance.new("Frame")
panel.Name = "YardPanel"
panel.AnchorPoint = Vector2.new(1, 0.5)
panel.Position = UDim2.new(0.98, 0, 0.53, 0)
panel.Size = UDim2.new(0, 250, 0, 436)
panel.BackgroundColor3 = palette.Ink
panel.Parent = gui
round(panel, 20)
panel.Visible = not desktop
local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local function fitYardPanel()
	panelScale.Scale = math.min(1, gui.AbsoluteSize.Y * 0.88 / 436)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitYardPanel)
fitYardPanel()
local title = label(panel, "🚂  ZUG & STADT", UDim2.new(1, -24, 0, 32), UDim2.fromOffset(14, 12), UDim2.new(1, -28, 0, 32), 17)
local sawInfo = label(panel, "Sägen werden geladen …", UDim2.new(1, -24, 0, 26), UDim2.fromOffset(14, 46), UDim2.new(1, -28, 0, 26), 14)

local function button(parent, name, text, color, y, callback)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = text
	b.TextColor3 = palette.Ink
	b.Font = Enum.Font.GothamBold
	b.TextSize = 16
	b.Size = UDim2.new(1, -24, 0, 43)
	b.Position = UDim2.fromOffset(12, y)
	b.BackgroundColor3 = color
	b.AutoButtonColor = true
	b.Parent = parent
	round(b, 12)
	b.Activated:Connect(callback)
	return b
end

local rollText = ("Säge rollen · %d Münzen"):format(Config.RollCost)
local yardRoll = button(panel, "RollSaw", rollText, palette.Gold, 81, function() request:FireServer("Roll") end)
button(panel, "OpenInventory", "Sägen-Inventar", palette.Sky, 132, function()
	panel.Visible = false
	gui:WaitForChild("SawInventory").Visible = true
end)
local yardBest = button(panel, "EquipBestSaw", "Beste Säge ausrüsten", palette.Sky, 183, function() request:FireServer("EquipBest") end)
button(panel, "BuildSawmill", "🪚  Sägewerk · 100 Münzen", palette.Cream, 234, function() request:FireServer("Build", "Sawmill") end)
button(panel, "BuildBank", "🏦  Bank · 250 + 10 Bretter", palette.Cream, 285, function() request:FireServer("Build", "TownBank") end)
button(panel, "BuildGym", "🏋  Fitness · 450 + 25 Bretter", palette.Cream, 336, function() request:FireServer("Build", "TownGym") end)

local cityButton = Instance.new("TextButton")
cityButton.Name = "BuildCasino"
cityButton.Text = "💎 Casino · Lv5 · 900 + 50 Bretter"
cityButton.TextColor3 = palette.Ink
cityButton.Font = Enum.Font.GothamBold
cityButton.TextSize = 14
cityButton.Size = UDim2.new(1, -24, 0, 36)
cityButton.Position = UDim2.fromOffset(12, 387)
cityButton.BackgroundColor3 = palette.Gold
cityButton.Parent = panel
round(cityButton, 11)
cityButton.Activated:Connect(function() request:FireServer("Build", "LuckyCasino") end)

local inventory = Instance.new("Frame")
inventory.Name = "SawInventory"
inventory.AnchorPoint = Vector2.new(0.5, 0.5)
inventory.Position = UDim2.fromScale(0.5, 0.5)
inventory.Size = UDim2.fromScale(0.9, 0.88)
inventory.BackgroundColor3 = palette.Ink
inventory.Visible = false
inventory.Parent = gui
round(inventory, 18)
-- Place this panel above the desktop navigation and building card.
inventory.ZIndex = 4

local inventoryLimit = Instance.new("UISizeConstraint")
inventoryLimit.MaxSize = Vector2.new(680, 525)
inventoryLimit.Parent = inventory

label(inventory, "Sägen-Inventar", UDim2.fromScale(1, 1), UDim2.fromOffset(16, 7), UDim2.new(1, -126, 0, 34), 21)
local closeInventory = button(inventory, "CloseInventory", "Schliessen", palette.Cream, 7, function()
	inventory.Visible = false
	panel.Visible = not desktop
end)
closeInventory.AnchorPoint = Vector2.new(1, 0)
closeInventory.Position = UDim2.new(1, -12, 0, 7)
closeInventory.Size = UDim2.fromOffset(100, 34)

local list = Instance.new("ScrollingFrame")
list.Name = "SawTiers"
list.Position = UDim2.fromOffset(12, 47)
list.Size = UDim2.new(1, -24, 1, -102)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.CanvasSize = UDim2.fromOffset(0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.ScrollBarThickness = 5
list.Parent = inventory

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 6)
layout.Parent = list

local rows = {}
for level, saw in ipairs(Config.Saws) do
	local row = Instance.new("Frame")
	row.Name = "SawTier" .. level
	row.LayoutOrder = level
	row.Size = UDim2.new(1, -8, 0, 94)
	row.BackgroundColor3 = palette.Teal
	row.Parent = list
	round(row, 10)

	local summary = label(row, "", UDim2.fromScale(1, 1), UDim2.fromOffset(10, 3), UDim2.new(1, -20, 0, 24), 15)
	summary.TextColor3 = saw.Color
	local detail = label(row, "", UDim2.fromScale(1, 1), UDim2.fromOffset(10, 26), UDim2.new(1, -20, 0, 22), 13)

	local equip = button(row, "Equip", "Ausrüsten", palette.Sky, 51, function()
		request:FireServer("Equip", level)
	end)
	equip.Size = UDim2.new(0.5, -15, 0, 36)
	local merge = button(row, "Merge", "Merge", palette.Gold, 51, function()
		request:FireServer("Merge", level)
	end)
	merge.Position = UDim2.new(0.5, 3, 0, 51)
	merge.Size = UDim2.new(0.5, -15, 0, 36)
	rows[level] = { Summary = summary, Detail = detail, Equip = equip, Merge = merge }
end

local inventoryRoll = button(inventory, "InventoryRoll", rollText, palette.Gold, 0, function() request:FireServer("Roll") end)
inventoryRoll.Position = UDim2.new(0, 12, 1, -47)
inventoryRoll.Size = UDim2.new(0.5, -15, 0, 39)
local autoMerge = button(inventory, "AutoMerge", "Auto-Merge", palette.Sky, 0, function() request:FireServer("Merge") end)
autoMerge.Position = UDim2.new(0.5, 3, 1, -47)
autoMerge.Size = UDim2.new(0.5, -15, 0, 39)

for _, item in ipairs(inventory:GetDescendants()) do
	if item:IsA("GuiObject") then item.ZIndex += 4 end
end

local disabledColor = Color3.fromRGB(166, 181, 187)
local function setAction(buttonInstance, enabled, color)
	buttonInstance.Interactable = enabled
	buttonInstance.AutoButtonColor = enabled
	buttonInstance.BackgroundColor3 = enabled and color or disabledColor
end

local function updateInventory(state)
	local ready = state ~= nil
	local anyMerge = false
	local canEquipBest = false
	for level, saw in ipairs(Config.Saws) do
		local entry = rows[level]
		local count = ready and (state.Saws[level] or 0) or 0
		local unlocked = ready and state.Level >= saw.UnlockLevel
		local equipped = ready and state.EquippedSaw == level
		local nextSaw = Config.Saws[level + 1]
		local mergeUnlocked = ready and nextSaw ~= nil and state.Level >= nextSaw.UnlockLevel
		local canMerge = unlocked and mergeUnlocked and count >= 2
		local canEquip = unlocked and count > 0 and not equipped

		entry.Summary.Text = ("Stufe %d · Schaden %d · %d im Bestand"):format(level, saw.Damage, count)
		if not ready then
			entry.Detail.Text = "Bestand wird geladen …"
		elseif not unlocked then
			entry.Detail.Text = ("Freigeschaltet ab Spielerlevel %d"):format(saw.UnlockLevel)
		elseif nextSaw and not mergeUnlocked then
			entry.Detail.Text = ("Merge ab Spielerlevel %d"):format(nextSaw.UnlockLevel)
		elseif nextSaw and count < 2 then
			entry.Detail.Text = "Für Merge brauchst du zwei Stück"
		else
			entry.Detail.Text = ""
		end
		entry.Equip.Text = equipped and "Ausgerüstet" or "Ausrüsten"
		entry.Merge.Text = nextSaw and ("Merge → Stufe %d"):format(level + 1) or "Max. Stufe"
		setAction(entry.Equip, canEquip, palette.Sky)
		setAction(entry.Merge, canMerge, palette.Gold)
		anyMerge = anyMerge or canMerge
		canEquipBest = canEquipBest or (canEquip and level > state.EquippedSaw)
	end

	local canRoll = ready and state.Coins >= Config.RollCost
	local rollLabel = ready and not canRoll and ("Benötigt %d Münzen"):format(Config.RollCost) or rollText
	yardRoll.Text = rollLabel
	inventoryRoll.Text = rollLabel
	setAction(yardRoll, canRoll, palette.Gold)
	setAction(inventoryRoll, canRoll, palette.Gold)
	setAction(yardBest, canEquipBest, palette.Sky)
	setAction(autoMerge, anyMerge, palette.Sky)
end
updateInventory(nil)

local buildingButtons = {
	{ Id = "Sawmill", Button = panel:FindFirstChild("BuildSawmill"), Name = "Sägewerk", Unlock = 1 },
	{ Id = "TownBank", Button = panel:FindFirstChild("BuildBank"), Name = "Wald-Bank", Unlock = 1 },
	{ Id = "TownGym", Button = panel:FindFirstChild("BuildGym"), Name = "Lok-Fitness", Unlock = 3 },
	{ Id = "LuckyCasino", Button = cityButton, Name = "Kristall-Casino", Unlock = 5 },
}

local cameraButton = Instance.new("TextButton")
cameraButton.Name = "CameraMode"
cameraButton.Text = "📷  Kamera: Diorama"
cameraButton.AnchorPoint = Vector2.new(0, 1)
cameraButton.Position = UDim2.new(0.025, 0, 0.97, 0)
cameraButton.Size = UDim2.new(0, 210, 0, 47)
cameraButton.BackgroundColor3 = palette.Gold
cameraButton.TextColor3 = palette.Ink
cameraButton.Font = Enum.Font.GothamBold
cameraButton.TextSize = 16
cameraButton.Parent = gui
round(cameraButton, 14)

cameraButton.Visible = not desktop

local cameraMode = 1
local cameraNames = { "Diorama", "Third Person", "First Person" }
local cameraConnection
local function setCameraMode()
	local camera = workspace.CurrentCamera
	if cameraConnection then cameraConnection:Disconnect(); cameraConnection = nil end
	if cameraMode == 1 then
		player.CameraMode = Enum.CameraMode.Classic
		camera.CameraType = Enum.CameraType.Scriptable
		cameraConnection = RunService.RenderStepped:Connect(function()
			local focus = Vector3.new(0, 0, 0)
			camera.CFrame = CFrame.lookAt(focus + Vector3.new(48, 58, 56), focus)
		end)
	elseif cameraMode == 2 then
		player.CameraMode = Enum.CameraMode.Classic
		camera.CameraType = Enum.CameraType.Custom
		player.CameraMinZoomDistance = 13
		player.CameraMaxZoomDistance = 36
	else
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		camera.CameraType = Enum.CameraType.Custom
	end
	cameraButton.Text = "📷  Kamera: " .. cameraNames[cameraMode]
	if desktopHud then desktopHud.Controls.Camera.Text = "Kamera · " .. cameraNames[cameraMode] end
end
local function cycleCamera()
	cameraMode = cameraMode % #cameraNames + 1
	setCameraMode()
end
cameraButton.Activated:Connect(cycleCamera)
setCameraMode()

local function playSound(name)
	local folder = SoundService:FindFirstChild("TrainMinerSounds")
	local sound = folder and folder:FindFirstChild(name)
	if sound and sound:IsA("Sound") and sound.SoundId ~= "" then
		local voice = sound:Clone()
		voice.Parent = SoundService
		voice:Play()
		Debris:AddItem(voice, 4)
	end
end

local soundNames = {
	OpenInventory = "UI_Open",
	RollSaw = "UI_Confirm", MergeSaw = "UI_Confirm", EquipBestSaw = "UI_Click", BuildSawmill = "UI_Open",
	BuildBank = "UI_Open", BuildGym = "UI_Open", BuildCasino = "UI_Open", CameraMode = "UI_Click",
}
for _, item in ipairs(panel:GetChildren()) do
	if item:IsA("TextButton") then item.Activated:Connect(function() playSound(soundNames[item.Name] or "UI_Click") end) end
end
closeInventory.Activated:Connect(function() playSound("UI_Click") end)
cameraButton.Activated:Connect(function() playSound("UI_Click") end)

if desktopHud then desktopHud.Cargo.Parent.Amount.Visible = false end

local latestState
local selectedBuilding
local function updateBuildingCard()
	if not desktopHud or not selectedBuilding then return end
	local info = selectedBuilding
	desktopHud.BuildingName.Text = info.Label
	desktopHud.Benefit.Text = info.Bonus
	desktopHud.Price.Text = ("%d Münzen · %d Bretter"):format(info.Cost, info.MaterialCost or 0)
	local build = desktopHud.Controls.Build
	local state = latestState
	local built = state and state.Buildings[info.Id]
	local unlocked = state and state.Level >= info.UnlockLevel
	local affordable = state and state.Coins >= info.Cost and (state.Planks or 0) >= (info.MaterialCost or 0)
	build.Interactable = not not (state and not built and unlocked and affordable)
	if not state then
		build.Text = "Lädt …"
	elseif built then
		build.Text = "Gebaut"
	elseif not unlocked then
		build.Text = ("Ab Level %d"):format(info.UnlockLevel)
	elseif not affordable then
		build.Text = "Material fehlt"
	else
		build.Text = "Bauen"
	end
end

if desktopHud then
	local buildingList = {}
	local seen = {}
	-- Prefer the later full definition if an older config also contains the bank placeholder.
	for index = #Config.Buildings, 1, -1 do
		local info = Config.Buildings[index]
		if not seen[info.Id] then
			table.insert(buildingList, 1, info)
			seen[info.Id] = true
		end
	end
	local buildingIndex = 0
	local function showBuilding(index)
		buildingIndex = index
		selectedBuilding = buildingList[index]
		desktopHud.Building.Visible = selectedBuilding ~= nil
		updateBuildingCard()
	end
	desktopHud.Controls.Saws.Activated:Connect(function()
		desktopHud.Building.Visible = false
		inventory.Visible = not inventory.Visible
		playSound("UI_Open")
	end)
	desktopHud.Controls.Town.Text = "STADT · WEITER"
	desktopHud.Controls.Town.Activated:Connect(function()
		inventory.Visible = false
		if buildingIndex == #buildingList and desktopHud.Building.Visible then
			buildingIndex = 0
			desktopHud.Building.Visible = false
		else
			showBuilding(buildingIndex % #buildingList + 1)
		end
	end)
	desktopHud.Controls.Orders.Text = "NÄCHSTER BAU"
	desktopHud.Controls.Orders.Activated:Connect(function()
		inventory.Visible = false
		for i, info in ipairs(buildingList) do
			if not latestState or not latestState.Buildings[info.Id] then
				showBuilding(i)
				return
			end
		end
		showBuilding(1)
	end)
	desktopHud.Controls.Camera.Activated:Connect(function()
		cycleCamera()
		playSound("UI_Click")
	end)
	desktopHud.Controls.Build.Activated:Connect(function()
		if selectedBuilding and desktopHud.Controls.Build.Interactable then
			request:FireServer("Build", selectedBuilding.Id)
		end
	end)
end

local function burst(position, resourceType, isBreak)
	local colors = { Tree = Color3.fromRGB(255, 191, 86), Stone = Color3.fromRGB(164, 194, 207), Crystal = Color3.fromRGB(74, 224, 245) }
	local color = resourceType == "Coin" and palette.Gold or colors[resourceType] or palette.Gold
	local count = isBreak and 12 or 5
	for index = 1, count do
		local chip = Instance.new("Part")
		chip.Name = "HarvestSpark"
		chip.Shape = index % 3 == 0 and Enum.PartType.Ball or Enum.PartType.Block
		chip.Size = Vector3.new(0.24, 0.24, 0.24)
		chip.Material = Enum.Material.Neon
		chip.Color = color
		chip.Anchored = true
		chip.CanCollide = false
		chip.CFrame = CFrame.new(position + Vector3.new(0, 1.5, 0))
		chip.Parent = workspace
		local angle = index / count * math.pi * 2
		local destination = chip.Position + Vector3.new(math.cos(angle) * (isBreak and 3.2 or 1.7), math.random(12, 34) / 10, math.sin(angle) * (isBreak and 3.2 or 1.7))
		TweenService:Create(chip, TweenInfo.new(isBreak and 0.58 or 0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = destination, Transparency = 1, Size = Vector3.zero }):Play()
		Debris:AddItem(chip, 0.7)
	end
end

local lastUiSound = 0
local toastRevision = 0
stateUpdate.OnClientEvent:Connect(function(state, message)
	latestState = state
	if desktopHud then
		desktopHud.Location.Text = ("Pine Junction · Lv. %d"):format(state.Level)
		desktopHud.Coins.Text = ("%d Münzen · %d Bretter"):format(state.Coins, state.Planks or 0)
		local capacity = state.CargoCapacity
		local hasCapacity = typeof(capacity) == "number" and capacity > 0
		desktopHud.Cargo.Text = hasCapacity and ("%d/%d"):format(state.Cargo, capacity) or tostring(state.Cargo)
		desktopHud.Cargo.Parent.Amount.Visible = hasCapacity
		desktopHud.SetXP(state.XP, state.Level * 80)
		if hasCapacity then desktopHud.SetCargo(state.Cargo, capacity) end
		updateBuildingCard()
	end
	stats.Text = ("🪙 %d      ⭐ LEVEL %d · %d/%d XP"):format(state.Coins, state.Level, state.XP, state.Level * 80)
	plankLabel.Text = ("📦 Ladung %d     🪵 Bretter %d"):format(state.Cargo, state.Planks or 0)
	local sawLevel = state.EquippedSaw
	local saw = Config.Saws[sawLevel] or Config.Saws[1]
	local damage = saw.Damage
	sawInfo.Text = ("Säge Lv. %d · Schaden %d · Anzahl %d"):format(sawLevel, damage, state.Saws[sawLevel] or 0)
	updateInventory(state)
	for _, entry in ipairs(buildingButtons) do
		if state.Buildings[entry.Id] then
			entry.Button.Text = "✅ " .. entry.Name .. " gebaut"
			entry.Button.Active = false
			entry.Button.AutoButtonColor = false
			entry.Button.BackgroundColor3 = palette.Sky
		elseif state.Level < entry.Unlock then
			entry.Button.Text = ("🔒 %s · Level %d"):format(entry.Name, entry.Unlock)
			entry.Button.Active = false
			entry.Button.AutoButtonColor = false
			entry.Button.BackgroundColor3 = Color3.fromRGB(155, 171, 177)
		else
			entry.Button.Active = true
			entry.Button.AutoButtonColor = true
		end
	end
	if message then
		toast.Text = message
		toast.Visible = true
		toastRevision += 1
		local revision = toastRevision
		task.delay(2.6, function()
			if revision == toastRevision then toast.Visible = false end
		end)
		if os.clock() - lastUiSound > 0.35 then
			local failed = string.find(message, "Dir fehlen", 1, true) or string.find(message, "Du brauchst", 1, true) or string.find(message, "gesperrt", 1, true)
			playSound(failed and "UI_Error" or "UI_Confirm")
			lastUiSound = os.clock()
		end
	end
end)

remotes:WaitForChild("Effect").OnClientEvent:Connect(function(effectName, resourceType, position)
	if effectName == "Hit" then
		local soundName = ({ Tree = "Resource_WoodHit", Stone = "Resource_StoneHit", Crystal = "Resource_CrystalHit" })[resourceType]
		if soundName then playSound(soundName) end
		burst(position, resourceType, false)
	elseif effectName == "Break" then
		local soundName = ({ Tree = "Resource_WoodBreak", Stone = "Resource_StoneHit", Crystal = "Resource_CrystalHit" })[resourceType]
		if soundName then playSound(soundName) end
		burst(position, resourceType, true)
	elseif effectName == "Collect" then
		burst(position, "Coin", true)
	end
end)

request:FireServer("Sync")

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.C then
		cycleCamera()
		playSound("UI_Click")
	end
end)
