local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local root = ReplicatedStorage:WaitForChild("TrainMiner")
local shared = root:WaitForChild("Shared")
local Config = require(shared.Config)
local Rules = require(shared.Rules)
local Meadow = require(shared.Levels.Meadow)
local TrackGrowth = require(shared.TrackGrowth)
local Boosters = require(shared.Boosters)

local drive = root:WaitForChild("Drive")
local buyUpgrade = root:WaitForChild("BuyUpgrade")
local activateBooster = root:WaitForChild("ActivateBooster")
local tileChanged = root:WaitForChild("TileChanged")

local trainState = root:WaitForChild("TrainState")
local trackChanged = root:WaitForChild("TrackChanged")
local HttpService = game:GetService("HttpService")

local snapshotInterval = 0.1
local station = { x = 29.5, y = 30.5, areaSize = 3 }
local states = {}
local prices = {
	AddWagon = Config.addWagonPrices,
	Merge = Config.mergePrices,
	Speed = Config.speedPrices,
	Capacity = Config.capacityPrices,
}

local function cellKey(x, y)
	return y * Meadow.gridSize.x + x
end

-- Follow the rectangle clockwise from the first cell in the contract.
local function meadowTrack()
	local cells = {}
	for _, tile in ipairs(Meadow.levelLayout) do
		if tile.id == 1 then
			table.insert(cells, { x = tile.x, y = tile.y })
		end
	end
	local function order(cell)
		local x, y = cell.x - 26, cell.y - 27
		if y == 0 then
			return x
		elseif x == 7 then
			return 7 + y
		elseif y == 7 then
			return 21 - x
		end
		return 28 - y
	end
	table.sort(cells, function(a, b)
		return order(a) < order(b)
	end)
	return cells
end

local initialTrack = meadowTrack()
local emptyCells = {}
for _, cell in ipairs(Meadow.levelLayout) do
	if cell.id == 0 then
		emptyCells[cellKey(cell.x, cell.y)] = true
	end
end

local function indexTrack(track)
	local indexed = {}
	for index, cell in ipairs(track) do
		indexed[cellKey(cell.x, cell.y)] = index
	end
	return indexed
end

local function touchesTrack(state, x, y)
	for dy = -1, 1 do
		for dx = -1, 1 do
			local column, row = x + dx, y + dy
			if column >= 0 and column < Meadow.gridSize.x and row >= 0 and row < Meadow.gridSize.y
				and state.trackIndex[cellKey(column, row)] then
				return true
			end
		end
	end
	return false
end

local function newResources()
	local resources = {}
	for _, cell in ipairs(Meadow.resourcesLayout) do
		local option = Meadow.levelOptions[cell.level]
		resources[cellKey(cell.x, cell.y)] = {
			x = cell.x,
			y = cell.y,
			hp = option.resourceDurability,
			option = option,
			dropped = 0,
		}
	end
	return resources
end

local function addWagon(state, level, rewarded)
	state.wagonSerial += 1
	table.insert(state.rewarded, if rewarded then state.wagonSerial else false)
	if rewarded then
		state.rewardedCount += 1
	end
	table.insert(state.levels, level)
	table.insert(state.inRange, {})
end

local function setEconomy(player, state)
	player:SetAttribute("Coins", state.coins)
	player:SetAttribute("CargoCount", state.cargo)
end

local function upgradePrice(kind, state)
	local count = state.purchases[kind]
	if (kind == "Speed" and Config.speedValues[count + 1] == nil)
		or (kind == "Capacity" and Config.capacityValues[count + 1] == nil) then
		return nil
	end
	return prices[kind][count]
end

local function setUpgrades(player, state)
	for kind in pairs(prices) do
		player:SetAttribute(kind .. "Level", state.purchases[kind])
		player:SetAttribute(kind .. "Price", upgradePrice(kind, state))
	end
	player:SetAttribute("CargoMax", Config.capacityValues[state.purchases.Capacity])
	player:SetAttribute("AddWagonProgress", state.addProgress)
	player:SetAttribute("AddWagonStep", Rules.addWagonStep(state.addLevel))
	player:SetAttribute("CanMerge", Rules.firstMergePair(state.levels) ~= nil)
	player:SetAttribute("WagonLevels", HttpService:JSONEncode(state.levels))
end

