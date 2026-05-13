local function loadColorsList(filename)
  local colors = {}
  for line in io.lines(filename) do
    table.insert(colors, rgbm.new(line))
  end
  return function () return table.random(colors) end
end

local TrafficConfig = require('TrafficConfig')
local colorRandom = loadColorsList('extension/config/data_oem_colors_modern.txt')
local colorBland = loadColorsList('extension/config/data_oem_colors_vintage.txt')

--- @class CarDefinitionLights
--- @field headlights string[]
--- @field rear string[]
--- @field rearCombined string[]
--- @field brakes string[]

--- @class CarDefinitionDimensions
--- @field front number
--- @field rear number
--- @field turningOffset number
--- @field width number
--- @field wheelRadius number
--- @field fakeShadowX number
--- @field fakeShadowZ number
--- @field heightOffset number

--- @class CarDefinitionPhysics
--- @field mass number
--- @field width number
--- @field length number
--- @field wheelsGripForce number
--- @field suspensionTravel number
--- @field suspensionForce number
--- @field suspensionDamping number
--- @field cog vec3|nil

--- @class CarDefinition
--- @field main string
--- @field lod string
--- @field fullLod string
--- @field collider string
--- @field maxSpeed number
--- @field dynamic number
--- @field chance number
--- @field color fun(): rgbm
--- @field lights CarDefinitionLights
--- @field dimensions CarDefinitionDimensions
--- @field physics CarDefinitionPhysics
--- @field cache any

local massMult = TrafficConfig.carnageMode and 0.001 or 1
local speedMultiplier = TrafficConfig.speedMultiplier or 1

--- @type CarDefinition[]
local cars = {}

---@param id string
---@return number
local function guessChance(id)
  id = id:lower():match('^[%w_]+')
  if id:find('bus') or id:find('amg') or id:find('alf') then return 0.3 end
  if id:find('fer') then return 0.2 end
  if id:find('transit') or id:find('mer') or id:find('bmw') then return 0.5 end
  return 1
end

local function rescanCars()
  local dataDir = 'extension/lua/tools/csp-traffic-tool/data'
  for _, v in ipairs(io.scanDir(dataDir, '*.json')) do
    local item = JSON.parse(io.load('%s/%s' % {dataDir, v}))
    item.main = '%s/%s' % {dataDir, item.main}
    item.lod = '%s/%s' % {dataDir, item.lod}
    item.collider = '%s/%s' % {dataDir, item.collider}
    if io.fileExists(item.main) and io.fileExists(item.lod) and io.fileExists(item.collider) then
      item.color = item.color == 'modern' and colorRandom or colorBland
      item.cache = {}
      item.dynamic = item.dynamic or 0.8
      item.maxSpeed = item.maxSpeed or 120
      item.chance = item.chance or guessChance(v)
      item.lights = table.assign({
        headlights = {},
        rear = {},
        brakes = {},
      }, item.lights)
      item.dimensions = table.assign({
        front = 0.5, 
        rear = 4, 
        turningOffset = 2.3, 
        width = 1.6,
        wheelRadius = 0.33,
        fakeShadowX = 0.8 + 0.35,
        fakeShadowZ = 2.25 + 0.15,
      }, item.dimensions)
      item.physics = table.assign({
        mass = 1500,
        width = 1.5,
        length = 3,
        wheelsGripForce = 7,
        suspensionTravel = 0.05,
        suspensionForce = 30,
        suspensionDamping = 15
      }, item.physics)
      item.physics.mass = item.physics.mass * massMult
      item.maxSpeed = item.maxSpeed * speedMultiplier
      cars[#cars + 1] = item
    end
  end
end

local function rescanTrafficCarDirs()
  local carsDir = 'content/cars'
  for _, dirName in ipairs(io.scanDir(carsDir, 'traffic_*')) do
    local dir = '%s/%s' % {carsDir, dirName}
    local collider = '%s/collider.kn5' % dir
    if not io.fileExists(collider) then goto continue end

    -- find main KN5: not collider.kn5, no _lod_ in name
    local mainFile = nil
    for _, f in ipairs(io.scanDir(dir, '*.kn5')) do
      if f ~= 'collider.kn5' and not f:find('_lod_') then
        mainFile = f
        break
      end
    end
    if not mainFile then goto continue end

    local main = '%s/%s' % {dir, mainFile}
    local stem = mainFile:match('^(.+)%.kn5$')

    -- best distant LOD: _lod_d > _lod_c > _lod_b > main
    local lod = main
    for _, suffix in ipairs({'_lod_d', '_lod_c', '_lod_b'}) do
      local candidate = '%s/%s%s.kn5' % {dir, stem, suffix}
      if io.fileExists(candidate) then lod = candidate break end
    end

    local lodBPath = '%s/%s_lod_b.kn5' % {dir, stem}
    local lodCPath = '%s/%s_lod_c.kn5' % {dir, stem}
    local hasLodB = io.fileExists(lodBPath)
    local hasLodC = io.fileExists(lodCPath)

    -- fullLod (close-up): _lod_b (converted cars) > _lod_c (AEGIS purpose-built) > lod (_lod_d)
    -- Never fall back to main — complex materials cause visual bugs in the fullLOD system.
    local fullLod = hasLodB and lodBPath or (hasLodC and lodCPath or lod)

    -- no _lod_c means large vehicle → lower spawn chance
    local chance = hasLodC and guessChance(dirName) or 0.3

    -- converted AC cars (have _lod_b) have Y=0 at wheel hub centre, not road level.
    -- data.acd is encrypted with placeholder physics, so wheel radius can't be read at runtime.
    -- 0.20 is empirically correct for Japanese city cars in this pack.
    local wheelRadius = hasLodB and 0.20 or 0.33
    local heightOffset = hasLodB and 0.20 or 0

    cars[#cars + 1] = {
      main = main,
      lod = lod,
      fullLod = fullLod,
      collider = collider,
      color = colorRandom,
      cache = {},
      dynamic = 0.8,
      maxSpeed = 120 * speedMultiplier,
      chance = chance,
      lights = { headlights = {}, rear = {}, brakes = {}, rearCombined = {} },
      dimensions = {
        front = 0.5,
        rear = 4,
        turningOffset = 2.3,
        width = 1.6,
        wheelRadius = wheelRadius,
        fakeShadowX = 0.8 + 0.35,
        fakeShadowZ = 2.25 + 0.15,
        heightOffset = heightOffset,
      },
      physics = {
        mass = 1500 * massMult,
        width = 1.5,
        length = 3,
        wheelsGripForce = 7,
        suspensionTravel = 0.05,
        suspensionForce = 30,
        suspensionDamping = 15,
      },
    }

    ::continue::
  end
end

rescanCars()
rescanTrafficCarDirs()
ac.onSharedEvent('tools.TrafficTool.rescanCars', function()
  rescanCars()
  rescanTrafficCarDirs()
end)

return cars
