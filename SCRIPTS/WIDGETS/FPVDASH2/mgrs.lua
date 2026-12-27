-- Latitude and longitude (WGS84) to MGRS, the military grid.
--
-- EdgeTX's Lua numbers are 32-bit floats, good to a metre or two here, so
-- this gives 4 + 4 digits: a 10 metre square.

local M = {}

local BANDS = "CDEFGHJKLMNPQRSTUVWX"
local COLUMNS = { "ABCDEFGH", "JKLMNPQR", "STUVWXYZ" }
local ROWS = "ABCDEFGHJKLMNPQRSTUV"

local A = 6378137
local E2 = 0.00669438
local EP2 = E2 / (1 - E2)
local K0 = 0.9996

local function zoneOf(lat, lon)
  local zone = math.min(60, math.floor((lon + 180) / 6) + 1)
  -- Norway and Svalbard have wider zones.
  if lat >= 56 and lat < 64 and lon >= 3 and lon < 12 then return 32 end
  if lat >= 72 and lon >= 0 and lon < 42 then
    if lon < 9 then return 31 elseif lon < 21 then return 33 elseif lon < 33 then return 35 end
    return 37
  end
  return zone
end

-- Returns zone and square ("32T LR"), easting and northing (4 digits
-- each), or nil without a usable position.
function M.convert(lat, lon)
  if not lat or not lon or lat < -80 or lat > 84 or lon < -180 or lon > 180 then return nil end

  local zone = zoneOf(lat, lon)
  local phi = math.rad(lat)
  local sin, cos = math.sin(phi), math.cos(phi)
  local tan = sin / cos
  local t = tan * tan
  local c = EP2 * cos * cos
  local a = cos * math.rad(lon - (zone * 6 - 183))
  local a2 = a * a
  local n = A / math.sqrt(1 - E2 * sin * sin)

  local e4, e6 = E2 * E2, E2 * E2 * E2
  local arc = A * ((1 - E2 / 4 - 3 * e4 / 64 - 5 * e6 / 256) * phi
    - (3 * E2 / 8 + 3 * e4 / 32 + 45 * e6 / 1024) * math.sin(2 * phi)
    + (15 * e4 / 256 + 45 * e6 / 1024) * math.sin(4 * phi)
    - (35 * e6 / 3072) * math.sin(6 * phi))

  local easting = 500000 + K0 * n * a * (1 + a2 / 6 * (1 - t + c)
    + a2 * a2 / 120 * (5 - 18 * t + t * t + 72 * c - 58 * EP2))
  local northing = K0 * (arc + n * tan * a2 * (0.5 + a2 / 24 * (5 - t + 9 * c + 4 * c * c)
    + a2 * a2 / 720 * (61 - 58 * t + t * t + 600 * c - 330 * EP2)))
  if lat < 0 then northing = northing + 10000000 end

  local e, nn = math.floor(easting / 10), math.floor(northing / 10)
  local band = math.min(20, math.floor((lat + 80) / 8) + 1)
  local column = math.floor(e / 10000)
  local row = (math.floor(nn / 10000) + (zone % 2 == 0 and 5 or 0)) % 20 + 1
  local letters = COLUMNS[(zone - 1) % 3 + 1]

  return string.format("%d%s %s%s", zone, string.sub(BANDS, band, band),
    string.sub(letters, column, column), string.sub(ROWS, row, row)),
    string.format("%04d", e % 10000), string.format("%04d", nn % 10000)
end

return M
