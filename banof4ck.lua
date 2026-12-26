local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")

local LP = Players.LocalPlayer

local config = {
    fps_limit = 240,
    boost_fps = true,
    auto_farm = false,
    auto_quest = false,
    auto_fruit = false,
    auto_raid = false,
    auto_leviathan = false,
    auto_christmas = false,
    auto_race_v4 = false,
    get_melee = true,
    auto_skill = false,
    aimbot = false,
    aimbot_part = "HumanoidRootPart",
    aimbot_smooth = 0.2,
    hitbox_expand = false,
    hitbox_size = 20,
    esp_players = false,
    esp_fruits = false,
    esp_chests = false,
    esp_boss = false,
    esp_distance = 1000,
    speed = 16,
    jump = 50,
    fly = false,
    fly_speed = 100,
    noclip = false,
    anti_afk = true,
    anti_kick = true,
    farm_island = "auto",
    fruit_sniper = false,
    hop_fruits = false,
    webhook_url = "",
    webhook_interval = 300,
}

local connections = {}
local original_props = {}
local hud_gui
local esp_folder
local esp_objects = {}
local fly_body_vel
local fly_body_gyro
local last_webhook = tick()
local last_quest_check = tick()
local last_farm_check = tick()

local build_farm_tab
local build_teleport_tab
local build_player_tab
local build_esp_tab
local build_fruit_tab
local build_combat_tab
local build_settings_tab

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

local function get_char()
    return LP.Character
end

local function get_root()
    local char = get_char()
    if char then return char:FindFirstChild("HumanoidRootPart") end
    return nil
end

local function get_humanoid()
    local char = get_char()
    if char then return char:FindFirstChildOfClass("Humanoid") end
    return nil
end

local function teleport_to(pos)
    local root = get_root()
    if root then
        root.CFrame = CFrame.new(pos)
    end
end

local function teleport_to_object(obj)
    if not obj then return end
    local pos
    if obj:IsA("BasePart") then
        pos = obj.Position
    elseif obj:IsA("Model") then
        local hrp = obj:FindFirstChild("HumanoidRootPart")
        if hrp then pos = hrp.Position end
    end
    if pos then teleport_to(pos) end
end

local function get_all_islands()
    return {
        {name = "Start Island", pos = Vector3.new(1043, 16, 1416)},
        {name = "Marine Fortress", pos = Vector3.new(-5042, 40, 4345)},
        {name = "Middle Town", pos = Vector3.new(-3536, 25, 1043)},
        {name = "Jungle", pos = Vector3.new(-1255, 20, -2100)},
        {name = "Pirate Village", pos = Vector3.new(-1255, 20, 3145)},
        {name = "Desert", pos = Vector3.new(-1255, 20, 6165)},
        {name = "Frozen Village", pos = Vector3.new(-1255, 20, 8165)},
        {name = "Colosseum", pos = Vector3.new(-1255, 20, -6165)},
        {name = "Magma Village", pos = Vector3.new(-1255, 20, -8165)},
        {name = "Underwater City", pos = Vector3.new(-1255, 20, -10165)},
        {name = "Upper Skylands", pos = Vector3.new(-1255, 1500, -3000)},
        {name = "Fountain City", pos = Vector3.new(-1255, 20, 10165)},
        {name = "Kingdom of Rose", pos = Vector3.new(-1255, 20, 12165)},
        {name = "Green Zone", pos = Vector3.new(-1255, 20, 14165)},
        {name = "Graveyard", pos = Vector3.new(-1255, 20, 16165)},
        {name = "Snow Mountain", pos = Vector3.new(-1255, 20, 18165)},
        {name = "Hot and Cold", pos = Vector3.new(-1255, 20, 20165)},
        {name = "Cursed Ship", pos = Vector3.new(-1255, 20, 22165)},
        {name = "Ice Castle", pos = Vector3.new(-1255, 20, 24165)},
        {name = "Sea 3", pos = Vector3.new(0, 20, 30000)},
    }
end

