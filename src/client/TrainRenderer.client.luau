local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TrackMotion = require(script.Parent:WaitForChild("TrackMotion"))
local TrackVisuals = require(script.Parent:WaitForChild("TrackVisuals"))
local BoardDocks = require(script.Parent:WaitForChild("BoardDocks"))
local CargoTower = require(script.Parent:WaitForChild("CargoTower"))
local FieldPiles = require(script.Parent:WaitForChild("FieldPiles"))
local player = Players.LocalPlayer
local root = ReplicatedStorage:WaitForChild("TrainMiner")
local trainState = root:WaitForChild("TrainState")
local trackChanged = root:WaitForChild("TrackChanged")
local tileChanged = root:WaitForChild("TileChanged")
local pileChanged = root:WaitForChild("PileChanged")
local levels = root:WaitForChild("Shared"):WaitForChild("Levels")

local palettes = {
	{"E2423B", "9B2622"}, {"6ED62E", "519E26"}, {"3E67FA"}, {"D89D1C", "CB930D"},
	{"B94BCD", "9935AA"}, {"0DCEC1", "1C9289"}, {"FF7100"}, {"C9D532", "0AFF1A"},
	{"68BADD", "3D00DD"}, {"DEDEA3", "BC8B58"}, {"E4A253", "EC5A5A"}, {"22B5A0", "A853B4"},
	{"D59CAE", "C77065"}, {"8FA4CD", "A36CAF"}, {"AEDEE4", "49D8CD"}, {"E9A471", "F54949"},
	{"EE0065", "5DBF26"}, {"8F00F6", "4B82B6"}, {"3B0DCB", "CE8000"},
}

local track, snapshot
local templates, train
local vehicles = {}
local tileUpdates = {}
local board
local snapshotRequested = false
local wagonDirty = true
local boardTemplates, cargoTower
local trackDirty = false
local piles = FieldPiles.new()
local boardWatch
local pendingPiles = {}
local chassisNames = {Locomotive = "Train_B_Color", CargoWagon = "Cargo_B_Color", SawWagon = "Saw_B_Color_2"}

local function levelData()
	local module = levels:FindFirstChild(player:GetAttribute("LevelId") or "Meadow")
	return if module then require(module) else nil
end

local function jsonAttribute(name)
	local value = player:GetAttribute(name)
	if type(value) ~= "string" then return nil end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, value)
	return if ok and type(decoded) == "table" then decoded else nil
end

local function wagonLevels()
	local value = player:GetAttribute("WagonLevels")
	if type(value) ~= "string" then return {} end
	local ok, levels = pcall(HttpService.JSONDecode, HttpService, value)
	return if ok and type(levels) == "table" then levels else {}
end

local function setSawColors(model, level)
	local palette = palettes[level]
	if not palette then return end
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			local slot = part:GetAttribute("WagonColorSlot")
			if slot == 1 or slot == 2 then
				part.Color = Color3.fromHex(palette[slot] or palette[1])
			end
		end
	end
end

local function updateCargo()
	if not cargoTower then return end
	local station = board and board:FindFirstChild("SellingStation")
	cargoTower:update(
		player:GetAttribute("CargoCount") or 0,
		player:GetAttribute("CargoMax") or 0,
		player:GetAttribute("CapacityState") == "ACTIVE",
		station,
		jsonAttribute("CargoTypes"),
		levelData()
	)
end

local function addVehicle(name, index, level)
	local model = templates:FindFirstChild(name):Clone()
	model.Name = if name == "SawWagon" then "SawWagon" .. (index - 2) else name
	-- Keep one tile between pivots so the render stays aligned with the server's wagon cells.
	local _, size = model:GetBoundingBox()
	local length = size.Z
	if length > 0 then model:ScaleTo(model:GetScale() * 7.7 / length) end
	local pivot = model:GetPivot()
	local chassis = model:FindFirstChild(chassisNames[name])
	local wheelBottom = 0
	if chassis and chassis:IsA("BasePart") then
		local localPose = pivot:ToObjectSpace(chassis.CFrame)
		local halfHeight = (math.abs(localPose.RightVector.Y) * chassis.Size.X
			+ math.abs(localPose.UpVector.Y) * chassis.Size.Y
			+ math.abs(localPose.LookVector.Y) * chassis.Size.Z) / 2
		wheelBottom = localPose.Position.Y - halfHeight
	end
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
		end
	end
	local saw = model:FindFirstChild("Saw", true)
	local rest = if saw and saw:IsA("BasePart") then model:GetPivot():ToObjectSpace(saw.CFrame) else nil
	if level then setSawColors(model, level) end
	model.Parent = train
	vehicles[index] = {model = model, saw = saw, rest = rest, wheelBottom = wheelBottom}
