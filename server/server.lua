RegisterNetEvent('screenshot:sendUrl')
AddEventHandler('screenshot:sendUrl', function(url)
    TriggerClientEvent('screenshot:receiveUrl', -1, url)
end)