local function get_nearest_npc(max_dist)
    local root = get_root()
    if not root then return nil end
    local nearest, nearest_dist = nil, max_dist or 500
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and obj:FindFirstChild("Humanoid") then
            local humanoid = obj:FindFirstChild("Humanoid")
            if humanoid and humanoid.Health > 0 then
                local hrp = obj:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local dist = (hrp.Position - root.Position).Magnitude
                    if dist < nearest_dist then
                        nearest_dist = dist
                        nearest = obj
                    end
                end
            end
        end
    end
    return nearest
end

local function get_nearest_fruit(max_dist)
    local root = get_root()
    if not root then return nil end
    local nearest, nearest_dist = nil, max_dist or 1000
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Tool") and obj.Name:find("Fruit") then
            if obj:FindFirstChild("Handle") then
                local dist = (obj.Handle.Position - root.Position).Magnitude
                if dist < nearest_dist then
                    nearest_dist = dist
                    nearest = obj
                end
            end
        end
    end
    return nearest
end

local function get_nearest_chest(max_dist)
    local root = get_root()
    if not root then return nil end
    local nearest, nearest_dist = nil, max_dist or 500
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and (obj.Name:find("Chest") or obj.Name:find("chest")) then
            local hrp = obj:FindFirstChild("HumanoidRootPart")
            if hrp then
                local dist = (hrp.Position - root.Position).Magnitude
                if dist < nearest_dist then
                    nearest_dist = dist
                    nearest = obj
                end
            end
        end
    end
    return nearest
end

local function get_nearest_player(max_dist)
    local root = get_root()
    if not root then return nil end
    local nearest, nearest_dist = nil, max_dist or 1000
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local dist = (hrp.Position - root.Position).Magnitude
                if dist < nearest_dist then
                    nearest_dist = dist
                    nearest = plr
                end
            end
        end
    end
    return nearest
end

local function auto_farm_loop()
    if not config.auto_farm then return end
    local npc = get_nearest_npc(500)
    if npc then
        teleport_to_object(npc)
        task.wait(0.1)
        local root = get_root()
        if root then
            local npc_hrp = npc:FindFirstChild("HumanoidRootPart")
            if npc_hrp then
                root.CFrame = CFrame.new(npc_hrp.Position + Vector3.new(0, 0, 5))
                local tool = LP.Backpack:FindFirstChildOfClass("Tool") or (get_char() and get_char():FindFirstChildOfClass("Tool"))
                if tool then
                    tool:Activate()
                end
            end
        end
    end
end

local function auto_quest_loop()
    if not config.auto_quest then return end
    local root = get_root()
    if not root then return end
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and obj.Name:find("Quest") then
            local hrp = obj:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - root.Position).Magnitude < 2000 then
                teleport_to_object(obj)
                task.wait(0.2)
                local prompt = obj:FindFirstChildOfClass("ProximityPrompt")
                if prompt then
                    pcall(function() prompt:Fire() end)
                end
            end
        end
    end
end

local function auto_fruit_loop()
    if not config.auto_fruit then return end
    local fruit = get_nearest_fruit(2000)
    if fruit then
        teleport_to_object(fruit)
        task.wait(0.3)
    end
end

local function auto_leviathan_loop()
    if not config.auto_leviathan then return end
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and obj.Name:find("Leviathan") then
            teleport_to_object(obj)
            task.wait(0.5)
            local tool = LP.Backpack:FindFirstChildOfClass("Tool") or (get_char() and get_char():FindFirstChildOfClass("Tool"))
            if tool then
                tool:Activate()
            end
        end
    end
end

local function auto_christmas_loop()
    if not config.auto_christmas then return end
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and (obj.Name:find("Gift") or obj.Name:find("Present") or obj.Name:find("Christmas")) then
            local hrp = obj:FindFirstChild("HumanoidRootPart")
            if hrp then
                teleport_to_object(obj)
                task.wait(0.3)
                local prompt = obj:FindFirstChildOfClass("ProximityPrompt")
                if prompt then
                    pcall(function() prompt:Fire() end)
                end
            end
        end
    end
