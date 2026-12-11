local TrackMotion = {}
local TILE_SIZE = 8

local function at(cells, index)
	local cell = cells[index % #cells + 1]
	return Vector3.new(cell.x * TILE_SIZE, 0, cell.y * TILE_SIZE)
end

local function position(cells, distance)
	local index = math.floor(distance)
	local fraction = distance - index
	return at(cells, index):Lerp(at(cells, index + 1), fraction)
end

function TrackMotion.pose(cells, distance, height)
	local origin = position(cells, distance) + Vector3.new(0, height, 0)
	-- Sample a short chord so the heading turns smoothly through each corner.
	local heading = position(cells, distance + 0.35) - position(cells, distance - 0.35)
	return CFrame.lookAt(origin, origin + heading)
end

function TrackMotion.distance(snapshot, now)
	-- Stop extrapolating if the client stops receiving snapshots.
	local elapsed = math.clamp(now - snapshot.serverTime, 0, 0.3)
	return snapshot.distance + snapshot.speed * elapsed
end

return TrackMotion
