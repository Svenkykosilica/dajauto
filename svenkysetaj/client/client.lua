do
    local R = GetCurrentResourceName
    local T = Citizen.CreateThread
    local W = Citizen.Wait
    local B = string.byte

    local NAME = "svenkysetaj"
    local TOKEN = nil

    local function H(s)
        local r = 13
        for i = 1, #s do
            r = (r * 33 + B(s, i)) % 2147483647
        end
        return r
    end

    -- primi token od servera
    RegisterNetEvent("svk:token", function(t)
        TOKEN = t
    end)

    T(function()
        W(1000)

        -- anti‑rename / anti‑folder
        if R() ~= NAME or H(R()) ~= H(NAME) then
            while true do end -- freeze client
        end

        -- handshake
        TriggerServerEvent("svk:handshake", H(NAME))

        -- čekaj token
        while TOKEN == nil do
            W(500)
        end

        -- watchdog ping
        while true do
            TriggerServerEvent("svk:alive", TOKEN)
            W(4000)
        end
    end)
end

Citizen.CreateThread(function()
    Citizen.Wait(5000) -- da se digne watchdog i handshake
    TriggerServerEvent("svk:ok")
end)

-- potvrda serveru da je client legit
Citizen.CreateThread(function()
    -- čekaj da client watchdog thread i handshake prođu
    while TOKEN == nil do
        Citizen.Wait(500)
    end

    -- pošalji potvrdu serveru
    TriggerServerEvent("svk:ok")
end)