end

local function auto_race_v4_loop()
    if not config.auto_race_v4 then return end
    local char = get_char()
    if not char then return end
    local humanoid = get_humanoid()
    if not humanoid then return end
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and obj.Name:find("Race") then
            local hrp = obj:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position - get_root().Position).Magnitude < 500 then
                teleport_to_object(obj)
                task.wait(0.2)
            end
        end
    end
end

local function auto_skill_loop()
    if not config.auto_skill then return end
    local npc = get_nearest_npc(100)
    if npc then
        local root = get_root()
        if root then
            local npc_hrp = npc:FindFirstChild("HumanoidRootPart")
            if npc_hrp then
                root.CFrame = CFrame.new(npc_hrp.Position + Vector3.new(0, 0, 5))
                for _, tool in ipairs(LP.Backpack:GetChildren()) do
                    if tool:IsA("Tool") then
                        pcall(function() tool:Activate() end)
                    end
                end
            end
        end
    end
end

local function aimbot_loop()
    if not config.aimbot then return end
    local target = get_nearest_player(config.esp_distance)
    if target and target.Character then
        local target_hrp = target.Character:FindFirstChild(config.aimbot_part)
        local cam = Workspace.CurrentCamera
        if target_hrp and cam then
            local target_pos = target_hrp.Position
            local cam_pos = cam.CFrame.Position
            local new_cf = CFrame.new(cam_pos, target_pos)
            cam.CFrame = cam.CFrame:Lerp(new_cf, config.aimbot_smooth)
        end
    end
end

local function fly_loop()
    if not config.fly then return end
    local char = get_char()
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    if not fly_body_vel then
        fly_body_vel = Instance.new("BodyVelocity")
        fly_body_vel.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        fly_body_vel.Velocity = Vector3.zero
        fly_body_vel.Parent = root
    end
    if not fly_body_gyro then
        fly_body_gyro = Instance.new("BodyGyro")
        fly_body_gyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
        fly_body_gyro.P = 1e4
        fly_body_gyro.Parent = root
    end
    local cam = Workspace.CurrentCamera
    if cam then
        fly_body_gyro.CFrame = cam.CFrame
    end
    local move = Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0, 1, 0) end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - Vector3.new(0, 1, 0) end
    fly_body_vel.Velocity = move * config.fly_speed
end

local function stop_fly()
    if fly_body_vel then fly_body_vel:Destroy() fly_body_vel = nil end
    if fly_body_gyro then fly_body_gyro:Destroy() fly_body_gyro = nil end
end

local function noclip_loop()
    if not config.noclip then return end
    local char = get_char()
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
        end
    end
end

local function speed_loop()
    local humanoid = get_humanoid()
    if humanoid then
        humanoid.WalkSpeed = config.speed
        humanoid.JumpPower = config.jump
    end
end

