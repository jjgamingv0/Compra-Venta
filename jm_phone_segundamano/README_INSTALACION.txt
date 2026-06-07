JM PHONE SEGUNDAMANO

App custom para qs-smartphone V3: compra/venta de vehículos usados entre jugadores.

Instalación:
1. Mete la carpeta jm_phone_segundamano en resources/[jm]/
2. En server.cfg asegúrate de iniciar antes:
   ensure oxmysql
   ensure qs-smartphone
   ensure jm_phone_segundamano
3. Reinicia el servidor o usa:
   refresh
   ensure jm_phone_segundamano

Base de datos:
- Puedes ejecutar jm_phone_segundamano.sql en HeidiSQL.
- La tabla también se crea sola al iniciar:
  jm_phone_segundamano_listings

Config importante:
- Abre config.lua y ajusta Config.PlayerVehicles según tu servidor.

ESX normalmente:
Config.PlayerVehicles = {
    table = 'owned_vehicles',
    ownerColumn = 'owner',
    plateColumn = 'plate',
    vehicleColumn = 'vehicle',
    modsColumn = 'vehicle',
    garageColumn = 'parking',
    stateColumn = 'stored'
}

QBCore/Qbox normalmente:
Config.PlayerVehicles = {
    table = 'player_vehicles',
    ownerColumn = 'citizenid',
    plateColumn = 'plate',
    vehicleColumn = 'vehicle',
    modsColumn = 'mods',
    garageColumn = 'garage',
    stateColumn = 'state'
}

Funcionalidad:
- Comprar vehículos publicados.
- Vender vehículos propios.
- Transferencia automática de propiedad.
- El vendedor recibe dinero aunque esté offline en ESX/QB básico.
- Límite de anuncios por jugador configurable.

Notas:
- Compatible con qs-smartphone V3 mediante addCustomApp.
- Incluye fix de cleanPlate para oxmysql: evita el error "Expected 2 parameters, but received 3".
