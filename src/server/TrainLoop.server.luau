-- The server owns train movement so every client sees the same lap and resource hits.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TrackRoute = require(ReplicatedStorage:WaitForChild("TrainMiner"):WaitForChild("Shared"):WaitForChild("TrackRoute"))
local prototype = workspace:WaitForChild("TrainMinerPrototype")
local train = prototype:WaitForChild("Train")
local sawWagon = train:FindFirstChild("SawWagon")
local sawRotor = sawWagon and sawWagon:FindFirstChild("SawWagonRotor")
local rotorMount = sawRotor and sawWagon:GetPivot():ToObjectSpace(sawRotor:GetPivot())
local rotorAxis = sawRotor and sawRotor:GetAttribute("SpinAxis")
local rotorScale = sawRotor and sawRotor:GetScale()
local lastRotorLevel
local harvestOffset = sawWagon and sawWagon:GetAttribute("RouteOffset") or 0
-- Older scene snapshots can run without the separately imported saw mount.
local sawModule = train:FindFirstChild("SawModule")
local blade = sawModule and sawModule:FindFirstChild("SawBlade")
local hub = sawModule and sawModule:FindFirstChild("SawHub")
local animateSaw = blade and blade:IsA("BasePart") and hub and hub:IsA("BasePart")
local teeth = {}
if animateSaw then
	for _, item in ipairs(sawModule:GetChildren()) do
		if item:IsA("BasePart") and item.Name:match("^SawTooth_") then
			table.insert(teeth, item)
		end
	end
end

local sawColors = {
	[1] = Color3.fromRGB(205, 228, 235), [2] = Color3.fromRGB(64, 204, 235),
	[3] = Color3.fromRGB(255, 189, 67), [4] = Color3.fromRGB(255, 110, 83),
	[5] = Color3.fromRGB(189, 112, 255),
}

local points = {
	Vector3.new(-18, 1.05, -11), Vector3.new(0, 1.05, -16), Vector3.new(18, 1.05, -11),
	Vector3.new(22, 1.05, 0), Vector3.new(18, 1.05, 11), Vector3.new(0, 1.05, 16),
	Vector3.new(-18, 1.05, 11), Vector3.new(-22, 1.05, 0),
}

local route = assert(TrackRoute.fromPoints(points))
local wagons = {}
-- The flatbed model places its axles at local Z = ±2.8 studs.
local WAGON_HALF_WHEELBASE = 2.8
local modules = prototype:FindFirstChild("TrackModules")
if modules then
	local modularRoute, reason = TrackRoute.fromModules(modules)
	if modularRoute then
		route = modularRoute

	else
		warn("Train Miner track modules: " .. reason .. ". Using the starter route.")
	end
end

for _, child in ipairs(train:GetChildren()) do
	if not child:IsA("Model") then continue end
	local offset = child:GetAttribute("RouteOffset")
	if typeof(offset) == "number" then
		table.insert(wagons, { Model = child, Offset = offset, HalfWheelbase = child:GetAttribute("HalfWheelbase") or WAGON_HALF_WHEELBASE })
	elseif modules and not sawWagon and child.Name:match("^WoodWagon_%d+$") then
		local legacyOffset = train:GetPivot():PointToObjectSpace(child:GetPivot().Position).Z
		table.insert(wagons, { Model = child, Offset = legacyOffset, HalfWheelbase = WAGON_HALF_WHEELBASE })
	end
end

local rig = train:FindFirstChild("AnimatedLocomotive")
local cutter = rig and rig:FindFirstChild("Cutter")
if cutter and not cutter:IsA("Model") then cutter = nil end
local cutterOffset = cutter and train:GetPivot():ToObjectSpace(cutter:GetPivot())
local cutterBaseScale = cutter and cutter:GetScale()
local cutterDisc = cutter and cutter:FindFirstChild("CutterDisc")
local lastCutterLevel
local axles = {}
if rig then
	for _, axle in ipairs(rig:GetChildren()) do
		local radius = axle:GetAttribute("WheelRadius")
		if axle:IsA("Model") and typeof(radius) == "number" and radius > 0 then
			table.insert(axles, {
				Model = axle,
				Offset = train:GetPivot():ToObjectSpace(axle:GetPivot()),
				Radius = radius,
			})
		end
	end