local function esp_loop()
    if not esp_folder then
        esp_folder = Instance.new("Folder")
        esp_folder.Name = "K7ESP"
        esp_folder.Parent = Workspace
    end
    for _, obj in ipairs(esp_objects) do
        if obj and obj.Parent then
            pcall(function() obj:Destroy() end)
        end
    end
    esp_objects = {}
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local cam_pos = cam.CFrame.Position
    if config.esp_players then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local dist = (hrp.Position - cam_pos).Magnitude
                    if dist < config.esp_distance then
                        local bill = Instance.new("BillboardGui")
                        bill.Size = UDim2.new(0, 100, 0, 50)
                        bill.StudsOffset = Vector3.new(0, 3, 0)
                        bill.AlwaysOnTop = true
                        bill.Parent = hrp
                        local label = Instance.new("TextLabel")
                        label.Size = UDim2.new(1, 0, 1, 0)
                        label.BackgroundTransparency = 1
                        label.TextColor3 = Color3.new(1, 0, 0)
                        label.Text = string.format("%s [%d]", plr.Name, math.floor(dist))
                        label.Parent = bill
                        table.insert(esp_objects, bill)
                    end
                end
            end
        end
    end
    if config.esp_fruits then
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Tool") and obj.Name:find("Fruit") then
                if obj:FindFirstChild("Handle") then
                    local dist = (obj.Handle.Position - cam_pos).Magnitude
                    if dist < config.esp_distance then
                        local bill = Instance.new("BillboardGui")
                        bill.Size = UDim2.new(0, 100, 0, 30)
                        bill.StudsOffset = Vector3.new(0, 3, 0)
                        bill.AlwaysOnTop = true
                        bill.Parent = obj.Handle
                        local label = Instance.new("TextLabel")
                        label.Size = UDim2.new(1, 0, 1, 0)
                        label.BackgroundTransparency = 1
                        label.TextColor3 = Color3.new(0, 1, 0)
                        label.Text = string.format("%s [%d]", obj.Name, math.floor(dist))
                        label.Parent = bill
                        table.insert(esp_objects, bill)
                    end
                end
            end
        end
    end
    if config.esp_chests then
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Model") and obj.Name:find("Chest") then
                local hrp = obj:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local dist = (hrp.Position - cam_pos).Magnitude
                    if dist < config.esp_distance then
                        local bill = Instance.new("BillboardGui")
                        bill.Size = UDim2.new(0, 100, 0, 30)
                        bill.StudsOffset = Vector3.new(0, 3, 0)
                        bill.AlwaysOnTop = true
                        bill.Parent = hrp
                        local label = Instance.new("TextLabel")
                        label.Size = UDim2.new(1, 0, 1, 0)
                        label.BackgroundTransparency = 1
                        label.TextColor3 = Color3.new(1, 1, 0)
                        label.Text = string.format("%s [%d]", obj.Name, math.floor(dist))
                        label.Parent = bill
                        table.insert(esp_objects, bill)
                    end
                end
            end
        end
    end
    if config.esp_boss then
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Model") and obj:FindFirstChild("Humanoid") then
                local humanoid = obj:FindFirstChild("Humanoid")
                if humanoid and humanoid.Health > 0 then
                    local hrp = obj:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        local dist = (hrp.Position - cam_pos).Magnitude
                        if dist < config.esp_distance then
                            local bill = Instance.new("BillboardGui")
                            bill.Size = UDim2.new(0, 120, 0, 30)
                            bill.StudsOffset = Vector3.new(0, 3, 0)
                            bill.AlwaysOnTop = true
                            bill.Parent = hrp
                            local label = Instance.new("TextLabel")
                            label.Size = UDim2.new(1, 0, 1, 0)
                            label.BackgroundTransparency = 1
                            label.TextColor3 = Color3.new(1, 0, 1)
                            label.Text = string.format("%s [%d]", obj.Name, math.floor(dist))
                            label.Parent = bill
                            table.insert(esp_objects, bill)
                        end
                    end
                end
            end
        end
    end
end

local function boost_fps_loop()
    if not config.boost_fps then return end
    pcall(function()
        for _, e in ipairs(Lighting:GetChildren()) do
            local cls = e.ClassName
            if cls == "BlurEffect" or cls == "BloomEffect" or cls == "DepthOfFieldEffect"
                or cls == "SunRaysEffect" or cls == "ColorCorrectionEffect" then
                safe_set(e, "Enabled", false)
            end
        end
        safe_set(Lighting, "FogEnd", 100000)
        safe_set(Lighting, "GlobalShadows", false)
    end)
end

local function fps_cap_loop()
    pcall(function()
        if setfpscap then setfpscap(config.fps_limit) end
    end)
end

