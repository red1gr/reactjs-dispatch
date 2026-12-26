-- The webhook comes from server.cfg, never from a file that players download.
function Screenshot()
    local webhook = lib.callback.await('reactjs:callback:getWebhook', false)
    if not webhook or webhook == "" then return "" end

    local imageUrl = nil
    exports['screenshot-basic']:requestScreenshotUpload(webhook, 'files[]', { encoding = 'webp', quality = 0.1 }, function(data)
        local resp = json.decode(data)
        if resp and resp.attachments and resp.attachments[1] then
            imageUrl = resp.attachments[1].url
        end
    end)

    local timeout = GetGameTimer() + 1500
    while imageUrl == nil and GetGameTimer() < timeout do
        Wait(50)
    end

    return imageUrl or ""
end