end

local function wagonFrame(wagonDistance, halfWheelbase)
	local center, forward = TrackRoute.sample(route, wagonDistance)
	local frontAxle = TrackRoute.sample(route, wagonDistance + halfWheelbase)
	local rearAxle = TrackRoute.sample(route, wagonDistance - halfWheelbase)
	local chord = frontAxle - rearAxle
	if chord.Magnitude < 0.001 then
		return CFrame.lookAt(center, center + forward)
	end
	-- A rigid flatbed spans its two axle positions through the curve.
	return CFrame.lookAt((frontAxle + rearAxle) * 0.5, frontAxle)
end

local distance = 0
local sawSpin = 0
RunService.Heartbeat:Connect(function(deltaTime)
	local speed = prototype:GetAttribute("TrainSpeed") or 8
	distance += speed * deltaTime
	local position, direction = TrackRoute.sample(route, distance)
	prototype:SetAttribute("TrainLap", math.floor(distance / route.Length))
	if sawWagon then
		prototype:SetAttribute("HarvestLap", math.floor((distance - harvestOffset) / route.Length))
	end
	train:PivotTo(CFrame.lookAt(position, position + direction))
	for _, wagon in ipairs(wagons) do
		wagon.Model:PivotTo(wagonFrame(distance - wagon.Offset, wagon.HalfWheelbase))
	end
	local pivot = train:GetPivot()
	for _, axle in ipairs(axles) do
		local angle = -(distance / axle.Radius) % (2 * math.pi)
		axle.Model:PivotTo(pivot * axle.Offset * CFrame.Angles(angle, 0, 0))
	end
	sawSpin = (sawSpin + deltaTime * (16 + speed * 0.4)) % (2 * math.pi)
	local level = prototype:GetAttribute("SawLevel") or 1
	local radius = 1.8 + math.clamp(level - 1, 0, 6) * 0.13
	local color = sawColors[level] or sawColors[5]
	if sawWagon then
		if sawRotor and typeof(rotorAxis) == "Vector3" then
			if level ~= lastRotorLevel then
				sawRotor:ScaleTo(rotorScale * radius / 1.8)
				lastRotorLevel = level
			end
			sawRotor:PivotTo(sawWagon:GetPivot() * rotorMount * CFrame.fromAxisAngle(rotorAxis, sawSpin))
		end
		return
	end
	if cutter then
		if level ~= lastCutterLevel then
			-- Scale around the cutter's own axle. Leave its hub and teeth colours intact.
			cutter:ScaleTo(cutterBaseScale * radius / 1.8)
			if cutterDisc and cutterDisc:IsA("BasePart") then
				cutterDisc.Color = color
			end
			lastCutterLevel = level
		end
		cutter:PivotTo(pivot * cutterOffset * CFrame.Angles(0, 0, sawSpin))
		return
	end
	if not animateSaw then return end
	blade.Size = Vector3.new(0.34, radius * 2, radius * 2)
	blade.Color = color
	local center = pivot * CFrame.new(0, 3.05, -7.25)
	local spin = CFrame.Angles(0, 0, sawSpin)
	blade.CFrame = center * spin * CFrame.Angles(math.pi / 2, 0, 0)
	hub.CFrame = center * spin * CFrame.new(0, 0, -0.24) * CFrame.Angles(math.pi / 2, 0, 0)
	for index, tooth in ipairs(teeth) do
		local angle = (index - 1) / #teeth * math.pi * 2
		tooth.CFrame = center * spin * CFrame.new(math.cos(angle) * radius, math.sin(angle) * radius, -0.12) * CFrame.Angles(0, 0, angle)
	end
end)
