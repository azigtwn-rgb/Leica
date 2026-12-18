-- LEICA  /  MOON SCOUT 2.2     Dùng riêng trên máy dò ở Third Sea.
-- Đặt một bản trong Auto Execute. File tự chờ game tải xong ở mỗi lần vào server.
-- Chỉ lưu URL webhook trên máy riêng. Tuyệt đối không đăng bản đã điền URL lên GitHub.
local Settings = {
    ReportMirage = true,   -- Báo cảo khi thấy mô hình đã tải, độc lập với pha trăng.
    ReportBoss = true,     -- Chỉ báo ba Boss có tên khớp, còn sống trong cảnh.
    WebhookUrl = "https://discord.com/api/webhooks/1583121862832160959/2zOiKK79PmcnPb9UccI5B9OwR7RFjXihtycMUDKDhEKLRhBvbP3haWWZuvSXrEGOkAZ-",       -- Webhook gửi vào #api. Có thể cấp qua getgenv().LeicaScoutWebhook.
    ScanSeconds = 8,       -- Thời gian dò tối thiểu sau khi tải xong, tính trong khoảng nghỉ giữa 2 lượt.
    HopTimeout = 12,       -- Thời gian chờ tín hiệu đầu tiên. Khi đã có tín hiệu, chờ lâu hơn.
    HoldSeconds = 45,      -- Sau khi báo thành công, chờ tổ đội vào rồi mới tìm tiếp.
    TargetPlayers = {9, 10, 11}, -- Số người TRƯỚC khi Scout vào. Ưu tiên theo thứ tự trên mỗi trang.
    TopOffset = 9,         -- Khoảng cách với mép trên vùng an toàn.
    AutoExec = true,       -- Tự bắt đầu dò sau khi tải. false mở Scout ở trạng thái tạm dừng.
    StartDelay = 2,        -- Giây chờ thêm sau khi game, PlayerGui và camera sẵn sàng.
    LowGraphics = true,    -- Giảm đồ họa trên máy dò. Có thể bật/tắt trên thanh trăng.
    ScanWorld = false,     -- Giữ false trên điện thoại. Chỉ tắt bóng, không duyệt map hay skin.
    ReduceMap = true,      -- Khi ScanWorld bật, giảm thêm hiệu ứng và lớp ảnh trên map.
    ReduceSkins = true,    -- Chỉ áp dụng khi ScanWorld bật.
    SafeGraphics = true,   -- Giữ đèn và texture lưới 3D khi quét.
    MinHopSeconds = 15,    -- Khoảng cách tối thiểu khi đo được từ 20 FPS trong 2 đợt liên tiếp.
    SlowHopSeconds = 30,   -- Khi FPS thấp hoặc không đo được. Dưới 12 FPS sẽ tạm dừng hop.
    RestEvery = 8,         -- Nghỉ sau mỗi 8 lần chuyển thành công, vẫn dò trăng.
    RestSeconds = 30,
    DuskWaitSeconds = 12,  -- Chờ thêm tối đa chừng này giây nếu sắp đến 18:00 giờ game.
    MoonWaitSeconds = 45,  -- Chờ lâu hơn khi có dấu hiệu trăng tròn. Chỉ báo sau khi xác nhận ban đêm.
    LoadRecoverySeconds = 60, -- Sau hop, thử đổi server một lần nếu Blox Fruits kẹt tải. 0 để tắt.
}


local VERSION = "Leica Scout 2.2"
local stage, gui, banner, cleanup = "S01", nil, nil, nil
local function notify(text)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification",{
            Title = VERSION, Text = text, Duration = 5
        })
    end)
end
local function reportStage(code, note)
    stage = code
    if banner then
        banner.Text = VERSION.."  ·  "..code.."\n"..note
        banner.Visible = true
    end
end

local function mount(host)
    local old = host:FindFirstChild("LeicaMoonScout")
    gui = Instance.new("ScreenGui")
    gui.Name = "LeicaMoonScout"
    gui.DisplayOrder = 10000
    gui.ResetOnSpawn = false
    gui.Enabled = true
    gui.Parent = host
    banner = Instance.new("TextLabel")
    banner.Name = "Startup"
    banner.Size = UDim2.new(0,284,0,64)
    banner.Position = UDim2.new(0.5,-142,0.5,-32)
    banner.BackgroundColor3 = Color3.fromRGB(13,16,24)
    banner.TextColor3 = Color3.fromRGB(199,241,229)
    banner.BorderSizePixel = 0
    banner.TextSize = 14
    banner.TextWrapped = true
    banner.ZIndex = 100
    reportStage("S03","Game đã tải · Đang mở Scout…")
    banner.Parent = gui
    if old and old ~= gui then old:Destroy() end
    pcall(function()
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0,22)
        corner.Parent = banner
    end)
end

-- game:IsLoaded() chỉ là mốc của Roblox. LoadComplete là mốc của Blox Fruits trong v16.
local function loadReason(player)
    if not game:IsLoaded() then return "Roblox" end
    if player.GetAttribute then
        local flag = player:GetAttribute("LoadComplete")
        if flag == nil then
            -- Một số phiên không có cờ. Chỉ nhận khi đủ dấu hiệu nhân vật, dữ liệu và UI của v16.
            local data = player.FindFirstChild and player:FindFirstChild("Data")
            local ui = player.FindFirstChildOfClass and player:FindFirstChildOfClass("PlayerGui")
            local character = player.Character
            if not (data and data:FindFirstChild("Level") and ui and ui:FindFirstChild("Main")
                and character and character:FindFirstChild("HumanoidRootPart")) then
                return "Chưa có LoadComplete"
            end
        elseif flag ~= true then return "LoadComplete = false" end
    end
    if workspace and not workspace.CurrentCamera then return "Chưa có camera" end
end

local function startInterface()
    local players = game:GetService("Players")
    -- Auto Execute có thể gọi file ngay từ màn hình tải. Không tạo GUI hay gửi yêu cầu ở đây.
    local waiting, warned = os.clock(), false
    while not game:IsLoaded() do
        if os.clock()-waiting >= 60 then
            pcall(warn,VERSION.." · S01 · Roblox vẫn đang tải, chưa gửi lệnh chuyển")
            if warned then notify("S01 · Roblox chưa tải xong, thử mở lại game") end
            warned = true
            waiting = os.clock()
        end
        task.wait(0.5)
    end
    local deadline = os.clock()+30
    while not players.LocalPlayer do
        if os.clock() >= deadline then
            notify("S01 · Chờ Roblox cấp LocalPlayer")
            deadline = os.clock()+60
        end
        task.wait(0.25)
    end
    local player = players.LocalPlayer
    stage = "S02"
    local host, since, readyJob, arrived, owner
    local delay = math.clamp(tonumber(Settings.StartDelay) or 2,0,30)
    local timeout = os.clock()+45
    while true do
        player = players.LocalPlayer
        local current = player and player:WaitForChild("PlayerGui",1)
        local job = game.JobId
        local now = os.clock()
        if not game:IsLoaded() or not current or not game.PlaceId or game.PlaceId == 0 or not job or job == "" then
            since, arrived = nil, nil
        else
            if not arrived or host ~= current or readyJob ~= job or owner ~= player then
                since, arrived, host, readyJob, owner = nil, now, current, job, player
            end
            if loadReason(player) then
                since = nil
                -- Chỉ mở bảng theo dõi tải. Chưa đọc trăng, giảm đồ họa hay gửi webhook.
                if now-arrived >= 10 then
                    mount(host)
                    return player, host, players, arrived
                end
            else
                since = since or now
                if now-since >= delay then break end
            end
        end
        if now >= timeout then
            notify("S02 · Đang chờ PlayerGui và Job ID")
            timeout = now+60
        end
        task.wait(0.2)
    end
    mount(host)
    notify("Đã tải xong · Scout sẵn sàng")
    return player, host, players
end

