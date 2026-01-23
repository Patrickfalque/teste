local lastEventAt = 0

local function canStartEvent()
    local now = os.time()
    if now - lastEventAt < Config.CooldownSeconds then
        return false, Config.CooldownSeconds - (now - lastEventAt)
    end
    lastEventAt = now
    return true, 0
end

RegisterCommand(Config.EventCommand, function(source)
    if source ~= 0 then
        TriggerClientEvent('temporal_rift:notify', source, 'Apenas o console pode iniciar este evento.')
        return
    end

    local ok, remaining = canStartEvent()
    if not ok then
        print(('Cooldown ativo. Aguarde %d segundos.'):format(remaining))
        return
    end

    TriggerClientEvent('temporal_rift:startEvent', -1, os.time())
    print('Evento Fenda Temporal iniciado.')
end, true)

RegisterNetEvent('temporal_rift:requestStart', function()
    local src = source
    local ok, remaining = canStartEvent()
    if not ok then
        TriggerClientEvent('temporal_rift:notify', src, ('Cooldown ativo. Aguarde %d segundos.'):format(remaining))
        return
    end

    TriggerClientEvent('temporal_rift:startEvent', -1, os.time())
end)
