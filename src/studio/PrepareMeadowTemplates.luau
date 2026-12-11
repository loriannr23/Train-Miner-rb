local function ground(parent, size, position, color)
	local tile = Instance.new("Part")
	tile.Name = "Ground"
	tile.Size = size
	tile.Position = position
	tile.Color = color
	tile.Material = Enum.Material.SmoothPlastic
	tile.Anchored = true
	tile.Parent = parent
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

	local soil = Color3.fromHex("B97F31")
	for _, name in ipairs({"TrackStraight", "TrackCorner", "TreeGreen", "TreeYellow", "TreeRed", "StoneGrey", "StoneBlack", "Gold", "Firework", "Crystal"}) do
		local width = if string.sub(name, 1, 5) == "Track" then 8 else 6
		local source = if name == "StoneBlack" then "StoneGrey" else name
		local rotation = if width == 8 then CFrame.Angles(math.pi / 2, 0, 0) else nil
		local model = add(name, source, width, rotation)
		-- Keep the ground-level pivot when the base is added.
		model.WorldPivot = CFrame.identity
		ground(model, Vector3.new(8, 0.6, 8), Vector3.new(0, -0.3, 0), soil)
	end
	tint(templates.StoneGrey, "999999")
	tint(templates.StoneBlack, "666699")
	tint(templates.Crystal, "FFC0CB", 0.1)
	tint(templates.Gold, "FFDF0D")

	local station = Instance.new("Model")
	station.Name = "SellingStation"
	station.WorldPivot = CFrame.identity
	local house = add("House", "StationHouse", 16)
	house.Parent = station
	local cap = add("Top", "StationTop", 8.25)
	local _, houseSize = house:GetBoundingBox()
	cap:PivotTo(CFrame.new(0, houseSize.Y * 0.89, 0))
	cap.Parent = station
	for x = 0, 5 do
		for y = 0, 5 do
			local grass = if (x + y) % 2 == 0 then "84D644" else "96E753"
			ground(station, Vector3.new(8, 0.6, 8), Vector3.new((x - 2.5) * 8, -0.3, (y - 2.5) * 8), Color3.fromHex(grass))
		end
	end
	station.Parent = templates
	return templates
end
