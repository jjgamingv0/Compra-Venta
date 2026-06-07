local fw, Core = nil, nil

local function detectFramework()
    if Config.Framework ~= 'auto' then fw = Config.Framework end
    if fw == nil then
        if GetResourceState('es_extended') == 'started' then fw = 'esx'
        elseif GetResourceState('qbx_core') == 'started' then fw = 'qbox'
        elseif GetResourceState('qb-core') == 'started' then fw = 'qb'
        else fw = 'standalone' end
    end

    if fw == 'esx' then
        Core = exports['es_extended']:getSharedObject()
    elseif fw == 'qb' then
        Core = exports['qb-core']:GetCoreObject()
    elseif fw == 'qbox' then
        local ok, obj = pcall(function() return exports['qbx_core']:GetCoreObject() end)
        if ok then Core = obj end
    end

    if fw == 'esx' then
        Config.PlayerVehicles.table = Config.PlayerVehicles.table == 'player_vehicles' and 'owned_vehicles' or Config.PlayerVehicles.table
        Config.PlayerVehicles.ownerColumn = Config.PlayerVehicles.ownerColumn == 'citizenid' and 'owner' or Config.PlayerVehicles.ownerColumn
        Config.PlayerVehicles.modsColumn = Config.PlayerVehicles.modsColumn == 'mods' and 'vehicle' or Config.PlayerVehicles.modsColumn
    end

    print(('[jm_phone_segundamano] Framework servidor: %s'):format(fw))
end

CreateThread(detectFramework)

local function registerCallback(name, cb)
    if GetResourceState('es_extended') == 'started' then
        local ESX = exports['es_extended']:getSharedObject()
        ESX.RegisterServerCallback(name, cb)
    elseif GetResourceState('qb-core') == 'started' then
        local QBCore = exports['qb-core']:GetCoreObject()
        QBCore.Functions.CreateCallback(name, cb)
    elseif GetResourceState('qbx_core') == 'started' then
        local ok = pcall(function()
            exports.qbx_core:CreateCallback(name, cb)
        end)
        if not ok then
            RegisterNetEvent(name .. ':standaloneRequest', function(token, data)
                local src = source
                cb(src, function(res) TriggerClientEvent(token, src, res) end, data)
            end)
        end
    else
        RegisterNetEvent(name .. ':standaloneRequest', function(token, data)
            local src = source
            cb(src, function(res) TriggerClientEvent(token, src, res) end, data)
        end)
    end
end

