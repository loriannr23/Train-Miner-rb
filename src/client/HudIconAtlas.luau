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

local ok, image = pcall(AssetService.CreateEditableImage, AssetService, {Size = dimensions})
local content
if ok and image then
	local source = require(script.Parent.HudIconPixels)
	local encoded = buffer.fromstring((source:gsub("%s+", "")))
	local compressed = EncodingService:Base64Decode(encoded)
	local pixels = EncodingService:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
	image:WritePixelsBuffer(Vector2.zero, dimensions, pixels)
	content = Content.fromObject(image)
else
	warn("Train Miner HUD icon atlas could not be allocated")
end

local Atlas = {}
function Atlas.apply(label, name)
	if content then
		label.ImageContent = content
		label.ImageRectOffset = assert(offsets[name], "Unknown HUD icon " .. name)
		label.ImageRectSize = Vector2.new(tile, tile)
	end
end

return Atlas