end

local function syncVehicles()
	if not train or not track or not snapshot then return end
	if #vehicles == 0 then
		addVehicle("Locomotive", 1)
		addVehicle("CargoWagon", 2)
		cargoTower = CargoTower.new(vehicles[2].model)
		updateCargo()
	end
	wagonDirty = false
	local levels = wagonLevels()
	for index = #vehicles, #levels + 3, -1 do
		vehicles[index].model:Destroy()
		vehicles[index] = nil
	end
	for index, level in ipairs(levels) do
		local slot = index + 2
		if vehicles[slot] then
			setSawColors(vehicles[slot].model, level)
		else
			addVehicle("SawWagon", slot, level)
		end
	end
end

local function updateTile(cell, hp, maxHp)
	local id = cell:GetAttribute("TileId")
	local stages = templates and templates:FindFirstChild("TileStages")
	if not id or id < 2 then return end
	local stage = if hp <= 0 then 0 else math.clamp(math.ceil(hp / maxHp * 6), 1, 6)
	if stage == (cell:GetAttribute("VisualHpStage") or 6) then return end
	local family = stages and stages:FindFirstChild(tostring(id))
	local replacement = family and family:FindFirstChild(tostring(stage))
	if stage > 0 and family and not replacement then return end
	-- Fireworks and other single-stage resources keep their initial mesh until cleared.
	if stage > 0 and not replacement then return end
	local pivot = cell:GetPivot()
	for _, child in ipairs(cell:GetChildren()) do
		if child.Name ~= "Ground" and child.Name ~= "OuterKerb" then child:Destroy() end
	end
	if replacement then
		local mesh = replacement:Clone()
		mesh:SetAttribute("ClientStage", true)
		mesh:PivotTo(pivot)
		mesh.Parent = cell
	end
	if stage == 0 then
		local ground = cell:FindFirstChild("Ground")
		if ground and ground:IsA("BasePart") then
			local parity = (cell:GetAttribute("TileX") + cell:GetAttribute("TileY")) % 2
			ground.Color = Color3.fromHex(if parity == 0 then "AFF578" else "A4F065")
		end
	end
	cell:SetAttribute("VisualHpStage", stage)
end

-- Server-built board parts can replicate back in after the client has swapped or cleared them.
local function keepTileStage(descendant)
	if not board then return end
	local child = descendant
	while child.Parent and child.Parent.Parent ~= board do
		child = child.Parent
	end
	local tile = child.Parent
	if not tile or tile.Parent ~= board or tile:GetAttribute("VisualHpStage") == nil then return end
	if child.Name == "Ground" or child.Name == "OuterKerb" or child:GetAttribute("ClientStage") then return end
	task.defer(function()
		if child.Parent == tile then child:Destroy() end
	end)
end

local function applyTileUpdates()
	if not board or not templates then return end
	for name, update in pairs(tileUpdates) do
		local cell = board:FindFirstChild(name)
		if cell then
			updateTile(cell, update.hp, update.maxHp)
			tileUpdates[name] = nil
		end
	end
end

local function requestSnapshot()
	if snapshotRequested or not templates or not board then return end
	snapshotRequested = true
	trackChanged:FireServer(player:GetAttribute("LevelId") or "Meadow")
end

tileChanged.OnClientEvent:Connect(function(x, y, hp, maxHp)
	tileUpdates[string.format("Tile_%d_%d", x, y)] = { hp = hp, maxHp = maxHp }
	applyTileUpdates()
end)
local function onTrack(x, y)
	if not track then return false end
	for _, cell in ipairs(track) do
		if cell.x == x and cell.y == y then return true end
	end
	return false
