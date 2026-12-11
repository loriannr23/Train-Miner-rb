local function cleanPart(original)
	local part = original:Clone()
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	for _, descendant in ipairs(part:GetDescendants()) do
		if descendant:IsA("JointInstance") or descendant:IsA("Constraint") then
			descendant:Destroy()
		end
	end
	return part
end

local function bounds(model)
	local parts = model:GetChildren()
	if #parts == 1 then
		return CFrame.new(parts[1].Position), parts[1].Size
	end
	return model:GetBoundingBox()
end

local function basePivot(model)
	local box, size = bounds(model)
	model.WorldPivot = CFrame.new(box.Position - Vector3.new(0, size.Y / 2, 0))
end

local function color(model, hex, transparency)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Color = Color3.fromHex(hex)
			part.Transparency = transparency or 0
		end
	end
end

return function(scene)
	local templates = Instance.new("Folder")
	templates.Name = "MeadowTrainTemplates"
	local source = scene:QueryDescendants("MeshPart")

	local function collect(name, matches)
		local model = Instance.new("Model")
		model.Name = name
		for _, part in ipairs(source) do
			if matches(part.Name) then cleanPart(part).Parent = model end
		end
		assert(#model:GetChildren() > 0, "Missing imported mesh group: " .. name)
		basePivot(model)
		return model
	end

	local function vehicle(name, width, matches, yaw)
		local model = collect(name, matches)
		local _, size = model:GetBoundingBox()
		model:ScaleTo(width / math.max(size.X, size.Z))
		model:PivotTo(CFrame.Angles(0, yaw or math.pi / 2, 0))
		model.WorldPivot = CFrame.identity
		model.Parent = templates
		return model
	end

	vehicle("Locomotive", 7.2, function(name)
		return name == "Train_B_Color" or name == "Charcter5" or name:match("^joint_") or name:match("^Coupling_rod_")
	end, -math.pi / 2)
	local cargo = vehicle("CargoWagon", 7.2, function(name) return name == "Cargo_B_Color" end)
	color(cargo, "864821")

	local wagon = vehicle("SawWagon", 7.2, function(name)
		return name:match("^Saw_B_Color_2") or name:match("^connection") or name == "Saw"
	end)
	for _, part in ipairs(wagon:GetChildren()) do
		if part.Name == "Saw" then
			part.Color = Color3.fromHex("C6D2DA")
		elseif part.Name == "Saw_B_Color_2" then
			part:SetAttribute("WagonColorSlot", 1)
		elseif part.Name == "Saw_B_Color_22" then
			part:SetAttribute("WagonColorSlot", 2)
		end
	end
	local blade = wagon:FindFirstChild("Saw")
	blade.Parent = nil
	local _, chassisSize = wagon:GetBoundingBox()
	blade.CFrame = CFrame.new(0, chassisSize.Y + blade.Size.Y / 2 + 0.04, 0)
	blade.Parent = wagon

	local stages = Instance.new("Folder")
	stages.Name = "TileStages"
	for _, definition in ipairs({
		{2, "Green_", 11, false}, {3, "Yellow_", 11, false}, {4, "Red_", 11, false},
		{5, "Stone", 8.2, true, "999999"}, {6, "Stone", 8.2, true, "666699"},
		{7, "Gold_", 8.2, true, "FFDF0D"}, {9, "c1_crystal_", 8.2, true, "FFC0CB", 0.1},
		{10, "Gold_", 8.2, true, "FFDF0D"},
	}) do
		local id, prefix, width, reverse, hex, transparency = table.unpack(definition)
		local family = Instance.new("Folder")
		family.Name = tostring(id)
		local function stageModel(stage)
			local name = prefix .. (if reverse then 7 - stage else stage)
			return collect(tostring(stage), function(partName)
				return partName == name or (prefix == "Gold_" and partName == name .. "2")
			end)
		end
		local full = stageModel(6)
		local _, size = bounds(full)
		local scale = width / math.max(size.X, size.Z)
		for stage = 1, 6 do
			local model = if stage == 6 then full else stageModel(stage)
			local pivot = model:GetPivot()
			for _, part in ipairs(model:GetChildren()) do
				local relative = pivot:ToObjectSpace(part.CFrame)
				part.Size *= scale
				part.CFrame = pivot * (relative.Rotation + relative.Position * scale)
			end
			model:PivotTo(CFrame.identity)
			if hex then color(model, hex, transparency) end
			model.Parent = family
		end
		family.Parent = stages
	end
	stages.Parent = templates
	return templates
end
