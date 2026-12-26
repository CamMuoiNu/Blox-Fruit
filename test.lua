local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")
local Network = game:GetService("NetworkClient")
local Debris = game:GetService("Debris")

local LP = Players.LocalPlayer

local config = {
    fps_unlock = true,
    fps_target = 240,
    disable_effects = true,
    disable_beams = true,
    disable_trails = true,
    disable_smoke = true,
    disable_fire = true,
    disable_sparks = true,
    disable_forcefield_visual = true,
    disable_highlight = true,
    disable_blur = true,
    disable_bloom = true,
    disable_dof = true,
    disable_sunrays = true,
    disable_colorgrading = true,
    disable_shadows = true,
    disable_fog = true,
    lower_texture_quality = true,
    reduce_part_density = true,
    cull_distance = 600,
    cull_particles_distance = 250,
    throttle_remote_events = true,
    remote_throttle_ms = 16,
    suppress_particle_spam = true,
    max_particles_per_emitter = 8,
    reduce_sound_distance = true,
    sound_max_distance = 120,
    server_tick_watch = true,
    auto_reduce_on_low_fps = true,
    low_fps_threshold = 30,
    heartbeat_tick_log = false,
    telemetry_hud = true,
}

local connections = {}
local original_props = {}
local hud_gui
local hud_label
local last_heartbeat = tick()
local heartbeat_delta = 0
local fps_samples = {}
local fps_avg = 60
local frame_count = 0
local last_fps_time = tick()

local function save_and_set(instance, prop, value)
    local ok, old = pcall(function() return instance[prop] end)
    if not ok then return end
    if original_props[instance] == nil then
        original_props[instance] = {}
    end
    if original_props[instance][prop] == nil then
        original_props[instance][prop] = old
    end
    pcall(function() instance[prop] = value end)
end

local function restore_all()
    for inst, props in pairs(original_props) do
        if inst and inst.Parent ~= nil then
            for prop, val in pairs(props) do
                pcall(function() inst[prop] = val end)
            end
        end
    end
    original_props = {}
end

local function process_descendant(obj)
    if not obj or not obj.Parent then return end
    local cls = obj.ClassName
    if config.disable_effects then
        if cls == "ParticleEmitter" then
            save_and_set(obj, "Enabled", false)
        elseif cls == "Beam" then
            save_and_set(obj, "Enabled", false)
        elseif cls == "Trail" then
            save_and_set(obj, "Enabled", false)
        elseif cls == "Smoke" then
            save_and_set(obj, "Enabled", false)
        elseif cls == "Fire" then
            save_and_set(obj, "Enabled", false)
        elseif cls == "Sparkles" then
            save_and_set(obj, "Enabled", false)
        elseif cls == "Highlight" then
            save_and_set(obj, "Enabled", false)
        elseif cls == "ForceField" then
            save_and_set(obj, "Visible", false)
        elseif cls == "Explosion" then
            save_and_set(obj, "Visible", false)
        end
    end
    if config.reduce_sound_distance and cls == "Sound" then
        local ok, rolloff = pcall(function() return obj.RollOffMaxDistance end)
        if ok and rolloff and rolloff > config.sound_max_distance then
            save_and_set(obj, "RollOffMaxDistance", config.sound_max_distance)
        end
    end
    if cls == "BasePart" then
        pcall(function()
            if config.cull_distance and obj:IsDescendantOf(Workspace) then
                obj.CastShadow = false
            end
        end)
    end
    if config.lower_texture_quality and cls == "Decal" then
        pcall(function() obj.TextureQuality = Enum.TextureQuality.Low end)
    end
    if config.lower_texture_quality and cls == "Texture" then
        pcall(function() obj.TextureQuality = Enum.TextureQuality.Low end)
    end
end

local function process_tree(root)
    if not root then return end
    if root:IsA("BasePart") or root:IsA("ParticleEmitter") or root:IsA("Beam")
        or root:IsA("Trail") or root:IsA("Smoke") or root:IsA("Fire")
        or root:IsA("Sparkles") or root:IsA("Highlight") or root:IsA("ForceField")
        or root:IsA("Explosion") or root:IsA("Sound") or root:IsA("Decal")
        or root:IsA("Texture") then
        process_descendant(root)
    end
    for _, child in ipairs(root:GetDescendants()) do
        process_descendant(child)
    end
end