local function ensureTables()
    MySQL.query.await(([[
        CREATE TABLE IF NOT EXISTS `%s` (
            `id` INT NOT NULL AUTO_INCREMENT,
            `seller_identifier` VARCHAR(80) NOT NULL,
            `seller_name` VARCHAR(80) DEFAULT NULL,
            `plate` VARCHAR(16) NOT NULL,
            `model` VARCHAR(80) DEFAULT NULL,
            `vehicle_name` VARCHAR(80) DEFAULT NULL,
            `price` INT NOT NULL DEFAULT 0,
            `description` VARCHAR(255) DEFAULT NULL,
            `image` TEXT DEFAULT NULL,
            `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`),
            KEY `seller_identifier` (`seller_identifier`),
            KEY `plate` (`plate`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]]):format(Config.ListingsTable))
end

CreateThread(function()
    Wait(1000)
    ensureTables()
end)

local function identifier(src)
    if fw == 'esx' and Core then
        local xPlayer = Core.GetPlayerFromId(src)
        return xPlayer and xPlayer.identifier
    elseif (fw == 'qb' or fw == 'qbox') and Core then
        local Player = Core.Functions.GetPlayer(src)
        return Player and Player.PlayerData and Player.PlayerData.citizenid
    end
    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        if id:find('license:') then return id end
    end
    return ('source:%s'):format(src)
end

local function playerName(src)
    if fw == 'esx' and Core then
        local xPlayer = Core.GetPlayerFromId(src)
        if xPlayer and xPlayer.getName then return xPlayer.getName() end
    elseif (fw == 'qb' or fw == 'qbox') and Core then
        local Player = Core.Functions.GetPlayer(src)
        local ci = Player and Player.PlayerData and Player.PlayerData.charinfo
        if ci then return ((ci.firstname or '') .. ' ' .. (ci.lastname or '')):gsub('^%s*(.-)%s*$', '%1') end
    end
    return GetPlayerName(src) or 'Desconocido'
end

local function getMoney(src)
    if fw == 'esx' and Core then
        local xPlayer = Core.GetPlayerFromId(src)
        return xPlayer and xPlayer.getMoney() or 0
    elseif (fw == 'qb' or fw == 'qbox') and Core then
        local Player = Core.Functions.GetPlayer(src)
        return Player and Player.Functions.GetMoney('cash') or 0
    end
    return 0
end

local function removeMoney(src, amount)
    if fw == 'esx' and Core then
        local xPlayer = Core.GetPlayerFromId(src)
        if xPlayer then xPlayer.removeMoney(amount); return true end
    elseif (fw == 'qb' or fw == 'qbox') and Core then
        local Player = Core.Functions.GetPlayer(src)
        if Player then return Player.Functions.RemoveMoney('cash', amount, 'used-car-buy') end
    end
    return false
end

local function addMoneyByIdentifier(id, amount)
    local target = nil
    for _, src in ipairs(GetPlayers()) do
        if identifier(tonumber(src)) == id then target = tonumber(src); break end
    end

    if target then
        if fw == 'esx' and Core then
            local xPlayer = Core.GetPlayerFromId(target)
            if xPlayer then xPlayer.addMoney(amount); return true end
        elseif (fw == 'qb' or fw == 'qbox') and Core then
            local Player = Core.Functions.GetPlayer(target)
            if Player then Player.Functions.AddMoney('cash', amount, 'used-car-sale'); return true end
        end
    end

    -- Pago offline básico. Ajusta si tu economía usa otra tabla.
    if fw == 'esx' then
        MySQL.update.await('UPDATE users SET money = money + ? WHERE identifier = ?', { amount, id })
        return true
    elseif fw == 'qb' or fw == 'qbox' then
        local row = MySQL.single.await('SELECT money FROM players WHERE citizenid = ?', { id })
        if row and row.money then
            local money = json.decode(row.money)
            money.cash = (tonumber(money.cash) or 0) + amount
            MySQL.update.await('UPDATE players SET money = ? WHERE citizenid = ?', { json.encode(money), id })
            return true
        end
    end
    return false
end

local function cleanPlate(plate)
    local cleaned = tostring(plate or ''):upper():gsub('^%s*(.-)%s*$', '%1')
    return cleaned
end

local function ownedVehicle(id, plate)
    local pv = Config.PlayerVehicles
    return MySQL.single.await(('SELECT * FROM `%s` WHERE `%s` = ? AND `%s` = ? LIMIT 1'):format(pv.table, pv.ownerColumn, pv.plateColumn), { id, cleanPlate(plate) })
end

local function transferVehicle(oldOwner, newOwner, plate)
    local pv = Config.PlayerVehicles
    local affected = MySQL.update.await(('UPDATE `%s` SET `%s` = ?, `%s` = ? WHERE `%s` = ? AND `%s` = ?'):format(
        pv.table, pv.ownerColumn, pv.garageColumn, pv.ownerColumn, pv.plateColumn
    ), { newOwner, Config.DefaultGarage, oldOwner, cleanPlate(plate) })
    return affected and affected > 0
end

local function decodeVehicleModel(row)
    local pv = Config.PlayerVehicles
    local model = row[pv.vehicleColumn] or row[pv.modsColumn] or ''
    if type(model) == 'string' and model:sub(1,1) == '{' then
        local ok, data = pcall(json.decode, model)
        if ok and data then model = data.model or data.name or data.vehicle or data.hash or row[pv.plateColumn] end
    end
    return tostring(model or row[pv.plateColumn] or 'Vehículo')
end

local function response(success, data, error, message)
    return { success = success, data = data or {}, error = error, message = message }
end

registerCallback('jm_segundamano_phone:getListings', function(source, cb, data)
    local search = tostring((data and data.search) or '')
    local params, where = {}, ''
    if search ~= '' then
        where = ' WHERE plate LIKE ? OR model LIKE ? OR vehicle_name LIKE ? OR seller_name LIKE ?'
        local s = '%' .. search .. '%'
        params = { s, s, s, s }
    end
    local rows = MySQL.query.await(('SELECT * FROM `%s`%s ORDER BY created_at DESC LIMIT 200'):format(Config.ListingsTable, where), params) or {}
    cb(response(true, rows))
end)

registerCallback('jm_segundamano_phone:getMyListings', function(source, cb)
    local id = identifier(source)
    local rows = MySQL.query.await(('SELECT * FROM `%s` WHERE seller_identifier = ? ORDER BY created_at DESC'):format(Config.ListingsTable), { id }) or {}
    cb(response(true, rows))
end)

registerCallback('jm_segundamano_phone:getMyVehicles', function(source, cb)
    local id = identifier(source)
    local pv = Config.PlayerVehicles
    local rows = MySQL.query.await(('SELECT * FROM `%s` WHERE `%s` = ? ORDER BY `%s` ASC'):format(pv.table, pv.ownerColumn, pv.plateColumn), { id }) or {}
    local out = {}
    for _, row in ipairs(rows) do
        out[#out + 1] = {
            plate = cleanPlate(row[pv.plateColumn]),
            model = decodeVehicleModel(row),
            garage = row[pv.garageColumn],
            state = row[pv.stateColumn]
        }
    end
    cb(response(true, out))
end)

registerCallback('jm_segundamano_phone:createListing', function(source, cb, data)
    local id = identifier(source)
    local plate = cleanPlate(data and data.plate)
    local price = math.floor(tonumber(data and data.price) or 0)
    local desc = tostring(data and data.description or ''):sub(1, Config.MaxDescriptionLength or 220)
    local image = tostring(data and data.image or ''):sub(1, 500)
    local model = tostring(data and data.model or ''):sub(1, 80)

    if plate == '' or price < (Config.MinPrice or 100) or price > (Config.MaxPrice or 50000000) then
        return cb(response(false, {}, 'Datos inválidos'))
    end

    local count = MySQL.scalar.await(('SELECT COUNT(*) FROM `%s` WHERE seller_identifier = ?'):format(Config.ListingsTable), { id }) or 0
    if tonumber(count) >= (Config.MaxListingsPerPlayer or 5) then
        return cb(response(false, {}, Config.Locale.listing_limit, Config.Locale.listing_limit))
    end

    if Config.RequireVehicleOwnership then
        local veh = ownedVehicle(id, plate)
        if not veh then return cb(response(false, {}, Config.Locale.not_owner, Config.Locale.not_owner)) end
        if model == '' then model = decodeVehicleModel(veh) end
    end

    local exists = MySQL.single.await(('SELECT id FROM `%s` WHERE plate = ? LIMIT 1'):format(Config.ListingsTable), { plate })
    if exists then return cb(response(false, {}, 'Ya existe un anuncio para esta matrícula.', 'Ya existe un anuncio para esta matrícula.')) end

    MySQL.insert.await(('INSERT INTO `%s` (seller_identifier, seller_name, plate, model, vehicle_name, price, description, image) VALUES (?, ?, ?, ?, ?, ?, ?, ?)'):format(Config.ListingsTable), {
        id, playerName(source), plate, model, model, price, desc, image
    })

    cb(response(true, {}, nil, Config.Locale.listing_created))
end)

registerCallback('jm_segundamano_phone:deleteListing', function(source, cb, data)
    local id = identifier(source)
    local listingId = tonumber(data and data.id)
    if not listingId then return cb(response(false, {}, 'ID inválida')) end

    local affected = MySQL.update.await(('DELETE FROM `%s` WHERE id = ? AND seller_identifier = ?'):format(Config.ListingsTable), { listingId, id })
    if affected and affected > 0 then
        cb(response(true, {}, nil, Config.Locale.listing_deleted))
    else
        cb(response(false, {}, Config.Locale.no_permission, Config.Locale.no_permission))
    end
end)

registerCallback('jm_segundamano_phone:buyListing', function(source, cb, data)
    local buyer = identifier(source)
    local listingId = tonumber(data and data.id)
    if not listingId then return cb(response(false, {}, 'ID inválida')) end

    local listing = MySQL.single.await(('SELECT * FROM `%s` WHERE id = ? LIMIT 1'):format(Config.ListingsTable), { listingId })
    if not listing then return cb(response(false, {}, Config.Locale.listing_not_found, Config.Locale.listing_not_found)) end
    if listing.seller_identifier == buyer then return cb(response(false, {}, Config.Locale.cannot_buy_own, Config.Locale.cannot_buy_own)) end

    local price = tonumber(listing.price) or 0
    if getMoney(source) < price then return cb(response(false, {}, Config.Locale.no_money, Config.Locale.no_money)) end

    if Config.RequireVehicleOwnership and not ownedVehicle(listing.seller_identifier, listing.plate) then
        MySQL.update.await(('DELETE FROM `%s` WHERE id = ?'):format(Config.ListingsTable), { listingId })
        return cb(response(false, {}, 'El vendedor ya no posee este vehículo.', 'El vendedor ya no posee este vehículo.'))
    end

    if not removeMoney(source, price) then return cb(response(false, {}, Config.Locale.no_money, Config.Locale.no_money)) end

    local sellerAmount = math.floor(price * ((Config.SellerReceivesPercent or 100) / 100))
    addMoneyByIdentifier(listing.seller_identifier, sellerAmount)

    if Config.TransferVehicleOnBuy then
        transferVehicle(listing.seller_identifier, buyer, listing.plate)
    end

    if Config.DeleteListingAfterBuy then
        MySQL.update.await(('DELETE FROM `%s` WHERE id = ?'):format(Config.ListingsTable), { listingId })
    end

    cb(response(true, listing, nil, Config.Locale.vehicle_bought))
end)
