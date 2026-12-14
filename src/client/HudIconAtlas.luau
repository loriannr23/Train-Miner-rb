local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")

local tile = 48
local dimensions = Vector2.new(3 * tile, 3 * tile)
local names = {"Coin", "AddWagon", "Merge", "Speed", "Capacity", "Train", "Settings", "Map", "Hand"}
local offsets = {}
for index, name in ipairs(names) do
	local cell = index - 1
	offsets[name] = Vector2.new(cell % 3, math.floor(cell / 3)) * tile
end

-- EditableImage can fail at creation or when its pixels are written.
local ok, content = pcall(function()
	local image = AssetService:CreateEditableImage({Size = dimensions})
	if not image then return nil end
	local source = require(script.Parent:WaitForChild("HudIconPixels"))
	local encoded = buffer.fromstring((source:gsub("%s+", "")))
	local compressed = EncodingService:Base64Decode(encoded)
	local pixels = EncodingService:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
	image:WritePixelsBuffer(Vector2.zero, dimensions, pixels)
	return Content.fromObject(image)
end)

local Atlas = {}
Atlas.available = ok and content ~= nil

function Atlas.apply(label, name)
	if Atlas.available then
		label.ImageContent = content
		label.ImageRectOffset = assert(offsets[name], "Unknown HUD icon " .. name)
		label.ImageRectSize = Vector2.new(tile, tile)
	end
end

return Atlas
