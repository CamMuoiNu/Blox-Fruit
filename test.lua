local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")

local LP = Players.LocalPlayer

local config = {
    fps_target = 240,
    disable_effects = true,
    disable_lighting_effects = true,
    disable_shadows = true,
    cull_distance = 500,
    cull_particles_distance = 200,
    max_particles_per_emitter = 8,
    sound_max_distance = 120,
    telemetry_hud = true,
    cull_interval = 0.5,
}

local connections = {}
local original_props = {}
local hud_gui
local hud_label
local fps_samples = {}
local fps_avg = 60
local last_fps_time = tick()
local heartbeat_delta = 0

local function safe_set(inst, prop, val)
    if not inst then return end
    local ok, old = pcall(function() return inst[prop] end)
    if not ok then return end
    if original_props[inst] == nil then original_props[inst] = {} end
    if original_props[inst][prop] == nil then original_props[inst][prop] = old end
    pcall(function() inst[prop] = val end)
end

local function restore_all()
    for inst, props in pairs(original_props) do
        if inst and inst.Parent then
            for prop, val in pairs(props) do
                pcall(function() inst[prop] = val end)
            end
        end
    end
    original_props = {}
end

local EFFECT_CLASSES = {
    ParticleEmitter = true, Beam = true, Trail = true,
    Smoke = true, Fire = true, Sparkles = true,
    Highlight = true, ForceField = true, Explosion = true,
}

local function process_object(obj)
    if not obj or not obj.Parent then return end
    local cls = obj.ClassName
    if config.disable_effects and EFFECT_CLASSES[cls] then
        if cls == "ForceField" then
            safe_set(obj, "Visible", false)
        elseif cls == "Explosion" then
            safe_set(obj, "Visible", false)
        else
            safe_set(obj, "Enabled", false)
        end
    end
    if cls == "Sound" and config.sound_max_distance then
        local ok, roll = pcall(function() return obj.RollOffMaxDistance end)
        if ok and roll and roll > config.sound_max_distance then
            safe_set(obj, "RollOffMaxDistance", config.sound_max_distance)
        end
    end
    if cls == "BasePart" and config.disable_shadows then
        pcall(function() obj.CastShadow = false end)
    end
end

local function process_tree(root)
    if not root then return end
    pcall(function()
        for _, d in ipairs(root:GetDescendants()) do
            process_object(d)
        end
    end)
end

local function setup_lighting()
    if not config.disable_lighting_effects then return end
    pcall(function()
        for _, e in ipairs(Lighting:GetChildren()) do
            local cls = e.ClassName
            if cls == "BlurEffect" or cls == "BloomEffect"
                or cls == "DepthOfFieldEffect" or cls == "SunRaysEffect"
                or cls == "ColorCorrectionEffect" then
                safe_set(e, "Enabled", false)
            end
        end
        safe_set(Lighting, "FogEnd", 100000)
        safe_set(Lighting, "GlobalShadows", false)
    end)
end

local function setup_fps()
    pcall(function()
        if setfpscap then setfpscap(config.fps_target) end
    end)
end

local function start_effect_watch()
    table.insert(connections, Workspace.DescendantAdded:Connect(function(d)
        task.defer(function() process_object(d) end)
    end))
    local part = Workspace.DescendantAdded:Connect(function(d)
        if d:IsA("ParticleEmitter") then
            task.defer(function()
                pcall(function()
                    if d.Rate and d.Rate > config.max_particles_per_emitter then
                        safe_set(d, "Rate", config.max_particles_per_emitter)
                    end
                end)
            end)
        end
    end)
    table.insert(connections, part)
end