local function webhook_loop()
    if not config.webhook_url or config.webhook_url == "" then return end
    if tick() - last_webhook < config.webhook_interval then return end
    last_webhook = tick()
    local humanoid = get_humanoid()
    local level = humanoid and humanoid.Level or 0
    local berry = 0
    pcall(function()
        for _, v in ipairs(LP:FindFirstChild("leaderstats"):GetChildren()) do
            if v.Name:find("Beli") or v.Name:find("Berry") then
                berry = v.Value
            end
        end
    end)
    local data = {
        content = string.format("banof4ck Report\nUser: %s\nLevel: %d\nBerry: %d", LP.Name, level, berry)
    }
    local body = HttpService:JSONEncode(data)
    pcall(function()
        HttpService:PostAsync(config.webhook_url, body, Enum.HttpContentType.ApplicationJson)
    end)
end

local function make_toggle(parent, name, key, y)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -16, 0, 26)
    frame.Position = UDim2.new(0, 8, 0, y)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -50, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = Color3.new(0.9, 0.9, 0.9)
    label.Font = Enum.Font.Code
    label.TextSize = 11
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = frame

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 42, 0, 18)
    btn.Position = UDim2.new(1, -42, 0.5, -9)
    btn.BackgroundColor3 = config[key] and Color3.new(0.1, 0.6, 0.4) or Color3.new(0.3, 0.3, 0.3)
    btn.BorderSizePixel = 0
    btn.Text = config[key] and "ON" or "OFF"
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.Code
    btn.TextSize = 10
    btn.Parent = frame
    btn.MouseButton1Click:Connect(function()
        config[key] = not config[key]
        btn.BackgroundColor3 = config[key] and Color3.new(0.1, 0.6, 0.4) or Color3.new(0.3, 0.3, 0.3)
        btn.Text = config[key] and "ON" or "OFF"
    end)
end

