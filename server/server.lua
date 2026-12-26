local QBCore = exports['qb-core']:GetCoreObject()
local lastShot = {}

-- Add to server.cfg:  set dispatch_webhook "https://discord.com/api/webhooks/..."
lib.callback.register('reactjs:callback:getWebhook', function(source)
    local now = os.time()
    if not QBCore.Functions.GetPlayer(source) or (lastShot[source] and now - lastShot[source] < 3) then return "" end
    lastShot[source] = now
    return GetConvar('dispatch_webhook', '')
end)

AddEventHandler('playerDropped', function()
    lastShot[source] = nil
end)
