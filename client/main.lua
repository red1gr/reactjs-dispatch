QBCore = exports['qb-core']:GetCoreObject()
PlayerData = {}
inNoDispatchZone = false
local nodispatchZones = {} 

function SendReactMessage(action, data)
  SendNUIMessage({action = action, data = data})
end

local blips = {}
local radius2 = {}
local alertsMuted = false
local alertsDisabled = false
local waypointCooldown = false

local function toggleUI(show)
    if show then
        local calls = lib.callback.await('reactjs:callback:getCalls', false)
        if #calls == 0 then
            lib.notify({ description = locale('no_calls'), type = 'error' })
            return
        end

        local options = {}
        for _, call in pairs(calls) do
            options[#options+1] = {
                title = call.code .. ' - ' .. call.message,
                description = 'Click to set waypoint',
                icon = 'map-pin',
                onSelect = function()
                    TriggerServerEvent('reactjs:server:attach', call.id, PlayerData)
                    SetNewWaypoint(call.coords.x, call.coords.y)
                    lib.notify({ description = locale('waypoint_set'), type = 'success' })
                end
            }
        end

        -- Register the context menu before showing it
        lib.registerContext({
            id = 'dispatch_menu',
            title = 'Dispatch Calls',
            options = options
        })

        lib.showContext('dispatch_menu')
    else
        lib.hideContext()
    end
end



RegisterNUICallback('setWaypoint', function(data, cb)
  if data.x and data.y then
    SetNewWaypoint(data.x, data.y)
    cb('ok')
  else
    cb('error')
  end
end)
RegisterNUICallback('closeUI', function(data, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)



-- Zone Functions
local function removeZones()
    for i = 1, #nodispatchZones do
        nodispatchZones[i]:remove()
    end
    nodispatchZones = {}
end

local function createZones()
     removeZones()
     if Config.Locations['NoDispatchZones'][1] then
    	for _, nodispatch in pairs(Config.Locations["NoDispatchZones"]) do
            local nodispatchZone = lib.zones.box({
                coords = nodispatch.coords,
                size = vec3(nodispatch.length, nodispatch.width, nodispatch.maxZ - nodispatch.minZ),
                rotation = nodispatch.heading,
                debug = Config.Debug,
                onEnter = function()
                    inNoDispatchZone = true
                end,
                onExit = function()
                    inNoDispatchZone = false
                end
            })
            nodispatchZones[#nodispatchZones+1] = nodispatchZone
    	end
    end
end

-- Player and job setup
local function setupDispatch()
    local playerInfo = QBCore.Functions.GetPlayerData()
    if not playerInfo or not playerInfo.job then return end
    PlayerData = {
        charinfo = playerInfo.charinfo,
        metadata = { callsign = playerInfo.metadata.callsign },
        citizenid = playerInfo.citizenid,
        job = playerInfo.job
    }
end

local function isJobValid(data)
    if not PlayerData.job then return false end
    local jobName, jobType = PlayerData.job.name, PlayerData.job.type
    if type(data) == "string" then
        return lib.table.contains(Config.Jobs, data) or lib.table.contains(Config.Jobs, jobName)
    elseif type(data) == "table" then
        return lib.table.contains(data, jobType) or lib.table.contains(data, jobName)
    end
    return false
end


local function createBlipData(coords, radius, sprite, color, scale, flash)
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    local rBlip = AddBlipForRadius(coords.x, coords.y, coords.z, radius)
    SetBlipFlashes(blip, flash)
    SetBlipSprite(blip, sprite or 161)
    SetBlipHighDetail(blip, true)
    SetBlipScale(blip, scale or 1.0)
    SetBlipColour(blip, color or 84)
    SetBlipAlpha(blip, 255)
    SetBlipCategory(blip, 2)
    SetBlipColour(rBlip, color or 84)
    SetBlipAlpha(rBlip, 128)

    return blip, rBlip
end

local function createBlip(data, info)
    local sprite = info.sprite or 161
    local color = info.color or 84
    local scale = info.scale or 1.0
    local flash = info.flash or false
    local radiusAlpha = 128
    local timer = math.floor(((info.length or 2) * 60000) / radiusAlpha)
    local blip, radiusBlip = createBlipData(data.coords, info.radius or 0.0, sprite, color, scale, flash)
    if Config.UseSound then
        TriggerServerEvent("InteractSound_SV:PlayOnSource", info.sound or "dispatch", 0.25)
    end
    blips[data.id] = blip
    radius2[data.id] = radiusBlip

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(data.code .. ' - ' .. data.message)
    EndTextCommandSetBlipName(blip)

    while radiusAlpha > 0 do
        Wait(timer)
        radiusAlpha = radiusAlpha - 1
        SetBlipAlpha(radiusBlip, radiusAlpha)
    end

    RemoveBlip(blip)
    RemoveBlip(radiusBlip)
end

local function addBlip(data, blipData)
    CreateThread(function()
        createBlip(data, blipData)
    end)
end


Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)

        -- Stay silent for everyone else: E is also used for doors, shops, etc.
        if IsControlJustReleased(0, 38) and PlayerData.job and isJobValid(PlayerData.job and PlayerData.job.type) and IsOnDuty() then
            SendNUIMessage({ action = "getCurrentAlert" })
        end
    end
end)

