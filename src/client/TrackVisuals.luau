local TrackVisuals = {}
local TILE_SIZE = 8

-- The templates face north–south and north–east at zero yaw.
local pieces = {
	[3] = {"TrackCorner", 0},
	[5] = {"TrackStraight", 0},
	[6] = {"TrackCorner", -90},
	[9] = {"TrackCorner", 90},
	[10] = {"TrackStraight", 90},
	[12] = {"TrackCorner", 180},
}

local function nameOf(cell)
	return string.format("Tile_%d_%d", cell.x, cell.y)
end

local function direction(cell, nextCell)
	local x, y = nextCell.x - cell.x, nextCell.y - cell.y
	if x == 0 and y == -1 then return 1 end
	if x == 1 and y == 0 then return 2 end
	if x == 0 and y == 1 then return 4 end
	if x == -1 and y == 0 then return 8 end
	return 0
end

local function clearTrackCell(tile)
	for _, child in ipairs(tile:GetChildren()) do
		if child.Name ~= "Ground" then child:Destroy() end
	end
	local ground = tile:FindFirstChild("Ground")
	if ground and ground:IsA("BasePart") then
		local x, y = tile:GetAttribute("TileX"), tile:GetAttribute("TileY")
		ground.Color = Color3.fromHex(if (x + y) % 2 == 0 then "AFF578" else "A4F065")
	end
	tile:SetAttribute("TileId", 0)
	tile:SetAttribute("TrackPiece", nil)
end

function TrackVisuals.apply(board, templates, track)
	local expected = {}
	for i, cell in ipairs(track) do
		local previous = track[(i - 2) % #track + 1]
		local following = track[i % #track + 1]
		local mask = direction(cell, previous) + direction(cell, following)
		local piece = pieces[mask]
		if not piece then return end
		expected[nameOf(cell)] = piece
	end

	for _, tile in ipairs(board:GetChildren()) do
		if tile:GetAttribute("TileId") == 1 and not expected[tile.Name] then
			clearTrackCell(tile)
		end
	end

	for _, cell in ipairs(track) do
		local name = nameOf(cell)
		local piece = expected[name]
		local style = piece[1] .. ":" .. piece[2]
		local current = board:FindFirstChild(name)
		if current and current:GetAttribute("TrackPiece") == style then continue end

		local newTile = templates[piece[1]]:Clone()
		newTile.Name = name
		local origin = board:GetPivot()
		newTile:PivotTo(origin * CFrame.new(cell.x * TILE_SIZE, 0, cell.y * TILE_SIZE) * CFrame.Angles(0, math.rad(piece[2]), 0))
		for _, part in ipairs(newTile:GetDescendants()) do
			if part:IsA("BasePart") then part.Anchored = true end
		end
		newTile:SetAttribute("TileX", cell.x)
		newTile:SetAttribute("TileY", cell.y)
		newTile:SetAttribute("TileId", 1)
		newTile:SetAttribute("TrackPiece", style)
		if current then current:Destroy() end
		newTile.Parent = board
	end
end

return TrackVisuals
