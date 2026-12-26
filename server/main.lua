local QBCore = exports['qb-core']:GetCoreObject()
local calls = {}
local callCount = 0

exports('DispatchCalls', function()
    return calls
end)

local function getResponder(source)
    local Player = QBCore.Functions.GetPlayer(source)
    local job = Player and Player.PlayerData.job
    if job and (lib.table.contains(Config.Jobs, job.type) or lib.table.contains(Config.Jobs, job.name)) then
        return Player.PlayerData
    end
end

-- Send only to players whose job is listed, so call details stay private.
local function sendToJobs(jobs, event, ...)
    for _, Player in pairs(QBCore.Functions.GetQBPlayers()) do
        local job = Player.PlayerData.job
        if job and (lib.table.contains(jobs, job.type) or lib.table.contains(jobs, job.name)) then
            TriggerClientEvent(event, Player.PlayerData.source, ...)
        end
    end
end

local function deliver(alert)
    callCount = callCount + 1
    alert.id = callCount
    alert.time = os.time() * 1000
    alert.units = {}
    alert.responses = {}

    if #calls >= Config.MaxCallList then
        table.remove(calls, 1)
    end
    calls[#calls + 1] = alert

    sendToJobs(alert.jobs, 'reactjs:client:notify', alert)
end
RegisterServerEvent('reactjs:server:notify', function(data)
    local src = source
    local alert = CleanAlert(src, data)
    if not alert then return end

    -- Send the alert at once. The picture follows when the upload finishes.
    deliver(alert)

    if data.screenshot == true and not alert.image then
        TakeScreenshot(src, function(url)
            if not url then return end
            alert.image = url
            sendToJobs(alert.jobs, 'reactjs:client:image', alert.id, url)
        end)
    end
end)


-- Unit details come from the server, not from what the client sends.
RegisterServerEvent('reactjs:server:attach', function(id)
    local player = getResponder(source)
    if not player then return end

    for i = 1, #calls do
        if calls[i].id == id then
            for _, unit in ipairs(calls[i].units) do
                if unit.citizenid == player.citizenid then return end
            end
            calls[i].units[#calls[i].units + 1] = {
                citizenid = player.citizenid,
                charinfo = { firstname = player.charinfo.firstname, lastname = player.charinfo.lastname },
                metadata = { callsign = player.metadata.callsign },
                job = player.job
            }
            return
        end
    end
end)

RegisterServerEvent('reactjs:server:detach', function(id)
    local player = getResponder(source)
    if not player then return end

    for i = #calls, 1, -1 do
        if calls[i].id == id then
            for j = #calls[i].units, 1, -1 do
                if calls[i].units[j].citizenid == player.citizenid then
                    table.remove(calls[i].units, j)
                end
            end
            return
        end
    end
end)


lib.callback.register('reactjs:callback:getLatestDispatch', function(source)
    return getResponder(source) and calls[#calls]
end)

lib.callback.register('reactjs:callback:getCalls', function(source)
    return getResponder(source) and calls or {}
end)


lib.addCommand('dispatch', {
    help = locale('open_dispatch')
}, function(source, raw)
    TriggerClientEvent("reactjs:client:openMenu", source, calls)
end)

lib.addCommand('911', {
    help = 'Send a message to 911',
    params = { { name = 'message', type = 'string', help = '911 Message' }},
}, function(source, args, raw)
    local fullMessage = raw:match('^%S+%s+(.*)$') or ''
    TriggerClientEvent('reactjs:client:sendEmergencyMsg', source, fullMessage, "911", false)
end)

lib.addCommand('911a', {
    help = 'Send an anonymous message to 911',
    params = { { name = 'message', type = 'string', help = '911 Message' }},
}, function(source, args, raw)
    local fullMessage = raw:match('^%S+%s+(.*)$') or ''
    TriggerClientEvent('reactjs:client:sendEmergencyMsg', source, fullMessage, "911", true)
end)

lib.addCommand('311', {
    help = 'Send a message to 311',
    params = { { name = 'message', type = 'string', help = '311 Message' }},
}, function(source, args, raw)
    local fullMessage = raw:match('^%S+%s+(.*)$') or ''
    TriggerClientEvent('reactjs:client:sendEmergencyMsg', source, fullMessage, "311", false)
end)

lib.addCommand('311a', {
    help = 'Send an anonymous message to 311',
    params = { { name = 'message', type = 'string', help = '311 Message' }},
}, function(source, args, raw)
    local fullMessage = raw:match('^%S+%s+(.*)$') or ''
    TriggerClientEvent('reactjs:client:sendEmergencyMsg', source, fullMessage, "311", true)
end)
