local DesktopHud = {}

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

	if image and image ~= "" then
		frame.BackgroundTransparency = 1
		local skin = layout(Instance.new("ImageLabel"), frame, "NineSlice", 0, 0, 1, 1)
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

	return frame
end

local function text(parent, name, value, x, y, width, height, color, button)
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
	limit.MaxTextSize = 38
	limit.Parent = label
	return label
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

-- Supply Roblox image IDs after importing the transparent PNGs from Assets/UI/Desktop.
-- The returned controls are wired by the client that owns gameplay state.
function DesktopHud.create(gui, images)
	images = images or {}
	local root = layout(Instance.new("Frame"), gui, "DesktopHud", 0, 0, 1, 1)
	root.BackgroundTransparency = 1
	local topRight = Vector2.new(1, 0)
	local middleRight = Vector2.new(1, 0.5)
	local bottomRight = Vector2.new(1, 1)
	local region = surface(root, "Region", 0.0125, 0.0213, 0.2630, 0.1019, nil, "Panel", images.Panel)
	local location = text(region, "Location", "Pine Junction · Lv. 1", 0.10, 0.13, 0.80, 0.41, white)
	local setXP = meter(region, "Progress", 0.11, 0.64, 0.78, 0.17, sky, false)
	local money = surface(root, "Currency", 0.985, 0.0213, 0.2141, 0.1019, topRight, "Panel", images.Panel)
	local coins = text(money, "Coins", "0 Münzen", 0.10, 0.14, 0.80, 0.69, gold)
	local cargo = surface(root, "Capacity", 0.0130, 0.2213, 0.0521, 0.4519, nil, "Panel", images.Panel)
	local cargoText = text(cargo, "Cargo", "0", 0.12, 0.04, 0.76, 0.10, white)
	local setCargo = meter(cargo, "Amount", 0.22, 0.18, 0.56, 0.68, green, true)

	local building = surface(root, "Building", 0.9828, 0.5426, 0.2391, 0.3278, middleRight, "Panel", images.Panel)
	building.Visible = false
	local buildingName = text(building, "Title", "Wald-Bank", 0.08, 0.09, 0.84, 0.20, white)
	local benefit = text(building, "Benefit", "+20 % Verkaufserlös", 0.08, 0.34, 0.84, 0.14, green)
	local price = text(building, "Price", "250 Münzen + 10 Bretter", 0.08, 0.51, 0.84, 0.14, gold)
	local buildFace = surface(building, "BuildAction", 0.07, 0.72, 0.86, 0.21, nil, "Action", images.Action)
	local build = text(buildFace, "Build", "Bauen", 0.06, 0.08, 0.88, 0.75, white, true)

	local nav = layout(Instance.new("Frame"), root, "Navigation", 0.4615, 0.9583, 0.6063, 0.1269, Vector2.new(0.5, 1))
	nav.BackgroundTransparency = 1
	local controls = {}
	for index, item in ipairs({ { "Saws", "SÄGEN" }, { "Town", "STADT" }, { "Orders", "AUFTRÄGE" } }) do
		local cell = surface(nav, item[1], (index - 1) * 0.34, 0, 0.32, 1, nil, "Action", images.Action)
		controls[item[1]] = text(cell, "Button", item[2], 0.08, 0.11, 0.84, 0.72, white, true)
	end
	local cameraFace = surface(root, "Camera", 0.9823, 0.9509, 0.1755, 0.0917, bottomRight, "Panel", images.Panel)
	controls.Camera = text(cameraFace, "Button", "Kamera · Diorama", 0.07, 0.12, 0.86, 0.70, white, true)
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