local function make_slider(parent, name, key, min, max, y)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -16, 0, 26)
    frame.Position = UDim2.new(0, 8, 0, y)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.5, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = Color3.new(0.9, 0.9, 0.9)
    label.Font = Enum.Font.Code
    label.TextSize = 11
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = frame

    local value_label = Instance.new("TextLabel")
    value_label.Size = UDim2.new(0, 50, 1, 0)
    value_label.Position = UDim2.new(1, -50, 0, 0)
    value_label.BackgroundTransparency = 1
    value_label.Text = tostring(config[key])
    value_label.TextColor3 = Color3.new(0.6, 1, 0.75)
    value_label.Font = Enum.Font.Code
    value_label.TextSize = 11
    value_label.Parent = frame

    local slider = Instance.new("TextButton")
    slider.Size = UDim2.new(0.4, -50, 0, 5)
    slider.Position = UDim2.new(0.5, 0, 0.5, -2.5)
    slider.BackgroundColor3 = Color3.new(0.3, 0.3, 0.3)
    slider.BorderSizePixel = 0
    slider.Text = ""
    slider.Parent = frame

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((config[key] - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.new(0.1, 0.6, 0.4)
    fill.BorderSizePixel = 0
    fill.Parent = slider

    local dragging = false
    slider.MouseButton1Down:Connect(function() dragging = true end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local rel_x = math.clamp((input.Position.X - slider.AbsolutePosition.X) / slider.AbsoluteSize.X, 0, 1)
            local value = min + (max - min) * rel_x
            config[key] = value
            fill.Size = UDim2.new(rel_x, 0, 1, 0)
            value_label.Text = string.format("%.0f", value)
        end
    end)
end

build_farm_tab = function(parent)
    make_toggle(parent, "Auto Farm", "auto_farm", 8)
    make_toggle(parent, "Auto Quest", "auto_quest", 36)
    make_toggle(parent, "Auto Fruit", "auto_fruit", 64)
    make_toggle(parent, "Auto Raid", "auto_raid", 92)
    make_toggle(parent, "Auto Leviathan", "auto_leviathan", 120)
    make_toggle(parent, "Auto Christmas", "auto_christmas", 148)
    make_toggle(parent, "Auto Race V4", "auto_race_v4", 176)
    make_toggle(parent, "Get Melee", "get_melee", 204)
end

build_teleport_tab = function(parent)
    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -16, 1, -16)
    scroll.Position = UDim2.new(0, 8, 0, 8)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.Parent = parent

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 3)
    layout.Parent = scroll

    local islands = get_all_islands()
    for i, island in ipairs(islands) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -8, 0, 24)
        btn.BackgroundColor3 = Color3.new(0.15, 0.15, 0.18)
        btn.BorderSizePixel = 0
        btn.Text = island.name
        btn.TextColor3 = Color3.new(0.9, 0.9, 0.9)
        btn.Font = Enum.Font.Code
        btn.TextSize = 11
        btn.Parent = scroll
        btn.MouseButton1Click:Connect(function()
            teleport_to(island.pos)
        end)
    end
    scroll.CanvasSize = UDim2.new(0, 0, 0, #islands * 27 + 8)
end

build_player_tab = function(parent)
    make_slider(parent, "Speed", "speed", 16, 500, 8)
    make_slider(parent, "Jump", "jump", 50, 500, 36)
    make_toggle(parent, "Fly", "fly", 64)
    make_slider(parent, "Fly Speed", "fly_speed", 50, 500, 92)
    make_toggle(parent, "Noclip", "noclip", 120)
    make_toggle(parent, "Anti AFK", "anti_afk", 148)
    make_toggle(parent, "Anti Kick", "anti_kick", 176)
end

build_esp_tab = function(parent)
    make_toggle(parent, "ESP Players", "esp_players", 8)
    make_toggle(parent, "ESP Fruits", "esp_fruits", 36)
    make_toggle(parent, "ESP Chests", "esp_chests", 64)
    make_toggle(parent, "ESP Boss", "esp_boss", 92)
    make_slider(parent, "ESP Distance", "esp_distance", 200, 5000, 120)
end

build_fruit_tab = function(parent)
    make_toggle(parent, "Fruit Sniper", "fruit_sniper", 8)
    make_toggle(parent, "Hop Fruits", "hop_fruits", 36)
    make_toggle(parent, "Random Fruits", "auto_fruit", 64)
end

build_combat_tab = function(parent)
    make_toggle(parent, "Aimbot", "aimbot", 8)
    make_slider(parent, "Aimbot Smooth", "aimbot_smooth", 0.05, 1, 36)
    make_toggle(parent, "Hitbox Expand", "hitbox_expand", 64)
    make_slider(parent, "Hitbox Size", "hitbox_size", 5, 50, 92)
    make_toggle(parent, "Auto Skill", "auto_skill", 120)
end

build_settings_tab = function(parent)
    make_slider(parent, "FPS Limit", "fps_limit", 30, 360, 8)
    make_toggle(parent, "Boost FPS", "boost_fps", 36)

    local wh_frame = Instance.new("Frame")
    wh_frame.Size = UDim2.new(1, -16, 0, 26)
    wh_frame.Position = UDim2.new(0, 8, 0, 64)
    wh_frame.BackgroundTransparency = 1
    wh_frame.Parent = parent

    local wh_label = Instance.new("TextLabel")
    wh_label.Size = UDim2.new(0.4, 0, 1, 0)
    wh_label.BackgroundTransparency = 1
    wh_label.Text = "Webhook"
    wh_label.TextColor3 = Color3.new(0.9, 0.9, 0.9)
    wh_label.Font = Enum.Font.Code
    wh_label.TextSize = 11
    wh_label.TextXAlignment = Enum.TextXAlignment.Left
    wh_label.Parent = wh_frame

    local wh_input = Instance.new("TextBox")
    wh_input.Size = UDim2.new(0.6, -8, 0, 20)
    wh_input.Position = UDim2.new(0.4, 4, 0.5, -10)
    wh_input.BackgroundColor3 = Color3.new(0.15, 0.15, 0.18)
    wh_input.BorderSizePixel = 0
    wh_input.Text = config.webhook_url
    wh_input.TextColor3 = Color3.new(0.9, 0.9, 0.9)
    wh_input.Font = Enum.Font.Code
    wh_input.TextSize = 10
    wh_input.PlaceholderText = "https://discord.com/api/webhooks/..."
    wh_input.Parent = wh_frame
    wh_input.FocusLost:Connect(function()
        config.webhook_url = wh_input.Text
    end)
end

local function create_ui()
    local sg = Instance.new("ScreenGui")
    sg.Name = "banof4ck"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 999999
    sg.Parent = LP:WaitForChild("PlayerGui")
    hud_gui = sg

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Size = UDim2.new(0, 420, 0, 300)
    main.Position = UDim2.new(0.5, -210, 0.5, -150)
    main.BackgroundColor3 = Color3.new(0.08, 0.08, 0.1)
    main.BackgroundTransparency = 0.1
    main.BorderSizePixel = 0
    main.Active = true
    main.Draggable = true
    main.Parent = sg

    local title = Instance.new("Frame")
    title.Name = "TitleBar"
    title.Size = UDim2.new(1, 0, 0, 26)
    title.BackgroundColor3 = Color3.new(0.1, 0.6, 0.4)
    title.BorderSizePixel = 0
    title.Parent = main

    local title_label = Instance.new("TextLabel")
    title_label.Size = UDim2.new(1, -56, 1, 0)
    title_label.Position = UDim2.new(0, 8, 0, 0)
    title_label.BackgroundTransparency = 1
    title_label.Text = "banof4ck"
    title_label.TextColor3 = Color3.new(1, 1, 1)
    title_label.Font = Enum.Font.Code
    title_label.TextSize = 13
    title_label.TextXAlignment = Enum.TextXAlignment.Left
    title_label.Parent = title

    local min_btn = Instance.new("TextButton")
    min_btn.Name = "Minimize"
    min_btn.Size = UDim2.new(0, 26, 1, 0)
    min_btn.Position = UDim2.new(1, -52, 0, 0)
    min_btn.BackgroundColor3 = Color3.new(0.2, 0.4, 0.8)
    min_btn.BorderSizePixel = 0
    min_btn.Text = "–"
    min_btn.TextColor3 = Color3.new(1, 1, 1)
    min_btn.Font = Enum.Font.Code
    min_btn.TextSize = 14
    min_btn.Parent = title

    local close = Instance.new("TextButton")
    close.Name = "Close"
    close.Size = UDim2.new(0, 26, 1, 0)
    close.Position = UDim2.new(1, -26, 0, 0)
    close.BackgroundColor3 = Color3.new(0.8, 0.2, 0.2)
    close.BorderSizePixel = 0
    close.Text = "X"
    close.TextColor3 = Color3.new(1, 1, 1)
    close.Font = Enum.Font.Code
    close.TextSize = 13
    close.Parent = title

    local tab_bar = Instance.new("Frame")
    tab_bar.Name = "TabBar"
    tab_bar.Size = UDim2.new(1, 0, 0, 26)
    tab_bar.Position = UDim2.new(0, 0, 0, 26)
    tab_bar.BackgroundColor3 = Color3.new(0.12, 0.12, 0.15)
    tab_bar.BorderSizePixel = 0
    tab_bar.Parent = main

    local content = Instance.new("Frame")
    content.Name = "Content"
    content.Size = UDim2.new(1, 0, 1, -52)
    content.Position = UDim2.new(0, 0, 0, 52)
    content.BackgroundColor3 = Color3.new(0.08, 0.08, 0.1)
    content.BorderSizePixel = 0
    content.Parent = main

    local float_btn = Instance.new("TextButton")
    float_btn.Name = "FloatButton"
    float_btn.Size = UDim2.new(0, 100, 0, 34)
    float_btn.Position = UDim2.new(0, 20, 0, 100)
    float_btn.BackgroundColor3 = Color3.new(0.1, 0.6, 0.4)
    float_btn.BorderSizePixel = 0
    float_btn.Text = "banof4ck"
    float_btn.TextColor3 = Color3.new(1, 1, 1)
    float_btn.Font = Enum.Font.Code
    float_btn.TextSize = 12
    float_btn.Visible = false
    float_btn.Active = true
    float_btn.Draggable = true
    float_btn.Parent = sg

    local tabs = {
        {name = "Farm", func = function() build_farm_tab(content) end},
        {name = "Teleport", func = function() build_teleport_tab(content) end},
        {name = "Player", func = function() build_player_tab(content) end},
        {name = "ESP", func = function() build_esp_tab(content) end},
        {name = "Fruit", func = function() build_fruit_tab(content) end},
        {name = "Combat", func = function() build_combat_tab(content) end},
        {name = "Settings", func = function() build_settings_tab(content) end},
    }

    local tab_buttons = {}

    local function switch_tab(tab)
        for _, child in ipairs(content:GetChildren()) do
            child:Destroy()
        end
        for _, btn in ipairs(tab_buttons) do
            btn.BackgroundColor3 = Color3.new(0.15, 0.15, 0.18)
        end
        tab.btn.BackgroundColor3 = Color3.new(0.1, 0.6, 0.4)
        tab.func()
    end

    for i, tab in ipairs(tabs) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 60, 1, 0)
        btn.Position = UDim2.new(0, (i-1)*60, 0, 0)
        btn.BackgroundColor3 = Color3.new(0.15, 0.15, 0.18)
        btn.BorderSizePixel = 0
        btn.Text = tab.name
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.Font = Enum.Font.Code
        btn.TextSize = 10
        btn.Parent = tab_bar
        tab.btn = btn
        table.insert(tab_buttons, btn)
        btn.MouseButton1Click:Connect(function()
            switch_tab(tab)
        end)
    end

    switch_tab(tabs[1])

    min_btn.MouseButton1Click:Connect(function()
        main.Visible = false
        float_btn.Visible = true
    end)

    float_btn.MouseButton1Click:Connect(function()
        main.Visible = true
        float_btn.Visible = false
    end)

    close.MouseButton1Click:Connect(function()
        sg:Destroy()
    end)