-- Chỉ thay đổi hiển thị cục bộ. Không đụng tới va chạm, vật liệu vật lý,
-- Sky, MoonTextureId, MoonPhase, ClockTime, PlayerGui hay dữ liệu của server.
local function lowGraphics(world, light, heartbeat, button)
    local active, restoring, tick = false, false, nil
    local suspended, modified = false, 0
    local lightMode = Settings.SafeGraphics ~= false
    local maxChanges = lightMode and 4096 or 8192
    local connections, stack, queued = {}, {}, {}
    local saved = setmetatable({}, {__mode="k"})
    local lastRestored
    local effects = {
        ParticleEmitter=true, Trail=true, Beam=true, Smoke=true, Fire=true, Sparkles=true,
        BloomEffect=true, BlurEffect=true, SunRaysEffect=true, DepthOfFieldEffect=true,
    }
    local skin = {Shirt="ShirtTemplate",Pants="PantsTemplate",ShirtGraphic="Graphic"}
    local function change(item, key, value)
        local before = item[key]
        if before == nil or before == value or modified >= maxChanges then return end
        item[key] = value
        if not saved[item] then saved[item] = {} end
        if not saved[item][key] then
            saved[item][key] = {before,value}
            modified = modified+1
        end
    end
    local function restore(item)
        local props = saved[item]
        saved[item] = nil
        if not props then return end
        for key, pair in pairs(props) do
            modified = math.max(0,modified-1)
            pcall(function()
                -- Không ghi đè giá trị mới nếu game đã đổi nó trong lúc Scout chạy.
                if item[key] == pair[2] then item[key] = pair[1] end
            end)
        end
    end
    local function onCharacter(item)
        local node = item.Parent
        while node and node ~= world and node ~= light do
            if node.ClassName == "Accessory" or node.Name == "Characters"
                or (node.ClassName == "Model" and node:FindFirstChildOfClass("Humanoid")) then return true end
            node = node.Parent
        end
        return false
    end
    local function apply(item)
        local class = item.ClassName
        local map, skins = Settings.ReduceMap, Settings.ReduceSkins
        if item == light and map then
            change(item,"GlobalShadows",false)
        elseif class == "Terrain" and map then
            change(item,"WaterWaveSize",0)
            change(item,"WaterReflectance",0)
        elseif skin[class] and skins then
            change(item,skin[class],"")
        elseif skins and item.Parent and item.Parent.ClassName == "Accessory" and item:IsA("BasePart") then
            change(item,"LocalTransparencyModifier",1)
        elseif effects[class] or class == "Texture" or class == "Decal"
            or class == "MeshPart" or class == "SpecialMesh" then
            if map ~= skins and onCharacter(item) ~= skins then return end
            if not map and not skins then return end
            if lightMode and (class=="MeshPart" or class=="SpecialMesh") then return end
            if effects[class] then change(item,"Enabled",false)
            elseif class == "MeshPart" then change(item,"TextureID","")
            elseif class == "SpecialMesh" then change(item,"TextureId","")
            else change(item,"Transparency",1) end
        end
    end
    local function push(item, descend)
        if queued[item] == nil then stack[#stack+1] = item end
        queued[item] = descend or queued[item] or false
    end
    local function visit(item, descend)
        if item ~= world and item ~= light and not item.Parent then return end
        if descend then
            local children = item:GetChildren()
            if #children > 0 then
                -- Giữ vị trí trong danh sách con, tránh xếp hàng cả thư mục lớn cùng lúc.
                stack[#stack+1] = {children=children, index=#children}
            end
        end
        apply(item)
    end
    local function updateButton()
        if Settings.ScanWorld ~= true then
            button.Text = active and "Giảm bóng  ·  Chạm để khôi phục" or "Đồ họa gốc  ·  Chạm để giảm bóng"
        elseif restoring then button.Text = "Đang khôi phục đồ họa…"
        elseif active then button.Text = "Đồ họa thấp  ·  Chạm để khôi phục"
        else button.Text = "Đồ họa gốc  ·  Chạm để giảm" end
    end
    local function pump()
        -- Giới hạn cả thời gian và số đối tượng. Không quét lại map mỗi frame.
        if suspended then return end
        local deadline = os.clock()+(lightMode and 0.0007 or 0.0015)
        for _=1,(lightMode and 48 or 120) do
            if restoring then
                local item = next(saved,lastRestored)
                lastRestored = item
                if not item then
                    restoring = false
                    modified = 0
                    updateButton()
                    break
                end
                restore(item)
            elseif modified >= maxChanges then
                stack, queued = {}, {}
                break
            elseif active and #stack > 0 then
                local entry = stack[#stack]
                if type(entry) == "table" and entry.children then
                    local item = entry.children[entry.index]
                    entry.children[entry.index] = nil
                    entry.index = entry.index-1
                    if entry.index == 0 then table.remove(stack) end
                    pcall(visit,item,true)
                else
                    table.remove(stack)
                    local descend = queued[entry]
                    queued[entry] = nil
                    pcall(visit,entry,descend)
                end
            else break end
            if os.clock() >= deadline then break end
        end
        if not restoring and #stack == 0 and tick then
            tick:Disconnect()
            tick = nil
        end
    end
    local function startPump()
        if not tick then tick = heartbeat:Connect(pump) end
    end
    local function incoming(item)
        if active and not suspended and modified < maxChanges and #stack < 512 then
            push(item,false)
            startPump()
        end
    end
    local function stop()
        active = false
        for _,c in ipairs(connections) do c:Disconnect() end
        connections, stack, queued = {}, {}, {}
        if tick then tick:Disconnect() tick = nil end
    end
    local function toggle()
        if restoring or suspended then return end
        if Settings.ScanWorld ~= true then
            -- Không đăng ký DescendantAdded hay Heartbeat trên đường chạy mặc định.
            if active then restore(light) else change(light,"GlobalShadows",false) end
            active = not active
            updateButton()
            return
        end
        if active then
            stop()
            restoring = true
        else
            active = true
            for _,root in ipairs({world, light}) do
                connections[#connections+1] = root.DescendantAdded:Connect(incoming)
                push(root,true)
            end
        end
        updateButton()
        startPump()
    end
    local function suspend(on)
        suspended = on
        if on then
            if tick then tick:Disconnect() tick=nil end
        elseif restoring or #stack > 0 then
            startPump()
        end
    end
    local function release(leaving)
        stop()
        suspended = false
        if Settings.ScanWorld ~= true then
            if not leaving then restore(light) end
            return
        end
        if leaving then
            -- Roblox đang bỏ DataModel cũ. Không tải lại hàng nghìn texture khi rời.
            saved, lastRestored, modified = {}, nil, 0
            restoring = false
        elseif next(saved) then
            restoring = true
            startPump()
        end
    end
    local function safeToggle()
        local ok = pcall(toggle)
        if not ok then
            release()
            button.Text = "Không bật được đồ họa thấp"
        end
    end
    button.Activated:Connect(safeToggle)
    updateButton()
    if Settings.LowGraphics then safeToggle() end
    return release,suspend
end

local function run()
    local me, host, Players, pendingSince = startInterface()
    reportStage("S04","Đang kiểm tra cài đặt…")
    local Light = game:GetService("Lighting")
    local Http = game:GetService("HttpService")
    local Teleport = game:GetService("TeleportService")
    local Storage = game:GetService("ReplicatedStorage")
    local Tween = game:GetService("TweenService")
    local env = {}
    if type(getgenv) == "function" then
        local ok, value = pcall(getgenv)
        if ok and type(value) == "table" then env = value end
    end
    local send = request
    if type(send) ~= "function" then send = http_request end
    if type(send) ~= "function" and type(syn) == "table" then
        pcall(function() send = syn.request end)
    end
    local topOffset = math.clamp(tonumber(Settings.TopOffset) or 9,0,80)
    -- Dùng cùng danh sách ThirdSeaPlaceIds với KaitunV4.lua. Không chuyển sang Place khác.
    local thirdSea = {[7449423635]=true, [100117331123089]=true}
    local PLACE = game.PlaceId
    local placeText = string.format("%.0f",PLACE)
    local job = tostring(game.JobId or ""):lower()
    local scanTime = math.clamp(tonumber(Settings.ScanSeconds) or 8, 8, 300)
    local hopTimeout = math.clamp(tonumber(Settings.HopTimeout) or 12, 8, 45)
    local holdTime = math.clamp(tonumber(Settings.HoldSeconds) or 45, 5, 300)
    local gap = math.clamp(tonumber(Settings.MinHopSeconds) or 15,15,180)
    local recoveryDelay = tonumber(Settings.LoadRecoverySeconds) or 60
    if recoveryDelay ~= 0 then recoveryDelay = math.clamp(recoveryDelay,45,180) end
    local slowGap = math.clamp(tonumber(Settings.SlowHopSeconds) or 30,gap,180)
    local restEvery = math.clamp(math.floor(tonumber(Settings.RestEvery) or 8),3,100)
    local restSeconds = math.clamp(tonumber(Settings.RestSeconds) or 30,15,300)
    local priority, targets = {}, {}
    if type(Settings.TargetPlayers) == "table" then
        for _, count in ipairs(Settings.TargetPlayers) do
            if type(count) == "number" and count > 0 and count%1 == 0 and not priority[count] then
                targets[#targets+1] = tostring(count)
                priority[count] = #targets
            end
        end
    end
    local targetText = table.concat(targets, "/")
    local function validId(id)
        return type(id) == "string" and #id == 36
            and id:match("^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$") ~= nil
    end
    local function webhookEndpoint(value)
        if type(value) ~= "string" then return nil end
        local base = value:match("^%s*([^%s?#]+)")
        if not base then return nil end
        base = base:gsub("/+$", ""):gsub("^https://discordapp%.com/", "https://discord.com/")
        base = base:gsub("^https://discord%.com/api/v%d+/", "https://discord.com/api/")
        local id, token = base:match("^https://discord%.com/api/webhooks/(%d+)/([%w_%.%-]+)$")
        if not id or #id < 15 or #id > 20 or #token < 16 then return nil end
        return base .. "?wait=true"
    end
    local webhook = webhookEndpoint(Settings.WebhookUrl) or webhookEndpoint(env.LeicaScoutWebhook)
    local function gameTime(hour)
        local t = math.floor(hour * 3600) % 86400
        return string.format("%02d:%02d:%02d", math.floor(t / 3600), math.floor(t / 60) % 60, t % 60)
    end

    -- Cùng quy ước với v16 trong fn56, IsFullMoon và fn12. Ưu tiên MoonPhase khi có.
    local function observe(hour, phase, texture)
        if hour >= 5 and hour < 18 then
            -- Pha đọc lúc trời sáng chỉ dùng để xếp lịch, không đủ để báo Discord.
            local hint = phase == 5 or texture:match("%f[%d]9709149431%f[%D]") ~= nil
                or texture:match("%f[%d]9709149052%f[%D]") ~= nil
            return false, hint and "Chờ xác minh lúc tối" or "Ban ngày", hint
        end
        if type(phase) == "number" then
            if phase == 5 then return true, "Pha 5" end
            return false, "Pha " .. tostring(phase)
        end
        if texture:match("%f[%d]9709149431%f[%D]") then return true, "Ảnh trăng tròn" end
        if texture:match("%f[%d]9709149052%f[%D]") then return false, "Trăng tròn tối sau" end
        return nil, "Chưa có dữ liệu pha"
    end
    -- Đo số giây game trôi qua mỗi giây thực. Chỉ dự báo đến mốc 05:00 của v16
    -- khi đã quan sát đồng hồ tiến đều. Không giả định tốc độ giờ game cố định.
    local clockStart, clockLast
    local function estimateEnd(hour, now, full)
        if not full then
            clockStart, clockLast = nil, nil
            return nil
        end
        local gameSeconds = ((hour-18)%24)*3600
        if not clockLast or gameSeconds < clockLast.value or now-clockLast.at > 5
            or gameSeconds-clockLast.value > 600 then
            clockLast = {at=now,value=gameSeconds}
            clockStart = nil
            return nil
        end
        if gameSeconds > clockLast.value then
            clockLast = {at=now,value=gameSeconds}
            clockStart = clockStart or clockLast
        end
        if not clockStart or clockLast.at-clockStart.at < 3 or now-clockLast.at > 2 then return nil end
        local rate = (clockLast.value-clockStart.value)/(clockLast.at-clockStart.at)
        local left = (11*3600-gameSeconds)/rate - (now-clockLast.at)
        if left >= 1 and left <= 3600 then return os.time()+math.floor(left+0.5) end
        return nil
    end
    -- Chỉ ngoại suy trong cùng một buổi chiều và cùng Job ID.
    local daylight, nightSince
    local function duskTime(hour, now)
        if hour < 5 or hour >= 18 then
            if daylight then nightSince = now end
            daylight = nil
            return nil, false, nightSince and now-nightSince < 4
        end
        nightSince = nil
        local value = hour*3600
        local d = daylight
        if not d or value < d.value or value-d.value > 600 or now-d.sample > 5 then
            daylight = {value=value, moved=now, sample=now, changes=0}
            return
        end
        d.sample = now
        if value > d.value then
            -- Bỏ mẫu đầu khi game mới đồng bộ giờ, kể cả sau một quãng đứng đồng hồ.
            if not d.base or now-d.moved > 3 then
                d.base, d.start, d.changes = value, now, 0
            end
            d.moved, d.value, d.changes = now, value, d.changes+1
        end
        if now-d.moved > 2 then return nil, now-d.moved >= 6 end
        if d.changes < 3 or d.moved-d.start < 3 then return end
        local rate = (d.value-d.base)/(d.moved-d.start)
        if rate <= 0 then return end
        local eta = (18*3600-d.value)/rate - (now-d.moved)
        return math.max(0,math.ceil(eta)), false, false, rate
    end
    local duskLimit = math.clamp(tonumber(Settings.DuskWaitSeconds) or 12,0,60)
    local moonLimit = math.clamp(tonumber(Settings.MoonWaitSeconds) or 45,0,120)
    local duskDeadline, syncDeadline
    local function watchDusk(s, now)
        if s.confirmNight then return true end
        if s.frozen then
            syncDeadline = syncDeadline or now+4
            return now < syncDeadline
        end
        if not s.day or not s.dusk then return false end
        local limit = s.hint and moonLimit or duskLimit
        if limit == 0 or s.dusk > limit then return false end
        duskDeadline = duskDeadline or now+limit
        return now < duskDeadline
    end
    local function snapshot()
        local sky = Light:FindFirstChildOfClass("Sky")
        local hour = Light.ClockTime
        local phase = tonumber(Light:GetAttribute("MoonPhase"))
        local full, note, hint = observe(hour, phase, sky and sky.MoonTextureId or "")
        local dusk, frozen, confirmNight, rate = duskTime(hour,os.clock())
        local used, size = #Players:GetPlayers(), Players.MaxPlayers
        return {full = full, note = note, clock = gameTime(hour), used = used, size = size,
            day = hour >= 5 and hour < 18, phase=phase, hint=hint, dusk=dusk, frozen=frozen,
            confirmNight=confirmNight, rate=rate,
            endsAt = estimateEnd(hour,os.clock(),full),
            populationReady = used > 0 and used <= size}
    end
    local function payload(s, stamp)
        local data = {allowed_mentions = {parse = {}}, embeds = {{
            title = "Full Moon", color = 5895618, timestamp = stamp,
            fields = {
                {name = "Server Time", value = s.clock, inline = true},
                {name = "Players In Server", value = string.format("%d/%d", s.used, s.size), inline = true},
                {name = "Place ID", value = placeText, inline = true},
                {name = "Job ID", value = job},
            },
            footer = {text = "Leica  /  Moon Scout"},
        }}}
        if s.endsAt then
            table.insert(data.embeds[1].fields, {name="Estimated End",
                value=string.format("<t:%d:T> · <t:%d:R>",s.endsAt,s.endsAt)})
        end
        return data
    end

    -- UI trong PlayerGui, không dùng ảnh bên ngoài. Chạm thanh trên để thu gọn.
    reportStage("S05","Đang tạo giao diện…")
    local rgb = Color3.fromRGB
    local white, muted, mint = rgb(246,248,253), rgb(169,179,198), rgb(99,241,191)
    local violet, amber, red = rgb(178,159,255), rgb(255,198,99), rgb(255,123,127)
    local ink, surface = rgb(9,10,14), rgb(26,28,36)
    local function create(class, parent, props, radius)
        local o = Instance.new(class)
        for k, v in pairs(props) do o[k] = v end
        if radius then
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, radius)
            corner.Parent = o
        end
        o.Parent = parent
        return o
    end
    local box = UDim2.fromOffset
    pcall(function() gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)
    local island = create("Frame",gui,{Name="Island",AnchorPoint=Vector2.new(0.5,0),
        Position=UDim2.new(0.5,0,0,topOffset),Size=box(286,56),
        BackgroundColor3=ink,BorderSizePixel=0,ClipsDescendants=true},27)
    local scale = create("UIScale",island,{Scale=1})
    local border = create("UIStroke",island,{Thickness=1,Color=violet,Transparency=0.67})
    local function label(parent, text, x,y,w,h,font,size,color,align)
        return create("TextLabel",parent,{BackgroundTransparency=1,Position=box(x,y),Size=box(w,h),
            Text=text,Font=font,TextSize=size,TextColor3=color,TextXAlignment=align or Enum.TextXAlignment.Left,
            TextTruncate=Enum.TextTruncate.AtEnd})
    end
    local bold, reg, mono = Enum.Font.SourceSansBold, Enum.Font.SourceSans, Enum.Font.Code
    pcall(function() bold, reg = Enum.Font.GothamBold, Enum.Font.Gotham end)
    local header = create("TextButton",island,{Name="Toggle",Size=UDim2.new(1,0,0,56),
        BackgroundTransparency=1,AutoButtonColor=false,Text=""})
    local disc = create("Frame",header,{Position=box(17,15),Size=box(26,26),BackgroundColor3=violet,BorderSizePixel=0},20)
    local shade = create("Frame",disc,{Position=box(8,-3),Size=box(23,23),BackgroundColor3=ink,BorderSizePixel=0},20)
    local title = label(header,"Leica · Moon Scout",55,8,202,21,bold,15,white)
    local status = label(header,"Khởi động…",55,29,205,18,reg,12,muted)
    local lamp = create("Frame",header,{Position=UDim2.new(1,-23,0,24),Size=box(8,8),BackgroundColor3=violet,BorderSizePixel=0},6)
    local body = create("Frame",island,{Position=box(0,56),Size=box(352,202),BackgroundTransparency=1})
    local track = create("Frame",body,{Position=box(18,0),Size=box(316,3),BorderSizePixel=0,BackgroundColor3=surface},2)
    local bar = create("Frame",track,{Size=UDim2.fromScale(0,1),BorderSizePixel=0,BackgroundColor3=violet},2)
    label(body,"GIỜ SERVER",19,12,114,15,bold,10,muted)
    label(body,"NGƯỜI CHƠI",144,12,100,15,bold,10,muted)
    label(body,"ĐÃ DÒ",268,12,68,15,bold,10,muted)
    local clockLabel = label(body,"--:--:--",18,29,121,23,mono,19,white)
    local countLabel = label(body,"--/--",145,29,105,23,mono,19,white)
    local visitedLabel = label(body,"0",268,29,68,23,mono,19,white)
    local detail = label(body,"",19,56,316,19,reg,12,muted)
    label(body,job,19,77,316,18,mono,13,muted)
    local function control(txt,x,color,fg)
        return create("TextButton",body,{Text=txt,Position=box(x,105),Size=box(153,37),
            BackgroundColor3=color,TextColor3=fg,Font=bold,TextSize=13,BorderSizePixel=0},16)
    end
    local pauseBtn = control("Tạm dừng",18,surface,white)
    local nextBtn = control("Đổi server",181,violet,ink)
    local graphicsBtn = control("Đồ họa gốc",18,surface,white)
    graphicsBtn.Position = box(18,150)
    graphicsBtn.Size = box(316,36)
    local expanded, resize = false, nil
    local function expand(on)
        expanded = on
        local size = on and box(352,258) or box(286,56)
        local animated = pcall(function()
            if resize then resize:Cancel() end
            resize = Tween:Create(island,TweenInfo.new(0.28,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Size=size})
            resize:Play()
        end)
        if not animated then island.Size = size end
    end
    header.Activated:Connect(function() expand(not expanded) end)
    local running = true
    local function alive()
        return running and gui.Parent == host and Players.LocalPlayer == me and game.PlaceId == PLACE
            and tostring(game.JobId):lower() == job
    end
    local blockReason
    if not thirdSea[PLACE] then blockReason = "Cần vào Sea 3 · "..placeText
    elseif not validId(job) or game.PrivateServerId ~= "" then blockReason = "Cần server công khai"
    elseif #targets == 0 then blockReason = "Kiểm tra TargetPlayers"
    elseif not webhook then blockReason = "Chưa điền WebhookUrl"
    elseif type(send) ~= "function" then blockReason = "Thiếu request / http_request" end

    -- Lưu tối đa một tập nhỏ các Job ID theo tài khoản. Không lưu webhook.
    local cacheName = "LeicaScout_" .. tostring(me.UserId)
    local cachePath = "Leica/" .. cacheName .. ".json"
    local transfer, suspendGraphics, lastFrame = false, nil, nil
    local memory = {seen={}, sent={}}
    local pace = {place=PLACE,job=job,hops=0,restUntil=0,lastHop=0,phase="ready"}
    local function loadPace(saved)
        local p = saved.pace
        local now = os.time()
        if type(p) ~= "table" or p.place ~= PLACE or not validId(p.job)
            or type(p.at) ~= "number" or p.at > now or now-p.at > 900 then return end
        if type(p.hops)=="number" and p.hops%1==0 and p.hops>=0 then
            pace.hops = p.hops % restEvery
        end
        if type(p.lastHop)=="number" and p.lastHop<=now and now-p.lastHop<=900 then
            pace.lastHop=p.lastHop
        end
        if type(p.restUntil)=="number" and p.restUntil>now and p.restUntil<=now+300 then
            pace.restUntil=p.restUntil
        end
        if p.job ~= job and pace.lastHop>0 and (p.phase=="hop" or p.phase=="loading") then
            if p.destination == job and now-pace.lastHop <= 300 then
                pace.fromScout = true
                pace.recovery = p.recovery == true
            end
            pace.hops=pace.hops+1
            if pace.hops>=restEvery then
                pace.hops=0
                pace.restUntil=math.max(pace.restUntil,now+restSeconds)
            end
        elseif p.job==job and (p.phase=="loading" or p.phase=="hop") then
            pace.restUntil=math.max(pace.restUntil,now+gap)
        end
    end
    local cursor, sourcePage, revisit
    local evenings = {}
    local function validCursor(value)
        return type(value) == "string" and #value > 0 and #value < 1024
    end
    local function loadEvenings(saved)
        local p, now = saved.pace, os.time()
        if type(p) ~= "table" or p.place ~= PLACE or type(p.at) ~= "number"
            or p.at > now or now-p.at > 900 then return end
        if p.destination == job and (p.source == "" or validCursor(p.source)) then
            sourcePage = p.source
        end
        if type(saved.evenings) ~= "table" then return end
        local count = 0
        for id,e in pairs(saved.evenings) do
            if validId(id) and type(e)=="table" and type(e.at)=="number" and type(e.untilAt)=="number"
                and type(e.seen)=="number" and e.seen<=now and now-e.seen<900
                and e.at>=e.seen and e.at<=e.seen+900 and e.untilAt>now
                and e.untilAt>e.at and e.untilAt<=e.at+120 then
                if id == job then
                    revisit = true
                elseif count < 16 then
                    evenings[id] = {at=e.at,untilAt=e.untilAt,seen=e.seen,hint=e.hint==true,
                        checked=e.checked==true,source=(e.source=="" or validCursor(e.source)) and e.source or nil}
                    count = count+1
                end
            end
        end
    end
    local function recordEvening(s,now)
        evenings[job] = nil
        pace.clock, pace.moonPhase, pace.clockStopped = s.clock, s.phase, s.frozen == true
        if revisit or not s.day or not s.dusk or not s.rate or s.dusk>870 then return end
        local window = math.min(120,math.floor(11*3600/s.rate/2))
        if window<10 then return end
        local count, victim = 0,nil
        for id,e in pairs(evenings) do
            count=count+1
            if not victim or e.untilAt > evenings[victim].untilAt then victim = id end
        end
        if count>=16 then evenings[victim]=nil end
        local at = now+s.dusk+4
        evenings[job] = {seen=now,at=at,untilAt=at+window,hint=s.hint,source=sourcePage}
    end
    local function expectedNight(id,now)
        local e = evenings[id]
        return e and e.at<=now and e.untilAt>now and now-e.seen<900 and not memory.sent[id]
    end
    local function loadCache()
        local ok, data = pcall(function() return Teleport:GetTeleportSetting(cacheName) end)
        if not ok or type(data) ~= "string" then
            ok, data = pcall(function() return readfile(cachePath) end)
        end
        if not ok or type(data) ~= "string" or #data > 48000 then return end
        local parsed, saved = pcall(Http.JSONDecode,Http,data)
        if not parsed or type(saved) ~= "table" then return end
        loadPace(saved)
        loadEvenings(saved)
        local page = saved.page
        if type(page) == "table" and page.place == PLACE and validCursor(page.cursor)
            and type(page.at) == "number" and page.at <= os.time() and os.time()-page.at < 300 then
            cursor = page.cursor
        end
        for k, out in pairs(memory) do
            local n = 0
            if type(saved[k]) == "table" then
                for id, at in pairs(saved[k]) do
                    if validId(id) and type(at) == "number" and at <= os.time() and os.time()-at < 900 then
                        out[id] = at
                        n = n + 1
                        if n >= 160 then break end
                    end
                end
            end
        end
    end
    local function saveCache(phase)
        if transfer or not alive() then return end
        pace.at = os.time()
        pace.phase = phase or pace.phase
        local ok, data = pcall(Http.JSONEncode,Http,{seen=memory.seen, sent=memory.sent, pace=pace, evenings=evenings,
            page=cursor and {place=PLACE,cursor=cursor,at=pace.at} or nil})
        if not ok or type(data)~="string" then return end
        pcall(function() Teleport:SetTeleportSetting(cacheName,data) end)
        pcall(function()
            if not isfolder("Leica") then makefolder("Leica") end
            writefile(cachePath,data)
        end)
    end
    local function mark(id)
        memory.seen[id] = os.time()
        saveCache()
    end
    local currentWorker
    local function stopWorker(worker)
        if currentWorker==worker then currentWorker=nil end
        if type(worker) == "thread" and coroutine.status(worker) == "suspended" then
            pcall(task.cancel,worker)
        end
    end
    local function requestOnce(options)
        -- Không in lỗi HTTP gốc vì một số môi trường ghi cả URL.
        options.Timeout = 10
        options.Redirect = false
        -- Một số môi trường bỏ qua Timeout, kể cả khi gửi webhook.
        local ok, response
        local deadline = os.clock()+12
        local worker = task.spawn(function() ok, response = pcall(send,options) end)
        currentWorker = worker
        while ok == nil and alive() and os.clock() < deadline do task.wait(0.2) end
        stopWorker(worker)
        if ok == nil then return 0,nil end
        if not ok or type(response) ~= "table" then return 0,nil end
        local code = tonumber(response.StatusCode) or 0
        local body = response.Body
        if type(body) ~= "string" or #body == 0 or #body > 1048576 then return code,nil end
        local decoded, record = pcall(Http.JSONDecode,Http,body)
        return code, decoded and type(record) == "table" and record or nil
    end
    local function retryDelay(data, fallback)
        local n = data and tonumber(data.retry_after)
        if n and n > 0 and n < math.huge then return math.max(fallback,math.ceil(n)+1) end
        return fallback
    end
    -- Lỗi khi chuyển không được tính là đã vào server. Cho phép thử lại sau 2 phút.
    local rejected = {}
    local function chooseServer(rows, now)
        for id, untilAt in pairs(rejected) do
            if now >= untilAt then rejected[id] = nil end
        end
        -- Chỉ ưu tiên dự báo nếu danh sách mới vẫn có đúng Job ID và còn chỗ.
        local best, count, choice = math.huge, 0, nil
        for _, item in ipairs(rows) do
            if type(item) == "table" and validId(item.id) then
                local id, used, size = item.id:lower(), item.playing, item.maxPlayers
                local recent = memory.seen[id] and now-memory.seen[id]<900
                local rank = priority[used]
                local night = expectedNight(id,now)
                if night and rank then
                    rank = rank - #targets * (evenings[id].hint and 2 or 1)
                end
                if rank and rank <= best and id ~= job and not rejected[id] and (not recent or night)
                    and type(size) == "number" and size%1 == 0 and used < size then
                    if rank < best then best, count = rank, 0 end
                    count = count + 1
                    if math.random(1,count) == 1 then choice = item end
                end
            end
        end
        if choice then return choice.id:lower(),choice.playing,choice.maxPlayers end
    end
    local function findTarget()
        -- Thử trang từng có server sắp tối một lần. Giữ con trỏ dò thường nếu trang đã đổi.
        local now, check = os.time(), nil
        for id,e in pairs(evenings) do
            if expectedNight(id,now) and not rejected[id] and e.source and not e.checked
                and (e.source=="" or now-e.seen<300)
                and (not check or (e.hint and not check.hint) or (e.hint==check.hint and e.at<check.at)) then
                check=e
            end
        end
        local pageKey = check and check.source or cursor or ""
        local url = "https://games.roblox.com/v1/games/"..placeText.."/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100"
        if pageKey ~= "" then url = url .. "&cursor=" .. Http:UrlEncode(pageKey) end
        local code, data = requestOnce({Url=url,Method="GET",Headers={Accept="application/json"}})
        if code ~= 200 or not data or type(data.data) ~= "table" then
            if code == 400 and check then
                check.checked = true
                if pageKey==cursor then cursor=nil end
                saveCache()
                return nil,"Trang cũ hết hạn",3
            end
            if code == 400 and cursor then cursor = nil saveCache() end
            local errorText = "Danh sách · HTTP "..code
            if code == 0 then errorText = "Lỗi mạng · danh sách"
            elseif code == 200 then errorText = "Dữ liệu server lỗi" end
            return nil, errorText, retryDelay(data,code == 429 and 45 or 20)
        end
        local id, used, size = chooseServer(data.data,os.time())
        if check then check.checked = true end
        if check and pageKey ~= (cursor or "") then
            if not id then saveCache() end
            return id, "Đổi trang dò", 3, used, size, pageKey
        end
        local nextPage = data.nextPageCursor
        local last = data.data[#data.data]
        -- Danh sách giảm dần. Khi đã đi qua cả khoảng cần dò, quay lại trang đầu.
        local below = type(last) == "table" and type(last.playing) == "number"
        if below then
            for n in pairs(priority) do
                if last.playing >= n then below = false break end
            end
        end
        local previous = cursor
        cursor = not below and validCursor(nextPage) and nextPage ~= previous and nextPage or nil
        -- Khi có đích, hop() sẽ ghi cả con trỏ và trạng thái chuyển trong cùng một lần.
        if not id and alive() and (cursor or previous) then saveCache() end
        return id, "Chờ server "..targetText, cursor and 3 or 12, used, size, pageKey
    end

    local started = os.clock()
    local due, span = started + scanTime, scanTime
    local paused, busy, activeHop = Settings.AutoExec == false, false, nil
    if paused then pauseBtn.Text = "Tiếp tục" end
    local confirmedAt, sendAfter = nil, 0
    local sentHere, sendAttempts, hopFailures, visited = false, 0, 0, 0
    local lastAction, message, hopNote = 0, "", ""
    local stableAfter, trackingFrames = 0, false
    local windowStart, frames, smoothWindows = nil, 0, 0
    local lastAttemptAt = started
    local function nextHopAt()
        -- Tăng tốc chỉ khi hình ảnh ổn định. Vẫn tôn trọng mọi thời hạn chờ lỗi và giới hạn mạng.
        local interval = smoothWindows >= 2 and gap or slowGap
        return math.max(lastAction,stableAfter,lastAttemptAt+interval)
    end
    local function onFrame()
        if transfer or not running then return end
        local now = os.clock()
        if not lastFrame or now-lastFrame >= 2 then
            smoothWindows = 0
            if lastFrame then
                stableAfter = now+30
                pace.fps = 0
            end
            windowStart, frames = now, 0
        else
            frames = frames+1
            local elapsed = now-windowStart
            if elapsed >= 2 then
                -- Loại sai số số thực khi tốc độ đúng ngưỡng 12 hoặc 20 FPS.
                local rate = math.floor(100*frames/elapsed+0.5)/100
                pace.fps = math.floor(rate+0.5)
                smoothWindows = rate >= 20 and math.min(2,smoothWindows+1) or 0
                if rate < 12 then stableAfter = now+30 end
                windowStart, frames = now, 0
            end
        end
        lastFrame = now
    end
    local transferTarget, transferSince
    local function setTransfer(on)
        transfer = on
        transferTarget = on and activeHop and activeHop.id or nil
        transferSince = on and os.clock() or nil
        if suspendGraphics then pcall(suspendGraphics,on) end
    end
    local recoveryAllowed, recoveryLookups = false, 0
    local function canLeave(now, rescue)
        if transfer or not alive() or not game:IsLoaded() then return false end
        if now<stableAfter or (trackingFrames and (not lastFrame or now-lastFrame>=2)) then return false end
        if rescue then
            return recoveryAllowed and not paused and not blockReason and trackingFrames and pace.fps
                and pace.fps >= 12 and pendingSince and now-pendingSince >= recoveryDelay
                and loadReason(me) ~= nil
        end
        return not pendingSince and not loadReason(me)
    end
    local function after(seconds, note)
        span, due, message = seconds, os.clock() + seconds, note
    end
    reportStage("S06","Đang đọc lịch sử server…")
    if not blockReason then
        loadCache()
        recoveryAllowed = Settings.AutoExec ~= false and recoveryDelay > 0
            and pace.fromScout == true and not pace.recovery
        mark(job)
        -- Cache dùng giây Unix nguyên. Cộng 1s cho biên làm tròn giữa hai phiên.
        local now = os.time()
        if pace.lastHop > 0 then lastAttemptAt = os.clock() - math.max(0,now-pace.lastHop-1) end
        lastAction = os.clock()+math.max(0,pace.restUntil-now)
        if lastAction > due then message = "Nghỉ giữa lượt dò" end
        for _ in pairs(memory.seen) do visited = visited + 1 end
        sentHere = memory.sent[job] ~= nil and os.time()-memory.sent[job] <= 180
        if sentHere then after(scanTime, "Đã báo server này") end
    else
        expand(true)
    end
    local function controlsAvailable()
        return alive() and not blockReason and not busy and not activeHop and not transfer
    end
    pauseBtn.Activated:Connect(function()
        if not controlsAvailable() then return end
        paused = not paused
        confirmedAt = nil
        pauseBtn.Text = paused and "Tiếp tục" or "Tạm dừng"
        if not paused then after(math.max(5, due-os.clock()),message) end
    end)
    nextBtn.Activated:Connect(function()
        local now = os.clock()
        if not controlsAvailable() or paused or now < nextHopAt() or not canLeave(now) then return end
        due = now
    end)
    reportStage("S07","Đang kết nối sự kiện…")
    local connections = {}
    local function connect(readSignal, callback)
        local ok, connection = pcall(function() return readSignal():Connect(callback) end)
        if ok and connection then
            table.insert(connections,connection)
            return true
        end
        return false
    end
    local releaseGraphics
    cleanup = function()
        if not running then return end
        running = false
        for _, connection in ipairs(connections) do pcall(function() connection:Disconnect() end) end
        stopWorker(currentWorker)
        if releaseGraphics then pcall(releaseGraphics,transfer or game.JobId:lower()~=job) end
        if resize then pcall(function() resize:Cancel() end) end
    end
    connect(function() return Teleport.TeleportInitFailed end, function(player,result,_,place,options)
        local attempt = activeHop
        if player ~= me or (place and place ~= 0 and place ~= PLACE) then return end
        local expected = attempt and attempt.id or transferTarget
        if options and expected then
            local ok, target = pcall(function() return options.ServerInstanceId end)
            if ok and type(target) == "string" and target ~= "" and target:lower() ~= expected then return end
        end
        if not attempt then
            if transfer then
                setTransfer(false)
                lastAction=math.max(lastAction,os.clock()+gap)
                after(gap,"Chuyển thất bại")
                saveCache("failed")
            end
            return
        end
        attempt.failure = typeof(result) == "EnumItem" and result.Name or "Failure"
    end)
    connect(function() return me.OnTeleport end, function(state,place)
        local attempt = activeHop
        if place and place ~= 0 and place ~= PLACE then return end
        if state == Enum.TeleportState.Failed then
            if attempt then attempt.failure = attempt.failure or "Failure"
            elseif transfer then
                setTransfer(false)
                lastAction=math.max(lastAction,os.clock()+gap)
                after(gap,"Chuyển thất bại")
                saveCache("failed")
            end
            return
        end
        if attempt and attempt.failure then return end
        local loading = state == Enum.TeleportState.InProgress
        -- Trạng thái "hop" đã lưu trước khi gửi lệnh. Không ghi đĩa lúc Roblox đang tải.
        if not transfer then setTransfer(true) end
        message = loading and "Đang vào server" or "Roblox đang kết nối"
        -- Một tín hiệu có thể đến trễ sau khi lệnh đã hết thời gian chờ.
        if not attempt then return end
        attempt.started = true
        attempt.deadline = math.min(attempt.limit,math.max(attempt.deadline,os.clock()+(loading and 55 or 35)))
    end)
    connect(function() return gui.Destroying end,cleanup)
    if thirdSea[PLACE] and workspace then
        trackingFrames = connect(function() return game:GetService("RunService").PreRender end,onFrame)
    end
    local graphicsStarted = false
    local function startGraphics()
        if graphicsStarted then
            if suspendGraphics then pcall(suspendGraphics,false) end
            return
        end
        graphicsStarted = true
        if not thirdSea[PLACE] or not workspace then
            graphicsBtn.Text = "Giảm đồ họa khi vào Sea 3"
            return
        end
        local ok, release, suspend = pcall(function()
            return lowGraphics(workspace,Light,game:GetService("RunService").Heartbeat,graphicsBtn)
        end)
        if ok then releaseGraphics,suspendGraphics = release,suspend else graphicsBtn.Text = "Đồ họa gốc · Chưa thể giảm" end
    end
    if not pendingSince then startGraphics() else graphicsBtn.Text = "Chờ Blox Fruits tải xong" end

    local function report(s)
        if loadReason(me) or transfer or not alive() then return end
        local body = Http:JSONEncode(payload(s,DateTime.now():ToIsoDate()))
        local code, result = requestOnce({
            Url=webhook,Method="POST",Headers={["Content-Type"]="application/json"},Body=body,
        })
        if not alive() or transfer then return end
        if (code == 200 and result and result.id) or code == 204 then
            memory.sent[job] = os.time()
            sentHere = true
            saveCache()
            after(holdTime, "Đã gửi Discord")
        elseif code >= 400 and code < 500 and code ~= 429 and code ~= 408 then
            blockReason = "Webhook · HTTP "..code
            expand(true)
        else
            sendAttempts = sendAttempts + 1
            local seconds = retryDelay(result, code == 429 and 30 or math.min(60, 6 * 2^math.min(4,sendAttempts-1)))
            local why = code == 0 and "Lỗi mạng" or "Webhook · "..code
            sendAfter = os.clock()+seconds
            if sendAttempts>=3 then
                pcall(warn,VERSION.." · Không xác nhận được webhook sau 3 lần gửi tại server này")
                after(seconds,"Chưa gửi được Discord")
                return
            end
            after(seconds, why)
        end
    end
    local preferTeleport = false
    local function retryHop(attempt, reason)
        rejected[attempt.id] = os.time()+120
        hopFailures = hopFailures + 1
        local delay = math.max(5, math.ceil(lastAction-os.clock()), math.min(90,6*2^math.min(4,hopFailures-1)))
        local display = {
            NoSignal="Chưa có phản hồi", Timeout="Kết nối quá lâu", Failure="Chuyển thất bại",
            GameFull="Server đã đầy", GameEnded="Server đã đóng", GameNotFound="Mất server",
            Flooded="Roblox giới hạn", IsTeleporting="Đang chuyển", Unauthorized="Không có quyền",
            CallError="Lỗi gọi chuyển", Declined="Server từ chối",
        }
        if reason == "Flooded" or reason == "Unauthorized" then delay = math.max(60,delay) end
        if reason == "IsTeleporting" then delay = math.max(30,delay) end
        if hopFailures%5==0 then delay = math.max(restSeconds,delay) end
        if reason == "NoSignal" or reason == "CallError" then
            preferTeleport = attempt.method == "Browser"
        end
        hopNote = string.format("%s · %s · lần %d",attempt.method,reason,hopFailures)
        warn(string.format(VERSION.." | %s | place=%s | đích=%s | thử lại sau %ds",
            hopNote,placeText,attempt.id:sub(1,8),delay))
        lastAction = os.clock()+delay
        pace.restUntil = os.time()+delay
        saveCache("failed")
        after(delay,display[reason] or "Thử lại")
    end
    local function hop(rescue)
        if rescue then
            if not canLeave(os.clock(),true) then return end
            recoveryLookups = recoveryLookups+1
        end
        local id, why, retry, used, size, pageKey = findTarget()
        if not alive() or transfer then return end
        if rescue and not canLeave(os.clock(),true) then return end
        if not id then
            lastAction = os.clock()+retry
            after(retry,why)
            return
        end
        if os.clock() < nextHopAt() or not canLeave(os.clock(),rescue) then after(3,"Chờ game ổn định") return end
        -- Khi đang tải không đọc đồng hồ, pha trăng hoặc gọi RemoteFunction của game.
        local s
        if not rescue then
            s = snapshot()
            if watchDusk(s,os.clock()) then return end
            if s.full and s.populationReady and not sentHere and sendAttempts<3 then after(4,"Xác minh lại") return end
        end
        -- Dùng cách chọn server của v16 (fn26) khi có. Chỉ một đích và một lệnh mỗi lượt.
        local browser = not rescue and Storage:FindFirstChild("__ServerBrowser")
        local useBrowser = not preferTeleport and browser and browser:IsA("RemoteFunction")
        local attempt = {id=id,method=useBrowser and "Browser" or "Teleport",
            deadline=os.clock()+hopTimeout,limit=os.clock()+75,started=false}
        activeHop = attempt
        pace.lastHop = os.time()
        pace.destination, pace.source = id, pageKey
        pace.recovery = rescue == true
        if s then recordEvening(s,pace.lastHop) end
        saveCache("hop")
        if os.clock() < nextHopAt() or not canLeave(os.clock(),rescue) then
            activeHop = nil
            if not transfer then saveCache("cancelled") end
            return
        end
        if rescue then recoveryAllowed=false end
        lastAttemptAt = os.clock()
        lastAction = lastAttemptAt+gap
        message = "Chờ chuyển server"
        hopNote = string.format("Đích %d/%d · %s · %s",used,size,attempt.method,id:sub(1,8))
        -- pcall thành công chỉ cho biết lệnh đã được gọi. Xác nhận qua sự kiện của Roblox.
        local worker = task.spawn(function()
            local ok, result = pcall(function()
                if useBrowser then return browser:InvokeServer("teleport",id) end
                return Teleport:TeleportToPlaceInstance(PLACE,id,me)
            end)
            if activeHop ~= attempt or attempt.started or attempt.failure or not alive() then return end
            if not ok then attempt.failure = "CallError"
            elseif result == false then attempt.failure = "Declined" end
        end)
        currentWorker = worker
        while alive() and not attempt.failure and os.clock() < attempt.deadline do task.wait(0.2) end
        if attempt.failure == "Failure" and alive() then
            -- TeleportInitFailed có thể mang mã chi tiết ngay sau OnTeleport.Failed.
            task.wait(0.3)
        end
        activeHop = nil
        stopWorker(worker)
        if not alive() or game.JobId:lower() ~= job then return end
        if attempt.started and not attempt.failure then
            -- Roblox đã xác nhận chuyển. Hết giờ chờ không đồng nghĩa đã hủy.
            -- Giữ khóa cho tới khi có lỗi xác nhận hoặc phiên này kết thúc.
            message = "Chờ Roblox hoàn tất"
            hopNote = "Đã chuyển lệnh · Không gửi chồng"
            pcall(warn, VERSION.." · Chưa có kết quả chuyển server")
            return
        end
        setTransfer(false)
        local reason = attempt.failure or (attempt.started and "Timeout" or "NoSignal")
        retryHop(attempt,reason)
    end
    local function launch(text, action)
        busy, message = true, text
        task.spawn(function()
            local ok = pcall(action)
            busy = false
            if alive() and not ok then
                activeHop = nil
                stopWorker(currentWorker)
                hopNote = "Lỗi ở bước "..text
                warn(VERSION.." | "..hopNote)
                lastAction = math.max(lastAction,os.clock()+15)
                sendAfter = lastAction
                after(15,"Thử lại")
            end
        end)
    end
    -- BEGIN LEICA SIGHTINGS
    -- Only positive observations from the loaded world. A missing model proves nothing.
    local sightings = {nextScan=0, retryAt=0, attempts=0, seen={}, sent={}, text=""}
    local function visibleEvents(world)
        local rows = {}
        local map = world:FindFirstChild("Map")
        local island = map and map:FindFirstChild("MysticIsland")
        if Settings.ReportMirage and island and island:IsA("Model") and island:FindFirstChildWhichIsA("BasePart",true) then
            rows["Mirage Island"] = island
        end
        local enemies = Settings.ReportBoss and world:FindFirstChild("Enemies")
        if enemies then
            for _,name in ipairs({"Dough King","rip_indra True Form","Cake Prince"}) do
                local model = enemies:FindFirstChild(name)
                local humanoid = model and model:FindFirstChildOfClass("Humanoid")
                if humanoid and humanoid.Health>0 and model:FindFirstChild("HumanoidRootPart") then
                    rows[name] = model
                end
            end
        end
        return rows
    end
    local function eventPayload(s, stamp, names)
        local data = {allowed_mentions={parse={}}, embeds={}}
        for _,name in ipairs(names) do
            local mirage = name=="Mirage Island"
            local fields = {
                {name=mirage and "Mirage Spawn" or "Boss Spawn",value="✅",inline=true},
                {name="Server Time",value=s.clock,inline=true},
                {name="Players In Server",value=string.format("%d/%d",s.used,s.size),inline=true},
                {name="Place ID",value=placeText},
                {name="Job ID",value=job},
            }
            if not mirage then table.insert(fields,2,{name="Boss Name",value=name,inline=true}) end
            table.insert(data.embeds,{title=mirage and "Mirage Island" or "Boss",color=mirage and 4906677 or 13937752,
                fields=fields, timestamp=stamp, footer={text="Leica  /  Scout 2.2"}})
        end
        return data
    end
    local function collectEvents(world, now)
        local present, pending = visibleEvents(world), {}
        local names = {}
        for name,model in pairs(present) do
            table.insert(names,name)
            local last = sightings.seen[name]
            if not last or last.model~=model then
                sightings.seen[name]={model=model,first=now}
            elseif now-last.first>=1 and now-(sightings.sent[name] or -math.huge)>=120 then
                table.insert(pending,name)
            end
        end
        for name in pairs(sightings.seen) do
            if not present[name] then sightings.seen[name]=nil end
        end
        table.sort(pending)
        table.sort(names)
        sightings.text = table.concat(names," · ")
        return pending
    end
    -- END LEICA SIGHTINGS
    local function scanEvents(s,now)
        if now<sightings.nextScan or now<sightings.retryAt or not s.populationReady then return false end
        sightings.nextScan=now+1
        local ok,names=pcall(collectEvents,workspace,now)
        if not ok then sightings.text="Chưa đọc được cảnh" return false end
        if #names==0 then return false end
        local stamp=DateTime.now():ToIsoDate()
        launch("Gửi "..names[1],function()
            if paused or transfer or not alive() or loadReason(me) then return end
            local body=Http:JSONEncode(eventPayload(s,stamp,names))
            local code,result=requestOnce({Url=webhook,Method="POST",Headers={["Content-Type"]="application/json"},Body=body})
            if transfer or not alive() then return end
            if code==204 or (code==200 and result and result.id) then
                for _,name in ipairs(names) do sightings.sent[name]=now end
                sightings.attempts=0
                sightings.retryAt=os.clock()+3
                message="Đã gửi "..names[1]
            else
                sightings.attempts+=1
                local delay=retryDelay(result,code==429 and 30 or 6*2^math.min(sightings.attempts-1,4))
                sightings.retryAt=os.clock()+delay
                if code==429 then sendAfter=math.max(sendAfter,sightings.retryAt) end
                message="Báo cáo · HTTP "..tostring(code)
            end
        end)
        return true
    end
    local function step(s, now)
        -- Danh sách công khai chưa tính Scout. Khi đã vào, gửi đúng số người đo được,
        -- kể cả khi Scout vừa chiếm chỗ cuối. Main tự kiểm tra số chỗ cho cả nhóm.
        if s.full and not s.confirmNight and s.populationReady and sendAttempts<3 then
            confirmedAt = confirmedAt or now
        else
            confirmedAt = nil
        end
        if paused or busy or blockReason or transfer then return end
        if confirmedAt and not sentHere then
            if now >= math.max(confirmedAt+2, started+6, sendAfter) then
                launch("Đang gửi Discord", function() report(s) end)
                sightings.retryAt=math.max(sightings.retryAt,now+3)
                return
            end
            scanEvents(s,now)
            return
        end
        if scanEvents(s,now) then return end
        if now >= due and now >= nextHopAt() then
            if watchDusk(s,now) then return end
            if not canLeave(now) then after(3,"Chờ game ổn định") return end
            launch("Tìm server "..targetText,hop)
        end
    end
    local function draw(s, now)
        local readyAt = nextHopAt()
        local remaining = math.max(0,math.ceil(math.max(due,readyAt)-now))
        local c = s.full == nil and amber or s.full and mint or violet
        local heading = s.full and not s.confirmNight and "Full Moon" or (s.day and "Ban ngày" or "Ban đêm").." · "..s.clock
        local sub = message ~= "" and message or s.clock .. "  ·  "..s.used.."/"..s.size
        local note = "Scout 2.2  ·  "..s.note.."  ·  Tìm "..targetText
        if s.frozen then
            heading, note = "Giờ đứng · "..s.clock, "Kiểm tra script chỉnh giờ hoặc Fullbright"
        elseif s.day and s.dusk and s.dusk <= 900 then
            note = string.format("%s  ·  Còn khoảng %02d:%02d tới tối",s.note,math.floor(s.dusk/60),s.dusk%60)
        end
        if s.endsAt then
            local left = math.max(0,s.endsAt-os.time())
            note = string.format("Dự kiến còn %02d:%02d · 05:00 giờ game",math.floor(left/60),left%60)
        end
        if blockReason then
            c, sub, note = red, blockReason, "Scout 2.2 · "..blockReason
            if not webhook and blockReason == "Chưa điền WebhookUrl" then note = "Điền URL webhook của #api ở đầu file" end
        elseif transfer and not activeHop then
            c, sub, note = amber, message, hopNote
        elseif paused then
            c, sub = amber, "Đã tạm dừng"
        elseif busy then
            sub = message
            if activeHop then
                sub = sub .. " · "..math.max(0,math.ceil(activeHop.deadline-now)).."s"
                note = hopNote
            end
        elseif confirmedAt and not sentHere and now >= sendAfter then
            sub = "Đang xác nhận pha trăng…"
        elseif now < stableAfter then
            c, sub = amber, "Máy chậm · nghỉ "..remaining.."s"
            note = "Chờ hình ảnh ổn định  ·  "..tostring(pace.fps or 0).." FPS"
        elseif s.confirmNight then
            sub = "Vừa tối · đang kiểm tra trăng"
        elseif s.frozen and syncDeadline and now < syncDeadline then
            sub = "Chờ đồng bộ · "..math.ceil(syncDeadline-now).."s"
        elseif s.day and s.dusk and duskDeadline and now < duskDeadline then
            sub = "Chờ trời tối · ~"..s.dusk.."s"
        elseif message == "" and not s.full and trackingFrames and smoothWindows < 2 and now-started < 4.5 then
            sub = "Đang đo FPS…"
        else
            if message == "" and not s.full then
                sub = smoothWindows >= 2 and "Dò nhanh" or "Dò thường"
                if pace.fps then sub = sub.." · "..pace.fps.." FPS" end
            end
            if s.full and not s.populationReady and not sentHere then sub = "Đợi số người" end
            sub = sub .. "  ·  "..remaining.."s"
            if confirmedAt and not sentHere then note = "Chờ gửi lại Discord"
            elseif hopNote ~= "" then note = hopNote end
        end
        if sightings.text~="" and not blockReason and not transfer and not paused then note=sightings.text end
        title.Text, status.Text, detail.Text = heading, sub, note
        clockLabel.Text, countLabel.Text, visitedLabel.Text = s.clock, s.used.." / "..s.size, tostring(visited)
        disc.BackgroundColor3, lamp.BackgroundColor3, border.Color, bar.BackgroundColor3 = c,c,c,c
        shade.Visible = s.full ~= true
        local pct = (busy or blockReason or transfer) and 1 or math.clamp(1-remaining/math.max(span,readyAt-(due-span),1),0,1)
        bar.Size = UDim2.fromScale(pct,1)
        pauseBtn.TextColor3 = controlsAvailable() and white or muted
        nextBtn.BackgroundColor3 = controlsAvailable() and not paused and now >= readyAt and not s.confirmNight
            and not (s.frozen and syncDeadline and now<syncDeadline)
            and not (s.day and duskDeadline and now<duskDeadline) and canLeave(now) and violet or muted
        local view = gui.AbsoluteSize
        if view and view.X > 0 and view.Y > 0 then
            scale.Scale = math.clamp(math.min((view.X-16)/352,(view.Y-topOffset-8)/258),0.5,1)
        end
    end
    local introUntil = os.clock()+2
    banner.Text = VERSION.."\n"..(blockReason or "Đã chạy · Chạm thanh trăng ở trên")
    local readySince
    local function waitingForGame(now)
        local reason = loadReason(me)
        if not reason and not pendingSince then return false end
        if not pendingSince then
            -- Cờ có thể xuất hiện trễ sau lần đo đầu. Không đổi server vì respawn về sau.
            if now-started > 15 then recoveryAllowed = false end
            pendingSince = now
            confirmedAt = nil
            if suspendGraphics then pcall(suspendGraphics,true) end
        end
        if reason then
            readySince = nil
        else
            readySince = readySince or now
            if not busy and now-readySince >= math.clamp(tonumber(Settings.StartDelay) or 2,0,30) then
                pendingSince, readySince, recoveryAllowed = nil, nil, false
                started, confirmedAt = now,nil
                after(scanTime,"")
                startGraphics()
                notify("Blox Fruits đã tải · Tiếp tục dò")
                return false
            end
        end
        stage = "S02"
        banner.Visible = false
        local elapsed = math.floor(now-pendingSince)
        title.Text = "S02 · Tải Blox Fruits · "..elapsed.."s"
        detail.Text = reason or "Đang xác nhận game đã sẵn sàng"
        nextBtn.BackgroundColor3 = muted
        lamp.BackgroundColor3 = amber
        if blockReason then status.Text = blockReason
        elseif paused then status.Text = "Đã tạm dừng"
        elseif busy then status.Text = message
        elseif not reason then status.Text = "Chờ ổn định…"
        elseif not recoveryAllowed or recoveryLookups>=3 then
            status.Text = elapsed >= 120 and "Tải quá lâu · thử vào lại" or detail.Text
        else
            local retryAt = math.max(pendingSince+recoveryDelay,nextHopAt())
            if now<retryAt then
                status.Text = "Thử đổi sau "..math.ceil(retryAt-now).."s"
            elseif canLeave(now,true) then
                launch("Tìm server dự phòng",function() hop(true) end)
            else
                status.Text = "Chờ Roblox ổn định"
            end
        end
        return true
    end
    while alive() do
        if transfer then
            -- DataModel cũ có thể bị dỡ từng phần. Chỉ cập nhật dòng trạng thái.
            local elapsed = math.floor(os.clock()-transferSince)
            stage = "S11"
            banner.Visible = false
            title.Text = "S11 · Chuyển server · "..elapsed.."s"
            status.Text = elapsed >= 75 and "Roblox chưa phản hồi" or message
            detail.Text = elapsed >= 75 and "Chưa có báo lỗi · Không gửi lệnh chồng" or hopNote
            task.wait(1)
        elseif waitingForGame(os.clock()) then
            task.wait(0.5)
        else
            stage = "S08"
            local now, s = os.clock(), snapshot()
            stage = "S09"
            draw(s,now)
            banner.Visible = now < introUntil
            stage = "S10"
            step(s,now)
            task.wait(paused and 1 or 0.5)
        end
    end
    cleanup()
    if gui.Parent then gui:Destroy() end

end

-- Hai lần gọi trùng trong cùng phiên chỉ khởi động một Scout.
local registry = _G
if type(getgenv) == "function" then
    local ok, value = pcall(getgenv)
    if ok and type(value) == "table" then registry = value end
end
local ticket = {session=game}
local leader = true
pcall(function()
    local existing = registry.LeicaScoutSession
    if type(existing) == "table" and existing.session == game and existing.live and existing.live() then
        leader = false
        return
    end
    ticket.live = function() return not gui or gui.Parent ~= nil end
    registry.LeicaScoutSession = ticket
end)
if not leader then return end
local function launchScout()
    local ok, err = pcall(run)
    if cleanup then pcall(cleanup) end
    pcall(function()
        if registry.LeicaScoutSession == ticket then registry.LeicaScoutSession = nil end
    end)
    if ok and not err then return end
    -- Không in lỗi thô. Một số thư viện HTTP chèn cả địa chỉ riêng vào lỗi.
    local reason = err
    if not ok then
        local line = tostring(err):match(":(%d+):")
        reason = "Lỗi khởi động hoặc cập nhật"
        if line then reason = reason.." · dòng "..line end
    end
    pcall(warn,VERSION.." · "..stage.." · "..reason)
    local displayed = pcall(function()
        assert(gui and gui.Parent and banner and banner.Parent)
        reportStage(stage,reason)
        banner.TextColor3 = Color3.fromRGB(255,186,162)
    end)
    if not displayed then notify(stage.." · "..reason) end
end

pcall(print,VERSION.." · S01 · Đang chờ game tải")
-- Không giữ luồng gọi file trong vòng lặp của giao diện.
if task and type(task.spawn) == "function" then
    task.spawn(launchScout)
else
    launchScout()
end