end

local function applyPile(x, y, batches)
	if not board then
		pendingPiles[x .. "_" .. y] = { x = x, y = y, batches = batches }
		return
	end
	local cargo = vehicles[2] and vehicles[2].model
	local target = if cargo and onTrack(x, y) then function()
		return cargo:GetPivot() + Vector3.new(0, 2, 0)
	end else nil
	piles:set(board, levelData(), x, y, batches, 0.55, target)
end

pileChanged.OnClientEvent:Connect(applyPile)
player:GetAttributeChangedSignal("LevelId"):Connect(function()
	piles:clear()
	table.clear(pendingPiles)
end)

trackChanged.OnClientEvent:Connect(function(cells)
	track = cells
	trackDirty = true
	snapshot = nil
end)
trainState.OnClientEvent:Connect(function(distance, speed, serverTime)
	snapshot = TrackMotion.receive(snapshot, distance, speed, serverTime, workspace:GetServerTimeNow(), track and #track)
end)
player:GetAttributeChangedSignal("WagonLevels"):Connect(function()
	wagonDirty = true
end)

local function updateDocks()
	if board and boardTemplates then BoardDocks.update(board, player, boardTemplates) end
end

for _, attribute in ipairs({"StationX", "StationY", "TNTBuildingX", "TNTBuildingY", "TNTState"}) do
	player:GetAttributeChangedSignal(attribute):Connect(function() task.defer(updateDocks) end)
end

for _, attribute in ipairs({"CargoCount", "CargoMax", "CapacityState", "CargoTypes"}) do
	player:GetAttributeChangedSignal(attribute):Connect(updateCargo)
end

local function connectScene()
	boardTemplates = ReplicatedStorage:FindFirstChild("MeadowTemplates")
	local nextTemplates = ReplicatedStorage:FindFirstChild("MeadowTrainTemplates")
	local nextBoard = workspace:FindFirstChild("MeadowBoard")
	if nextBoard ~= board then
		if boardWatch then boardWatch:Disconnect() end
		board = nextBoard
		boardWatch = if board then board.DescendantAdded:Connect(keepTileStage) else nil
		trackDirty = true
		snapshotRequested = false
		piles:clear()
		if board then
			for key, pile in pairs(pendingPiles) do
				pendingPiles[key] = nil
				applyPile(pile.x, pile.y, pile.batches)
			end
		end
	end
	if nextTemplates and not templates then
		templates = nextTemplates
		train = Instance.new("Model")
		train.Name = "MeadowTrain"
		train.Parent = workspace
		-- Initialize after a track snapshot so templates are never visible at the origin.
	end
	applyTileUpdates()
	updateDocks()
	requestSnapshot()
end
ReplicatedStorage.ChildAdded:Connect(connectScene)
workspace.ChildAdded:Connect(connectScene)
workspace.ChildRemoved:Connect(connectScene)
connectScene()

RunService:BindToRenderStep("TrainMinerVehicles", Enum.RenderPriority.Camera.Value - 1, function()
	if not track or #track < 2 or not snapshot or not train then return end
	if wagonDirty then syncVehicles() end
	if trackDirty and board and boardTemplates then
		TrackVisuals.apply(board, boardTemplates, track)
		trackDirty = false
	end
	local now = workspace:GetServerTimeNow()
	if cargoTower then cargoTower:pulse(now) end
	local distance = TrackMotion.distance(snapshot, now)
	-- The imported Meadow rail heads are about 1.09 studs above the board.
	local railHeight = (board and board:GetPivot().Position.Y or 0) + 1.09
	for index, vehicle in ipairs(vehicles) do
		local pose = TrackMotion.pose(track, distance - index + 1, railHeight - vehicle.wheelBottom)
		vehicle.model:PivotTo(pose)
		if vehicle.rest then
			vehicle.saw.CFrame = pose * vehicle.rest * CFrame.Angles(0, now * 12 % (2 * math.pi), 0)
		end
	end
end)
