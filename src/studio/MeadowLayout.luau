local MeadowLayout = {}

local TRACK = 1

-- Yaw values assume the straight mesh runs north–south and the
-- corner mesh connects north and east at zero rotation.
local trackPieces = {
	[3] = { name = "TrackCorner", yaw = 0 },
	[5] = { name = "TrackStraight", yaw = 0 },
	[6] = { name = "TrackCorner", yaw = -90 },
	[9] = { name = "TrackCorner", yaw = 90 },
	[10] = { name = "TrackStraight", yaw = 90 },
	[12] = { name = "TrackCorner", yaw = 180 },
}

local function cellKey(x, y)
	return x .. ":" .. y
end

function MeadowLayout.plan(level)
	local occupied = {}
	local tracks = {}

	for _, cell in ipairs(level.levelLayout) do
		local key = cellKey(cell.x, cell.y)
		assert(occupied[key] == nil, "Duplicate Meadow cell " .. key)
		occupied[key] = cell.id
		if cell.id == TRACK then
			tracks[key] = true
		end
	end

	local placements = {}
	for _, cell in ipairs(level.levelLayout) do
		if cell.id == TRACK then
			local x, y = cell.x, cell.y
			local connections = (tracks[cellKey(x, y - 1)] and 1 or 0)
				+ (tracks[cellKey(x + 1, y)] and 2 or 0)
				+ (tracks[cellKey(x, y + 1)] and 4 or 0)
				+ (tracks[cellKey(x - 1, y)] and 8 or 0)
			local piece = assert(trackPieces[connections], "Invalid Meadow track at " .. cellKey(x, y))
			table.insert(placements, { x = x, y = y, id = TRACK, model = piece.name, yaw = piece.yaw })
		elseif cell.id ~= 0 then
			table.insert(placements, { x = cell.x, y = cell.y, id = cell.id, yaw = 0 })
		end
	end

	return placements
end

return MeadowLayout
