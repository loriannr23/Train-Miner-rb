-- Edit mode: import the four FBX files from PR #10 into Workspace.
-- If the exports are newer than this snapshot, replace only the JSON below with their mounts.json.
local mounts = game:GetService("HttpService"):JSONDecode([==[
{
  "space": "Roblox design studs; +Y up, forward -Z",
  "chassis": {
    "CouplerIn": [
      0,
      1.02,
      -4.3
    ],
    "CouplerOut": [
      0,
      1.02,
      4.3
    ],
    "forward": [
      0,
      0,
      -1
    ],
    "PayloadMount": [
      0,
      1.75,
      0
    ],
    "halfWheelbase": 2.8
  },
  "payloads": {
    "CargoPod": {
      "mount": "PayloadMount"
    },
    "SawWagonMount": {
      "mount": "PayloadMount",
      "RotorMount": [
        1.68,
        1.48,
        -0.72
      ],
      "HarvestPoint": [
        1.68,
        -1.75,
        -0.72
      ]
    },
    "SawWagonRotor": {
      "mount": "RotorMount",
      "rotationAxis": [
        1,
        0,
        0
      ]
    }
  }
}
]==])

local train = workspace:WaitForChild("TrainMinerPrototype"):WaitForChild("Train")
assert(not train:FindFirstChild("SawWagon"), "A modular consist is already installed")
local pivot = train:GetPivot()
local sources, models = {}, {}
for _, name in ipairs({ "WagonChassis", "CargoPod", "SawWagonMount", "SawWagonRotor" }) do
	local item = workspace:FindFirstChild(name)
	assert(item and (item:IsA("Model") or item:IsA("MeshPart")), "Missing FBX import: " .. name)
	sources[name] = item
end

local function vec(values)
	return Vector3.new(table.unpack(values))
end

local function anchor(instance)
	if instance:IsA("BasePart") then
		instance.Anchored = true
		instance.CanCollide = false
		instance.CanTouch = false
	end
end

local function mount(parent, name, frame)
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = frame
	local visual = sources[name]:Clone()
	visual:PivotTo(frame)
	visual.Parent = model
	model.Parent = parent
	return model
end

local function point(parent, name, frame)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.new(0.1, 0.1, 0.1)
	part.Transparency = 1
	part.CanQuery = false
	part.CFrame = frame
	anchor(part)
	part.Parent = parent
	return part
end

local chassis = mounts.chassis
local payload = vec(chassis.PayloadMount)
local couplingPitch = vec(chassis.CouplerOut).Z - vec(chassis.CouplerIn).Z
-- The locomotive pair does not yet ship a rear coupler frame. Use the first
-- legacy wagon offset as the initial spacing and verify the gap in Studio.
local oldFirst = train:FindFirstChild("WoodWagon_1")
local firstOffset = oldFirst and pivot:PointToObjectSpace(oldFirst:GetPivot().Position).Z or 10
for index = 1, 3 do
	local saw = index == 1
	local offset = firstOffset + (index - 1) * couplingPitch
	local frame = pivot * CFrame.new(0, 0, offset)
	local wagon = Instance.new("Model")
	wagon.Name = saw and "SawWagon" or ("CargoWagon_%d"):format(index - 1)
	wagon.WorldPivot = frame
	wagon:SetAttribute("RouteOffset", offset)
	wagon:SetAttribute("HalfWheelbase", chassis.halfWheelbase)
	mount(wagon, "WagonChassis", frame)
	local payloadFrame = frame * CFrame.new(payload)
	if saw then
		local sawMount = mounts.payloads.SawWagonMount
		mount(wagon, "SawWagonMount", payloadFrame)
		local rotor = mount(wagon, "SawWagonRotor", payloadFrame * CFrame.new(vec(sawMount.RotorMount)))
		rotor:SetAttribute("SpinAxis", vec(mounts.payloads.SawWagonRotor.rotationAxis).Unit)
		point(wagon, "HarvestPoint", payloadFrame * CFrame.new(vec(sawMount.HarvestPoint)))
	else
		mount(wagon, "CargoPod", payloadFrame)
		point(wagon, "CargoDisplay", payloadFrame * CFrame.new(0, 1.1, 0))
	end
	for _, part in ipairs(wagon:GetDescendants()) do anchor(part) end
	table.insert(models, wagon)
end

-- Swap only after all three assemblies have been built successfully.
for _, child in ipairs(train:GetChildren()) do
	if child:IsA("Model") and child.Name:match("^WoodWagon_%d+$") then
		child:Destroy()
	elseif child.Name == "SawModule" then
		for _, part in ipairs(child:GetDescendants()) do
			if part:IsA("BasePart") then part.Transparency = 1 end
		end
	end
end
local loco = train:FindFirstChild("AnimatedLocomotive")
local cutter = loco and loco:FindFirstChild("Cutter")
if cutter then
	for _, part in ipairs(cutter:GetDescendants()) do
		if part:IsA("BasePart") then part.Transparency = 1 end
	end
end
for _, wagon in ipairs(models) do wagon.Parent = train end
for _, item in pairs(sources) do item.Parent = game:GetService("ServerStorage") end
print("Installed a saw wagon and two cargo wagons.")
