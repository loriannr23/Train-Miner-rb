local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local iconAtlas = require(script.Parent:WaitForChild("HudIconAtlas"))

local player = Players.LocalPlayer
local root = ReplicatedStorage:WaitForChild("TrainMiner")
local purchase = root:WaitForChild("BuyUpgrade")
local font = Enum.Font.GothamBlack
local ink = Color3.fromRGB(24, 29, 39)
local white = Color3.fromRGB(255, 253, 226)

local function create(class, parent, properties)
	local object = Instance.new(class)
	for key, value in pairs(properties) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function panel(object, color)
	object.BackgroundColor3 = color
	create("UICorner", object, {CornerRadius = UDim.new(0, 8)})
	create("UIStroke", object, {Color = ink, Thickness = 2})
	return object
end

local function label(parent, text, size, position, color)
	return create("TextLabel", parent, {
		Text = text, Size = size, Position = position, BackgroundTransparency = 1,
		TextColor3 = color or white, TextStrokeColor3 = ink, TextStrokeTransparency = 0.28,
		TextScaled = true, Font = font,
	})
end

local function icon(parent, name, size, position)
	local image = create("ImageLabel", parent, {
		Name = name, BackgroundTransparency = 1, Size = size, Position = position,
		ScaleType = Enum.ScaleType.Fit,
	})
	iconAtlas.apply(image, name)
	return image
end

local function compact(value)
	if value == nil then return "–" end
	local magnitude = math.abs(value)
	local divisor, suffix = 1, ""
	for _, unit in ipairs({{1e12, "T"}, {1e9, "B"}, {1e6, "M"}, {1e3, "K"}}) do
		if magnitude >= unit[1] then
			divisor, suffix = unit[1], unit[2]
			break
		end
	end
	if divisor == 1 then return tostring(value) end
	return string.format("%.1f", value / divisor):gsub("%.0$", "") .. suffix
end

local hud = create("ScreenGui", player:WaitForChild("PlayerGui"), {
	Name = "TrainMinerHUD", ResetOnSpawn = false, DisplayOrder = 10,
})
local coins = panel(create("Frame", hud, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.045),
	Size = UDim2.fromOffset(130, 34),
}), Color3.fromRGB(48, 58, 38))
icon(coins, "Coin", UDim2.fromOffset(32, 28), UDim2.fromOffset(4, 3))
local balance = label(coins, "–", UDim2.new(1, -42, 1, -8), UDim2.fromOffset(38, 4))

local cargo = panel(create("Frame", hud, {
	AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 18, 0.48, 0),
	Size = UDim2.new(0, 26, 0.38, 0),
}), Color3.fromRGB(65, 85, 120))
cargo.ClipsDescendants = false
local fill = create("Frame", cargo, {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
	Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.fromRGB(116, 185, 235),
	BorderSizePixel = 0,
})
local cargoText = label(cargo, "–", UDim2.fromOffset(102, 22), UDim2.fromScale(0.5, 0.5))
cargoText.AnchorPoint = Vector2.new(0.5, 0.5)
cargoText.Rotation = -90
icon(cargo, "Train", UDim2.fromOffset(26, 26), UDim2.fromOffset(0, -28))

local hint = label(hud, "HOLD TO MOVE", UDim2.fromScale(0.65, 0.12), UDim2.fromScale(0.175, 0.43))
hint.TextStrokeTransparency = 1
create("UIStroke", hint, {ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Color = ink, Thickness = 3})
local pointer = icon(hud, "Hand", UDim2.fromScale(0.12, 0.16), UDim2.fromScale(0.65, 0.38))
local pulse = create("UIScale", pointer, {Scale = 1})
TweenService:Create(pulse, TweenInfo.new(0.65, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Scale = 0.82}):Play()
hint:GetPropertyChangedSignal("Visible"):Connect(function()
	pointer.Visible = hint.Visible
end)
script.Parent:GetAttributeChangedSignal("TrainMinerDriving"):Connect(function()
	if script.Parent:GetAttribute("TrainMinerDriving") then hint.Visible = false end
end)