RegisterNUICallback('receiveSelectedAlert', function(data, cb)
    if not data or not data.coords or not data.id or not data.jobs then
        print("[NUI] receiveSelectedAlert missing data:", json.encode(data))
        return cb({ success = false })
    end

    if not isJobValid(PlayerData.job and PlayerData.job.type) or not IsOnDuty() then
        return cb({ success = false })
    end

    if not isJobValid(data.jobs) then
        return cb({ success = false })
    end

    SetNewWaypoint(data.coords.x, data.coords.y)
    TriggerServerEvent('reactjs:server:attach', data.id, PlayerData)
    lib.notify({ description = locale('waypoint_set'), type = 'success' })

    waypointCooldown = true
    SetTimeout((data.alertTime or 30) * 1000, function()
        waypointCooldown = false
    end)

    cb({ success = true })
end)



RegisterCommand("alertNext", function()
    SendNUIMessage({ action = "nextAlert" })
end, false)

RegisterCommand("alertPrev", function()
    SendNUIMessage({ action = "prevAlert" })
end, false)

-- Register key mappings (bind keys to commands)
RegisterKeyMapping("alertNext", "Next Alert", "keyboard", "RIGHT")  -- Right arrow key
RegisterKeyMapping("alertPrev", "Previous Alert", "keyboard", "LEFT") -- Left arrow key





RegisterCommand("showdispatch", function()
    if isJobValid(PlayerData.job and PlayerData.job.type) and IsOnDuty() then toggleUI(true) end
end, false)

lib.addKeybind({
    name = 'OpenDispatchMenu',
    description = 'Open Dispatch Menu',
    defaultKey = Config.OpenDispatchMenu,
    onPressed = function()
        if isJobValid(PlayerData.job and PlayerData.job.type) then toggleUI(true) end
    end,
})

-- Events
RegisterNetEvent("reactjs:client:openMenu", function(data)
    if isJobValid(PlayerData.job and PlayerData.job.type) and IsOnDuty() then
        toggleUI(true)
    end
end)

RegisterNetEvent("QBCore:Client:OnJobUpdate", setupDispatch)
AddEventHandler('QBCore:Client:OnPlayerLoaded', function()
    setupDispatch()
    createZones()
end)

AddEventHandler('QBCore:Client:OnPlayerUnload', removeZones)
AddEventHandler('onResourceStart', function(resource)
    if resource == GetCurrentResourceName() then setupDispatch() end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then removeZones() end
end)


RegisterNetEvent('reactjs:client:notify', function(data)
    if data.alertTime == nil then data.alertTime = Config.AlertTime end

    if alertsDisabled then return end
    if not isJobValid(data.jobs) then return end
    if not IsOnDuty() then return end

    -- Build a more detailed description from all possible fields
    local descriptionParts = {}

    if data.street then
    table.insert(descriptionParts, "STREET: " .. string.upper(data.street))
    end
    if data.number then
        table.insert(descriptionParts, "NUMBER: " .. string.upper(data.number))
    end
    if data.gender then
        table.insert(descriptionParts, "GENDER: " .. string.upper(data.gender))
    end
    if data.callsign then
        table.insert(descriptionParts, "CALLSIGN: " .. string.upper(data.callsign))
    end
    if data.vehicle then
        table.insert(descriptionParts, "VEHICLE: " .. string.upper(data.vehicle))
    end
    if data.plate then
        table.insert(descriptionParts, "PLATE: " .. string.upper(data.plate))
    end
    if data.doorCount then
        table.insert(descriptionParts, "DOORS: " .. string.upper(tostring(data.doorCount)))
    end
    if data.automaticGunfire then
        table.insert(descriptionParts, "AUTO GUNFIRE: Yes")
    end
    if data.information then
        table.insert(descriptionParts, "INFO: " .. string.upper(data.information))
    end
    if data.codeName then
        table.insert(descriptionParts, "CODE NAME: " .. string.upper(data.codeName))
    end


    local description = table.concat(descriptionParts, " | ")

    local hasImage = data.image ~= nil and data.image ~= ""

    SendReactMessage('SendAlert', {
        AlertName = (data.code or '10-80') .. " - " .. (data.message or ""),
        Image = hasImage and data.image or nil,
        Description = description,
        Time = tostring(data.alertTime),
        coords = data.coords,
        id = data.id,
        jobs = data.jobs,
        showimage = Config.UseImage and hasImage
    })

    addBlip(data, Config.Blips[data.codeName] or data.alert or {})
end)


RegisterNetEvent('reactjs:client:image', function(id, url)
    if Config.UseImage then SendReactMessage('SetImage', { id = id, image = url }) end
end)

RegisterCommand("dispatchsetting", function()
    SetNuiFocus(true, true)
    SendReactMessage('SendAlert', {
            AlertName = "RD DISPATCH SETTINGS",
            Image = 'https://cdn.discordapp.com/attachments/1330679890021847113/1331734031011680276/PRIORITY_SYSTEM.gif?ex=68494937&is=6847f7b7&hm=62d94fa15e3d8e17278f80d47f80f34a7a174202ea50ddc2986b3c9e421be395&',
            Description ="RD DISPATCH SETTINGS",
            Time = "0",
            coords =  { x = 2.22, y = 2.2 }, 
            id = 999,                       
            jobs = nil,
            showimage = Config.UseImage
    })
end, false)
RegisterNUICallback('draggingdone', function(data, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)