local function setup_lighting()
    if not config.disable_effects then return end
    pcall(function()
        if config.disable_blur then
            for _, e in ipairs(Lighting:GetChildren()) do
                if e:IsA("BlurEffect") then save_and_set(e, "Enabled", false) end
            end
        end
        if config.disable_bloom then
            for _, e in ipairs(Lighting:GetChildren()) do
                if e:IsA("BloomEffect") then save_and_set(e, "Enabled", false) end
            end
        end
        if config.disable_dof then
            for _, e in ipairs(Lighting:GetChildren()) do
                if e:IsA("DepthOfFieldEffect") then save_and_set(e, "Enabled", false) end
            end
        end
        if config.disable_sunrays then
            for _, e in ipairs(Lighting:GetChildren()) do
                if e:IsA("SunRaysEffect") then save_and_set(e, "Enabled", false) end
            end
        end
        if config.disable_colorgrading then
            for _, e in ipairs(Lighting:GetChildren()) do
                if e:IsA("ColorCorrectionEffect") then save_and_set(e, "Enabled", false) end
            end
        end
        if config.disable_fog then
            save_and_set(Lighting, "FogEnd", 100000)
        end
        if config.disable_shadows then
            save_and_set(Lighting, "GlobalShadows", false)
        end
    end)
end

local function setup_quality()
    if not config.lower_texture_quality then return end
    local ok = pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)
    if not ok then
        pcall(function()
            settings().Rendering.QualityLevel = 1
        end)
    end
end

local function setup_fps_unlock()
    if not config.fps_unlock then return end
    pcall(function()
        if setfpscap then setfpscap(config.fps_target) end
    end)
    pcall(function()
        if UserSettings and UserSettings():GetService then
            UserSettings():GetService("UserGameSettings").MasterVolume = UserSettings():GetService("UserGameSettings").MasterVolume
        end
    end)
end

local function start_remote_throttle()
    if not config.throttle_remote_events then return end
    local last_fire = {}
    local mt = getrawmetatable(game)
    if not mt then return end
    local old_index = mt.__index
    local old_namecall = mt.__namecall
    local method_cache = {}
    setreadonly(mt, false)
    mt.__namecall = newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if method == "FireServer" or method == "InvokeServer" then
            local now = tick()
            local key = tostring(self)
            if last_fire[key] and (now - last_fire[key]) * 1000 < config.remote_throttle_ms then
                return
            end
            last_fire[key] = now
        end
        return old_namecall(self, ...)
    end)
    setreadonly(mt, true)
end

local function start_particle_watch()
    if not config.suppress_particle_spam then return end
    local function clamp_emitter(em)
        if em:IsA("ParticleEmitter") then
            if em.Rate and em.Rate > config.max_particles_per_emitter then
                save_and_set(em, "Rate", config.max_particles_per_emitter)
            end
            if em.Rate and em.Rate > config.max_particles_per_emitter then
                save_and_set(em, "Rate", config.max_particles_per_emitter)
            end
            pcall(function()
                if em.Lifetime and em.Lifetime.Max and em.Lifetime.Max > 1.5 then
                    save_and_set(em, "Lifetime", NumberRange.new(em.Lifetime.Min or 0.2, 1.5))
                end
            end)
        end
    end
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("ParticleEmitter") then clamp_emitter(d) end
    end
    table.insert(connections, Workspace.DescendantAdded:Connect(function(d)
        if d:IsA("ParticleEmitter") then
            task.defer(function() clamp_emitter(d) end)
        end
        if config.disable_effects then
            task.defer(function() process_descendant(d) end)
        end
        if config.reduce_sound_distance and d:IsA("Sound") then
            task.defer(function() process_descendant(d) end)
        end
    end))
end

local function start_cull_loop()
    if not config.cull_distance then return end
    local cam = Workspace.CurrentCamera
    local cull_dist_sq = config.cull_distance * config.cull_distance
    local particle_dist_sq = config.cull_particles_distance * config.cull_particles_distance
    local last_cam_pos = Vector3.zero
    local accum = 0
    table.insert(connections, RunService.RenderStepped:Connect(function(dt)
        accum = accum + dt
        if accum < 0.25 then return end
        accum = 0
        cam = Workspace.CurrentCamera
        if not cam then return end
        local cam_pos = cam.CFrame.Position
        if (cam_pos - last_cam_pos).Magnitude < 5 then return end
        last_cam_pos = cam_pos
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                local d = (obj.Position - cam_pos).Magnitude
                if d > config.cull_distance then
                    pcall(function() obj.LocalTransparencyModifier = 1 end)
                else
                    pcall(function() obj.LocalTransparencyModifier = 0 end)
                end
            elseif obj:IsA("ParticleEmitter") then
                local parent = obj.Parent
                if parent and parent:IsA("BasePart") then
                    local d = (parent.Position - cam_pos).Magnitude
                    if d > config.cull_particles_distance then
                        pcall(function() obj.Enabled = false end)
                    end
                end
            end
        end
    end))
end