local tray = create("Frame", hud, {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.916),
	Size = UDim2.fromScale(0.74, 0.19), BackgroundTransparency = 1,
})
create("UISizeConstraint", tray, {MaxSize = Vector2.new(600, 135), MinSize = Vector2.new(260, 72)})
create("UIListLayout", tray, {
	FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0.025, 0), SortOrder = Enum.SortOrder.LayoutOrder,
})
local cards = {}
for order, def in ipairs({
	{"AddWagon", "ADD"}, {"Merge", "MERGE"}, {"Speed", "SPEED"}, {"Capacity", "CAPACITY"},
}) do
	local kind, name = table.unpack(def)
	local button = panel(create("TextButton", tray, {
		LayoutOrder = order, Size = UDim2.fromScale(0.225, 1), Text = "", AutoButtonColor = true,
	}), Color3.fromRGB(106, 126, 156))
	label(button, name, UDim2.fromScale(0.9, 0.18), UDim2.fromScale(0.05, 0.06))
	icon(button, kind, UDim2.fromScale(0.84, 0.52), UDim2.fromScale(0.08, 0.19))
	local pricePill = panel(create("Frame", button, {
		Size = UDim2.fromScale(0.82, 0.23), Position = UDim2.fromScale(0.09, 0.72),
	}), Color3.fromRGB(44, 55, 73))
	icon(pricePill, "Coin", UDim2.fromScale(0.29, 0.95), UDim2.fromScale(0.03, 0.025))
	local price = label(pricePill, "–", UDim2.fromScale(0.66, 0.86), UDim2.fromScale(0.30, 0.07), Color3.fromRGB(255, 173, 51))
	local levelPill = panel(create("Frame", button, {
		Size = UDim2.fromScale(0.9, 0.23), Position = UDim2.fromScale(0.05, 1.04),
	}), Color3.fromRGB(46, 58, 78))
	local level = label(levelPill, "–", UDim2.fromScale(0.94, 0.85), UDim2.fromScale(0.03, 0.075))
	cards[kind] = { button = button, price = price, level = level }
	local pending = false
	button.Activated:Connect(function()
		if not button.Interactable or pending then return end
		pending = true
		local ok, message = pcall(purchase.InvokeServer, purchase, kind)
		pending = false
		if not ok then warn("Train Miner upgrade request failed", message) end
	end)
end

local function refresh()
	local currentCoins = player:GetAttribute("Coins")
	local count = player:GetAttribute("CargoCount")
	local maximum = player:GetAttribute("CargoMax")
	local unlimited = player:GetAttribute("CapacityState") == "ACTIVE"
	balance.Text = compact(currentCoins)
	cargoText.Text = compact(count) .. "/" .. (if unlimited then "∞" else compact(maximum))
	fill.Size = UDim2.fromScale(1, if unlimited then 1 else math.clamp((count or 0) / math.max(1, maximum or 1), 0, 1))
	for kind, card in pairs(cards) do
		local price = player:GetAttribute(kind .. "Price")
		local level = player:GetAttribute(kind .. "Level")
		local canMerge = kind ~= "Merge" or player:GetAttribute("CanMerge") == true
		card.price.Text = if price ~= nil then compact(price) else if level == nil then "–" else "MAX"
		card.level.Text = if level == nil then "–" else "lvl" .. (level + 1)
		if kind == "AddWagon" and level ~= nil then
			local progress = player:GetAttribute("AddWagonProgress")
			local step = player:GetAttribute("AddWagonStep")
			if progress ~= nil and step ~= nil then
				local addLevel = player:GetAttribute("AddWagonTier") or 1
				card.level.Text = string.format("lvl%d  %d/%d", addLevel, progress + 1, step)
			end
		end
		local available = price ~= nil and canMerge and currentCoins ~= nil and currentCoins >= price
		card.button.Interactable = available
		card.button.BackgroundColor3 = if available then Color3.fromRGB(106, 126, 156) else Color3.fromRGB(75, 88, 105)
	end
end

local function observe(attribute)
	player:GetAttributeChangedSignal(attribute):Connect(refresh)
end

for _, attribute in ipairs({"Coins", "CargoCount", "CargoMax", "CapacityState", "AddWagonTier", "AddWagonProgress", "AddWagonStep", "CanMerge"}) do
	observe(attribute)
end
for kind in pairs(cards) do
	observe(kind .. "Price")
	observe(kind .. "Level")
end
refresh()

local meadowFocus = Vector3.new(236, 0, 244)
local overview = false