local function sendPosition(player, state)
	trainState:FireClient(player, state.distance % #state.track, state.speed, workspace:GetServerTimeNow())
end

local function sendTrack(player, state)
	trackChanged:FireClient(player, state.track)
	sendPosition(player, state)
end

local function publishTimer(player, kind, timer)
	player:SetAttribute(kind .. "State", timer.state)
	player:SetAttribute(kind .. "OfferUntil", if timer.state == "OFFER" then timer.untilTime else 0)
	player:SetAttribute(kind .. "ActiveUntil", if timer.state == "ACTIVE" then timer.untilTime else 0)
	player:SetAttribute(kind .. "ReadyAt", if timer.state == "COOLDOWN" then timer.untilTime else 0)
end

local function eligible(state, kind)
	if kind ~= "ExtraWagons" then
		return true
	end
	if state.rewardedCount >= 15 or #state.levels >= math.floor(0.8 * #state.track) then
		return false
	end
	for _, level in ipairs(state.levels) do
		if level >= 4 then
			return true
		end
	end
	return false
end

local function advanceBoosters(player, state, now)
	for kind, offerLength in pairs(Boosters.kinds) do
		local timer = state.boosters[kind]
		if Boosters.advance(timer, now, eligible(state, kind), offerLength) then
			publishTimer(player, kind, timer)
		end
	end
end

local function join(player)
	if states[player] then
		return
	end

	local state = {
		track = initialTrack,
		trackIndex = indexTrack(initialTrack),
		cleared = {},
		trackDirty = false,
		resources = newResources(),
		piles = {},
		levels = {},
		rewarded = {},
		rewardedCount = 0,
		wagonSerial = 0,
		boosters = {},
		tntCount = 0,
		inRange = {},
		purchases = { AddWagon = 0, Merge = 0, Speed = 0, Capacity = 0 },
		addLevel = 1,
		addProgress = 0,
		coins = 0,
		cargo = 0,
		cargoValue = 0,
		remaining = #Meadow.resourcesLayout,
		distance = 0,
		speed = 0,
		holding = false,
		snapshotElapsed = 0,
		lastSnapshotRequest = -math.huge,
	}
	addWagon(state, 1)
	local now = workspace:GetServerTimeNow()
	for kind, offerLength in pairs(Boosters.kinds) do
		local unlocked = eligible(state, kind)
		local timer = { state = if unlocked then "OFFER" else "LOCKED", untilTime = if unlocked then now + offerLength else 0 }
		state.boosters[kind] = timer
		publishTimer(player, kind, timer)
	end
	player:SetAttribute("TNTCount", 0)
	states[player] = state
	setEconomy(player, state)
	setUpgrades(player, state)
	sendTrack(player, state)
end

trackChanged.OnServerEvent:Connect(function(player)
	local state = states[player]
	local now = workspace:GetServerTimeNow()
	if state and now - state.lastSnapshotRequest >= 1 then
		state.lastSnapshotRequest = now
		sendTrack(player, state)
	end
end)

drive.OnServerEvent:Connect(function(player, holding)
	local state = states[player]
	if state and type(holding) == "boolean" then
		state.holding = holding
	end
end)

buyUpgrade.OnServerInvoke = function(player, kind)
	local state = states[player]
	if not state or type(kind) ~= "string" or not prices[kind] then
		return false
	end

	local price = upgradePrice(kind, state)
	if not price or state.coins < price then
		return false
	end

	if kind == "AddWagon" then
		if not Rules.canAddWagon(#state.levels, #state.track, state.rewardedCount) then
			return false
		end
		addWagon(state, state.addLevel)
		state.addProgress += 1
		if state.addProgress == Rules.addWagonStep(state.addLevel) then
			state.addProgress = 0
			state.addLevel += 1
		end
	elseif kind == "Merge" then
		local index = Rules.firstMergePair(state.levels)
		if not index then
			return false
		end
		state.levels[index] += 1
		table.remove(state.levels, index + 1)
		if table.remove(state.rewarded, index + 1) then
			state.rewardedCount -= 1
		end
		table.remove(state.inRange, index + 1)
	end

	state.coins -= price
	state.purchases[kind] += 1
	setEconomy(player, state)
	setUpgrades(player, state)
	return true
end

local function trackCell(state, distance)
	return state.track[distance % #state.track + 1]
end

local function clearResource(player, state, key, resource)
	state.resources[key] = nil
	state.cleared[key] = { x = resource.x, y = resource.y }
	state.remaining -= 1
	if state.remaining == 0 then
		player:SetAttribute("LevelComplete", true)
	end
end

local function hitResource(player, state, resource, key, x, y, damage, dropCell)
	local option = resource.option
	local previous = resource.hp
	local hp, cubes, coins = Rules.hit(previous, option.resourceDurability, damage,
		option.resourceType, option.resourceCollectablesPrice, resource.dropped)
	resource.hp = hp
	resource.dropped += cubes
	state.coins += coins
	if cubes > 0 then
		local pileKey = cellKey(dropCell.x, dropCell.y)
		local pile = state.piles[pileKey]
		if not pile then
			pile = {}
			state.piles[pileKey] = pile
		end
		table.insert(pile, { count = cubes, price = option.resourceCollectablesPrice })
	end
	if hp == 0 then
		clearResource(player, state, key, resource)
		state.trackDirty = state.trackDirty or touchesTrack(state, x, y)
	end
	tileChanged:FireClient(player, x, y, hp, option.resourceDurability)
end

local function updateSaws(player, state, locomotiveCell)
	local multiplier = if state.boosters.Damage.state == "ACTIVE" then 3 else 1
	for index, level in ipairs(state.levels) do
		local cell = trackCell(state, locomotiveCell - index - 1)
		local before = state.inRange[index]
		local current = {}
		for y = math.max(0, cell.y - 1), math.min(Meadow.gridSize.y - 1, cell.y + 1) do
			for x = math.max(0, cell.x - 1), math.min(Meadow.gridSize.x - 1, cell.x + 1) do
				if x ~= cell.x or y ~= cell.y then
					local key = cellKey(x, y)
					local resource = state.resources[key]
					if resource then
						current[key] = true
						if not before[key] then
							hitResource(player, state, resource, key, x, y, Config.sawDamageByLevel[level] * multiplier, cell)
						end
					end
				end
			end
		end
		state.inRange[index] = current
	end
end

local function updateCargo(state, locomotiveCell)
	local cell = trackCell(state, locomotiveCell - 1)
	local key = cellKey(cell.x, cell.y)
	local pile = state.piles[key]
	local capacity = if state.boosters.Capacity.state == "ACTIVE" then math.huge else Config.capacityValues[state.purchases.Capacity]
	if pile then
		while state.cargo < capacity and #pile > 0 do
			local batch = pile[1]
			local pickup = math.min(batch.count, capacity - state.cargo)
			batch.count -= pickup
			state.cargo += pickup
			state.cargoValue += pickup * batch.price
			if batch.count == 0 then
				table.remove(pile, 1)
			end
		end
		if #pile == 0 then
			state.piles[key] = nil
		end
	end
end

local function sellCargo(state, locomotiveDistance)
	local cargoDistance = locomotiveDistance - 1
	local index = math.floor(cargoDistance)
	local fraction = cargoDistance - index
	local cell = trackCell(state, index)
	local nextCell = trackCell(state, index + 1)
	local dx = cell.x + (nextCell.x - cell.x) * fraction - station.x
	local dy = cell.y + (nextCell.y - cell.y) * fraction - station.y
	if not Rules.canSell(state.cargo, math.sqrt(dx * dx + dy * dy), station.areaSize) then
		return false
	end

	local multiplier = if state.boosters.Money.state == "ACTIVE" then 3 else 1
	state.coins += state.cargoValue * multiplier
	state.cargo = 0
	state.cargoValue = 0
	return true
end

local function growTrack(player, state)
	state.trackDirty = false
	local open = table.clone(state.cleared)
	local obstacles = table.clone(emptyCells)
	for _, cell in ipairs(state.track) do
		open[cellKey(cell.x, cell.y)] = cell
	end
	for key in pairs(state.resources) do
		obstacles[key] = true
	end

	local track = TrackGrowth.findPath(open, obstacles, Meadow.gridSize)
	if not track or #state.levels > math.floor(0.8 * #track) then
		return false
	end
	local newIndex = indexTrack(track)
	if #track == #state.track then
		local start = newIndex[cellKey(state.track[1].x, state.track[1].y)]
		if start then
			local same = true
			for index, cell in ipairs(state.track) do
				local nextCell = track[(start + index - 2) % #track + 1]
				if cell.x ~= nextCell.x or cell.y ~= nextCell.y then
					same = false
					break
				end
			end
			if same then
				return false
			end
		end
	end

	state.distance = TrackGrowth.remapDistance(state.track, track, state.distance)
	state.track = track
	state.trackIndex = newIndex
	state.snapshotElapsed = 0
	state.cleared = open
	for key in pairs(newIndex) do
		state.cleared[key] = nil
	end
	for key, resource in pairs(state.resources) do
		if TrackGrowth.contains(track, resource.x, resource.y) then
			clearResource(player, state, key, resource)
			tileChanged:FireClient(player, resource.x, resource.y, 0, resource.option.resourceDurability)
		end
	end

	sendTrack(player, state)
	return true
end

local function setTimer(player, kind, timer, mode, now)
	timer.state, timer.untilTime = mode, now + 120
	publishTimer(player, kind, timer)
end

local function collectTnt(player, state, now)
	local timer = state.boosters.TNT
	if timer.state ~= "OFFER" or state.tntCount > 0 then
		return
	end
	local index = math.floor(state.distance)
	local fraction = state.distance - index
	local cell = trackCell(state, index)
	local nextCell = trackCell(state, index + 1)
	local x = cell.x + (nextCell.x - cell.x) * fraction
	local y = cell.y + (nextCell.y - cell.y) * fraction
	local building = Boosters.building
	if math.abs(x - building.x) <= building.radius and math.abs(y - building.y) <= building.radius then
		state.tntCount = 2
		player:SetAttribute("TNTCount", state.tntCount)
		setTimer(player, "TNT", timer, "COOLDOWN", now)
	end
end

activateBooster.OnServerInvoke = function(player, kind)
	local state = states[player]
	if not state or type(kind) ~= "string" or not Boosters.kinds[kind] then
		return false
	end
	local now = workspace:GetServerTimeNow()
	advanceBoosters(player, state, now)
	local timer = state.boosters[kind]
	if kind == "TNT" then
		if state.tntCount == 0 or state.remaining == 0 then
			return false
		end
		local index = math.floor(state.distance)
		local cell = trackCell(state, index)
		local nextCell = trackCell(state, index + 1)
		local x = cell.x + 2 * (nextCell.y - cell.y)
		local y = cell.y - 2 * (nextCell.x - cell.x)
		local destroyed = Boosters.blast(state.resources, Meadow.gridSize, x, y)
		for key in pairs(destroyed) do
			local resource = state.resources[key]
			clearResource(player, state, key, resource)
			tileChanged:FireClient(player, resource.x, resource.y, 0, resource.option.resourceDurability)
		end
		state.tntCount -= 1
		player:SetAttribute("TNTCount", state.tntCount)
		growTrack(player, state)
		return true
	end

	if timer.state ~= "OFFER" then
		return false
	end
	if kind == "ExtraWagons" then
		local count = math.min(5, 15 - state.rewardedCount, math.floor(0.8 * #state.track) - #state.levels)
		for _ = 1, count do
			addWagon(state, state.addLevel, true)
		end
		setUpgrades(player, state)
		setTimer(player, kind, timer, "COOLDOWN", now)
	else
		setTimer(player, kind, timer, "ACTIVE", now)
	end
	return true
end

local function step(player, state, dt, now)
	advanceBoosters(player, state, now)
	local priorSpeed = state.speed
	local maximum = Rules.maxSpeed(state.purchases.Speed, #state.levels)
	state.speed = Rules.nextSpeed(priorSpeed, maximum, state.holding, dt)
	local distance = state.distance + (priorSpeed + state.speed) / 2 * dt
	local firstSample = math.floor(state.distance * 2) + 1
	if priorSpeed == 0 and state.speed > 0 then
		firstSample = math.floor(state.distance) * 2
	end
	local lastSample = math.floor(distance * 2)
	for sample = firstSample, lastSample do
		local position = sample / 2
		if sample % 2 == 0 then
			updateCargo(state, position)
			updateSaws(player, state, position)
		end
		sellCargo(state, position)
	end
	local sold = sellCargo(state, distance)
	state.distance = distance % #state.track
	if priorSpeed > 0 and state.speed == 0 then
		collectTnt(player, state, now)
	end
	if sold or firstSample <= lastSample then
		setEconomy(player, state)
	end
	if state.speed > 0 then
		state.snapshotElapsed += dt
	end
	if state.trackDirty and growTrack(player, state) then
		return
	end
	if state.snapshotElapsed >= snapshotInterval or (priorSpeed > 0 and state.speed == 0) then
		state.snapshotElapsed = 0
		sendPosition(player, state)
	end
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	join(player)
end

RunService.Heartbeat:Connect(function(dt)
	local now = workspace:GetServerTimeNow()
	for player, state in pairs(states) do
		step(player, state, math.min(dt, 0.1), now)
	end
end)
