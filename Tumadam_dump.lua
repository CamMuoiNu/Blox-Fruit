-- =====================================================================
--  Tumadam Hub - dump tool (bat script chinh de lam ban nokey)
--
--  Cach dung tren Delta (mobile):
--    1) Dan toan bo file nay vao Delta roi chay.
--    2) Doan script se tu tai TumadamHub.lua roi chay y nhu binh thuong.
--    3) Neu hub hien o nhap key thi cu nhap key binh thuong (key cua hub).
--    4) Script chinh duoc nha ra (sau khi key hop le) se tu luu thanh file
--       tumadam_dump_XX_*.txt trong thu muc workspace cua Delta.
--    5) Gui lai file do (va file tumadam_dump_log.txt) cho minh.
-- =====================================================================

local LOG = "tumadam_dump_log.txt"
local n = 0

local function note(s)
    pcall(function()
        if appendfile then
            appendfile(LOG, tostring(s) .. "\n")
        end
    end)
end

local function save(src, tag)
    if type(src) ~= "string" or #src < 400 then return end
    n = n + 1
    local fn = string.format("tumadam_dump_%02d_%s.txt", n, tostring(tag))
    local ok = pcall(writefile, fn, src)
    note((ok and "SAVED " or "FAIL ") .. fn .. " len=" .. #src)
    pcall(print, "[dump] " .. fn .. " (" .. #src .. " bytes)")
end

-- ---------- hook loadstring / load ----------
pcall(function()
    local oldLS = loadstring
    if type(oldLS) == "function" then
        local function newLS(src, chunkname, ...)
            pcall(save, src, "ls")
            return oldLS(src, chunkname, ...)
        end
        if hookfunction then
            pcall(hookfunction, oldLS, newLS)
        end
        pcall(function() loadstring = newLS end)
        pcall(function() getgenv().loadstring = newLS end)
        note("hook loadstring ok")
    end
end)

pcall(function()
    local oldLoad = load
    if type(oldLoad) == "function" then
        local function newLoad(src, chunkname, ...)
            if type(src) == "string" then pcall(save, src, "load") end
            return oldLoad(src, chunkname, ...)
        end
        if hookfunction then
            pcall(hookfunction, oldLoad, newLoad)
        end
        pcall(function() load = newLoad end)
        pcall(function() getgenv().load = newLoad end)
        note("hook load ok")
    end
end)

-- ---------- hook HTTP ----------
pcall(function()
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local m = getnamecallmethod()
        local r = oldNamecall(self, ...)
        if (m == "HttpGet" or m == "GetAsync" or m == "HttpPost") and type(r) == "string" then
            pcall(save, r, "http")
        end
        return r
    end)
    note("hook namecall ok")
end)

pcall(function()
    local g = getgenv and getgenv() or _G
    for _, name in ipairs({"request", "http_request", "syn_request"}) do
        local f = g[name]
        if type(f) == "function" then
            local nf = function(opts)
                local r = f(opts)
                if type(r) == "table" and type(r.Body) == "string" then
                    pcall(save, r.Body, "req")
                end
                return r
            end
            if hookfunction then
                pcall(hookfunction, f, nf)
            end
            g[name] = nf
        end
    end
end)

pcall(function()
    local synT = jit and nil or (getgenv and getgenv().syn or nil)
    if type(synT) == "table" and type(synT.request) == "function" and hookfunction then
        local old = synT.request
        synT.request = function(opts)
            local r = old(opts)
            if type(r) == "table" and type(r.Body) == "string" then
                pcall(save, r.Body, "synreq")
            end
            return r
        end
    end
end)

-- ---------- chay TumadamHub ----------
local URL = "https://raw.githubusercontent.com/apkqiuyak/scriptroblox/refs/heads/main/TumadamHub.lua"

note("==== bat dau dump ====")

local ok, err = pcall(function()
    local src = game:HttpGet(URL)
    pcall(save, src, "orig")
    local fn, e = loadstring(src)
    if not fn then
        note("loadstring loi: " .. tostring(e))
        return
    end
    fn()
end)

if not ok then
    note("LOI: " .. tostring(err))
    pcall(print, "[dump] loi: " .. tostring(err))
end

pcall(function()
    local files = listfiles and listfiles() or {}
    note("FILES: " .. table.concat(files, ", "))
end)

pcall(print, "[dump] xong - xem file tumadam_dump_log.txt trong workspace")
