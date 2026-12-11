-- Run in a separate Studio copy after importing TrackStraight10 and TrackCurve45R.
-- Connection data from the two FBX samples in PR #4, in Roblox coordinates.
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")

local connections = HttpService:JSONDecode([==[
{
 "TrackStraight10": {
  "TrackIn": {
   "position": [
    0,
    0,
    0
   ],
   "forward": [
    0,
    0,
    -1
   ]
  },
  "TrackOut": {
   "position": [
    0,
    0,
    -10
   ],
   "forward": [
    0,
    0,
    -1
   ]
  },
  "centerline": [
   {
    "position": [
     0,
     0,
     0
    ],
    "forward": [
     0,
     0,
     -1
    ]
   },
   {
    "position": [
     0,
     0,
     -10
    ],
    "forward": [
     0,
     0,
     -1
    ]
   }
  ]
 },
 "TrackCurve45R": {
  "TrackIn": {
   "position": [
    0,
    0,
    0
   ],
   "forward": [
    0,
    0,
    -1
   ]
  },
  "TrackOut": {
   "position": [
    4.393398282201785,
    0,
    -10.606601717798211
   ],
   "forward": [
    0.7071067811865475,
    0,
    -0.7071067811865477
   ]
  },
  "centerline": [
   {
    "position": [
     0,
     0,
     0
    ],
    "forward": [
     0,
     0,
     -1
    ]
   },
   {
    "position": [
     0.07222909991704607,
     0,
     -1.4702571049434088
    ],
    "forward": [
     0.09801714032956059,
     0,
     -0.9951847266721969
    ]
   },
   {
    "position": [
     0.28822079395154354,
     0,
     -2.926354830241923
    ],
    "forward": [
     0.19509032201612822,
     0,
     -0.9807852804032304
    ]
   },
   {
    "position": [
     0.645894964016866,
     0,
     -4.354270158816935
    ],
    "forward": [
     0.29028467725446233,
     0,
     -0.9569403357322089
    ]
   },
   {
    "position": [
     1.141807012330699,
     0,
     -5.740251485476346
    ],
    "forward": [
     0.3826834323650897,
     0,
     -0.9238795325112867
    ]
   },
   {
    "position": [
     1.7711810347746741,
     0,
     -7.070951052389964
    ],
    "forward": [
     0.47139673682599764,
     0,
     -0.881921264348355
    ]
   },
   {
    "position": [
     2.52795581546182,
     0,
     -8.333553495294032
    ],
    "forward": [
     0.5555702330196021,
     0,
     -0.8314696123025453
    ]
   },
   {
    "position": [
     3.404843199558945,
     0,
     -9.515899262454681
    ],
    "forward": [
     0.6343932841636454,
     0,
     -0.773010453362737
    ]
   },
   {
    "position": [
     4.393398282201785,
     0,
     -10.606601717798211
    ],
    "forward": [
     0.7071067811865475,
     0,
     -0.7071067811865477
    ]
   }
  ]
 }
}
]==])

local prototype = Workspace:FindFirstChild("TrainMinerPrototype")
assert(prototype, "Open the Train Miner scene before building the module preview.")
assert(not prototype:FindFirstChild("TrackModules"), "TrackModules already exists. Use a fresh Studio copy for the preview.")

local function template(name)
	local source = Workspace:FindFirstChild(name)
	assert(source and (source:IsA("Model") or source:IsA("MeshPart")), "Import " .. name .. ".fbx into Workspace first.")
	return source
end

local templates = {
	TrackStraight10 = template("TrackStraight10"),
	TrackCurve45R = template("TrackCurve45R"),
}

local function localFrame(point)
	local position = Vector3.new(table.unpack(point.position))
	local forward = Vector3.new(table.unpack(point.forward))
	return CFrame.lookAt(position, position + forward)
end

local function addAttachment(host, name, point, order)
	local item = Instance.new("Attachment")
	item.Name = name
	item.CFrame = localFrame(point)
	if order then item:SetAttribute("PointOrder", order) end
	item.Parent = host
end

local function cloneModule(source, worldFrame, info, order)
	local model = Instance.new("Model")
	model.Name = source.Name .. "_" .. order
	local visual = source:Clone()
	visual.Name = "Mesh"
	visual:PivotTo(worldFrame)
	visual.Parent = model

	local reference = Instance.new("Part")
	reference.Name = "Centerline"
	reference.Size = Vector3.new(0.1, 0.1, 0.1)
	reference.Transparency = 1
	reference.CanCollide = false
	reference.CanQuery = false
	reference.CanTouch = false
	reference.Anchored = true
	reference.CFrame = worldFrame
	reference.Parent = model

	local connectors = reference:Clone()
	connectors.Name = "Connectors"
	connectors.Parent = model
	addAttachment(connectors, "TrackIn", info.TrackIn)
	addAttachment(connectors, "TrackOut", info.TrackOut)
	for index = 2, #info.centerline - 1 do
		addAttachment(reference, "Point" .. (index - 1), info.centerline[index], index - 1)
	end

	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then part.Anchored = true end
	end
	model.WorldPivot = worldFrame
	model:SetAttribute("RouteOrder", order)
	return model
end

-- Four times straight → right curve → right curve gives four 90° corners.
-- The first straight passes the existing sell zone on the south side.
local route = Instance.new("Folder")
route.Name = "TrackModules"
local first = CFrame.lookAt(Vector3.new(-5, 1.05, 20), Vector3.new(5, 1.05, 20))
local cursor = first
local order = 0
for _ = 1, 4 do
	for _, name in ipairs({ "TrackStraight10", "TrackCurve45R", "TrackCurve45R" }) do
		order += 1
		local info = connections[name]
		local frame = cursor * localFrame(info.TrackIn):Inverse()
		cloneModule(templates[name], frame, info, order).Parent = route
		cursor = frame * localFrame(info.TrackOut)
	end
end
assert((cursor.Position - first.Position).Magnitude < 0.05
	and cursor.LookVector:Dot(first.LookVector) > 0.999, "Sample geometry did not close the route.")

for _, source in pairs(templates) do
	source.Parent = game:GetService("ServerStorage")
end
route.Parent = prototype

local legacyTrack = prototype:FindFirstChild("Track")
if legacyTrack then
	for _, part in ipairs(legacyTrack:GetDescendants()) do
		if part:IsA("BasePart") and (part.Name == "BlueSteelRail" or part.Name == "HoneyWoodSleeper") then
			part.Transparency = 1
			part.CanCollide = false
			part.CanQuery = false
		end
	end
end
print("Train Miner: attached " .. order .. " track modules. Use Play to check the curve and the sell zone.")