local function updateCamera()
	local camera = workspace.CurrentCamera
	if not camera then return end
	local train = workspace:FindFirstChild("MeadowTrain")
	local locomotive = train and train:FindFirstChild("Locomotive")
	local focus = if not overview and locomotive then locomotive:GetPivot().Position else meadowFocus
	local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local distance = 64 / (math.tan(math.rad(17)) * math.max(aspect, 1))
	local direction = Vector3.new(42, 142, 45).Unit
	local offset = if overview then Vector3.new(430, 1090, 430) else direction * distance
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 34
	camera.CFrame = CFrame.lookAt(focus + offset, focus)
	camera.Focus = CFrame.new(focus)
end

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(updateCamera)
RunService:BindToRenderStep("TrainMinerCamera", Enum.RenderPriority.Camera.Value + 1, function()
	updateCamera()
end)
updateCamera()

local function menuButton(name, y)
	local button = panel(create("TextButton", hud, {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 13, y, 0),
		Size = UDim2.fromOffset(42, 42), Text = if iconAtlas.available then "" else name, TextColor3 = ink,
		TextScaled = true, Font = font,
	}), Color3.fromRGB(199, 217, 236))
	button:FindFirstChildOfClass("UIStroke").ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	icon(button, name, UDim2.fromScale(0.86, 0.86), UDim2.fromScale(0.07, 0.07))
	return button
end

local settingsButton = menuButton("Settings", 0.18)
local mapButton = menuButton("Map", 0.79)
mapButton.Activated:Connect(function()
	overview = not overview
	updateCamera()
end)

local settings = panel(create("Frame", hud, {
	Position = UDim2.new(0, 66, 0.18, -21), Size = UDim2.fromOffset(176, 52), Visible = false,
}), Color3.fromRGB(71, 89, 118))
local toggleHint = create("TextButton", settings, {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "Drive hint: ON",
	Font = font, TextColor3 = white, TextSize = 15,
})
local showHint = true
settingsButton.Activated:Connect(function()
	settings.Visible = not settings.Visible
end)
toggleHint.Activated:Connect(function()
	showHint = not showHint
	hint.Visible = showHint
	toggleHint.Text = if showHint then "Drive hint: ON" else "Drive hint: OFF"
end)

local activateBooster = root:FindFirstChild("ActivateBooster")
if activateBooster then
	local ribbon = create("Frame", hud, {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.721),
		Size = UDim2.fromScale(0.72, 0.065), BackgroundTransparency = 1,
	})
	create("UISizeConstraint", ribbon, {MaxSize = Vector2.new(560, 42)})
	create("UIListLayout", ribbon, {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0.015, 0), SortOrder = Enum.SortOrder.LayoutOrder,
	})
	local boosters = {}
	for order, def in ipairs({
		{"Damage", "3× DAMAGE"}, {"Money", "3× COINS"}, {"Capacity", "∞ CARGO"},
		{"ExtraWagons", "+5 WAGONS"}, {"TNT", "TNT"},
	}) do
		local kind, title = table.unpack(def)
		local button = panel(create("TextButton", ribbon, {
			LayoutOrder = order, Size = UDim2.fromScale(0.182, 1), Text = title,
			TextScaled = true, TextColor3 = white, Font = font, Visible = false,
		}), Color3.fromRGB(86, 107, 141))
		local pending = false
		button.Activated:Connect(function()
			if pending or not button.Interactable then return end
			pending = true
			local ok, message = pcall(activateBooster.InvokeServer, activateBooster, kind)
			pending = false
			if not ok then warn("Train Miner booster request failed", message) end
		end)
		boosters[kind] = {button = button, title = title}
	end

	local function refreshBoosters()
		local now = workspace:GetServerTimeNow()
		for kind, entry in pairs(boosters) do
			local state = player:GetAttribute(kind .. "State")
			local count = if kind == "TNT" then player:GetAttribute("TNTCount") or 0 else 0
			local offer = state == "OFFER" and kind ~= "TNT"
			local timer = player:GetAttribute(kind .. (if offer then "OfferUntil" else "ActiveUntil"))
			entry.button.Visible = count > 0 or offer or state == "ACTIVE"
			entry.button.Interactable = count > 0 or offer
			entry.button.Text = if count > 0 then "TNT ×" .. count else
				entry.title .. "  " .. math.max(0, math.ceil((timer or now) - now)) .. "s"
		end
	end

	task.spawn(function()
		while hud.Parent do
			refreshBoosters()
			task.wait(0.25)
		end
	end)
end
