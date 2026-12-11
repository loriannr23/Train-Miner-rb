local DesktopHud = {}
local assets = require(script.Parent.DesktopHudAssets)

local scale = UDim2.fromScale
local navy = Color3.fromHex("081A2C")
local white = Color3.fromHex("FAFBFF")
local gold = Color3.fromHex("FED248")
local sky = Color3.fromHex("36CDF5")
local green = Color3.fromHex("76EB0A")
local skins = {
	Action = { Color3.fromHex("018BFE"), Color3.fromHex("0071EB") },
	Panel = { Color3.fromHex("173A58"), Color3.fromHex("0F243C") },
}

local function layout(object, parent, name, x, y, width, height, anchor)
	object.Name = name
	object.Size = scale(width, height)
	object.Position = scale(x, y)
	object.AnchorPoint = anchor or Vector2.zero
	object.Parent = parent
	return object
end

local function rounding(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(radius, 0)
	corner.Parent = object
end

local function surface(parent, name, x, y, width, height, anchor, kind, image)
	local frame = layout(Instance.new("Frame"), parent, name, x, y, width, height, anchor)
	frame.BackgroundColor3 = navy
	frame.BorderSizePixel = 0
	rounding(frame, 0.15)

	local skin
	if image then
		skin = layout(Instance.new("ImageLabel"), frame, "NineSlice", 0, 0, 1, 1)
		skin.BackgroundTransparency = 1
		skin.Image = image
		skin.ScaleType = Enum.ScaleType.Slice
		skin.SliceCenter = Rect.new(20, 20, 76, 76)
	else
		local face = layout(Instance.new("Frame"), frame, "Face", 0.015, 0.035, 0.97, 0.88)
		face.BackgroundColor3 = Color3.new(1, 1, 1)
		face.BorderSizePixel = 0
		rounding(face, 0.13)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = ColorSequence.new(skins[kind][1], skins[kind][2])
		gradient.Parent = face
	end

	return frame, skin
end

local function icon(parent, name, x, y, width, height)
	local glyph = layout(Instance.new("ImageLabel"), parent, name, x, y, width, height, Vector2.new(0.5, 0.5))
	glyph.BackgroundTransparency = 1
	glyph.Image = assets.Icons[name]
	glyph.ScaleType = Enum.ScaleType.Fit
	glyph.ZIndex = parent.ZIndex + 1
	return glyph
end

local function buttonStates(button, skin, rest)
	if not skin then return end
	local hovering = false
	local pressed = false
	local function refresh()
		skin.Image = not button.Interactable and assets.Skins.Disabled
			or pressed and assets.Skins.Pressed
			or hovering and assets.Skins.Hover
			or rest
		button.TextColor3 = hovering and button.Interactable and not pressed
			and Color3.fromHex("201912") or white
	end
	button.AutoButtonColor = false
	button.MouseEnter:Connect(function()
		hovering = true
		refresh()
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		pressed = false
		refresh()
	end)
	button.MouseButton1Down:Connect(function()
		pressed = true
		refresh()
	end)
	button.MouseButton1Up:Connect(function()
		pressed = false
		refresh()
	end)
	button:GetPropertyChangedSignal("Interactable"):Connect(refresh)
end

local function text(parent, name, value, x, y, width, height, color, button, maxSize)
	local class = button and "TextButton" or "TextLabel"
	local label = layout(Instance.new(class), parent, name, x, y, width, height)
	label.BackgroundTransparency = 1
	label.Text = value
	label.TextColor3 = color
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.ZIndex = parent.ZIndex + 1
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 10
	limit.MaxTextSize = maxSize or 38
	limit.Parent = label
	return label
end

local function iconButton(parent, name, value, glyph, maxSize)
	local button = text(parent, name, value, 0, 0, 1, 0.92, white, true, maxSize)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.26, 0)
	padding.PaddingRight = UDim.new(0.06, 0)
	padding.Parent = button
	icon(parent, glyph, 0.15, 0.46, 0.22, 0.66)
	return button
end

local function meter(parent, name, x, y, width, height, color, vertical)
	local track = layout(Instance.new("Frame"), parent, name, x, y, width, height)
	track.BorderSizePixel = 0
	track.BackgroundColor3 = navy
	rounding(track, 0.20)
	local fill = layout(Instance.new("Frame"), track, "Fill", 0, vertical and 1 or 0, 0, 0,
		vertical and Vector2.new(0, 1) or Vector2.zero)
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = color
	rounding(fill, 0.20)
	return function(value, maximum)
		local fraction = maximum > 0 and math.clamp(value / maximum, 0, 1) or 0
		fill.Size = vertical and scale(1, fraction) or scale(fraction, 1)
	end
