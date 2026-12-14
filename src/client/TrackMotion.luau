local TrackMotion = {}
local TILE_SIZE = 8

local function at(cells, index)
	local cell = cells[index % #cells + 1]
	return Vector3.new(cell.x * TILE_SIZE, 0, cell.y * TILE_SIZE)
end

local function position(cells, distance)
	local nearest = math.floor(distance + 0.5)
	local centre = at(cells, nearest)
	local previous = at(cells, nearest - 1)
	local following = at(cells, nearest + 1)
	if (centre - previous):Dot(following - centre) == 0 then
		-- Round the turn between the two edges of the corner tile.
		local fraction = distance - nearest + 0.5
		local entry = previous:Lerp(centre, 0.5)
		local exit = centre:Lerp(following, 0.5)
		return entry:Lerp(centre, fraction):Lerp(centre:Lerp(exit, fraction), fraction)
	end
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
	local correction = (snapshot.correction or 0) * math.exp(-math.max(0, now - (snapshot.receivedAt or now)) / 0.08)
	return snapshot.distance + snapshot.speed * elapsed + correction
end

function TrackMotion.receive(previous, distance, speed, serverTime, now, trackLength)
	local snapshot = {distance = distance, speed = speed, serverTime = serverTime, receivedAt = now}
	if previous and trackLength and trackLength > 1 then
		local difference = TrackMotion.distance(previous, now) - TrackMotion.distance(snapshot, now)
		local wrapped = (difference + trackLength / 2) % trackLength - trackLength / 2
		-- Apply nearby corrections gradually. Large corrections move to the server's position immediately.
		if math.abs(wrapped) <= 0.5 then snapshot.correction = wrapped end
	end
	return snapshot
end

return TrackMotion
