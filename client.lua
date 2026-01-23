local rifts = {}
local echoPeds = {}
local eventActive = false
local eventEndsAt = 0
local gravityState = 1.0

local function loadModel(model)
    local modelHash = type(model) == 'string' and GetHashKey(model) or model
    if not HasModelLoaded(modelHash) then
        RequestModel(modelHash)
        local timeout = GetGameTimer() + 5000
        while not HasModelLoaded(modelHash) and GetGameTimer() < timeout do
            Wait(10)
        end
    end
    return modelHash
end

local function cleanupEvent()
    for _, data in ipairs(rifts) do
        if DoesEntityExist(data.prop) then
            DeleteEntity(data.prop)
        end
    end
    for _, ped in ipairs(echoPeds) do
        if DoesEntityExist(ped) then
            DeleteEntity(ped)
        end
    end
    rifts = {}
    echoPeds = {}
    eventActive = false
    eventEndsAt = 0
    SetWeatherTypeNowPersist('CLEAR')
    SetWind(1.0)
    SetGravityLevel(0)
end

local function createRift(position)
    local modelHash = loadModel(Config.RiftModel)
    local prop = CreateObject(modelHash, position.x, position.y, position.z - 1.0, false, false, false)
    SetEntityCollision(prop, false, false)
    SetEntityAlpha(prop, 180, false)
    FreezeEntityPosition(prop, true)
    table.insert(rifts, {
        prop = prop,
        position = position,
        pulse = math.random() * 1000
    })
end

local function spawnEchoPed(position)
    local modelName = Config.EchoPedModels[math.random(#Config.EchoPedModels)]
    local modelHash = loadModel(modelName)
    local ped = CreatePed(4, modelHash, position.x, position.y, position.z, math.random(0, 360), false, false)
    SetEntityAlpha(ped, 160, false)
    SetEntityInvincible(ped, true)
    SetPedCanRagdoll(ped, false)
    SetBlockingOfNonTemporaryEvents(ped, true)
    TaskWanderStandard(ped, 10.0, 10)
    table.insert(echoPeds, ped)
end

local function getRandomRiftPosition(origin)
    local offsetX = math.random(-Config.RiftRadius, Config.RiftRadius)
    local offsetY = math.random(-Config.RiftRadius, Config.RiftRadius)
    local x = origin.x + offsetX
    local y = origin.y + offsetY
    local z = origin.z + 10.0
    local success, groundZ = GetGroundZFor_3dCoord(x, y, z, false)
    if success then
        return vector3(x, y, groundZ)
    end
    return vector3(x, y, origin.z)
end

local function applyRiftEffects()
    local playerPed = PlayerPedId()
    local playerPos = GetEntityCoords(playerPed)
    local closestDistance = 9999.0

    for _, data in ipairs(rifts) do
        local distance = #(playerPos - data.position)
        if distance < closestDistance then
            closestDistance = distance
        end
        data.pulse = data.pulse + 0.03
        local scale = 0.9 + math.sin(data.pulse) * 0.2
        SetEntityScale(data.prop, scale)
    end

    if closestDistance < 20.0 then
        SetTimecycleModifier('MP_corona_heist')
        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.25)
    else
        SetTimecycleModifier('spectator5')
    end
end

local function updateGravity()
    gravityState = gravityState + 0.02
    local gravity = Config.GravityLow + (math.sin(gravityState) + 1.0) * 0.5 * (Config.GravityHigh - Config.GravityLow)
    SetGravityLevel(gravity > 9.8 and 0 or 1)
end

RegisterNetEvent('temporal_rift:startEvent', function(seed)
    if eventActive then
        return
    end

    math.randomseed(seed + GetPlayerServerId(PlayerId()))
    eventActive = true
    eventEndsAt = GetGameTimer() + (Config.EventDurationSeconds * 1000)

    SetWeatherTypeNowPersist(Config.WeatherType)
    SetWind(5.0)

    local playerPed = PlayerPedId()
    local playerPos = GetEntityCoords(playerPed)

    for _ = 1, Config.RiftCount do
        local riftPos = getRandomRiftPosition(playerPos)
        createRift(riftPos)
        spawnEchoPed(riftPos)
    end

    CreateThread(function()
        while eventActive do
            if GetGameTimer() > eventEndsAt then
                cleanupEvent()
                break
            end

            applyRiftEffects()
            updateGravity()
            Wait(200)
        end
    end)
end)

RegisterNetEvent('temporal_rift:notify', function(message)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(message)
    EndTextCommandThefeedPostTicker(false, true)
end)

RegisterCommand('fenda_local', function()
    TriggerServerEvent('temporal_rift:requestStart')
end, false)
