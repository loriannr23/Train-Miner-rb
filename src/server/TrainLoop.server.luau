local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

Players.CharacterAutoLoads = false

local root = ReplicatedStorage:WaitForChild("TrainMiner")
local shared = root:WaitForChild("Shared")
local Config = require(shared.Config)
local Rules = require(shared.Rules)
local levels = shared:WaitForChild("Levels")
local defaultLevelOrder = { "Meadow", "Desert", "North_Land", "Beach", "Magic_Forest", "Bamboo_Forest", "Volcanic_Plateau" }
local worlds = {}
local levelCentres = {
	Meadow = 30,
	Desert = 31,
	North_Land = 32,
	Beach = 34,
	Magic_Forest = 36,
	Bamboo_Forest = 38,
	Volcanic_Plateau = 39,
}
local TrackGrowth = require(shared.TrackGrowth)
local Boosters = require(shared.Boosters)
local SaveData = require(script.Parent.SaveData)
local SaveStore = require(script.Parent.SaveStore)
local LevelProgression = require(script.Parent.LevelProgression)

local drive = root:WaitForChild("Drive")
local buyUpgrade = root:WaitForChild("BuyUpgrade")
local activateBooster = root:WaitForChild("ActivateBooster")
local advanceLevel = root:WaitForChild("AdvanceLevel")
local tileChanged = root:WaitForChild("TileChanged")

local trainState = root:WaitForChild("TrainState")
local trackChanged = root:WaitForChild("TrackChanged")
local pileChanged = root:WaitForChild("PileChanged")
local HttpService = game:GetService("HttpService")
local dataStore
if RunService:IsStudio() then
	-- Unpublished Studio playtests never touch production progress.
	local records = {}
	dataStore = {
		UpdateAsync = function(_, key, transform)
			local value = transform(records[key])
			if value then
				records[key] = value
			end
			return value
		end,
	}
else
	dataStore = game:GetService("DataStoreService"):GetDataStore("TrainMinerMeadowV1")
end
local saves = SaveStore.new(dataStore, os.time, task.wait)

local snapshotInterval = 0.1
local states = {}
local joining = {}
local readyRequests = {}
local flushes = {}
local closing = false
local prices = {
	AddWagon = Config.addWagonPrices,
	Merge = Config.mergePrices,
	Speed = Config.speedPrices,
	Capacity = Config.capacityPrices,
}

local function cellKey(state, x, y)
	return y * state.world.data.gridSize.x + x
end

local function getWorld(id)
	if worlds[id] then
		return worlds[id]
	end
	local data = require(levels:WaitForChild(id))
	local width = data.gridSize.x
	local world = {
		data = data,
		centre = { x = levelCentres[id], y = levelCentres[id] },
		track = {},
		empty = {},
		tiles = {},
	}
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	for _, cell in ipairs(data.levelLayout) do
		world.tiles[cell.y * width + cell.x] = cell.id
		if cell.id == 1 then
			table.insert(world.track, { x = cell.x, y = cell.y })
			minX, minY = math.min(minX, cell.x), math.min(minY, cell.y)
			maxX, maxY = math.max(maxX, cell.x), math.max(maxY, cell.y)
		elseif cell.id == 0 then
			world.empty[cell.y * width + cell.x] = true
		end
	end
	local spanX, spanY = maxX - minX, maxY - minY
	local function order(cell)
		if cell.y == minY then
			return cell.x - minX
		elseif cell.x == maxX then
			return spanX + cell.y - minY
		elseif cell.y == maxY then
			return spanX + spanY + maxX - cell.x
		end
		return 2 * spanX + spanY + maxY - cell.y
	end
	table.sort(world.track, function(a, b)
		return order(a) < order(b)
	end)
	worlds[id] = world
	return world
end

local function indexTrack(state)
	local indexed = {}
	for index, cell in ipairs(state.track) do
		indexed[cellKey(state, cell.x, cell.y)] = index
	end
	return indexed