end

local function main_loop()
    table.insert(connections, RunService.Heartbeat:Connect(function(dt)
        pcall(speed_loop)
        pcall(noclip_loop)
        pcall(fly_loop)
        pcall(aimbot_loop)
        pcall(auto_skill_loop)
        if tick() - last_farm_check > 0.2 then
            last_farm_check = tick()
            pcall(auto_farm_loop)
            pcall(auto_fruit_loop)
            pcall(auto_leviathan_loop)
            pcall(auto_christmas_loop)
            pcall(auto_race_v4_loop)
        end
        if tick() - last_quest_check > 1 then
            last_quest_check = tick()
            pcall(auto_quest_loop)
        end
    end))

    table.insert(connections, RunService.RenderStepped:Connect(function(dt)
        if config.esp_players or config.esp_fruits or config.esp_chests or config.esp_boss then
            pcall(esp_loop)
        end
    end))

    table.insert(connections, RunService.Heartbeat:Connect(function()
        pcall(boost_fps_loop)
        pcall(fps_cap_loop)
        pcall(webhook_loop)
    end))
end

create_ui()
pcall(main_loop)

pcall(function()
    LP.CharacterAdded:Connect(function(char)
        task.wait(0.5)
        if config.get_melee then
            pcall(function()
                local tool = LP.Backpack:FindFirstChildOfClass("Tool")
                if tool then
                    tool.Parent = char
                end
            end)
        end
    end)
end)

getgenv().banof4ck = {
    config = config,
    restore = function()
        for _, c in ipairs(connections) do
            pcall(function() c:Disconnect() end)
        end
        connections = {}
        restore_all()
        stop_fly()
        if esp_folder then
            pcall(function() esp_folder:Destroy() end)
        end
        for _, obj in ipairs(esp_objects) do
            pcall(function() obj:Destroy() end)
        end
        esp_objects = {}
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
        pcall(main_loop)
    end,
}

print("[banof4ck] loaded. Toggle: getgenv().banof4ck.restore() or .reload()")
