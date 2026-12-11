local function ground(parent, size, position, color)
	local tile = Instance.new("Part")
	tile.Name = "Ground"
	tile.Size = size
	tile.Position = position
	tile.Color = color
	tile.Material = Enum.Material.SmoothPlastic
	tile.Anchored = true
	tile.Parent = parent
	return tile
end

local function normalize(model, width)
	local box, size = model:GetBoundingBox()
	model.WorldPivot = CFrame.new(box.Position - Vector3.new(0, size.Y / 2, 0))
	model:ScaleTo(model:GetScale() * width / math.max(size.X, size.Z))
	model:PivotTo(CFrame.identity)
end

local function tint(model, color, transparency)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Color = Color3.fromHex(color)
			part.Transparency = transparency or 0
		end
	end
end

return function(scene)
	local templates = Instance.new("Folder")
	templates.Name = "MeadowTemplates"
	local function add(name, source, width, rotation)
		local original = scene:FindFirstChild(source .. "_Node") or scene:FindFirstChild(source)
		assert(original and original:IsA("Model"), "Missing imported model: " .. source)
		local model = original:Clone()
		model.Name = name
		if rotation then
			model:PivotTo(model:GetPivot() * rotation)
			model.WorldPivot = CFrame.new(model:GetPivot().Position)
		end
		normalize(model, width)
		model.Parent = templates
		return model
	end

	local soil = Color3.fromHex("BE9B45")
	for _, name in ipairs({"TrackStraight", "TrackCorner", "TreeGreen", "TreeYellow", "TreeRed", "StoneGrey", "StoneBlack", "Gold", "FireworkV1", "FireworkV2", "Crystal"}) do
		local width = if string.sub(name, 1, 5) == "Track" then 8 elseif string.sub(name, 1, 4) == "Tree" then 11 else 8.2
		local source = if name == "StoneBlack" then "StoneGrey" else name
		local rotation = if string.sub(name, 1, 5) == "Track" then CFrame.Angles(-math.pi / 2, 0, 0) else nil
		if name == "TrackStraight" then rotation = CFrame.Angles(0, math.pi / 2, 0) * rotation end
		local model = add(name, source, width, rotation)
		-- Keep the ground-level pivot when the base is added.
		model.WorldPivot = CFrame.identity
		ground(model, Vector3.new(8, 0.6, 8), Vector3.new(0, -0.3, 0), soil)
	end
	tint(templates.StoneGrey, "999999")
	tint(templates.StoneBlack, "666699")
	tint(templates.Crystal, "FFC0CB", 0.1)
	tint(templates.Gold, "FFDF0D")

	local empty = Instance.new("Model")
	empty.Name = "Empty"
	empty.WorldPivot = CFrame.identity
	ground(empty, Vector3.new(8, 0.6, 8), Vector3.new(0, -0.3, 0), Color3.fromHex("9ADD78"))
	empty.Parent = templates

	local station = Instance.new("Model")
	station.Name = "SellingStation"
	station.WorldPivot = CFrame.identity
	local house = add("House", "StationHouse", 16)
	house.Parent = station
	local cap = add("Top", "StationTop", 8.25)
	-- Studio's local GLB importer keeps the material splits but drops solid colors.
	local stationColors = {
		StationHouse = "4BA8BC",
		StationHouse2 = "E9E9DC",
		StationHouse3 = "687781",
		StationHouse4 = "6A4126",
		StationTop = "E78A26",
		StationTop2 = "292B2E",
	}
	for _, model in ipairs({house, cap}) do
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("MeshPart") and stationColors[part.Name] then
				part.Color = Color3.fromHex(stationColors[part.Name])
			end
		end
	end
	local _, houseSize = house:GetBoundingBox()
	cap:PivotTo(CFrame.new(0, houseSize.Y * 0.89, 0))
	cap.Parent = station
	for x = 0, 5 do
		for y = 0, 5 do
			local grass = if (x + y) % 2 == 0 then "AFF578" else "A4F065"
			local square = ground(station, Vector3.new(8, 0.6, 8), Vector3.new((x - 3) * 8, -0.3, (y - 0.5) * 8), Color3.fromHex(grass))
			square:SetAttribute("BoardSurface", true)
		end
	end
	local line = Color3.fromHex("F5FFE6")
	for i = 0, 7 do
		local along = (i - 3.5) * 3
		for _, side in ipairs({-12, 12}) do
			ground(station, Vector3.new(1.55, 0.04, 0.25), Vector3.new(along, 0.025, side + 3), line)
			ground(station, Vector3.new(0.25, 0.04, 1.55), Vector3.new(side, 0.025, along + 3), line)
		end
	end
	station.Parent = templates
	return templates
end
