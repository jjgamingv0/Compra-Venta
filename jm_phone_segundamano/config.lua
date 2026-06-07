Config = {}

Config.PhoneResource = 'qs-smartphone'
Config.AppId = 'jm_segundamano_v3'
Config.AppLabel = 'Segunda Mano'
Config.AppCategory = 'Utilities'
Config.AppCreator = 'JM Scripts'
Config.AppStoreOnly = true

Config.Currency = '$'
Config.MinPrice = 100
Config.MaxPrice = 50000000
Config.MaxDescriptionLength = 220
Config.MaxListingsPerPlayer = 5
Config.TransferVehicleOnBuy = true
Config.DeleteListingAfterBuy = true

-- Si true, el vendedor debe ser dueño del vehículo en su tabla de vehículos.
Config.RequireVehicleOwnership = true

-- Tabla propia de la app.
Config.ListingsTable = 'jm_segundamano_phone_listings'

-- Configuración de vehículos del jugador.
-- Auto detecta ESX/QB/Qbox si Config.Framework = 'auto'.
Config.Framework = 'auto' -- auto, esx, qb, qbox, standalone

Config.PlayerVehicles = {
    table = 'player_vehicles',     -- QBCore/Qbox: player_vehicles | ESX habitual: owned_vehicles
    ownerColumn = 'citizenid',     -- QBCore/Qbox: citizenid | ESX: owner
    plateColumn = 'plate',
    vehicleColumn = 'vehicle',     -- QBCore: vehicle | ESX puede ser vehicle JSON
    modsColumn = 'mods',           -- QBCore: mods | ESX: vehicle
    garageColumn = 'garage',
    stateColumn = 'state'
}

-- Si usas ESX y owned_vehicles, descomenta/ajusta esto:
 Config.PlayerVehicles = {
     table = 'owned_vehicles',
     ownerColumn = 'owner',
     plateColumn = 'plate',
     vehicleColumn = 'vehicle',
     modsColumn = 'vehicle',
     garageColumn = 'parking',
     stateColumn = 'stored'
}

Config.DefaultGarage = 'pillboxgarage'
Config.SellerReceivesPercent = 100 -- comisión: 95 = vendedor recibe 95%
Config.ImageBaseUrl = '' -- ejemplo: 'https://tusitio.com/cars/'
Config.ImageExtension = '.png'

Config.Locale = {
    app_description = 'Compra y vende vehículos usados entre jugadores.',
    db_error = 'Error de base de datos.',
    no_permission = 'No puedes hacer esto.',
    not_owner = 'No eres dueño de ese vehículo.',
    listing_limit = 'Has alcanzado el límite de anuncios.',
    listing_not_found = 'El anuncio ya no existe.',
    cannot_buy_own = 'No puedes comprar tu propio anuncio.',
    no_money = 'No tienes suficiente dinero.',
    vehicle_sold = 'Vehículo vendido correctamente.',
    vehicle_bought = 'Vehículo comprado correctamente.',
    listing_created = 'Anuncio publicado correctamente.',
    listing_deleted = 'Anuncio eliminado correctamente.'
}
