local Config = require(script.Parent.Config)

local Rules = {}

function Rules.maxSpeed(speedLevel, sawWagonCount)
	return Config.speedValues[speedLevel] / (1 + 0.035 * sawWagonCount)
end

function Rules.nextSpeed(speed, maximum, holding, dt)
	if holding then
		return math.min(maximum, speed + 4 * maximum * dt)
	end

	return math.max(0, speed - 10 * maximum * dt)
end

function Rules.hit(hp, maxHp, damage, resourceType, price, alreadyDropped)
	if hp == 0 then
		return 0, 0, 0
	end

	local remaining = hp - math.min(damage, hp)
	if resourceType == 1 then
		return remaining, 0, if remaining == 0 then 12 * price else 0
	end
	if resourceType == 2 then
		return remaining, 0, 0
	end

	local drops = 12 - math.round(remaining / maxHp * 12) - alreadyDropped
	if hp == maxHp and damage > 0 then
		drops = math.max(3, drops)
	end
	return remaining, math.max(0, drops), 0
end

function Rules.inDockArea(cell, dock)
	return math.abs(cell.x - dock.x) <= 3.5 and math.abs(cell.y - dock.y) <= 3.5
end

function Rules.canSell(cargoCount, cell, dock)
	return cargoCount >= 5 and Rules.inDockArea(cell, dock)
end

function Rules.trackDocks(track, centre)
	local stationY, tntX
	for _, cell in ipairs(track) do
		if math.abs(cell.x - centre.x) <= 1 and cell.y < centre.y
			and (not stationY or cell.y > stationY) then
			stationY = cell.y
		end
		if math.abs(cell.y - centre.y) <= 1 and cell.x < centre.x
			and (not tntX or cell.x > tntX) then
			tntX = cell.x
		end
	end

	return { x = centre.x, y = if stationY then stationY + 1.5 else centre.y },
		{ x = if tntX then tntX + 1.5 else centre.x, y = centre.y }
end

function Rules.canAddWagon(sawWagonCount, trackTiles, rewardedCount)
	return sawWagonCount - (rewardedCount or 0) < 11 and sawWagonCount < math.floor(0.8 * trackTiles)
end

function Rules.addWagonStep(level)
	return if level == 6 then 33 else 32
end

function Rules.firstMergePair(wagonLevels)
	for index = 1, #wagonLevels - 1 do
		local level = wagonLevels[index]
		if level < 19 and level == wagonLevels[index + 1] then
			return index
		end
	end
	return nil
end

return Rules
