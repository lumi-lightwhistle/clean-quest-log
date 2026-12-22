-- Clean Quest Log: colour maths for the looks (Core/LookRules.lua), pure: a colour as lightness (0 to 1), strength and
-- hue (degrees) in Oklab, where equal steps look equal, and back. A colour the screen can't show keeps its lightness
-- and hue and loses strength until it fits. Results are rounded to the screen's 256 steps, as the prototype's hex codes.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- Screen values and light
----------------------------------------
local function linear(c)
	return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
end

local function gamma(c)
	return c <= 0.0031308 and 12.92 * c or 1.055 * c ^ (1 / 2.4) - 0.055
end

-- A colour { r, g, b } (0 to 1) as lightness, strength, hue.
function Logic.ToLCH(rgb)
	local r, g, b = linear(rgb[1]), linear(rgb[2]), linear(rgb[3])
	local l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ^ (1 / 3)
	local m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ^ (1 / 3)
	local s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ^ (1 / 3)
	local A = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s
	local B = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s
	return 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, math.sqrt(A * A + B * B),
		(math.deg(math.atan2(B, A)) + 360) % 360
end

local function linearRGB(L, C, H)
	local a, b = C * math.cos(math.rad(H)), C * math.sin(math.rad(H))
	local l = (L + 0.3963377774 * a + 0.2158037573 * b) ^ 3
	local m = (L - 0.1055613458 * a - 0.0638541728 * b) ^ 3
	local s = (L - 0.0894841775 * a - 1.291485548 * b) ^ 3
	return 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
		-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
		-0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s
end

local function fits(v)
	return v > -0.0005 and v < 1.0005
end

local function step(v)
	v = gamma(math.max(0, math.min(1, v)))
	return math.floor(255 * v + 0.5) / 255
end

-- Lightness, strength, hue as { r, g, b }.
function Logic.FromLCH(L, C, H)
	L, C = math.max(0, math.min(1, L)), math.max(0, C)
	while true do
		local r, g, b = linearRGB(L, C, H)
		if C == 0 or (fits(r) and fits(g) and fits(b)) then
			return { step(r), step(g), step(b) }
		end
		C = math.max(0, C - 0.004)
	end
end

-- "ffd100" as { r, g, b }, and back; nil for anything that isn't six hex digits.
function Logic.HexRGB(h)
	if type(h) ~= "string" or not h:match("^%x%x%x%x%x%x$") then
		return nil
	end
	return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
end

function Logic.RGBHex(c)
	local function byte(v)
		return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5)
	end
	return ("%02x%02x%02x"):format(byte(c[1]), byte(c[2]), byte(c[3]))
end

-- How bright a colour reads as grey (the weights of the client's own desaturation).
function Logic.Grey(c)
	return 0.299 * c[1] + 0.587 * c[2] + 0.114 * c[3]
end
