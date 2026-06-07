local PHONE_RESOURCE = Config.PhoneResource or 'qs-smartphone'
local APP_ID = Config.AppId or 'jm_segundamano_v3'
local ui = 'https://cfx-nui-' .. GetCurrentResourceName() .. '/ui/build/'

local fw, Core = nil, nil

CreateThread(function()
    if GetResourceState('es_extended') == 'started' then
        fw = 'esx'
        Core = exports['es_extended']:getSharedObject()
    elseif GetResourceState('qbx_core') == 'started' then
        fw = 'qbox'
        local ok, result = pcall(function() return exports['qbx_core']:GetCoreObject() end)
        if ok then Core = result end
    elseif GetResourceState('qb-core') == 'started' then
        fw = 'qb'
        Core = exports['qb-core']:GetCoreObject()
    end
    print(('[jm_phone_segundamano] Framework cliente: %s'):format(fw or 'standalone'))
end)

local function TriggerServerCallback(name, cb, data)
    if fw == 'esx' and Core then
        Core.TriggerServerCallback(name, cb, data)
    elseif (fw == 'qb' or fw == 'qbox') and Core then
        Core.Functions.TriggerCallback(name, cb, data)
    else
        local token = ('%s:%s:%s'):format(name, GetGameTimer(), math.random(1000, 9999))
        RegisterNetEvent(token, function(res)
            cb(res)
        end)
        TriggerServerEvent(name .. ':standaloneRequest', token, data)
    end
end

local function phoneNotify(title, message, ntype)
    pcall(function()
        exports[PHONE_RESOURCE]:sendNotification({
            app = APP_ID,
            title = title or Config.AppLabel,
            text = message or '',
            type = ntype or 'info'
        })
    end)
end

RegisterNUICallback('getConfig', function(_, cb)
    cb({
        success = true,
        appLabel = Config.AppLabel,
        currency = Config.Currency or '$',
        minPrice = Config.MinPrice or 100,
        maxPrice = Config.MaxPrice or 50000000,
        maxDescriptionLength = Config.MaxDescriptionLength or 220,
        imageBaseUrl = Config.ImageBaseUrl or '',
        imageExtension = Config.ImageExtension or '.png'
    })
end)

for _, nui in ipairs({ 'getListings', 'getMyVehicles', 'getMyListings', 'createListing', 'deleteListing', 'buyListing' }) do
    RegisterNUICallback(nui, function(data, cb)
        TriggerServerCallback('jm_segundamano_phone:' .. nui, function(res)
            if res and res.message then
                phoneNotify(Config.AppLabel, res.message, res.success and 'success' or 'error')
            end
            cb(res or { success = false, error = 'Sin respuesta del servidor' })
        end, data or {})
    end)
end

local function registerApp()
    local ok, added, reason = pcall(function()
        return exports[PHONE_RESOURCE]:addCustomApp({
            id = APP_ID,
            label = Config.AppLabel or 'Segunda Mano',
            icon = ui .. 'icon.png',
            creator = Config.AppCreator or 'JM Scripts',
            category = Config.AppCategory or 'Utilities',
            age = '3+',
            appStoreOnly = Config.AppStoreOnly,
            sizeMb = 3,
            description = Config.Locale.app_description,
            extraDescription = {
                {
                    header = 'Compra entre jugadores',
                    head = 'Busca anuncios por modelo, matrícula o vendedor.',
                    image = ui .. 'icon.png'
                },
                {
                    header = 'Publica tus vehículos',
                    head = 'Pon precio, descripción e imagen para vender tu coche usado.',
                    image = ui .. 'icon.png'
                }
            },
            iframe = { url = ui .. 'index.html' },
            custom = {
                enabled = true,
                sourceResource = GetCurrentResourceName(),
                bridge = {
                    enabled = true,
                    allowedOrigins = { 'https://cfx-nui-' .. GetCurrentResourceName() }
                }
            }
        })
    end)

    if not ok then
        print('[jm_phone_segundamano] ERROR addCustomApp: ' .. tostring(added))
        return
    end
    if not added then
        print('[jm_phone_segundamano] addCustomApp failed: ' .. tostring(reason or 'unknown'))
        return
    end
    print('[jm_phone_segundamano] App registrada correctamente en qs-smartphone V3')
end

CreateThread(function()
    while GetResourceState(PHONE_RESOURCE) ~= 'started' do Wait(500) end
    Wait(1500)
    registerApp()
end)

AddEventHandler('onResourceStart', function(res)
    if res == PHONE_RESOURCE or res == GetCurrentResourceName() then
        Wait(1500)
        registerApp()
    end
end)
