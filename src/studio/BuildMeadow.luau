local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MeadowLayout = require(script.Parent.MeadowLayout)

local TILE_SIZE = 8
local BOARD_NAME = "MeadowBoard"

local resourceModels = {
	[0] = "Empty",
	[2] = "TreeGreen",
	[3] = "TreeYellow",
	[4] = "TreeRed",
	[5] = "StoneGrey",
	[6] = "StoneBlack",
	[7] = "Gold",
	[9] = "Crystal",
	[10] = "Gold",
}

local function modelFor(cell)
	if cell.id == 8 then
		return if bit32.band(bit32.bxor(cell.x * 73856093, cell.y * 19349663), 2) == 0
			then "FireworkV1" else "FireworkV2"
	end
	return cell.model or resourceModels[cell.id]
end

local function addKerb(model, cell)
	local x, z = cell.x * TILE_SIZE, cell.y * TILE_SIZE
	local function edge(size, offset)
		local kerb = Instance.new("Part")
		kerb.Name = "OuterKerb"
		kerb.Size = size
		kerb.Position = Vector3.new(x, 0.25, z) + offset
		kerb.Color = Color3.fromHex("E9E9E5")
		kerb.Material = Enum.Material.SmoothPlastic
		kerb.Anchored = true
		kerb.CastShadow = false
		kerb.Parent = model
	end
	local half = TILE_SIZE / 2 - 0.24
	if cell.x == 26 or cell.x == 33 then
		edge(Vector3.new(0.48, 0.5, TILE_SIZE), Vector3.new(if cell.x == 26 then -half else half, 0, 0))
	end
	if cell.y == 27 or cell.y == 34 then
		edge(Vector3.new(TILE_SIZE, 0.5, 0.48), Vector3.new(0, 0, if cell.y == 27 then -half else half))
	end
end

local function placeModel(template, parent, name, x, y, yaw)
	local model = template:Clone()
	model.Name = name
	model:PivotTo(CFrame.new(x * TILE_SIZE, 0, y * TILE_SIZE) * CFrame.Angles(0, math.rad(yaw), 0))
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
		end
	end
	model.Parent = parent
	return model
end

-- Templates use a ground-level pivot at the center of an eight-stud tile.
-- SellingStation includes the surface inside the track loop.
return function(templates, parent, level)
	if level == nil then
		local shared = ReplicatedStorage:WaitForChild("TrainMiner"):WaitForChild("Shared")
		level = require(shared:WaitForChild("Levels"):WaitForChild("Meadow"))
	end

	local placements = MeadowLayout.plan(level)
	local models = {}
	local function templateFor(name)
		if models[name] == nil then
			local template = templates:FindFirstChild(name)
			assert(template and template:IsA("Model") and template.Archivable, "Missing Meadow model: " .. name)
			models[name] = template
		end
		return models[name]
	end

	local station = templateFor("SellingStation")
	for _, cell in ipairs(placements) do
		templateFor(modelFor(cell))
	end

	local board = Instance.new("Model")
	board.Name = BOARD_NAME
	board.WorldPivot = CFrame.identity
	for _, cell in ipairs(placements) do
		local template = models[modelFor(cell)]
		local model = placeModel(template, board, string.format("Tile_%d_%d", cell.x, cell.y), cell.x, cell.y, cell.yaw)
		model:SetAttribute("TileX", cell.x)
		model:SetAttribute("TileY", cell.y)
		model:SetAttribute("TileId", cell.id)
		if cell.id == 1 then
			model:SetAttribute("TrackPiece", cell.model .. ":" .. cell.yaw)
			addKerb(model, cell)
		end
	end
	local sellingStation = placeModel(station, board, "SellingStation", 30, 28.5, 0)
	local interior = Instance.new("Folder")
	interior.Name = "TrackInterior"
	interior.Parent = board
	for _, square in ipairs(sellingStation:GetChildren()) do
		if square:GetAttribute("BoardSurface") then
			square.Parent = interior
		end
	end

	local previousBoard = parent:FindFirstChild(BOARD_NAME)
	if previousBoard then
		previousBoard:Destroy()
	end
	board.Parent = parent
	return board
end
