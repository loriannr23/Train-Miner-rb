local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MeadowLayout = require(script.Parent.MeadowLayout)

local TILE_SIZE = 8
local BOARD_NAME = "MeadowBoard"

local resourceModels = {
	[2] = "TreeGreen",
	[3] = "TreeYellow",
	[4] = "TreeRed",
	[5] = "StoneGrey",
	[6] = "StoneBlack",
	[7] = "Gold",
	[8] = "Firework",
	[9] = "Crystal",
	[10] = "Gold",
}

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
		templateFor(cell.model or resourceModels[cell.id])
	end

	local board = Instance.new("Model")
	board.Name = BOARD_NAME
	for _, cell in ipairs(placements) do
		local template = models[cell.model or resourceModels[cell.id]]
		local model = placeModel(template, board, string.format("Tile_%d_%d", cell.x, cell.y), cell.x, cell.y, cell.yaw)
		model:SetAttribute("TileX", cell.x)
		model:SetAttribute("TileY", cell.y)
		model:SetAttribute("TileId", cell.id)
	end
	placeModel(station, board, "SellingStation", 29.5, 30.5, 0)

	local previousBoard = parent:FindFirstChild(BOARD_NAME)
	if previousBoard then
		previousBoard:Destroy()
	end
	board.Parent = parent
	return board
end
