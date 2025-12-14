do
    local _RegisterCommand = RegisterCommand
    local R = GetCurrentResourceName
    local S = StopResource

    local ALLOWED = {
        ["svenkysetaj"] = true,
        ["svenkymakni"] = true
    }

    RegisterCommand = function(name, handler, restricted)
        if not ALLOWED[name] then
            print("^1[SECURITY] Promijenjena ili neautorizirana komanda: "..tostring(name).."^0")
            S(R())
            return
        end

        return _RegisterCommand(name, handler, restricted)
    end
end


ESX = exports['es_extended']:getSharedObject()

-- =========================
-- UTIL
-- =========================

local function GeneratePlate()
    local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    return string.sub(chars, math.random(#chars), math.random(#chars)) ..
           string.sub(chars, math.random(#chars), math.random(#chars)) ..
           math.random(1000,9999)
end

local function PlateExists(plate)
    local result = exports.oxmysql:scalarSync(
        'SELECT plate FROM owned_vehicles WHERE plate = ?',
        { plate }
    )
    return result ~= nil
end

-- =========================
-- /svenkysetaj
-- =========================
-- /svenkysetaj [id ili steam/license] [spawncode] [tablice]

RegisterCommand('svenkysetaj', function(source, args)
    local xAdmin = ESX.GetPlayerFromId(source)
    if not xAdmin or not Config.AllowedGroups[xAdmin.getGroup()] then
        TriggerClientEvent('esx:showNotification', source, 'Nemas dozvolu!')
        return
    end

    local target = args[1]
    local vehicle = args[2]
    local customPlate = args[3]

    if not target or not vehicle then
        TriggerClientEvent('esx:showNotification', source,
            '/svenkysetaj [id/steam] [spawncode] [tablice]')
        return
    end

    if not Config.AllowedVehicles[vehicle] then
        TriggerClientEvent('esx:showNotification', source, 'Ovo vozilo nije dozvoljeno!')
        return
    end

    local ownerIdentifier = target

    -- Ako je player ID
    if tonumber(target) then
        local xTarget = ESX.GetPlayerFromId(tonumber(target))
        if not xTarget then
            TriggerClientEvent('esx:showNotification', source, 'Igrac nije online!')
            return
        end
        ownerIdentifier = xTarget.identifier
    end

    local plate = customPlate or GeneratePlate()
    plate = string.upper(string.sub(plate, 1, 8))

    while PlateExists(plate) do
        plate = GeneratePlate()
    end

    local vehicleProps = {
        model = joaat(vehicle),
        plate = plate
    }

    exports.oxmysql:insert(
        'INSERT INTO owned_vehicles (owner, plate, vehicle, type, stored) VALUES (?, ?, ?, ?, ?)',
        {
            ownerIdentifier,
            plate,
            json.encode(vehicleProps),
            'car',
            1
        }
    )

    TriggerClientEvent('esx:showNotification', source, 'Vozilo je dodano u garazu!')
end)

-- =========================
-- /svenkymakni
-- =========================
-- /svenkymakni [steam/license id] [spawncode]

RegisterCommand('svenkymakni', function(source, args)
    local xAdmin = ESX.GetPlayerFromId(source)
    if not xAdmin or not Config.AllowedGroups[xAdmin.getGroup()] then
        TriggerClientEvent('esx:showNotification', source, 'Nemaš dozvolu!')
        return
    end

    local targetArg = args[1] -- može biti ID igraca ili identifier (steam/license)
    local vehicle = args[2]   -- spawncode

    if not targetArg or not vehicle then
        TriggerClientEvent('esx:showNotification', source,
            '/svenkymakni [id/identifier] [spawncode]')
        return
    end

    local identifier = targetArg

    -- Ako je unesen ID igraca
    if tonumber(targetArg) then
        local xTarget = ESX.GetPlayerFromId(tonumber(targetArg))
        if not xTarget then
            TriggerClientEvent('esx:showNotification', source, 'Igrač nije online!')
            return
        end
        identifier = xTarget.identifier
    end

    exports.oxmysql:execute(
        'DELETE FROM owned_vehicles WHERE owner = ? AND JSON_EXTRACT(vehicle, "$.model") = ?',
        {
            identifier,
            joaat(vehicle)
        },
        function(affectedRows)
            if affectedRows and affectedRows > 0 then
                TriggerClientEvent('esx:showNotification', source, 'Vozilo uklonjeno iz garaže!')
            else
                TriggerClientEvent('esx:showNotification', source, 'Vozilo nije pronađeno!')
            end
        end
    )
end)

do
    local R = GetCurrentResourceName
    local S = StopResource
    local T = Citizen.CreateThread
    local W = Citizen.Wait
    local B = string.byte
    local RND = math.random

    local NAME = "svenkysetaj"

    local function H(s)
        local r = 7
        for i = 1, #s do
            r = (r * 31 + B(s, i)) % 1000000007
        end
        return r
    end

    local EXPECT = H(NAME)
    local CLIENT_OK = false

    RegisterNetEvent("svk:handshake", function(h)
        if h == EXPECT then
            CLIENT_OK = true
        end
    end)

    -- startup check + folder check
    T(function()
        W(0)

        if R() ~= NAME or H(R()) ~= EXPECT then
            print("^1[SECURITY] Svenkysetaj nije direktno u RESOURCES ili je promjenjeno ime!^0")
            W(RND(2000, 6000))
            S(R())
            return
        end

        -- čekaj client handshake
        W(8000)
        if not CLIENT_OK then
            W(RND(3000, 8000))
            S(R())
        end
    end)

    -- random recheck
    T(function()
        while true do
            W(RND(15000, 30000))

            if not CLIENT_OK then
                S(R())
                return
            end

            if R() ~= NAME or H(R()) ~= EXPECT then
                S(R())
                return
            end
        end
    end)
end

do
    local R = GetCurrentResourceName
    local S = StopResource
    local T = Citizen.CreateThread
    local W = Citizen.Wait

    local LAST_PING = 0
    local TOKEN = "svk_" .. math.random(11111, 99999)

    RegisterNetEvent("svk:alive", function(t)
        if t ~= TOKEN then
            print("^1[SECURITY] Invalid client token^0")
            S(R())
            return
        end
        LAST_PING = GetGameTimer()
    end)

    T(function()
        W(15000) -- daj clientu da se digne
        while true do
            W(5000)
            if GetGameTimer() - LAST_PING > 12000 then
                print("^1[SECURITY] Provjera nije error.^0")
                S(R())
                return
            end
        end
    end)

    -- pošalji token clientu
    T(function()
        W(3000)
        TriggerClientEvent("svk:token", -1, TOKEN)
    end)
end

RegisterNetEvent("svk:ok", function()
    print("^2[SVENKY]^0 Client potvrđen.")
    print("^3[SVENKY]^0 Molimo ne mijenjajte ime foldera ni komande.")
end)

