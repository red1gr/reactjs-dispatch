-- Checks what players send before an alert is stored or shown.
local QBCore = exports['qb-core']:GetCoreObject()

local COOLDOWN = 5      -- seconds between two alerts of the same type from one player
local BURST = 5         -- most alerts one player can send in 10 seconds
local recent = {}

-- Fixed pictures are chosen here. An image address sent by a player is never used.
local IMAGES = {
    prisonbreak = "https://tse4.mm.bing.net/th?id=OIP.pBPiSyh2AapcIFTyQQJncAHaEK&pid=Api&P=0&h=180",
    storerobbery = "https://vignette2.wikia.nocookie.net/gta/images/6/62/Logo_247_GTAV.png/revision/latest?cb=20140315134605&path-prefix=fr",
    bankrobbery = "https://banking.gta.world/img/logo/fleeca-top.png",
    paletobankrobbery = "https://img.gta5-mods.com/q75/images/paleto-bay-bank-robbery-menyoo/9ba244-3.jpg",
    yachtheist = "https://tse3.mm.bing.net/th?id=OIP.KiSbIDJRqcXqbKZ7PwE2ygHaEK&pid=Api&P=0&h=180"
}

-- Alerts this resource detects itself. They always happen where the player is standing.
local DETECTED = {
    shooting = true, vehicleshots = true, speeding = true, fight = true, carjack = true,
    vehicletheft = true, explosion = true, civdown = true, officerdown = true
}

-- Compares a detected alert with what the server can see. Needs OneSync.
local function isPlausible(ped, codeName)
    if codeName == "shooting" then
        return GetSelectedPedWeapon(ped) % 0x100000000 ~= GetHashKey("WEAPON_UNARMED") % 0x100000000
    end
    if codeName == "vehicleshots" then
        return GetVehiclePedIsIn(ped, false) ~= 0
    end
    if codeName == "speeding" then
        local vehicle = GetVehiclePedIsIn(ped, false)
        -- 50 km/h leaves room for network delay; the client asks for 80 or more.
        return vehicle ~= 0 and #GetEntityVelocity(vehicle) * 3.6 >= 50
    end
    return true
end

local function text(value, max)
    if type(value) == "string" and #value > 0 then return value:sub(1, max) end
end

local function number(value, min, max)
    if type(value) == "number" and value == value then return math.min(math.max(value, min), max) end
end

local function allowed(src, codeName)
    local now = os.time()
    local mine = recent[src] or { last = {}, times = {} }
    recent[src] = mine

    for i = #mine.times, 1, -1 do
        if now - mine.times[i] >= 10 then table.remove(mine.times, i) end
    end
    if #mine.times >= BURST or (mine.last[codeName] and now - mine.last[codeName] < COOLDOWN) then
        return false
    end

    mine.last[codeName] = now
    mine.times[#mine.times + 1] = now
    return true
end

-- Returns a clean copy of an alert, or nil if it must be dropped.
function CleanAlert(src, data)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or type(data) ~= "table" then return end

    local message, codeName = text(data.message, 80), text(data.codeName, 40)
    local coords = data.coords
    local hasCoords = (type(coords) == "vector3" or type(coords) == "table")
        and type(coords.x) == "number" and type(coords.y) == "number"
    if not message or not codeName or not hasCoords or type(data.jobs) ~= "table" then return end

    local jobs = {}
    for _, job in pairs(data.jobs) do
        if #jobs < 10 and text(job, 30) then jobs[#jobs + 1] = text(job, 30) end
    end
    if #jobs == 0 then return end

    local ped = GetPlayerPed(src)
    if DETECTED[codeName] and ped ~= 0 then
        if not isPlausible(ped, codeName) then return end
        coords = GetEntityCoords(ped) -- never trust the position sent by the player
    end

    if not allowed(src, codeName) then return end

    local alert = type(data.alert) == "table" and data.alert or {}
    local info = Player.PlayerData.charinfo
    local clean = {
        message = message,
        codeName = codeName,
        code = text(data.code, 10) or "10-80",
        coords = { x = coords.x, y = coords.y, z = tonumber(coords.z) or 0.0 },
        jobs = jobs,
        street = text(data.street, 100),
        gender = text(data.gender, 20),
        vehicle = text(data.vehicle, 50),
        plate = text(data.plate, 12),
        color = text(data.color, 60),
        class = text(data.class, 40),
        doors = text(data.doors, 20),
        doorCount = text(data.doorCount, 20),
        heading = text(data.heading, 20),
        weapon = text(data.weapon, 60),
        information = text(data.information, 200),
        automaticGunfire = data.automaticGunfire == true,
        alertTime = number(data.alertTime, 1, 60),
        image = IMAGES[codeName],
        alert = {
            radius = number(alert.radius, 0, 100) or 0,
            sprite = number(alert.sprite, 0, 900),
            color = number(alert.color, 0, 85),
            scale = number(alert.scale, 0.1, 2),
            length = number(alert.length, 1, 10),
            sound = text(alert.sound, 40),
            flash = alert.flash == true
        }
    }

    -- Identity always comes from the server, so nobody can pose as another player.
    if data.anonymous == true then
        clean.name = locale('anon')
        clean.number = locale('hidden_number')
    else
        if data.name then clean.name = info.firstname .. " " .. info.lastname end
        if data.number then clean.number = tostring(info.phone) end
        if data.callsign then clean.callsign = tostring(Player.PlayerData.metadata.callsign) end
    end

    return clean
end

-- Calls done(url) exactly once. The alert is never held back longer than 4 seconds.
function TakeScreenshot(src, done)
    local finished = false
    local function finish(url)
        if finished then return end
        finished = true
        done(url ~= "" and url or nil)
    end

    if GetConvar('dispatch_webhook', '') == '' or GetResourceState('screenshot-basic') ~= 'started' then
        return finish()
    end

    SetTimeout(4000, finish)
    exports['screenshot-basic']:requestClientScreenshot(src, { encoding = 'jpg', quality = 0.5 }, function(err, image)
        if err then return finish() end
        exports[GetCurrentResourceName()]:uploadScreenshot(image, finish)
    end)
end

AddEventHandler('playerDropped', function()
    recent[source] = nil
end)