end

-- A place can override the two primary skins with its own uploaded copies.
-- The returned controls are wired by the client that owns gameplay state.
function DesktopHud.create(gui, images)
	images = images or {}
	local panelImage = images.Panel and images.Panel ~= "" and images.Panel or assets.Skins.Panel
	local actionImage = images.Action and images.Action ~= "" and images.Action or assets.Skins.Default
	local root = layout(Instance.new("Frame"), gui, "DesktopHud", 0, 0, 1, 1)
	root.BackgroundTransparency = 1
	local topRight = Vector2.new(1, 0)
	local middleRight = Vector2.new(1, 0.5)
	local bottomRight = Vector2.new(1, 1)
	local region = surface(root, "Region", 0.0125, 0.0213, 0.2630, 0.1019, nil, "Panel", panelImage)
	icon(region, "Locomotive", 0.11, 0.45, 0.17, 0.71)
	local location = text(region, "Location", "Pine Junction · Lv. 1", 0.23, 0.13, 0.73, 0.41, white)
	location.TextXAlignment = Enum.TextXAlignment.Left
	local setXP = meter(region, "Progress", 0.23, 0.64, 0.72, 0.17, sky, false)
	local money = surface(root, "Currency", 0.985, 0.0213, 0.2141, 0.1019, topRight, "Panel", panelImage)
	icon(money, "Coin", 0.13, 0.44, 0.19, 0.69)
	local coins = text(money, "Coins", "0 Münzen", 0.25, 0.13, 0.71, 0.65, white, false, 20)
	coins.TextXAlignment = Enum.TextXAlignment.Left
	local cargo = surface(root, "Capacity", 0.0130, 0.2213, 0.0521, 0.4519, nil, "Panel", panelImage)
	icon(cargo, "Capacity", 0.5, 0.10, 0.76, 0.16)
	local cargoText = text(cargo, "Cargo", "0", 0.08, 0.21, 0.84, 0.16, white)
	local setCargo = meter(cargo, "Amount", 0.23, 0.40, 0.54, 0.51, green, true)

	local building = surface(root, "Building", 0.9828, 0.5426, 0.2391, 0.3278, middleRight, "Panel", panelImage)
	building.Visible = false
	icon(building, "Building", 0.16, 0.18, 0.21, 0.26)
	local buildingName = text(building, "Title", "Wald-Bank", 0.28, 0.08, 0.65, 0.20, white)
	buildingName.TextXAlignment = Enum.TextXAlignment.Left
	local benefit = text(building, "Benefit", "+20 % Verkaufserlös", 0.08, 0.33, 0.84, 0.14, green)
	benefit.TextXAlignment = Enum.TextXAlignment.Left
	icon(building, "Log", 0.11, 0.57, 0.10, 0.12)
	local price = text(building, "Price", "250 Münzen + 10 Bretter", 0.18, 0.50, 0.75, 0.14, gold)
	price.TextXAlignment = Enum.TextXAlignment.Left
	local buildFace, buildSkin = surface(building, "BuildAction", 0.055, 0.72, 0.89, 0.22, nil, "Action", actionImage)
	local build = iconButton(buildFace, "Build", "Bauen", "Hammer", 27)
	buttonStates(build, buildSkin, actionImage)

	local nav = layout(Instance.new("Frame"), root, "Navigation", 0.4615, 0.9583, 0.6063, 0.1269, Vector2.new(0.5, 1))
	nav.BackgroundTransparency = 1
	local controls = {}
	for index, item in ipairs({ { "Saws", "SÄGEN", "Saw" }, { "Town", "STADT", "Building" }, { "Orders", "AUFTRÄGE", "Orders" } }) do
		local cell, skin = surface(nav, item[1], (index - 1) * 0.34, 0, 0.32, 1, nil, "Action", actionImage)
		local button = iconButton(cell, "Button", item[2], item[3], 25)
		controls[item[1]] = button
		buttonStates(button, skin, actionImage)
	end
	local cameraFace, cameraSkin = surface(root, "Camera", 0.9823, 0.9509, 0.1755, 0.0917, bottomRight, "Panel", panelImage)
	controls.Camera = iconButton(cameraFace, "Button", "Kamera · Diorama", "Camera", 19)
	buttonStates(controls.Camera, cameraSkin, panelImage)
	controls.Build = build
	return {
		Root = root,
		Controls = controls,
		Location = location,
		Coins = coins,
		Cargo = cargoText,
		SetXP = setXP,
		SetCargo = setCargo,
		Building = building,
		BuildingName = buildingName,
		Benefit = benefit,
		Price = price,
	}
end

return DesktopHud