local function start_cull_loop()
    if not config.cull_distance then return end
    local accum = 0
    local last_cam_pos = Vector3.zero
    local cull_dist = config.cull_distance
    local particle_dist = config.cull_particles_distance
    table.insert(connections, RunService.RenderStepped:Connect(function(dt)
        accum = accum + dt
        if accum < config.cull_interval then return end
        accum = 0
        local cam = Workspace.CurrentCamera
        if not cam then return end
        local cam_pos = cam.CFrame.Position
        if (cam_pos - last_cam_pos).Magnitude < 10 then return end
        last_cam_pos = cam_pos
        local cull_sq = cull_dist * cull_dist
        local part_sq = particle_dist * particle_dist
        task.spawn(function()
            local ok, err = pcall(function()
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if obj:IsA("BasePart") then
                        local pos = obj.Position
                        local dx = pos.X - cam_pos.X
                        local dy = pos.Y - cam_pos.Y
                        local dz = pos.Z - cam_pos.Z
                        local dist_sq = dx*dx + dy*dy + dz*dz
                        if dist_sq > cull_sq then
                            if obj.LocalTransparencyModifier ~= 1 then
                                pcall(function() obj.LocalTransparencyModifier = 1 end)
                            end
                        else
                            if obj.LocalTransparencyModifier ~= 0 then
                                pcall(function() obj.LocalTransparencyModifier = 0 end)
                            end
                        end
                    elseif obj:IsA("ParticleEmitter") then
                        local parent = obj.Parent
                        if parent and parent:IsA("BasePart") then
                            local pos = parent.Position
                            local dx = pos.X - cam_pos.X
                            local dy = pos.Y - cam_pos.Y
                            local dz = pos.Z - cam_pos.Z
                            local dist_sq = dx*dx + dy*dy + dz*dz
                            if dist_sq > part_sq then
                                if obj.Enabled then
                                    pcall(function() obj.Enabled = false end)
                                end
                            end
                        end
                    end
                end
            end)
        end)
    end))
end

local function setup_hud()
    if not config.telemetry_hud then return end
    pcall(function()
        local sg = Instance.new("ScreenGui")
        sg.Name = "K7Telemetry"
        sg.ResetOnSpawn = false
        sg.IgnoreGuiInset = true
        sg.DisplayOrder = 999999
        sg.Parent = LP:WaitForChild("PlayerGui", 5)

        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(0, 220, 0, 100)
        frame.Position = UDim2.new(1, -230, 0, 10)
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
        label.TextSize = 12
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextYAlignment = Enum.TextYAlignment.Top
        label.Text = "K7 TELEMETRY\n--"
        label.Parent = frame
        hud_gui = sg
        hud_label = label
    end)
end

local function start_telemetry()
    if not config.telemetry_hud then return end
    table.insert(connections, RunService.Heartbeat:Connect(function(dt)
        heartbeat_delta = dt
    end))
    table.insert(connections, RunService.RenderStepped:Connect(function(dt)
        table.insert(fps_samples, dt)
        if #fps_samples > 60 then table.remove(fps_samples, 1) end
        local now = tick()
        if now - last_fps_time >= 0.5 then
            local total = 0
            for _, s in ipairs(fps_samples) do total = total + s end
            if #fps_samples > 0 then
                fps_avg = 1 / (total / #fps_samples)
            end
            last_fps_time = now
            local ping = 0
            pcall(function()
                ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() or 0
            end)
            local mem = 0
            pcall(function()
                mem = Stats:GetTotalMemoryUsageMb()
            end)
            if hud_label then
                hud_label.Text = string.format(
                    "K7 TELEMETRY\nFPS: %.1f\nHB: %.2f ms\nPING: %.0f ms\nMEM: %.0f MB",
                    fps_avg, heartbeat_delta * 1000, ping, mem
                )
            end
        end
    end))
end

local function apply_all()
    setup_fps()
    setup_lighting()
    process_tree(Workspace)
    start_effect_watch()
    start_cull_loop()
    setup_hud()
    start_telemetry()
end

pcall(apply_all)

pcall(function()
    LP.CharacterAdded:Connect(function(char)
        task.wait(0.5)
        process_tree(char)
    end)
end)

getgenv().Kestrel7 = {
    config = config,
    restore = function()
        for _, c in ipairs(connections) do
            pcall(function() c:Disconnect() end)
        end
        connections = {}
        restore_all()
        if hud_gui then
            pcall(function() hud_gui:Destroy() end)
        end
    end,
    reload = function()
        for _, c in ipairs(connections) do
            pcall(function() c:Disconnect() end)
        end
        connections = {}
        restore_all()
        pcall(apply_all)
    end,
}

print("[K7] loaded. safe mode.")