local function setup_telemetry_hud()
    if not config.telemetry_hud then return end
    local sg = Instance.new("ScreenGui")
    sg.Name = "K7Telemetry"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 999999
    sg.Parent = LP:WaitForChild("PlayerGui")

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 240, 0, 110)
    frame.Position = UDim2.new(1, -250, 0, 10)
    frame.BackgroundColor3 = Color3.new(0, 0, 0)
    frame.BackgroundTransparency = 0.35
    frame.BorderSizePixel = 1
    frame.BorderColor3 = Color3.new(0.3, 0.9, 0.6)
    frame.Parent = sg

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -8, 1, -8)
    label.Position = UDim2.new(0, 4, 0, 4)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.new(0.6, 1, 0.75)
    label.Font = Enum.Font.Code
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Top
    label.Text = "K7 TELEMETRY\n--"
    label.Parent = frame

    hud_gui = sg
    hud_label = label
    return sg, label
end

local function start_telemetry()
    if not config.telemetry_hud then return end
    setup_telemetry_hud()
    table.insert(connections, RunService.Heartbeat:Connect(function(dt)
        last_heartbeat = tick()
        heartbeat_delta = dt
    end))
    table.insert(connections, RunService.RenderStepped:Connect(function(dt)
        frame_count = frame_count + 1
        table.insert(fps_samples, dt)
        if #fps_samples > 60 then table.remove(fps_samples, 1) end
        local now = tick()
        if now - last_fps_time >= 0.5 then
            local total = 0
            for _, s in ipairs(fps_samples) do total = total + s end
            if #fps_samples > 0 then
                fps_avg = 1 / (total / #fps_samples)
            end
            frame_count = 0
            last_fps_time = now
            local ping = 0
            pcall(function()
                local stats = Stats
                local net = stats.Network
                ping = net.ServerStatsItem["Data Ping"]:GetValue() or 0
            end)
            local mem = 0
            pcall(function()
                mem = Stats:GetTotalMemoryUsageMb()
            end)
            if hud_label then
                hud_label.Text = string.format(
                    "K7 TELEMETRY\nFPS: %.1f\nHB: %.2f ms\nPING: %.0f ms\nMEM: %.0f MB\nCULL: %d",
                    fps_avg, heartbeat_delta * 1000, ping, mem, config.cull_distance
                )
            end
            if config.auto_reduce_on_low_fps and fps_avg < config.low_fps_threshold then
                config.cull_distance = math.max(200, config.cull_distance - 100)
                config.cull_particles_distance = math.max(80, config.cull_particles_distance - 40)
            end
        end
    end))
end

local function start_server_tick_watch()
    if not config.server_tick_watch then return end
    table.insert(connections, RunService.Heartbeat:Connect(function(dt)
        if dt > 0.1 then
            config.cull_distance = math.max(200, config.cull_distance - 50)
            config.cull_particles_distance = math.max(80, config.cull_particles_distance - 20)
        end
    end))
end

local function start_network_compress()
    pcall(function()
        if not Network then return end
        local ok = pcall(function()
            Network:SetOutgoingKBPSLimit(500)
        end)
    end)
    pcall(function()
        settings().Network.IncomingReplicationLag = 0
    end)
    pcall(function()
        settings().Network.OutgoingReplicationLag = 0
    end)
    pcall(function()
        settings().Network.PhysicsSendRate = 20
    end)
    pcall(function()
        settings().Network.CFrameSendRate = 20
    end)
end

local function apply_all()
    setup_quality()
    setup_lighting()
    setup_fps_unlock()
    start_network_compress()
    start_remote_throttle()
    process_tree(Workspace)
    start_particle_watch()
    start_cull_loop()
    start_server_tick_watch()
    start_telemetry()
end

apply_all()

LP.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    process_tree(char)
end)

table.insert(connections, Workspace.DescendantAdded:Connect(function(d)
    if not d.Parent then return end
    task.defer(function()
        if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail")
            or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")
            or d:IsA("Highlight") or d:IsA("ForceField") or d:IsA("Explosion") then
            process_descendant(d)
        end
    end)
end))

table.insert(connections, LP.OnTeleport:Connect(function()
    restore_all()
end))

getgenv().Kestrel7 = {
    config = config,
    restore = function()
        for _, c in ipairs(connections) do
            pcall(function() c:Disconnect() end)
        end
        connections = {}
        restore_all()
        if hud_gui then hud_gui:Destroy() end
    end,
    reload = function()
        for _, c in ipairs(connections) do
            pcall(function() c:Disconnect() end)
        end
        connections = {}
        restore_all()
        apply_all()
    end,
}

print("[K7] Client loaded. FPS unlock + effect cull + network throttle + server tick watch active.")
print("[K7] Toggle: getgenv().Kestrel7.restore() to revert, .reload() to restart.")