end

local function touchesTrack(state, x, y)
	for dy = -1, 1 do
		for dx = -1, 1 do
			local column, row = x + dx, y + dy
			if column >= 0 and column < state.world.data.gridSize.x and row >= 0 and row < state.world.data.gridSize.y
				and state.trackIndex[cellKey(state, column, row)] then
				return true
			end
		end
	end
	return false
end

local function newResources(state)
	local resources = {}
	for _, cell in ipairs(state.world.data.resourcesLayout) do
		local option = state.world.data.levelOptions[cell.level]
		local key = cellKey(state, cell.x, cell.y)
		resources[key] = {
			x = cell.x,
			y = cell.y,
			tile = state.world.tiles[key],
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
	state.highestWagonLevel = math.max(state.highestWagonLevel, level)
	table.insert(state.inRange, {})
end

local function setEconomy(player, state)
	player:SetAttribute("Coins", state.coins)
	player:SetAttribute("CargoCount", state.cargo)
	player:SetAttribute("CargoTypes", HttpService:JSONEncode(state.cargoTypes))
end

local function sendPile(player, state, key)
	local width = state.world.data.gridSize.x
	local batches = {}
	for _, batch in ipairs(state.piles[key] or {}) do
		table.insert(batches, { tile = batch.tile, count = batch.count })
	end
	pileChanged:FireClient(player, key % width, key // width, batches)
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
	player:SetAttribute("AddWagonTier", state.addLevel)
	player:SetAttribute("AddWagonProgress", state.addProgress)
	player:SetAttribute("AddWagonStep", Rules.addWagonStep(state.addLevel))
	player:SetAttribute("CanMerge", Rules.firstMergePair(state.levels) ~= nil)
	player:SetAttribute("WagonLevels", HttpService:JSONEncode(state.levels))
end

local function sendPosition(player, state)
	trainState:FireClient(player, state.distance % #state.track, state.speed, workspace:GetServerTimeNow())
end

local function updateDocks(player, state)
	state.station, state.tntBuilding = Rules.trackDocks(state.track, state.world.centre)
	player:SetAttribute("StationX", state.station.x)
	player:SetAttribute("StationY", state.station.y)
	player:SetAttribute("TNTBuildingX", state.tntBuilding.x)
	player:SetAttribute("TNTBuildingY", state.tntBuilding.y)
end

local function sendTrack(player, state)
	trackChanged:FireClient(player, state.track, state.levelOrder[state.levelIndex])
	sendPosition(player, state)
end

local function sendInitialSnapshot(player, state)
	local now = workspace:GetServerTimeNow()
	if now - state.lastSnapshotRequest < 1 then
		return
	end
	state.lastSnapshotRequest = now
	sendTrack(player, state)
	for _, cell in ipairs(state.world.data.resourcesLayout) do
		local resource = state.resources[cellKey(state, cell.x, cell.y)]
		local maxHp = state.world.data.levelOptions[cell.level].resourceDurability
		local hp = if resource then resource.hp else 0
		if hp ~= maxHp then
			tileChanged:FireClient(player, cell.x, cell.y, hp, maxHp)
		end
	end
	for key in pairs(state.piles) do
		sendPile(player, state, key)
	end
end

local function publishTimer(player, kind, timer)
	player:SetAttribute(kind .. "State", timer.state)
	player:SetAttribute(kind .. "OfferUntil", if timer.state == "OFFER" then timer.untilTime else 0)
	player:SetAttribute(kind .. "ActiveUntil", if timer.state == "ACTIVE" then timer.untilTime else 0)
	player:SetAttribute(kind .. "ReadyAt", if timer.state == "COOLDOWN" then timer.untilTime else 0)
end

local function eligible(state, kind)
	if kind == "TNT" then
		return state.tntEnabled
	end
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

local function newRun(index, order, tntEnabled)
	local world = getWorld(order[index])
	local state = {
		world = world,
		levelIndex = index,
		levelOrder = order,
		tntEnabled = index > 1 or tntEnabled == true,
		track = world.track,
		cleared = {},
		trackDirty = false,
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
		highestWagonLevel = 1,
		addProgress = 0,
		coins = 0,
		cargo = 0,
		cargoValue = 0,
		cargoTypes = {},
		remaining = #world.data.resourcesLayout,
		distance = 0,
		speed = 0,
		holding = false,
		snapshotElapsed = 0,
		lastSnapshotRequest = -math.huge,
	}
	state.trackIndex = indexTrack(state)
	state.resources = newResources(state)
	addWagon(state, 1)
	return state
end

local function publishProgress(player, state)
	local complete = state.remaining == 0
	local levelStates = LevelProgression.states(state.levelOrder, state.levelIndex, complete)
	local current = state.levelOrder[state.levelIndex]
	player:SetAttribute("LevelOrder", HttpService:JSONEncode(state.levelOrder))
	player:SetAttribute("LevelStates", HttpService:JSONEncode(levelStates))
	player:SetAttribute("CurrentLevel", current)
	player:SetAttribute("LevelId", current)
	player:SetAttribute("NextLevelId", LevelProgression.nextId(state.levelOrder, state.levelIndex))
	player:SetAttribute("CompletedLevelCount", state.levelIndex - (if complete then 0 else 1))
	player:SetAttribute("LevelComplete", complete)
end

local function publishRun(player, state)
	publishProgress(player, state)
	player:SetAttribute("TNTCount", state.tntCount)
	local now = workspace:GetServerTimeNow()
	for kind in pairs(Boosters.kinds) do
		local unlocked = eligible(state, kind)
		local timer = { state = if unlocked then "COOLDOWN" else "LOCKED", untilTime = if unlocked then now + 120 else 0 }
		state.boosters[kind] = timer
		publishTimer(player, kind, timer)
	end
	setEconomy(player, state)
	setUpgrades(player, state)
	updateDocks(player, state)
end

local function applyStudioFixture(state)
	local fixture = if RunService:IsStudio()
		then game:GetService("ServerStorage"):GetAttribute("TrainMinerStudioFixture")
		else nil
	if fixture == "RichMeadow" then
		state.coins = 10000000
	elseif fixture == "NearCompleteMeadow" then
		local kept = {}
		for key, resource in pairs(state.resources) do
			if touchesTrack(state, resource.x, resource.y) and resource.option.resourceType == 0 then
				table.insert(kept, key)
			end
		end
		table.sort(kept, function(a, b)
			return state.resources[a].option.resourceDurability < state.resources[b].option.resourceDurability
				or (state.resources[a].option.resourceDurability == state.resources[b].option.resourceDurability and a < b)
		end)
		local keep = {}
		for index = 1, math.min(3, #kept) do
			keep[kept[index]] = true
		end
		for key in pairs(state.resources) do
			if not keep[key] then
				state.resources[key] = nil
				state.remaining -= 1
			end
		end
	end
end

local function join(player)
	if closing or states[player] or joining[player] then
		return
	end
	joining[player] = true
	local key = tostring(player.UserId)
	local token = HttpService:GenerateGUID(false)
	local record = saves:acquire(key, token)
	if closing or player.Parent ~= Players then
		if record then
			saves:save(key, token, record.data, true)
		end
		joining[player] = nil
		return
	end
	if not record then
		joining[player] = nil
		player:Kick("Your Meadow save could not be opened. Please try again.")
		return
	end

	local data = if type(record.data) == "table" then record.data else {}
	local index = if data.level_index ~= nil then data.level_index else 1
	local order = if data.level_order ~= nil then data.level_order else table.clone(defaultLevelOrder)
	local validOrder = type(order) == "table" and #order == #defaultLevelOrder
	local seen = {}
	if validOrder then
		for _, id in ipairs(order) do
			if type(id) ~= "string" or not levelCentres[id] or seen[id] then
				validOrder = false
				break
			end
			seen[id] = true
		end
	end
	if not validOrder or type(index) ~= "number" or index % 1 ~= 0 or not order[index] then
		saves:save(key, token, record.data, true)
		joining[player] = nil
		player:Kick("Your saved level could not be loaded.")
		return
	end
	local state = newRun(index, order, data.tnt_enabled)
	state.awaitingBoard = index ~= 1 or order[index] ~= "Meadow"
	state.saveKey = key
	state.saveToken = token
	state.leaseUntil = record.session.expires
	state.nextSave = os.time() + 15 + player.UserId % 15
	if record.data ~= nil then
		local ok = pcall(SaveData.restore, state, record.data, state.world.data.gridSize)
		if not ok then
			saves:save(key, token, record.data, true)
			joining[player] = nil
			player:Kick("Your Meadow save needs attention before it can be loaded.")
			return
		end
		state.trackIndex = indexTrack(state)
	end
	applyStudioFixture(state)

	joining[player] = nil
	states[player] = state
	publishRun(player, state)
	if readyRequests[player] == state.levelOrder[state.levelIndex] then
		readyRequests[player] = nil
		state.awaitingBoard = false
		sendInitialSnapshot(player, state)
	else
		sendTrack(player, state)
	end
end

trackChanged.OnServerEvent:Connect(function(player, levelId)
	if levelId ~= nil and type(levelId) ~= "string" then
		return
	end
	levelId = levelId or "Meadow"
	local state = states[player]
	if state then
		if levelId == state.levelOrder[state.levelIndex] and not state.transitioning then
			state.awaitingBoard = false
			sendInitialSnapshot(player, state)
		end
	else
		readyRequests[player] = levelId
	end
end)

drive.OnServerEvent:Connect(function(player, holding)
	local state = states[player]
	if state and not state.awaitingBoard and state.remaining > 0 and type(holding) == "boolean" then
		state.holding = holding
	end
end)

buyUpgrade.OnServerInvoke = function(player, kind)
	local state = states[player]
	if not state or state.awaitingBoard or state.remaining == 0 or type(kind) ~= "string" or not prices[kind] then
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
		state.highestWagonLevel = math.max(state.highestWagonLevel, state.levels[index])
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
		state.holding = false
		state.speed = 0
		publishProgress(player, state)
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
		local pileKey = cellKey(state, dropCell.x, dropCell.y)
		local pile = state.piles[pileKey]
		if not pile then
			pile = {}
			state.piles[pileKey] = pile
		end
		table.insert(pile, { tile = resource.tile, count = cubes, price = option.resourceCollectablesPrice })
		sendPile(player, state, pileKey)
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
		for y = math.max(0, cell.y - 1), math.min(state.world.data.gridSize.y - 1, cell.y + 1) do
			for x = math.max(0, cell.x - 1), math.min(state.world.data.gridSize.x - 1, cell.x + 1) do
				if x ~= cell.x or y ~= cell.y then
					local key = cellKey(state, x, y)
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

local function addCargoType(state, tile, count)
	local last = state.cargoTypes[#state.cargoTypes]
	if last and last.tile == tile then
		last.count += count
	else
		table.insert(state.cargoTypes, { tile = tile, count = count })
	end
end

local function updateCargo(player, state, locomotiveCell)
	local cell = trackCell(state, locomotiveCell - 1)
	local key = cellKey(state, cell.x, cell.y)
	local pile = state.piles[key]
	local capacity = if state.boosters.Capacity.state == "ACTIVE" then math.huge else Config.capacityValues[state.purchases.Capacity]
	if pile and state.cargo < capacity then
		while state.cargo < capacity and #pile > 0 do
			local batch = pile[1]
			local pickup = math.min(batch.count, capacity - state.cargo)
			batch.count -= pickup
			state.cargo += pickup
			state.cargoValue += pickup * batch.price
			if pickup > 0 then
				addCargoType(state, batch.tile, pickup)
			end
			if batch.count == 0 then
				table.remove(pile, 1)
			end
		end
		if #pile == 0 then
			state.piles[key] = nil
		end
		sendPile(player, state, key)
	end
end

local function sellCargo(state, locomotiveCell)
	local cell = trackCell(state, locomotiveCell - 1)
	if not Rules.canSell(state.cargo, cell, state.station) then
		return false
	end

	local multiplier = if state.boosters.Money.state == "ACTIVE" then 3 else 1
	state.coins += state.cargoValue * multiplier
	state.cargo = 0
	state.cargoValue = 0
	state.cargoTypes = {}
	return true
end

local function growTrack(player, state)
	state.trackDirty = false
	local open = table.clone(state.cleared)
	local obstacles = table.clone(state.world.empty)
	for _, cell in ipairs(state.track) do
		open[cellKey(state, cell.x, cell.y)] = cell
	end
	for key in pairs(state.resources) do
		obstacles[key] = true
	end

	local track = TrackGrowth.findPath(open, obstacles, state.world.data.gridSize)
	if not track or #state.levels > math.floor(0.8 * #track) then
		return false
	end
	local newIndex = {}
	for index, cell in ipairs(track) do
		newIndex[cellKey(state, cell.x, cell.y)] = index
	end
	if #track == #state.track then
		local start = newIndex[cellKey(state, state.track[1].x, state.track[1].y)]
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

	updateDocks(player, state)
	sendTrack(player, state)
	local width = state.world.data.gridSize.x
	local stranded = {}
	for key in pairs(state.piles) do
		if not newIndex[key] then
			table.insert(stranded, key)
		end
	end
	for _, key in ipairs(stranded) do
		local target = TrackGrowth.closest(track, key % width, key // width)
		local targetKey = cellKey(state, target.x, target.y)
		local pile = state.piles[targetKey] or {}
		for _, batch in ipairs(state.piles[key]) do
			table.insert(pile, batch)
		end
		state.piles[targetKey] = pile
		state.piles[key] = nil
		sendPile(player, state, key)
		sendPile(player, state, targetKey)
	end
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
	local cell = trackCell(state, math.floor(state.distance))
	if Rules.inDockArea(cell, state.tntBuilding) then
		state.tntCount = 2
		player:SetAttribute("TNTCount", state.tntCount)
		setTimer(player, "TNT", timer, "COOLDOWN", now)
	end
end

activateBooster.OnServerInvoke = function(player, kind)
	local state = states[player]
	if not state or state.awaitingBoard or state.remaining == 0 or type(kind) ~= "string" or not Boosters.kinds[kind] then
		return false
	end
	local now = workspace:GetServerTimeNow()
	advanceBoosters(player, state, now)
	local timer = state.boosters[kind]
	if kind == "TNT" then
		if not state.tntEnabled or state.tntCount == 0 or state.remaining == 0 then
			return false
		end
		local index = math.floor(state.distance)
		local cell = trackCell(state, index)
		local nextCell = trackCell(state, index + 1)
		local x = cell.x + 2 * (nextCell.y - cell.y)
		local y = cell.y - 2 * (nextCell.x - cell.x)
		local destroyed = Boosters.blast(state.resources, state.world.data.gridSize, x, y)
		for key in pairs(destroyed) do
			local resource = state.resources[key]
			clearResource(player, state, key, resource)
			tileChanged:FireClient(player, resource.x, resource.y, 0, resource.option.resourceDurability)
		end
		state.tntCount -= 1
		player:SetAttribute("TNTCount", state.tntCount)
		if state.remaining == 0 then
			sendPosition(player, state)
		else
			growTrack(player, state)
		end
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
	if state.remaining == 0 or state.awaitingBoard then
		return
	end
	advanceBoosters(player, state, now)
	local priorSpeed = state.speed
	local maximum = Rules.maxSpeed(state.purchases.Speed, #state.levels)
	state.speed = Rules.nextSpeed(priorSpeed, maximum, state.holding, dt)
	local distance = state.distance + (priorSpeed + state.speed) / 2 * dt
	local firstCell = math.floor(state.distance) + 1
	if priorSpeed == 0 and state.speed > 0 then
		firstCell -= 1
	end
	local lastCell = math.floor(distance)
	for cell = firstCell, lastCell do
		updateCargo(player, state, cell)
		updateSaws(player, state, cell)
		sellCargo(state, cell)
		if state.remaining == 0 then
			distance = cell
			break
		end
	end
	local sold = sellCargo(state, math.floor(distance))
	state.distance = distance % #state.track
	if priorSpeed > 0 and state.speed == 0 then
		collectTnt(player, state, now)
	end
	if sold or firstCell <= lastCell then
		setEconomy(player, state)
	end
	if state.speed > 0 then
		state.snapshotElapsed += dt
	end
	if state.remaining > 0 and state.trackDirty and growTrack(player, state) then
		return
	end
	if state.snapshotElapsed >= snapshotInterval or (priorSpeed > 0 and state.speed == 0) then
		state.snapshotElapsed = 0
		sendPosition(player, state)
	end
end

advanceLevel.OnServerInvoke = function(player, completedLevel)
	local state = states[player]
	if closing or not state or state.saving or state.transitioning or state.remaining > 0
		or completedLevel ~= state.levelOrder[state.levelIndex] then
		return false
	end

	state.transitioning = true
	local order, index = LevelProgression.advance(state.levelOrder, state.levelIndex)
	local nextRun = newRun(index, order, state.tntEnabled)
	local record = saves:save(state.saveKey, state.saveToken, SaveData.capture(nextRun), false)
	if not record then
		state.transitioning = false
		return false
	end

	for key, value in pairs(nextRun) do
		state[key] = value
	end
	state.awaitingBoard = true
	state.leaseUntil = record.session.expires
	state.nextSave = os.time() + 30
	state.transitioning = false
	if states[player] == state then
		publishRun(player, state)
	end
	return true
end

local function flush(player)
	readyRequests[player] = nil
	local state = states[player]
	if not state then
		return
	end
	flushes[player] = true
	states[player] = nil
	while state.saving or state.transitioning do
		task.wait()
	end
	local _, reason = saves:save(state.saveKey, state.saveToken, SaveData.capture(state), true)
	if reason then
		warn("TrainMiner final save failed for", player.UserId, reason)
	end
	flushes[player] = nil
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(flush)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(join, player)
end

game:BindToClose(function()
	closing = true
	for player in pairs(states) do
		task.spawn(flush, player)
	end
	local deadline = os.clock() + 25
	while (next(flushes) or next(joining)) and os.clock() < deadline do
		task.wait()
	end
end)

RunService.Heartbeat:Connect(function(dt)
	if closing then
		return
	end
	local now = workspace:GetServerTimeNow()
	local saveTime = os.time()
	for player, state in pairs(states) do
		if saveTime >= state.leaseUntil then
			player:Kick("Your Meadow save session expired. Please rejoin.")
			continue
		end
		step(player, state, math.min(dt, 0.1), now)
		if saveTime >= state.nextSave and not state.saving and not state.transitioning then
			state.saving = true
			local snapshot = SaveData.capture(state)
			task.spawn(function()
				local record, reason = saves:save(state.saveKey, state.saveToken, snapshot, false)
				state.saving = false
				if record then
					state.leaseUntil = record.session.expires
					state.nextSave = os.time() + 30
				elseif reason == "session lost" then
					if states[player] == state then
						player:Kick("Your Meadow save is in use elsewhere. Please rejoin.")
					end
				else
					state.nextSave = os.time() + 10
				end
			end)
		end
	end
end)
