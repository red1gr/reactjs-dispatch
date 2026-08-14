function Screenshot()
    local imageUrl = nil 

    exports['screenshot-basic']:requestScreenshotUpload(
        'https://discord.com/api/webhooks/1381367643688145018/utmBHEBW3-tYoPROB1jMjSilPmr3c5iI2KpCdzt_pK1oS6OxlxgARHTZ_ioY3k6SsC2k',
        'files[]',
        {
            encoding = 'webp', 
            quality = 0.1
        },
        function(data)
            local resp = json.decode(data)
            if resp and resp.attachments and resp.attachments[1] and resp.attachments[1].url then
                imageUrl = resp.attachments[1].url 
            end
        end
    )


    local timeout = GetGameTimer() + 1500
    while imageUrl == nil and GetGameTimer() < timeout do
        Wait(50)
    end

    if imageUrl then
        TriggerServerEvent('screenshot:sendUrl', imageUrl) 
        return imageUrl
    else
        return ""
    end
end