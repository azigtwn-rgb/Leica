-- KaitunV4 · Luraph 15.2 · Bản phục hồi v16
-- Mã gốc đã bị làm rối. Tên biến và cấu trúc điều khiển được công cụ suy ra.
-- Bản v16 có kiểm tra danh sách tài khoản. Chưa xác minh tương đương với chương trình gốc.
-- Không chạy trực tiếp trên tài khoản thật.

-- (Luraph loader VM 169053_284955823@0,19027, 35 protos: not part of the script, not lifted)
-- VM 169053_284955823@0,134645: root proto #32 (379 protos captured; the script)

-- proto 32
local spilled4 = {}; local spilled3 = {}; local spilled2 = {}; local spilled = {}; local Players = game:GetService("Players")
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local localPlayer = Players.LocalPlayer

while not localPlayer do
	task.wait()
	localPlayer = Players.LocalPlayer
end

-- Chỉ đọc Config do mẫu Helper hoặc NoHelper cung cấp.
local accountRoster
do
    local rawConfig = getgenv().Config

    -- Resolve the account once. Never rewrite the caller's table for a helper.
    local function accountKey(value)
        if type(value) ~= "string" then
            return nil
        end
        local name = value:match("^%s*([%w_]+)%s*$")
        if name and #name <= 20 then
            return name:lower()
        end
        return nil
    end

    local function resolveRoster(input, username)
        if type(input) ~= "table" then
            return nil, "Cần bảng getgenv().Config từ Helper.lua hoặc NoHelper.lua."
        end
        local main = accountKey(rawget(input, "MainAccount"))
        if not main then
            return nil, "MainAccount thiếu hoặc sai định dạng. Hãy nhập username của Main."
        end
        local list = rawget(input, "HelpAccounts")
        if type(list) ~= "table" then
            return nil, "HelpAccounts phải là {} hoặc danh sách 2 username."
        end
        local count = 0
        for index in next, list do
            if index ~= 1 and index ~= 2 then
                return nil, "HelpAccounts chỉ nhận hai vị trí [1] và [2]."
            end
            count += 1
        end

        local ordered, helpers = {}, {}
        for i = 1, 2 do
            local rawName = rawget(list, i)
            if rawName == nil then
                if count ~= 0 then
                    return nil, "Thiếu HelpAccounts[" .. i .. "]. Chọn Solo với {} hoặc nhập đủ 2 Helper."
                end
                break
            end
            local key = accountKey(rawName)
            if not key then
                return nil, "HelpAccounts[" .. i .. "] thiếu hoặc sai định dạng username."
            end
            if main == key then
                return nil, "MainAccount trùng HelpAccounts[" .. i .. "]."
            end
            if helpers[key] then
                return nil, "HelpAccounts[1] và HelpAccounts[2] trùng username."
            end
            ordered[i] = key
            helpers[key] = true
        end

        local current = accountKey(username)
        if not current or (current ~= main and not helpers[current]) then
            return nil, "Tài khoản " .. tostring(username) .. " không có trong cấu hình."
        end
        local role = if current == main then "Main" else "Helper"
        local config = table.clone(input)
        config.MainAccount = main
        config.HelpAccounts = table.freeze(ordered)
        if role == "Helper" then
            config.Races = table.freeze({})
            config["4V4"] = false
            config["6V4"] = false
        elseif type(config.Races) == "table" then
            config.Races = table.freeze(table.clone(config.Races))
        end

        -- A different Main, helper order, or mode must not reuse the old roster's files.
        local rosterKey = if count == 0 then main else main .. "-" .. table.concat(ordered, "-")
        return table.freeze({
            config = table.freeze(config),
            helpers = table.freeze(helpers),
            role = role,
            filePrefix = "Leica/" .. rosterKey .. "-",
        })
    end

    local reason
    accountRoster, reason = resolveRoster(rawConfig, localPlayer.Name)
    if accountRoster then
        local ok, ready = pcall(function()
            if not isfolder("Leica") then
                makefolder("Leica")
            end
            return isfolder("Leica")
        end)
        -- A second process may have created the same directory in between.
        if not ok or not ready then
            ok, ready = pcall(isfolder, "Leica")
            if not ok or not ready then
                reason = "Không mở được thư mục Leica."
            end
        end
    end
    if reason then
        local message = "Leica V4 Stopped: " .. reason
        warn(message)
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "Leica V4", Text = message, Duration = 60,
            })
        end)
        return
    end
end
-- End account validation.

local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

TeleportService.TeleportInitFailed:Connect(function(arg, instance)
	-- proto 88
	if arg ~= Players.LocalPlayer then
		return
	end

	pcall(function()
		-- proto t5348
		game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Leica Hub", Text = "Teleport Failed: " .. tostring(instance.Name), Duration = 4 })
	end)
end)

local instance = {
	Name = "Pirates",
	RequestInterval = 5,
	RejoinGrace = 45,
	ReadyCheckInterval = 0.5,
	NextRequestTime = 0,
	LoadCompleteTime = nil,
}

local commF = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_")

-- F038 resolves these three exits independently on first use. A failed
-- bit operation leaves the site unresolved. Later calls reuse its result.
local readMissing, readAlternate
do
	-- A distinct return at PC 116 persists once selected, even across sites.
	local alternate = false
	readAlternate = function(arg)
		if arg == 154237019 then
			alternate = true
		end
		return alternate
	end

	local resolved = {}
	local literals = { [28] = "Health", [30] = "Vector3", [31] = false }
	readMissing = function(site, arg)
		local exit = resolved[site]
		if exit == nil then
			local high = bit32.rshift(arg, 14)
			local folded = bit32.bxor(arg, high, bit32.rshift(arg, 28))
			local selector = bit32.extract(folded, 21, 7)
			local operand = bit32.band(folded, 127)
			local mode, index
			if site == 51 then
				mode = bit32.bxor(75, selector)
				index = bit32.bxor(192, operand)
			else
				mode = bit32.bxor(104, selector)
				index = bit32.bxor(16, operand)
			end
			exit = { mode, index }
			resolved[site] = exit
		end
		-- Only return forms seen at these sites are modeled. Never run a
		-- dynamically selected instruction for an unexpected argument.
		if exit[1] == 110 then
			return literals[exit[2]]
		elseif exit[1] == 77 then
			if exit[2] == 207 then
				return false
			end
			return
		elseif exit[1] == 104 then
			error("attempt to call a nil value", 0)
		elseif exit[1] == 75 then
			error("attempt to concatenate string with nil", 0)
		end
		return false
	end
end

local function fn(arg)
	-- proto 34
	if localPlayer:GetAttribute("LoadComplete") ~= true then
		return false
	end

	if localPlayer.Team then
		if readAlternate(arg) then return "workspace" end
		local character = localPlayer.Character
		local characters = workspace:FindFirstChild("Characters")
		if character then
			if characters then
				if character:IsDescendantOf(characters) then
					local humanoid = character:FindFirstChildOfClass("Humanoid")

					if humanoid then
						if not (humanoid.Health <= 0) then
							if character:FindFirstChild("HumanoidRootPart") then
								local data = localPlayer:FindFirstChild("Data")

								if data then
									if data:FindFirstChild("Level") then
										local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
										local flag = playerGui ~= nil
										if flag then
											return playerGui:FindFirstChild("Main") ~= nil
										end
										return flag
									end

									return false
								end

								return false
							end

							return false
						end

						return false
					end

					return readMissing(51, arg)
				end

				return readMissing(108, arg)
			end

			return readMissing(44, arg)
		end

		return false
	end

	return false
end

local function fn2(arg)
	-- proto t3429
	local function fn3()
		-- proto t5360
		local v = table.pack(TeleportService:GetLocalPlayerTeleportData())
		return table.unpack(v, 1, v.n)
	end

	local _state = bit32.bxor(116530477, bit32.bxor(arg, 44202206))
	local ok, result = pcall(fn3)

	if ok then
		if type(result) ~= "table" then
			return 461853827, nil
		end
		local autoJoinTeam = result.AutoJoinTeam

		if autoJoinTeam ~= "Pirates" then
			if autoJoinTeam ~= "Marines" then
				return 461853827, nil
			end
			return 461853827, autoJoinTeam
		end

		return 461853827, autoJoinTeam
	end

	return 461853827, nil
end

local function fn3(arg)
	-- proto t3687
	local nextRequestTime = instance.NextRequestTime

	if not (os.clock() < nextRequestTime) then
		if localPlayer.Team then
			return
		end

		if localPlayer:GetAttribute("LoadComplete") ~= true then
			return
		end
		instance.LoadCompleteTime = instance.LoadCompleteTime or os.clock()
		local _sum, name = arg + 477085814, instance.Name
		local v, v2 = fn2(69667036)
		local _state = bit32.bxor(arg, 334732439)
		local name2
		if v2 then
			local loadCompleteTime = instance.LoadCompleteTime
			if os.clock() - loadCompleteTime < instance.RejoinGrace then
				return
			end
			name2 = v2
		else
			name2 = name
		end

		local requestInterval = instance.RequestInterval
		instance.NextRequestTime = os.clock() + requestInterval

		local function fn4()
			-- proto t5372
			pcall(commF.InvokeServer, commF, "SetTeam2", name2)
		end

		task.spawn(fn4)
		return
	end
end

while not fn(13800645) do
	spilled4.n = bit32.bxor(416336174, 373367762)
	fn3(spilled4.n)
	task.wait(instance.ReadyCheckInterval)
end

spilled4.n__2 = 416336174 + 1770663909
spilled4.n2 = spilled4.n__2 % 4294967296 - spilled4.n__2 % 4294967296 % 1 + 3938449885

local tbl = {
	TriedPath = "Leica/MirageTried.json",
	TriedSeconds = 600,
	SettleSeconds = 8,
	StepSeconds = 2,
	HopRetrySeconds = 15,
	TrialReadyCode = 4,
	TopMeshId = "rbxassetid://6745037796",
	GearMeshId = "rbxassetid://10153114969",
	LookHeight = 212,
	IslandHeight = 300,
	ArriveStuds = 10,
	GearPickupSeconds = 1,
	GearConfirmInterval = 0.5,
	GearRetrySeconds = 3,
	GearDoorSeconds = 30,
	BossArriveStuds = 60,
	DropCheckSeconds = 5,
	GreatTreePosition = Vector3.new(3033, 2281, -7325),
	SecondSeaPlaceIds = { [4442272183] = true, [79091703265657] = true },
	ThirdSeaPlaceIds = { [7449423635] = true, [100117331123089] = true },
	V3DoneCode = -2,
	SeaTravelSeconds = 15,
	TierCosts = { { Beli = 500000, Level = 0 }, { Beli = 2000000, Level = 1000 } },
	RequiredItems = {
		{
			Name = "Valkyrie Helm",
			Type = "Accessory",
			Boss = "rip_indra True Form",
			FeedName = "rip_indra",
		},
		{ Name = "Mirror Fractal", Type = "Material", Boss = "Dough King", FeedName = "Dough King" },
	},
	DawnHour = 5,
	NoonHour = 12,
	DarkStartHour = 18,
	DarkEndHour = 5,
	RestHealth = 0.3,
	BackHealth = 0.5,
	RestHeight = 800,
	MarkerRate = 20,
	MarkerLifetime = NumberRange.new(0.5, 1),
	MarkerNames = {
		Human = "Last Resort",
		Fishman = "Water Body",
		Skypiea = "Heavenly Blood",
		Mink = "Agility",
		Ghoul = "Heightened Senses",
		Cyborg = "Energy Core",
	},
	FeedUrl = "https://desktop-njspp88.tailc45a61.ts.net/v1/servers",
	FeedKey = "<REDACTED_FEED_KEY>",
	FeedName = "Mirage Island",
}

-- The feed is optional. An absent credential or an explicit denial disables
-- both directions for this session. Never include the token in diagnostics.
do
	local key = tbl.FeedKey
	if type(key) ~= "string" or not key:find("%S") or key == "<REDACTED_FEED_KEY>" then
		tbl.FeedDisabledReason = "Feed disabled (missing credential)"
		warn(tbl.FeedDisabledReason)
	end
end

tbl.CheckFeedResponse = function(ok, response)
	if not ok or type(response) ~= "table" or tbl.FeedDisabledReason then
		return
	end
	local status = tonumber(response.StatusCode)
	if status == 401 or status == 403 then
		tbl.FeedDisabledReason = "Feed disabled (HTTP " .. tostring(status) .. ")"
		warn(tbl.FeedDisabledReason)
	end
end

local theme = {
	Window = Color3.new(0.062745101749897, 0.062745101749897, 0.086274512112140656),
	Card = Color3.new(0.10196078568696976, 0.10196078568696976, 0.14117647707462311),
	Button = Color3.new(0.22745098173618317, 0.12549020349979401, 0.14117647707462311),
	ButtonActive = Color3.new(0.7450980544090271, 0.17647059261798859, 0.21568627655506134),
	Accent = Color3.new(1, 0.3333333432674408, 0.37254902720451355),
	Label = Color3.new(0.54901963472366333, 0.54901963472366333, 0.62745100259780884),
	Text = Color3.new(0.92156863212585449, 0.92156863212585449, 0.96078431606292725),
	Good = Color3.new(0.43137255311012268, 0.86274510622024536, 0.54901963472366333),
	Warn = Color3.new(0.94117647409439087, 0.78431373834609985, 0.39215686917304993),
	Bad = Color3.new(0.92156863212585449, 0.43137255311012268, 0.43137255311012268),
}

spilled4.n3 = spilled4.n2 % 4294967296 - spilled4.n2 % 4294967296 % 1 + 3928484289
spilled4.n4 = spilled4.n3 % 4294967296 - spilled4.n3 % 4294967296 % 1

local tbl2 = {
	SpamJoin = false,
	Hopping = false,
	TeleportResult = nil,
	ProgressCode = nil,
	Upgrade = "?",
	Stage = "Starting",
	NextHopAt = 0,
	TempleUnlocked = false,
	ReachedMirage = false,
	GearTouchedAt = -math.huge,
	ItemsReady = false,
	SkipMirage = false,
	Resting = false,
	RaceTier = nil,
	HasV4 = false,
	UpgradeCode = nil,
	SeaTravelAt = 0,
	AlchemistState = nil,
	AlchemistCheckedAt = 0,
	WenlocktoadState = nil,
	WenlocktoadCheckedAt = 0,
	KilledBosses = {},
	ChestRetryAt = setmetatable({}, { __mode = "k" }),
}

if gethui then
	spilled2.parent = gethui() or game:GetService("CoreGui")
else
	spilled2.parent = game:GetService("CoreGui")
end

spilled4.leicaV4 = spilled2.parent:FindFirstChild("LeicaV4")

if spilled4.leicaV4 then
	spilled4.leicaV4:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "LeicaV4"
screenGui.ResetOnSpawn = false
screenGui.Parent = spilled2.parent

local function fn4(parent2, num, num2)
	-- proto 35
	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, num)
	uiCorner.Parent = parent2
	return (bit32.bxor(num2, 105181555))
end

local function fn5(parent2, arg, num)
	-- proto 36
	local uiPadding = Instance.new("UIPadding")
	uiPadding.PaddingLeft = UDim.new(0, num)
	if arg ~= 257370178 then
		arg = bit32.bxor(arg, 3209245463)
	end
	uiPadding.PaddingRight = UDim.new(0, num)
	uiPadding.PaddingTop = UDim.new(0, num)
	uiPadding.PaddingBottom = UDim.new(0, num)
	uiPadding.Parent = parent2
end

local function fn6(arg, parent2, num)
	-- proto 37
	local uiListLayout = Instance.new("UIListLayout")
	local padding = UDim.new(0, num)
	if arg ~= 294699327 then
		arg = bit32.bxor(arg, 679363043)
	end
	uiListLayout.Padding = padding
	uiListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	uiListLayout.Parent = parent2
end

local function fn7(parent2, text, num, textColor3, font, textSize)
	-- proto 38
	local textLabel = Instance.new("TextLabel")
	textLabel.BackgroundTransparency = 1
	textLabel.Font = font or Enum.Font.Gotham
	textLabel.TextSize = textSize or 12
	textLabel.TextColor3 = textColor3 or theme.Text
	textLabel.Text = text
	textLabel.Parent = parent2
	return bit32.bxor(num, 335962385), textLabel
end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 360, 0, 0)
frame.AutomaticSize = Enum.AutomaticSize.Y
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 0)
frame.BackgroundColor3 = theme.Window
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = screenGui
fn4(frame, 10, 487465592)
fn5(frame, 257370178, 10)
fn6(bit32.bxor(spilled4.n4, 1188175246), frame, 8)
spilled4.uiStroke = Instance.new("UIStroke")
spilled4.uiStroke.Color = theme.Button
spilled4.uiStroke.Thickness = 1
spilled4.uiStroke.Parent = frame
spilled4.frame2 = Instance.new("Frame")
spilled4.frame2.Size = UDim2.new(1, 0, 0, 22)
spilled4.frame2.BackgroundTransparency = 1
spilled4.frame2.LayoutOrder = 1
spilled4.frame2.Parent = frame
local num, label = fn7(spilled4.frame2, "Leica Hub | Nextgen - Kaitun V4", bit32.bxor(spilled4.n4, 1586801625), theme.Accent, Enum.Font.GothamBold, 13)
label.Size = UDim2.new(1, -30, 1, 0)
label.TextXAlignment = Enum.TextXAlignment.Left
local textButton = Instance.new("TextButton")
textButton.Size = UDim2.new(0, 22, 0, 22)
spilled4.n5 = spilled4.n4 + 1761683584
spilled4.n6 = spilled4.n5 % 4294967296 - spilled4.n5 % 4294967296 % 1
textButton.Position = UDim2.new(1, -22, 0, 0)
textButton.BackgroundColor3 = theme.Button
textButton.BorderSizePixel = 0
textButton.Font = Enum.Font.GothamBold
textButton.TextSize = 14
textButton.TextColor3 = theme.Text
textButton.Text = "–"
textButton.Parent = spilled4.frame2
spilled4.num2 = fn4(textButton, 6, 487465592)
local frame3 = Instance.new("Frame")
frame3.Size = UDim2.new(1, 0, 0, 0)
frame3.AutomaticSize = Enum.AutomaticSize.Y
frame3.BackgroundTransparency = 1
frame3.LayoutOrder = 2
frame3.Parent = frame
fn6(294699327, frame3, 8)
local frame4 = Instance.new("Frame")
frame4.Size = UDim2.new(1, 0, 0, 0)
frame4.AutomaticSize = Enum.AutomaticSize.Y
frame4.BackgroundColor3 = theme.Card
frame4.BorderSizePixel = 0
frame4.LayoutOrder = 1
frame4.Parent = frame3
spilled4.n7 = bit32.bxor(num, 14562305)
fn4(frame4, 8, spilled4.n7)
fn5(frame4, 257370178, 8)
fn6(294699327, frame4, 3)
local tbl3 = {}

-- After a missing label, F045 also rejects subsequent calls in the same VM.
local labelStateInvalid = false
local function fn8(arg, arg2, arg3)
	-- proto 39
	local frame5 = Instance.new("Frame")
	frame5.Size = UDim2.new(1, 0, 0, 16)
	frame5.BackgroundTransparency = 1
	frame5.LayoutOrder = #frame4:GetChildren()
	frame5.Parent = frame4
	local v, label2 = fn7(frame5, arg3, 642723711 - 477673495, theme.Label)
	label2.Size = UDim2.new(0, 60, 1, 0)
	label2.TextXAlignment = Enum.TextXAlignment.Left
	local v2, label3 = fn7(frame5, "...", 2892696569 - 2727646353, theme.Text, Enum.Font.GothamMedium)
	if not arg3 or labelStateInvalid then
		labelStateInvalid = true
		error("attempt to compare number < nil") -- F045 PC 33, VM diagnostic for invalid label state
	end
	label3.Size = UDim2.new(1, -60, 1, 0)
	label3.Position = UDim2.new(0, 60, 0, 0)
	local _state = 642723711 - arg2
	label3.TextXAlignment = Enum.TextXAlignment.Right
	label3.TextTruncate = Enum.TextTruncate.AtEnd
	tbl3[arg] = label3
end

fn8("Stage", 253461235, "Stage")
fn8("Race", 253461235, "Race")
fn8("V4", bit32.bxor(num, 315331722), "V4")
fn8("Upgrade", bit32.bxor(spilled4.n6, 3479144386), "Upgrade")
fn8("Moon", 253461235, "Moon")
fn8("Mirage", 253461235, "Mirage")
fn8("Server", bit32.bxor(num, 315331722), "Server")

local function fn9(arg, text, textColor3)
	-- proto 81
	local label2 = tbl3[arg]
	label2.Text = text
	label2.TextColor3 = textColor3 or theme.Text
end

local function fn10(parent2, text, callback, num3)
	-- proto 40
	local textButton2 = Instance.new("TextButton")
	textButton2.BackgroundColor3 = theme.Button
	textButton2.BorderSizePixel = 0
	textButton2.Font = Enum.Font.GothamMedium
	textButton2.TextSize = 12
	textButton2.TextColor3 = theme.Text
	textButton2.Text = text
	textButton2.AutoButtonColor = true
	textButton2.Parent = parent2
	local mouseButton1Click = textButton2.MouseButton1Click
	local connect = mouseButton1Click.Connect
	local n8 = bit32.bxor(fn4(textButton2, 6, 487465592), 91726867)

	local function fn11()
		-- proto 90
		local spawn = task.spawn

		if n8 == 210505589 then
			n8 = bit32.bxor(n8, 2065335845)
		end

		spawn(callback, textButton2)
	end

	local n9 = bit32.bxor(num3, 140768631)
	n8 = bit32.bxor(n8, n9)
	connect(mouseButton1Click, fn11)
	return textButton2, 128848160
end

spilled4.frame5 = Instance.new("Frame")
spilled4.frame5.Size = UDim2.new(1, 0, 0, 28)
spilled4.frame5.BackgroundTransparency = 1
spilled4.n8 = spilled4.n6 + 2007463568
spilled4.n9 = spilled4.n8 % 4294967296 - spilled4.n8 % 4294967296 % 1
spilled4.frame5.LayoutOrder = 2
spilled4.frame5.Parent = frame3
local textBox = Instance.new("TextBox")
textBox.Size = UDim2.new(1, -64, 1, 0)
textBox.BackgroundColor3 = theme.Card
textBox.BorderSizePixel = 0
textBox.Font = Enum.Font.Code
textBox.TextSize = 11
textBox.TextColor3 = theme.Text
textBox.PlaceholderText = "Paste Job Id"
textBox.PlaceholderColor3 = theme.Label
textBox.Text = ""
textBox.ClearTextOnFocus = false
textBox.TextTruncate = Enum.TextTruncate.AtEnd
textBox.Parent = spilled4.frame5
spilled4.n10 = bit32.bxor(spilled4.n9, 719673785)
fn4(textBox, 6, spilled4.n10)
fn5(textBox, bit32.bxor(num, 310853179), 6)
spilled4.frame6 = Instance.new("Frame")
spilled4.frame6.Size = UDim2.new(1, 0, 0, 0)
spilled4.frame6.AutomaticSize = Enum.AutomaticSize.Y
spilled4.frame6.BackgroundTransparency = 1
spilled4.frame6.LayoutOrder = 3
spilled4.frame6.Parent = frame3
spilled4.uiGridLayout = Instance.new("UIGridLayout")
spilled4.uiGridLayout.CellSize = UDim2.new(0.5, -4, 0, 28)
spilled4.uiGridLayout.CellPadding = UDim2.new(0, 8, 0, 8)
spilled4.uiGridLayout.SortOrder = Enum.SortOrder.LayoutOrder
spilled4.uiGridLayout.Parent = spilled4.frame6

local function fn11(arg)
	-- proto 93
	local function fn12()
		-- proto 94
		game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Leica Hub", Text = arg, Duration = 4 })
	end

	pcall(fn12)
end

local function fn12()
	-- proto 78
	local sky = Lighting:FindFirstChildOfClass("Sky")
	local moonTextureId

	if sky then
		moonTextureId = sky.MoonTextureId or ""
	else
		moonTextureId = ""
	end

	local pos = moonTextureId:find("9709149431")
	if pos then
		return "Full", theme.Good
	end

	if moonTextureId:find("9709149052") then
		return "Full Next Evening", theme.Warn
	end
	return "Not Full", theme.Label
end

spilled4.n11 = spilled4.n9 + 1708460160
spilled4.n12 = spilled4.n11 % 4294967296 - spilled4.n11 % 4294967296 % 1

local function fn13()
	-- proto t2167
	local ok, result = pcall(commF.InvokeServer, commF, "CheckTempleDoor")
	if ok then
		return result == true
	end
	return ok
end

local function fn14(arg, arg2)
	-- proto t3861
	local ok, result = pcall(function()
		-- proto t5385
		local ItemReplicationService = require(ReplicatedStorage:WaitForChild("ItemReplicationService"))
		local v = require(ReplicatedStorage:WaitForChild("Economy"):WaitForChild("ItemId")).getId(arg, arg2):unwrapOr(nil)

		if v then
			for _, item in ipairs(ItemReplicationService:GetItems()) do
				if item.ItemId ~= v then
					continue
				end

				if item.Key ~= "IsOwned" then
					continue
				end

				if item.Value ~= true then
					continue
				end
				return true
			end

			return false
		end

		return false
	end)

	if ok then
		return result == true
	end
	return ok
end

local function fn15()
	-- proto t1034
	for _, requiredItem in ipairs(tbl.RequiredItems) do
		if fn14(requiredItem.Name, requiredItem.Type) then
			continue
		end
		return requiredItem
	end

	return nil
end

local function fn16()
	-- proto 74
	local data = localPlayer:FindFirstChild("Data")

	if data then
		local race = data.FindFirstChild(data, "Race")

		if race then
			if race.FindFirstChild(race, "Evolved") then
				local ok, result = pcall(commF.InvokeServer, commF, "Wenlocktoad", "1")

				if ok then
					if result ~= tbl.V3DoneCode then
						return 2
					end
					return 3
				end

				return nil
			end

			return 1
		end
	end

	return nil
end

local function fn17()
	-- proto 80
	local map = workspace:FindFirstChild("Map")
	if map then
		return (map:FindFirstChild("MysticIsland"))
	end
	return map
end

local function fn18(instance2)
	-- proto t748
	local humanoid = instance2.IsA(instance2, "Model") and instance2.FindFirstChildOfClass(instance2, "Humanoid")
	local flag = humanoid ~= nil

	if flag then
		flag = humanoid.Health > 0
		if flag then
			return instance2:FindFirstChild("HumanoidRootPart") ~= nil
		end
	end

	return flag
end

local function fn19(arg)
	-- proto t174
	local enemies = workspace:FindFirstChild("Enemies")
	local list

	if enemies then
		list = { enemies, ReplicatedStorage }
	else
		list = { ReplicatedStorage }
	end

	for _, instance2 in ipairs(list) do
		for _, child in ipairs(instance2.GetChildren(instance2)) do
			if child.Name ~= arg then
				continue
			end

			if fn18(child) then
				return child
			end
		end
	end

	return nil
end

local function fn20()
	-- proto 79
	return fn17() ~= nil
end

local function fn21(arg)
	-- proto 75
	local v = table.pack(pcall(commF.InvokeServer, commF, arg, "Check"))
	if v[1] then
		return table.pack(select(2, table.unpack(v, 1, v.n)))
	end
	return nil
end

local function fn22(tbl4)
	-- proto 76
	local num3 = tonumber(tbl4[1])
	local n13 = tonumber(tbl4[2]) or 0
	local v = tbl4[3]

	if num3 ~= 0 then
		if num3 ~= 1 then
			if num3 ~= 3 then
				if num3 ~= 2 and num3 ~= 4 and num3 ~= 7 then
					if num3 ~= 5 then
						if num3 ~= 6 then
							if num3 ~= 8 then
								if num3 ~= 9 then
									return "No V4"
								end
								return "Not Supported"
							end

							return "Full Gear - " .. math.max(10 - n13, 0) .. " Left"
						end

						return "Training " .. math.max(n13 - 2, 0) .. "/3"
					end

					return "V4 Complete"
				end

				return "Buy - " .. tostring(v) .. " F"
			end

			return "Needs Training"
		end

		return "Needs Training"
	end

	return "Ready For Trial"
end

local function fn23()
	-- proto 73
	if not tbl2.TempleUnlocked then
		local ok, result = pcall(commF.InvokeServer, commF, "CheckTempleDoor")
		tbl2.TempleUnlocked = ok and result == true
	end

	if tbl2.RaceTier ~= 3 then
		tbl2.RaceTier = fn16() or tbl2.RaceTier
	end

	local RaceV4Progress = fn21("RaceV4Progress")
	local UpgradeRace = fn21("UpgradeRace")
	local tbl4, upgradeCode

	if RaceV4Progress then
		tbl2.ProgressCode = tonumber(RaceV4Progress[1])

		if UpgradeRace then
			tbl4 = tbl2
			upgradeCode = tonumber(UpgradeRace[1])

			if upgradeCode then
				tbl4.UpgradeCode = upgradeCode
			else
				tbl4.UpgradeCode = 0
			end

			tbl2.HasV4 = tonumber(UpgradeRace[1]) ~= nil
			tbl2.Upgrade = fn22(UpgradeRace)
			return
		end
	elseif UpgradeRace then
		tbl4 = tbl2
		upgradeCode = tonumber(UpgradeRace[1])

		if upgradeCode then
			tbl4.UpgradeCode = upgradeCode
		else
			tbl4.UpgradeCode = 0
		end

		tbl2.HasV4 = tonumber(UpgradeRace[1]) ~= nil
		tbl2.Upgrade = fn22(UpgradeRace)
		return
	end

	tbl2.Upgrade = "Check Failed"
end

-- Local Full Moon sightings are for display. Only an explicit report writes a file.
do
	local ttl = 30
	local nextRead = 0
	local function helperNames()
		return accountRoster.config.HelpAccounts
	end

	local function reportPath(name)
		return "Leica/MoonReport_" .. name .. ".json"
	end

	local function validJobId(id)
		return type(id) == "string" and #id == 36
			and id:match("^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$") ~= nil
	end

	local function localMoon()
		local player = spilled3.player
		if type(player) == "table" and type(player.IsFullMoon) == "function" then
			return player.IsFullMoon()
		end
		return nil
	end

	local function share()
		local name = localPlayer.Name:lower()
		if not table.find(helperNames(), name) then
			fn11("Only a configured helper can share a sighting")
			return
		end
		if localMoon() ~= true or not validJobId(game.JobId) then
			fn11("Full Moon has not been confirmed here")
			return
		end
		local ok = pcall(function()
			local data = {observer = name, placeId = game.PlaceId, jobId = game.JobId, observedAt = os.time()}
			writefile(reportPath(name), HttpService:JSONEncode(data))
		end)
		fn11(if ok then "Shared locally for 30 seconds" else "Could not save local sighting")
	end

	fn8("MoonReport", 253461235, "Full Moon")
	local label = tbl3.MoonReport
	label.TextTruncate = Enum.TextTruncate.None
	label.TextWrapped = true
	label.Parent.Size = UDim2.new(1, 0, 0, 46)
	local button = fn10(spilled4.frame6, "Share Full Moon", share, 293750360)
	button.LayoutOrder = 3
	button.Visible = false

	fn8("DiscordMoon", 253461235, "Discord")
	local discordLabel = tbl3.DiscordMoon
	discordLabel.TextWrapped = true
	discordLabel.TextTruncate = Enum.TextTruncate.None
	discordLabel.Parent.Size = UDim2.new(1, 0, 0, 46)
	discordLabel.Parent.Visible = false
	local discordRow
	local function refreshDiscord(readNow)
		if readNow then
			local ok, data = pcall(function()
				return HttpService:JSONDecode(readfile("Leica/DiscordFullMoon.json"))
			end)
			discordRow = if ok and type(data) == "table" and data.version == 1 then data else nil
		end
		discordLabel.Parent.Visible = discordRow ~= nil
		if not discordRow then return end
		local at = discordRow.observedAt
		local age = if type(at) == "number" then os.time() - at else nil
		if discordRow.placeId ~= game.PlaceId then
			fn9("DiscordMoon", "Report is for another place", theme.Label)
		elseif discordRow.state == "fresh" and validJobId(discordRow.jobId)
			and age and age % 1 == 0 and age >= 0 and age <= 180 then
			fn9("DiscordMoon", string.format("Full Moon - %ds ago\n%s", age, discordRow.jobId), theme.Good)
		else
			fn9("DiscordMoon", "Waiting for a report within 3 min", theme.Label)
		end
	end

	tbl.RefreshMoonReports = function()
		refreshDiscord(os.clock() >= nextRead)
		if os.clock() < nextRead then
			return
		end
		nextRead = os.clock() + 2
		local disabled = tbl.FeedDisabledReason ~= nil
		label.Parent.Visible = disabled
		if not disabled then
			button.Visible = false
			return
		end
		local names = helperNames()
		local myName = localPlayer.Name:lower()
		button.Visible = table.find(names, myName) ~= nil
		if localMoon() == true and validJobId(game.JobId) then
			fn9("MoonReport", "This server\n" .. game.JobId, theme.Good)
			return
		end
		local newest, source
		local now = os.time()
		for _, name in ipairs(names) do
			if name == myName then continue end
			local ok, row = pcall(function()
				return HttpService:JSONDecode(readfile(reportPath(name)))
			end)
			if ok and type(row) == "table" and row.observer == name and row.placeId == game.PlaceId
				and validJobId(row.jobId) and row.jobId:lower() ~= game.JobId:lower()
				and type(row.observedAt) == "number" and row.observedAt % 1 == 0
				and row.observedAt <= now and now - row.observedAt < ttl
				and (not newest or newest.observedAt < row.observedAt) then
				newest, source = row, name
			end
		end
		if newest then
			fn9("MoonReport", string.format("%s - %ds ago\n%s", source, now - newest.observedAt, newest.jobId), theme.Good)
		else
			fn9("MoonReport", if #names == 0 then "No Full Moon confirmed here" else "No recent local sighting", theme.Label)
		end
	end
end

local function fn24()
	-- proto 77
	local instance2 = localPlayer:FindFirstChild("Data")
	local v

	if instance2 then
		v = instance2:FindFirstChild("Race")
		instance2 = instance2:FindFirstChild("Level")
	else
		v = instance2
	end

	local character = localPlayer.Character
	local flag = character ~= nil

	if flag then
		flag = character:FindFirstChild("RaceTransformed") ~= nil
	end

	local v2, v3 = fn12()
	local v4 = fn20()
	fn9("Stage", tbl2.Stage, theme.Accent)
	local raceTier, str, str2

	if tbl2.HasV4 then
		raceTier = 4
		str = " V" .. raceTier

		if v then
			str2 = v.Value or "?"
		else
			str2 = "?"
		end
	else
		raceTier = tbl2.RaceTier

		if raceTier then
			str = " V" .. raceTier

			if v then
				str2 = v.Value or "?"
			else
				str2 = "?"
			end
		else
			str = ""

			if v then
				str2 = v.Value or "?"
			else
				str2 = "?"
			end
		end
	end

	local str3

	if instance2 then
		str3 = tostring(instance2.Value)
	else
		str3 = "?"
	end

	fn9("Race", str2 .. str .. " - Lv " .. str3)
	local str4, v5

	if flag then
		str4 = "Unlocked"
		v5 = theme.Good
		v5 = v5 or theme.Bad
	else
		str4 = "Locked"
		v5 = theme.Bad
	end

	fn9("V4", str4, v5)
	fn9("Upgrade", tbl2.Upgrade)
	fn9("Moon", v2 .. " - " .. string.format("%.1f", Lighting.ClockTime), v3)
	tbl.RefreshMoonReports()
	local str5, v6, maxPlayers, jobId

	if v4 then
		str5 = "Spawned"
		v6 = theme.Good or theme.Label
	else
		str5 = "None"
		v6 = theme.Label
		fn9("Mirage", str5, v6)
		maxPlayers = Players.MaxPlayers
		jobId = game.JobId
		fn9("Server", #Players:GetPlayers() .. "/" .. maxPlayers .. " - " .. jobId:sub(1, 8))
		return
	end

	fn9("Mirage", str5, v6)
	maxPlayers = Players.MaxPlayers
	jobId = game.JobId
	fn9("Server", #Players:GetPlayers() .. "/" .. maxPlayers .. " - " .. jobId:sub(1, 8))
end

local function fn25()
	-- proto 92
	local match = textBox.Text:match("%x+%-%x+%-%x+%-%x+%-%x+")
	if match then
		return match
	end
	fn11("Join Failed: Invalid Job Id")
	return match
end

local function fn26(arg)
	-- proto t3558
	local serverBrowser = ReplicatedStorage:FindFirstChild("__ServerBrowser")

	if serverBrowser then
		if serverBrowser:IsA("RemoteFunction") then
			local ok = pcall(serverBrowser.InvokeServer, serverBrowser, "teleport", arg)
			if ok then
				return ok
			end
			fn11("Join Failed: Request Error")
			return ok
		end

		fn11("Join Failed: No Server Browser")
		return false
	end

	fn11("Join Failed: No Server Browser")
	return false
end

local function fn27()
	-- proto t2943
	local ok, tbl4 = pcall(function()
		-- proto t5397
		return HttpService:JSONDecode(readfile(tbl.TriedPath))
	end)

	local tbl5 = {}

	if ok and type(tbl4) == "table" then
		for k, v in pairs(tbl4) do
			if type(v) == "number" then
				local triedSeconds = tbl.TriedSeconds

				if os.time() - v < triedSeconds then
					tbl5[k] = v
				end
			end
		end

		return tbl5
	end

	return tbl5
end

local function fn28(arg)
	-- proto t1779
	local ok, result = pcall(function()
		-- proto t5409
		if not isfolder("Leica") then
			makefolder("Leica")
		end

		writefile(tbl.TriedPath, HttpService:JSONEncode(arg))
	end)

	if ok then
		return
	end
	warn("Mirage Save Failed: " .. tostring(result))
end

local tbl4 = {
	RoomSlots = 2,
	EmptyWaitSeconds = 15,
	RetryWaitSeconds = 2,
	FailWaitSeconds = 6,
	PollSeconds = 0.25,
	FeedAttempts = 5,
	FullErrorCode = "772",
}

local tbl5 = {}
local flag = false

TeleportService.TeleportInitFailed:Connect(function(arg, teleportResult)
	-- proto 89
	if arg ~= localPlayer then
		return
	end
	flag = true
	tbl2.TeleportResult = teleportResult
end)

local function fn30()
	-- proto t1212
	local ok, result = pcall(function()
		-- proto t5421
		local instance2 = game:GetService("CoreGui"):FindFirstChild("RobloxPromptGui")
		instance2 = instance2 and instance2:FindFirstChild("promptOverlay")
		local descendants

		if instance2 then
			descendants = instance2:GetDescendants() or {}
		else
			descendants = {}
		end

		for _, descendant in ipairs(descendants) do
			if descendant:IsA("TextLabel") and descendant.Visible and descendant.Text:find(tbl4.FullErrorCode, 1, true) then
				return true
			end
		end

		return false
	end)

	if ok then
		return result == true
	end
	return ok
end

local function fn31(arg)
	-- proto t582
	local failWaitSeconds = tbl4.FailWaitSeconds
	local n13 = os.clock() + failWaitSeconds

	while true do
		if not (os.clock() < n13) then
			return true
		else
			if flag then
				return false
			end

			if not arg and fn30() then
				break
			end
			task.wait(tbl4.PollSeconds)
		end
	end

	return false
end

local function fn32()
	-- proto t1819
	if tbl2.Hopping then
		return
	end
	tbl2.Hopping = true
	local list = {}
	local flag2 = false

	while screenGui.Parent do
		if #list == 0 then
			local tbl6 = {}
			local list2 = spilled2.fn29() or {}
			if tbl.FeedDisabledReason then
				tbl2.Stage = tbl.FeedDisabledReason
				break
			end

			for _, v in ipairs(list2) do
				if not tbl6[v.JobId] and not tbl5[v.JobId] and v.Players <= Players.MaxPlayers - tbl4.RoomSlots then
					tbl6[v.JobId] = true
					table.insert(list, v)
				end
			end
		end

		if #list == 0 and next(tbl5) ~= nil then
			table.clear(tbl5)
			task.wait(tbl4.RetryWaitSeconds)
			continue
		end

		if #list ~= 0 then
			local v = table.remove(list, math.random(1, #list))
			local v2 = fn30()
			tbl5[v.JobId] = true
			flag = false
			fn11("Hopping To " .. v.Players .. "/" .. Players.MaxPlayers)
			flag2 = false

			if fn26(v.JobId) then
				if fn31(v2) then
					tbl2.Hopping = false
					return
				end
				continue
			end

			continue
		end

		if not flag2 then
			fn11("Hop Failed: No Server Found")
			flag2 = true
		end

		task.wait(tbl4.EmptyWaitSeconds)
	end

	tbl2.Hopping = false
end

local function fn33()
	-- proto 91
	local v = fn25()
	if v then
		fn26(v)
		return
	end
end

spilled4.n13 = bit32.bxor(spilled4.n12, 2353185305)
local join, num3 = fn10(spilled4.frame5, "Join", fn33, spilled4.n13)
join.Size = UDim2.new(0, 56, 1, 0)
join.Position = UDim2.new(1, -56, 0, 0)
join.BackgroundColor3 = theme.ButtonActive

local copyJobId, num4 = fn10(spilled4.frame6, "Copy Job Id", function(label2)
	-- proto 95
	if setclipboard then
		setclipboard(game.JobId)
		label2.Text = "Copied"
		task.wait(1.5)
		label2.Text = "Copy Job Id"
		return
	end

	fn11("Copy Failed: No Clipboard")
end, 293750360)

copyJobId.LayoutOrder = 1

local spamJoin, num5 = fn10(spilled4.frame6, "Spam Join", function(label2)
	-- proto 96
	if tbl2.SpamJoin then
		tbl2.SpamJoin = false
		label2.Text = "Spam Join"
		label2.BackgroundColor3 = theme.Button
		return
	end

	local v = fn25()

	if v then
		tbl2.SpamJoin = true
		label2.Text = "Spamming..."
		label2.BackgroundColor3 = theme.ButtonActive

		while tbl2.SpamJoin do
			if screenGui.Parent then
				fn26(v)
				task.wait(2)
				continue
			end

			break
		end

		return
	end
end, 293750360)

spamJoin.LayoutOrder = 2

local function fn34()
	-- proto 98
	frame.Position = UDim2.new(0.5, 0, 0.5, 0)
end

textButton.MouseButton1Click:Connect(function()
	-- proto 97
	frame3.Visible = not frame3.Visible
	local text

	if frame3.Visible then
		text = "–"
	else
		text = "+"
	end

	textButton.Text = text
	fn34()
end)
;workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fn34)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	-- proto 99
	if not gameProcessed and input.KeyCode == Enum.KeyCode.RightControl then
		frame.Visible = not frame.Visible
		return
	end
end)

spilled2.fn29 = function(arg)
	-- proto t2107
	if tbl.FeedDisabledReason then
		return nil
	end
	local callback = request or http_request
	if type(callback) ~= "function" then
		return nil
	end
	local str = tbl.FeedUrl .. "?placeId=" .. game.PlaceId

	if arg then
		str ..= "&name=" .. HttpService:UrlEncode(arg)
	end

	local ok, result = pcall(callback, { Url = str, Method = "GET", Headers = { Authorization = "Bearer " .. tbl.FeedKey } })
	tbl.CheckFeedResponse(ok, result)
	if not ok or type(result) ~= "table" or result.StatusCode ~= 200 then
		return nil
	end

	local decoded, response = pcall(HttpService.JSONDecode, HttpService, result.Body)
	if not decoded or type(response) ~= "table" or type(response.data) ~= "table" then
		return nil
	end

	local list = {}
	for _, entry in ipairs(response.data) do
		if type(entry) ~= "table" then
			return nil
		end
		local jobId
		if type(entry.jobId) == "string" then
			jobId = entry.jobId:lower()
		end
		local players = tonumber(entry.players)
		if not players or players < 0 or players % 1 ~= 0 then
			return nil
		end
		local hasRoom = players < Players.MaxPlayers
		if jobId and hasRoom and entry.placeId == game.PlaceId and jobId ~= game.JobId:lower() then
			table.insert(list, {
				JobId = jobId,
				Players = players,
				SeenSeconds = tonumber(entry.lastSeenSeconds) or math.huge,
			})
		end
	end

	table.sort(list, function(left, right)
		-- proto t5433
		return left.SeenSeconds < right.SeenSeconds
	end)
	return list
end

local function fn35(arg, arg2, num6)
	-- proto t502
	local str = "Finding " .. arg

	if not num6 then
		num6 = Players.MaxPlayers - (arg2 or 1)
	end

	local list = spilled2.fn29(arg)

	if list then
		local tbl6 = fn27()
		tbl6[game.JobId:lower()] = os.time()
		local n14 = 0

		for _, v in ipairs(list) do
			if not (tbl4.FeedAttempts <= n14) then
				if tbl6[v.JobId] then
					continue
				end

				if not (v.Players <= num6) then
					continue
				end
				n14 += 1
				tbl6[v.JobId] = os.time()
				fn28(tbl6)
				tbl2.Stage = str .. " - Joining"
				fn11("Joining " .. arg .. " Server")
				local v2 = fn30()
				flag = false

				if fn26(v.JobId) then
					if fn31(v2) then
						return
					end
					continue
				end

				continue
			end

			return
		end

		fn28(tbl6)
		tbl2.Stage = str .. " - No Server In Feed"
		return
	end

	tbl2.Stage = tbl.FeedDisabledReason or (str .. " - Feed Error")
end

local motionSeed = 433100370
local motionStateInvalid = false
local function fn36(arg)
	-- proto 41
	local RunService = game:GetService("RunService")
	local Players2 = game:GetService("Players")
	local genv = getgenv()
	local v
	local vector = Vector3.new(1, 0, 1)
	local vector2 = Vector3.new(0, 0, -1)

	-- F079, PC 45-49. A rejected seed also affects later calls.
	if arg + 300929725 == 14533226 or motionStateInvalid then
		motionStateInvalid = true
		error("attempt to index nil with number") -- F079 PC 128, VM diagnostic for invalid motion state
	end
	local tbl6 = {
		Enum.HumanoidStateType.Freefall,
		Enum.HumanoidStateType.FallingDown,
		Enum.HumanoidStateType.Ragdoll,
		Enum.HumanoidStateType.Swimming,
		Enum.HumanoidStateType.Seated,
		Enum.HumanoidStateType.Jumping,
	}

	local tbl7 = { "alignOrientation", "linearVelocity", "attachment" }

	local function fn37(num6)
		-- proto t3360
		local flag2 = type(num6) == "number"

		if flag2 then
			flag2 = num6 == num6
			if flag2 then
				return math.abs(num6) < math.huge
			end
		end

		return flag2
	end

	local function fn38(vector3)
		-- proto t392
		local flag2 = typeof(vector3) == "Vector3"

		if flag2 then
			flag2 = fn37(vector3.X)

			if flag2 then
				flag2 = fn37(vector3.Y)

				if flag2 then
					flag2 = fn37(vector3.Z)
					if flag2 then
						return (fn37(vector3.Magnitude))
					end
				end
			end
		end

		return flag2
	end

	local function fn39(arg2, arg3)
		-- proto t681
		if arg3 ~= nil then
			warn(arg2, arg3)
			return
		end
		warn(arg2)
	end

	local function fn40(text)
		-- proto t1489
		return string.sub(text, 1, #"Move Failed:") == "Move Failed:"
	end

	local function fn41(player)
		-- proto t778
		local text = typeof(player)

		if text ~= "CFrame" then
			if text ~= "Vector3" then
				if text ~= "Instance" then
					return nil, false, "Move Failed: Invalid Target"
				end
				local localPlayer2 = Players2.LocalPlayer
				local v2

				if localPlayer2 then
					v2 = localPlayer2.Character
					if player == localPlayer2 then
						return nil, false, "Move Failed: Self Target"
					end
				else
					v2 = localPlayer2
					if player == localPlayer2 then
						return nil, false, "Move Failed: Self Target"
					end
				end

				if v2 then
					if player == v2 then
						return nil, false, "Move Failed: Self Target"
					end

					if player.IsDescendantOf(player, v2) then
						return nil, false, "Move Failed: Self Target"
					end
				end

				if player.IsA(player, "Player") then
					if player.Parent ~= Players2 then
						return nil, false, "Move Paused: Target Unavailable"
					end
					player = player.Character
					if not player then
						return nil, false, "Move Paused: Target Character Unavailable"
					end
				end

				if player.IsDescendantOf(player, workspace) then
					if player.IsA(player, "BasePart") then
						local humanoid = player.FindFirstAncestorOfClass(player, "Model")

						if humanoid then
							humanoid = humanoid.FindFirstChildOfClass(humanoid, "Humanoid")
							if humanoid and humanoid.Health <= 0 then
								return nil, false, "Move Paused: Target Dead"
							end
						end

						return player.Position, humanoid ~= nil
					end

					if player.IsA(player, "Model") then
						local humanoid = player.FindFirstChildOfClass(player, "Humanoid")
						local humanoidRootPart = player.FindFirstChild(player, "HumanoidRootPart")

						if humanoid then
							if not (humanoid.Health <= 0) then
								if humanoidRootPart then
									if humanoidRootPart.IsA(humanoidRootPart, "BasePart") then
										return humanoidRootPart.Position, true
									end
									return nil, false, "Move Paused: Target Root Unavailable"
								end

								return nil, false, "Move Paused: Target Root Unavailable"
							end

							return nil, false, "Move Paused: Target Dead"
						end

						if player.FindFirstChildWhichIsA(player, "BasePart", true) then
							return player.GetPivot(player).Position, false
						end
						return nil, false, "Move Paused: Target Empty"
					end

					return nil, false, "Move Failed: Invalid Target"
				end

				return nil, false, "Move Paused: Target Unavailable"
			end

			return player, false
		end

		return player.Position, false
	end

	local function fn42(arg2)
		-- proto t985
		local flag2 = false
		local v2

		local function fn43(num6, callback, ...)
			-- proto t5445
			local ok, result = pcall(callback, ...)

			if not ok and not flag2 then
				flag2 = true
				v2 = result
			end

			return (bit32.bxor(num6, 262691883))
		end

		for _, connection in arg2.connections, nil, nil do
			if fn43(50406031, connection.Disconnect, connection) + 485872129 == 323195188 then
			end
		end

		table.clear(arg2.connections)

		for _, v3 in tbl7, nil, nil do
			local instance2 = arg2[v3]

			if instance2 then
				fn43(50406031, instance2.Destroy, instance2)
				arg2[v3] = nil
			end
		end

		for k, v3 in arg2.savedCollisions, nil, nil do
			fn43(50406031, function()
				-- proto t5457
				if k.CanCollide then
					return
				end
				k.CanCollide = v3
			end)
		end

		table.clear(arg2.savedCollisions)
		local humanoid = arg2.humanoid

		if humanoid then
			local v3 = fn43(50406031, function()
				-- proto t5469
				if humanoid.AutoRotate then
					return
				end
				humanoid.AutoRotate = arg2.savedAutoRotate
			end)

			fn43(50406031, function()
				-- proto t5481
				if humanoid.PlatformStand then
					return
				end
				humanoid.PlatformStand = arg2.savedPlatformStand
			end)

			for k, v4 in arg2.savedStates, nil, nil do
				local function fn44()
					-- proto t5493
					if humanoid:GetStateEnabled(k) then
						return
					end
					humanoid:SetStateEnabled(k, v4)
				end

				fn43(50406031, fn44)
			end
		end

		table.clear(arg2.savedStates)
		arg2.character = nil
		arg2.humanoid = nil
		arg2.rootPart = nil
		arg2.destination = nil
		if flag2 then
			return false, "Move Cleanup Failed: Restore Error", v2
		end
		return true
	end

	local function fn43(arg2, state, arg3, arg4)
		-- proto t2585
		if arg2.isActive then
			arg2.isActive = false

			if arg2.frameConnection then
				arg2.frameConnection:Disconnect()
				arg2.frameConnection = nil
			end

			local v2, reason, v3 = fn42(arg2)

			if v2 then
				reason = arg3
				v3 = arg4
			else
				if state == "Error" then
					fn39(arg3, arg4)
				end

				state = "Error"
			end

			arg2.state = state
			arg2.reason = reason

			if genv.__BFCustomTween ~= arg2.handle then
				if state ~= "Error" then
					return v2, reason
				end
			else
				genv.__BFCustomTween = nil
				if state ~= "Error" then
					return v2, reason
				end
			end

			fn39(reason, v3)
			return v2, reason
		end

		return arg2.state ~= "Error", arg2.reason
	end

	local function fn44(arg2, part)
		-- proto t3931
		if part.IsA(part, "BasePart") then
			if part:IsDescendantOf(arg2.character) then
				if arg2.savedCollisions[part] == nil then
					arg2.savedCollisions[part] = part.CanCollide
				end

				part.CanCollide = false
				return
			end

			return
		end
	end

	local function fn45(arg2, character, humanoid, rootPart)
		-- proto t2038
		arg2.savedAutoRotate = humanoid.AutoRotate
		arg2.savedPlatformStand = humanoid.PlatformStand
		arg2.character = character
		arg2.humanoid = humanoid
		arg2.rootPart = rootPart

		for _, v2 in tbl6, nil, nil do
			arg2.savedStates[v2] = humanoid.GetStateEnabled(humanoid, v2)
			humanoid.SetStateEnabled(humanoid, v2, false)
		end

		humanoid.AutoRotate = false
		humanoid.PlatformStand = false
		humanoid:Move(Vector3.zero, false)
		humanoid:ChangeState(Enum.HumanoidStateType.Running)
		local vector3 = rootPart.CFrame.LookVector * vector

		if fn38(vector3) then
			if not (vector3.Magnitude > 0.001) then
				arg2.heading = vector2
			else
				arg2.heading = vector3.Unit
			end
		else
			arg2.heading = vector2
		end

		local attachment = Instance.new("Attachment")
		arg2.attachment = attachment
		attachment.Name = "BFCT_Attachment"
		attachment.Parent = rootPart
		local linearVelocity = Instance.new("LinearVelocity")
		arg2.linearVelocity = linearVelocity
		linearVelocity.Name = "BFCT_LinearVelocity"
		linearVelocity.Attachment0 = attachment
		linearVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
		linearVelocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		linearVelocity.ForceLimitsEnabled = false
		linearVelocity.VectorVelocity = Vector3.zero
		linearVelocity.Parent = rootPart
		local alignOrientation = Instance.new("AlignOrientation")
		arg2.alignOrientation = alignOrientation
		alignOrientation.Name = "BFCT_AlignOrientation"
		alignOrientation.Attachment0 = attachment
		alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
		alignOrientation.RigidityEnabled = true
		alignOrientation.CFrame = CFrame.lookAt(Vector3.zero, arg2.heading)
		alignOrientation.Parent = rootPart

		local connection = character.DescendantAdded:Connect(function(descendant)
			-- proto t5506
			if arg2.isActive then
				if arg2.character ~= character then
					return
				end
				local ok, result = pcall(fn44, arg2, descendant)
				if ok then
					return
				end
				fn43(arg2, "Error", "Move Failed: Noclip Update Error", result)
				return
			end
		end)

		table.insert(arg2.connections, connection)

		for _, v2 in character:QueryDescendants("BasePart") do
			fn44(arg2, v2)
		end
	end

	local function fn46()
		-- proto t828
		local player = Players2.LocalPlayer
		local humanoid, part, flag2

		if player then
			player = player.Character

			if player then
				humanoid = player:FindFirstChildOfClass("Humanoid")
				part = player:FindFirstChild("HumanoidRootPart")
				flag2 = player:IsDescendantOf(workspace)

				if flag2 then
					if humanoid then
						flag2 = humanoid.Health > 0

						if flag2 then
							if part then
								flag2 = part:IsA("BasePart")

								if flag2 then
									local anchored = part.Anchored
									flag2 = not anchored

									if not anchored then
										flag2 = not humanoid.SeatPart
									end
								end
							else
								flag2 = part
							end
						end
					else
						flag2 = humanoid
					end
				end
			else
				humanoid = player
				part = player
				flag2 = player
			end
		else
			humanoid = player
			part = player
			flag2 = player
			return player, humanoid, part, flag2
		end

		return player, humanoid, part, flag2
	end

	local function fn47(arg2, arg3, humanoid)
		-- proto t3280
		for k, v2 in arg2.savedCollisions, nil, nil do
			if k:IsDescendantOf(arg3) then
				k.CanCollide = false
			else
				if not k.CanCollide then
					k.CanCollide = v2
				end

				arg2.savedCollisions[k] = nil
			end
		end

		humanoid.AutoRotate = false
		humanoid.PlatformStand = false

		for _, v2 in tbl6, nil, nil do
			if humanoid:GetStateEnabled(v2) then
				humanoid:SetStateEnabled(v2, false)
			end
		end

		local running = Enum.HumanoidStateType.Running

		if humanoid.GetState(humanoid) ~= running then
			humanoid:ChangeState(Enum.HumanoidStateType.Running)
		end

		humanoid:Move(Vector3.zero, false)
	end

	local function fn48(controller, deltaTime)
		-- proto t3628 · F091
		if not controller.isActive then
			return
		end
		if genv.__BFCustomTween ~= controller.handle then
			fn43(controller, "Replaced")
			return
		end
		if not fn37(deltaTime) or deltaTime <= 0 then
			return
		end

		local dt = math.min(deltaTime, 0.1)
		local character, humanoid, root, ready = fn46()
		if not ready or controller.character ~= character or controller.humanoid ~= humanoid or controller.rootPart ~= root then
			local ok, reason, detail = fn42(controller)
			if not ok then
				fn43(controller, "Error", reason, detail)
				return
			end
			if not ready then
				controller.state = "WaitingForCharacter"
				controller.reason = "Move Paused: Character Unavailable"
				return
			end
			fn45(controller, character, humanoid, root)
		end
		if not (controller.attachment and controller.attachment.Parent == root
			and controller.linearVelocity and controller.linearVelocity.Parent == root
			and controller.alignOrientation and controller.alignOrientation.Parent == root) then
			fn43(controller, "Error", "Move Failed: Controller Removed")
			return
		end

		fn47(controller, character, humanoid)
		local target, hasHumanoid, reason = fn41(controller.target)
		if not target and fn40(reason) then
			fn43(controller, "Error", reason)
			return
		end
		if target and not fn38(target) then
			fn43(controller, "Error", "Move Failed: Invalid Position")
			return
		end
		local position = root.Position
		if not fn38(position) then
			fn43(controller, "Error", "Move Failed: Invalid Character Position")
			return
		end

		local goal = position
		if target then
			local height = controller.height
			if height == nil then
				height = if hasHumanoid then 25 else 0
			end
			local offset = target + Vector3.new(0, height, 0)
			if not fn38(offset) then
				fn43(controller, "Error", "Move Failed: Invalid Offset")
				return
			end
			if controller.destination and controller.smoothTime > 0 then
				local alpha = 1 - math.exp(-dt / controller.smoothTime)
				controller.destination = controller.destination:Lerp(offset, alpha)
			else
				controller.destination = offset
			end
			goal = controller.destination
			controller.reason = nil
		else
			controller.destination = nil
			controller.state = "WaitingForTarget"
			controller.reason = reason
		end

		local delta = goal - position
		local distance = delta.Magnitude
		local step = controller.speed * dt
		if not fn37(distance) then
			fn43(controller, "Error", "Move Failed: Invalid Distance")
			return
		end
		if distance > step then
			goal = position + delta * (step / distance)
		end
		local horizontal = delta * vector
		if horizontal.Magnitude > 1 then
			controller.heading = horizontal.Unit
		end
		local frame = CFrame.lookAt(Vector3.zero, controller.heading, Vector3.yAxis) + goal
		controller.linearVelocity.VectorVelocity = Vector3.zero
		controller.alignOrientation.CFrame = frame.Rotation
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = frame
		if controller.destination then
			controller.state = if distance <= step + 0.001 then "Arrived" else "Moving"
		end
	end

	local function fn49(arg2, target, speed, height, smoothTime)
		-- proto t2456
		if arg2.target ~= target or arg2.height ~= height then
			arg2.destination = nil

			if arg2.state == "Arrived" then
				arg2.state = "Moving"
			end
		end

		arg2.target = target
		arg2.speed = speed
		arg2.height = height
		arg2.smoothTime = smoothTime
	end

	local function fn50()
		-- proto t2286
		local bfCustomTween = genv.__BFCustomTween

		if bfCustomTween ~= nil then
			if type(bfCustomTween) ~= "table" then
				return false, "Move Failed: Controller Slot Occupied"
			end

			if type(bfCustomTween.Stop) ~= "function" then
				return false, "Move Failed: Controller Slot Occupied"
			end
			local ok, result = pcall(bfCustomTween.Stop, bfCustomTween)

			if ok then
				if result then
					return true
				end
				return false, "Move Failed: Previous Controller Cleanup"
			end

			fn39("Move Failed: Previous Controller Cleanup", result)
			return false, "Move Failed: Previous Controller Cleanup"
		end

		return true
	end

	local function fn51(arg2, arg3, arg4, arg5)
		-- proto t1301
		local tbl8 = {
			isActive = true,
			target = arg2,
			speed = arg3,
			height = arg4,
			smoothTime = arg5,
			connections = {},
			savedCollisions = {},
			savedStates = {},
			state = "Starting",
			reason = nil,
		}

		tbl8.handle = table.freeze({
			Stop = function()
				-- proto t5518
				return fn43(tbl8, "Stopped")
			end,
			GetState = function()
				-- proto t5530
				return tbl8.state, tbl8.reason
			end,
		})

		v = tbl8
		genv.__BFCustomTween = tbl8.handle

		local ok, result = pcall(function()
			-- proto t5542
			tbl8.frameConnection = RunService.PreSimulation:Connect(function(deltaTime)
				-- proto t5554
				local ok, result = pcall(fn48, tbl8, deltaTime)
				if ok then
					return
				end
				fn43(tbl8, "Error", "Move Failed: Frame Update Error", result)
			end)
		end)

		if ok then
			return tbl8.handle
		end
		fn43(tbl8, "Error", "Move Failed: Frame Connection Error", result)
		return nil, tbl8.reason
	end

	local function fn52(instance2, tableValue)
		-- proto t1968
		if instance2 ~= nil then
			if tableValue ~= nil then
				if type(tableValue) ~= "table" then
					return nil, "Move Failed: Invalid Options"
				end
			else
				tableValue = tableValue or {}
			end

			local speed

			if tableValue.Speed ~= nil then
				speed = tableValue.Speed
			else
				speed = 200
			end

			local height = tableValue.Height
			local smoothTime

			if tableValue.SmoothTime ~= nil then
				smoothTime = tableValue.SmoothTime
			else
				smoothTime = 0.075
			end

			if fn37(speed) then
				if not (speed <= 0) then
					if height ~= nil then
						if not fn37(height) then
							return nil, "Move Failed: Invalid Height"
						end

						if not fn38(Vector3.new(0, height, 0)) then
							return nil, "Move Failed: Invalid Height"
						end
					end

					if fn37(smoothTime) then
						if not (smoothTime < 0) then
							local text = typeof(instance2)
							local flag2 = text == "Instance"

							if flag2 then
								flag2 = instance2.IsA(instance2, "Player")

								if flag2 then
									if text ~= "Vector3" and text ~= "CFrame" and not flag2 then
										return nil, "Move Failed: Invalid Target"
									end
								else
									flag2 = instance2.IsA(instance2, "Model")

									if flag2 then
										if text ~= "Vector3" and text ~= "CFrame" and not flag2 then
											return nil, "Move Failed: Invalid Target"
										end
									else
										flag2 = instance2.IsA(instance2, "BasePart")
										if text ~= "CFrame" and not flag2 then
											return nil, "Move Failed: Invalid Target"
										end
									end
								end
							elseif text ~= "Vector3" and text ~= "CFrame" and not flag2 then
								return nil, "Move Failed: Invalid Target"
							end

							local ok, num6, result, text2 = pcall(fn41, instance2)

							if ok then
								if text2 ~= "Move Failed: Self Target" then
									if num6 then
										if not fn38(num6) then
											return nil, "Move Failed: Invalid Position"
										end

										if not fn38(num6 + Vector3.new(0, height or 0, 0)) then
											return nil, "Move Failed: Invalid Position"
										end
									end

									if RunService:IsClient() then
										if v and v.isActive and genv.__BFCustomTween == v.handle then
											fn49(v, instance2, speed, height, smoothTime)
											return v.handle
										end
										local v2, v3 = fn50()
										if v2 then
											return fn51(instance2, speed, height, smoothTime)
										end
										return nil, v3
									end

									return nil, "Move Failed: Client Required"
								end

								return nil, text2
							end

							fn39("Move Failed: Target Read Error", num6)
							return nil, "Move Failed: Target Read Error"
						end

						return nil, "Move Failed: Invalid Smooth Time"
					end

					return nil, "Move Failed: Invalid Smooth Time"
				end

				return nil, "Move Failed: Invalid Speed"
			end

			return nil, "Move Failed: Invalid Speed"
		end

		if v and v.isActive then
			return fn43(v, "Stopped")
		end
		return true
	end

	motionSeed = bit32.bxor(arg, 37115449) -- F079, 90/84–85
	return fn52
end

spilled4.n14 = bit32.bxor(num, 104257043)
local fn37 = fn36(spilled4.n14)
spilled4.n15 = spilled4.n12 + motionSeed
spilled4.n16 = spilled4.n15 % 4294967296 - spilled4.n15 % 4294967296 % 1
local RunService = game:GetService("RunService")

local track = {
	Speed = 200,
	CheckInterval = 0.1,
	StallSeconds = 5,
	ProgressStuds = 5,
	SeatLeaveDelay = 0.1,
	SeatResetDelay = 0.3,
}

local track2 = {
	Key = "MarineBrigade",
	DealerName = "Boat Dealer",
	SeaLocationName = "Sea",
	UnderSeaHeight = -500,
	Speed = 350,
	ClimbSpeed = 200,
	CruiseHeight = 160,
	ArrivalStuds = 200,
	MinimumStuds = 500,
	ReuseStuds = 4000,
	DealerHeight = 5,
	SeatHeight = 3,
	SeatStuds = 30,
	AfloatHeight = 2,
	MinimumUpright = 0.5,
	SailSeconds = 300,
	CheckInterval = 0.2,
	AppearSeconds = 10,
	BuyCooldown = 30,
	SitDelay = 0.5,
	BlockedCode = 2,
}

spilled4.n17 = bit32.band(num, 4294967295)
spilled4.n18 = bit32.band(spilled4.n17, 65535)
spilled4.n19 = bit32.band(65115 * spilled4.n18 + bit32.lshift(bit32.band(65115 * bit32.rshift(spilled4.n17, 16) + 65535 * spilled4.n18, 65535), 16), 4294967295)
spilled4.n20 = spilled4.n19 % 4294967296 - spilled4.n19 % 4294967296 % 1
track2.BlockedSeconds = 60
track2.BlockedDealers = {}

local function fn38()
	-- proto t104
	local character = localPlayer.Character

	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

		if humanoid then
			if humanoidRootPart then
				if humanoidRootPart:IsA("BasePart") then
					return character, humanoid, humanoidRootPart
				end
				return nil
			end

			return nil
		end
	end

	return nil
end

local function fn39()
	-- proto t432
	local v, v2, v3 = fn38()
	if v3 then
		return v3.Position
	end
	return v3
end

local function fn40(model)
	-- proto t3091
	local text = typeof(model)

	if text ~= "Vector3" then
		if text ~= "CFrame" then
			if text ~= "Instance" then
				return nil
			end

			if model:IsA("BasePart") then
				return model.Position
			end

			if model:IsA("Model") then
				local humanoidRootPart = model:FindFirstChild("HumanoidRootPart")
				if humanoidRootPart and humanoidRootPart:IsA("BasePart") then
					return humanoidRootPart.Position
				end
				return model:GetPivot().Position
			end

			return nil
		end

		return model.Position
	end

	return model
end

local function fn41(arg, arg2)
	-- proto t164
	return Vector3.new(arg.X - arg2.X, 0, arg.Z - arg2.Z).Magnitude
end

local function fn42(arg)
	-- proto t2655
	local leicaTravel = getgenv().LeicaTravel

	if leicaTravel ~= arg then
		if leicaTravel ~= nil then
			return "Travel Failed: Replaced"
		end
		return "Travel Failed: Stopped"
	end

	return nil
end

local function fn43()
	-- proto t1809
	local leicaTravel = {}
	getgenv().LeicaTravel = leicaTravel
	return leicaTravel
end

local function fn44()
	-- proto t3793
	local humanoid
	humanoid, humanoid = fn38()

	if humanoid then
		if humanoid.SeatPart then
			humanoid.Sit = false
			task.wait(track.SeatLeaveDelay)

			if humanoid.SeatPart then
				humanoid.Sit = true
				task.wait(track.SeatLeaveDelay)
				humanoid.Sit = false
				task.wait(track.SeatResetDelay)
				return
			end

			return
		end

		return
	end
end

local function fn45(arg, arg2, arg3, arg4)
	-- proto t1639
	fn44()
	local v = fn42(arg3)
	if v then
		return false, v
	end
	local humanoid, v2 = fn37(arg, { Speed = arg4 or track.Speed, Height = arg2 })

	if humanoid then
		local now = os.clock()
		local huge = math.huge

		while true do
			local v3 = fn42(arg3)

			if v3 then
				return false, v3
			else
				local state, v4 = humanoid:GetState()

				if state ~= "Arrived" then
					if state ~= "Error" then
						if state ~= "Stopped" then
							if state ~= "Replaced" then
								local num6 = fn39()
								local num7 = fn40(arg)

								if num6 and num7 then
									local magnitude = (num7 - num6).Magnitude

									if magnitude < huge - track.ProgressStuds then
										now = os.clock()
										huge = magnitude
									end
								end

								if not (track.StallSeconds < os.clock() - now) then
									task.wait(track.CheckInterval)
									continue
								end
								humanoid:Stop()
								return false, "Travel Failed: No Progress"
							end

							return false, "Travel Failed: " .. state
						end

						return false, "Travel Failed: " .. state
					end

					return false, v4
				end

				break
			end
		end

		return true
	end

	return false, v2
end

local function fn46(num6)
	-- proto t3548
	local list = { workspace, ReplicatedStorage }
	local huge = math.huge
	local v

	for _, instance2 in ipairs(list) do
		local npCs = instance2:FindFirstChild("NPCs")
		local children

		if npCs then
			children = npCs:GetChildren() or {}
		else
			children = {}
		end

		for _, child in ipairs(children) do
			if child.Name == track2.DealerName and child:IsA("Model") then
				local position = child:GetPivot().Position
				local magnitude = (position - num6).Magnitude
				local num7 = track2.BlockedDealers[position]

				if num7 ~= nil then
					local blockedSeconds = track2.BlockedSeconds
					local flag2 = os.clock() - num7 < blockedSeconds
					if not (magnitude < huge) then
						continue
					end

					if flag2 then
						continue
					end
				elseif not (magnitude < huge) then
					continue
				end

				huge = magnitude
				v = position
			end
		end
	end

	return v
end

local function fn47(arg)
	-- proto t758
	local boats = workspace:FindFirstChild("Boats")
	local children

	if boats then
		children = boats:GetChildren() or {}
	else
		children = {}
	end

	for _, child in ipairs(children) do
		local owner = child:FindFirstChild("Owner")
		local vehicleSeat = child:FindFirstChildWhichIsA("VehicleSeat", true)
		local humanoid = child:FindFirstChild("Humanoid")
		local flag2 = owner ~= nil and owner:IsA("ObjectValue") and owner.Value == localPlayer
		local flag3 = humanoid ~= nil and humanoid:IsA("ValueBase") and not (humanoid.Value > 0)
		local flag4 = vehicleSeat ~= nil

		if flag4 then
			flag4 = vehicleSeat.CFrame.UpVector.Y >= track2.MinimumUpright

			if flag4 then
				flag4 = vehicleSeat.Position.Y >= track2.AfloatHeight
				if child == arg then
					continue
				end
			elseif child == arg then
				continue
			end
		elseif child == arg then
			continue
		end

		if flag2 then
			if flag3 then
				continue
			end

			if flag4 then
				return child, vehicleSeat
			end
		end
	end

	return nil, nil
end

local function fn48(arg)
	-- proto t2695
	local leicaBoatBuyTime = getgenv().LeicaBoatBuyTime

	if leicaBoatBuyTime then
		local buyCooldown = track2.BuyCooldown
		if os.clock() - leicaBoatBuyTime < buyCooldown then
			return false, "Boat Failed: Buy Cooldown"
		end
	end

	local v = fn39()

	if v then
		local v2 = fn46(v)

		if v2 then
			local v3, v4 = fn45(v2, track2.DealerHeight, arg)

			if v3 then
				getgenv().LeicaBoatBuyTime = os.clock()
				local ok, num6 = pcall(commF.InvokeServer, commF, "BuyBoat", track2.Key)

				if ok then
					if num6 ~= track2.BlockedCode then
						if num6 == 1 then
							return true
						end
					else
						track2.BlockedDealers[v2] = os.clock()
						getgenv().LeicaBoatBuyTime = nil
						if num6 == 1 then
							return true
						end
					end

					return false, "Boat Failed: Buy " .. tostring(num6)
				end

				warn("Boat Buy Failed: " .. tostring(num6))
				return false, "Boat Failed: Buy Error"
			end

			return false, v4
		end
	end

	return false, "Boat Failed: No Dealer"
end

local function fn49(arg)
	-- proto t1569
	local v = fn39()
	local v2, v3 = fn47(nil)

	if v2 and v then
		local reuseStuds = track2.ReuseStuds
		if fn41(v3.Position, v) <= reuseStuds then
			return v2, v3
		end
	end

	local v4, v5 = fn48(arg)

	if v4 then
		local appearSeconds = track2.AppearSeconds
		local n21 = os.clock() + appearSeconds
		local v6, v7

		while true do
			if not (os.clock() < n21) then
				return nil, nil, "Boat Failed: No Boat"
			else
				local v8 = fn42(arg)
				if v8 then
					return nil, nil, v8
				end
				v6, v7 = fn47(v2)
				if v6 then
					break
				end
				task.wait(track2.CheckInterval)
			end
		end

		return v6, v7
	end

	return nil, nil, v5
end

local function fn50(arg)
	-- proto t4070
	local v, v2 = fn45(arg.seat, track2.SeatHeight, arg.travelToken)

	if v then
		fn37(nil)
		arg.rootPart.CFrame = arg.seat.CFrame + Vector3.new(0, track2.SeatHeight, 0)
		pcall(arg.seat.Sit, arg.seat, arg.humanoid)
		task.wait(track2.SitDelay)
		if arg.humanoid.SeatPart ~= arg.seat then
			return false, "Boat Failed: Not Seated"
		end

		if arg.seat:FindFirstChild("SeatWeld") then
			return true
		end
		return false, "Boat Failed: Not Seated"
	end

	return false, v2
end

local function fn51(arg)
	-- proto t3803
	local seat = arg.seat
	local bodyVelocity = seat:FindFirstChildOfClass("BodyVelocity")
	local bodyPosition = seat:FindFirstChildOfClass("BodyPosition")
	local maxForce, maxForce2, vector, tbl6, connection, connection2, flag2, fn52, fn53, fn54

	if bodyVelocity then
		maxForce = bodyVelocity.MaxForce
		maxForce2 = bodyPosition and bodyPosition.MaxForce
	else
		maxForce = bodyVelocity

		if bodyPosition then
			maxForce2 = bodyPosition.MaxForce
			vector = Vector3.new(arg.destination.X, track2.CruiseHeight, arg.destination.Z)
			tbl6 = {}
			connection = nil
			connection2 = nil
			flag2 = false

			fn52 = function()
				-- proto t5567
				if flag2 then
					return
				end
				flag2 = true
				arg.isFlightFinished = true
				connection:Disconnect()
				connection2:Disconnect()

				for k in pairs(tbl6) do
					k.CanCollide = true
				end

				if bodyVelocity and maxForce then
					bodyVelocity.MaxForce = maxForce
				end

				if bodyPosition and maxForce2 then
					bodyPosition.MaxForce = maxForce2
					return
				end
			end

			fn53 = function(keys)
				-- proto t5579
				for _, key in ipairs(keys) do
					if key:IsA("BasePart") and key.CanCollide then
						tbl6[key] = true
						key.CanCollide = false
					end
				end
			end

			fn54 = function(num6)
				-- proto t5591
				if bodyVelocity then
					bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
				end

				if bodyPosition then
					bodyPosition.MaxForce = Vector3.zero
				end

				fn53(arg.boat:GetDescendants())
				local position = seat.Position
				local vector2 = Vector3.new(vector.X - position.X, 0, vector.Z - position.Z)
				local flag3 = vector2.Magnitude > 1
				local n21 = track2.ClimbSpeed * num6
				local n22 = math.clamp(track2.CruiseHeight, position.Y - n21, position.Y + n21)
				local vector3

				if flag3 then
					vector3 = vector2.Unit * math.min(vector2.Magnitude, track2.Speed * num6)
				else
					vector3 = Vector3.zero
				end

				local vector4 = Vector3.new(position.X + vector3.X, n22, position.Z + vector3.Z)
				local num7

				if flag3 then
					num7 = vector2.Unit or seat.CFrame.LookVector
				else
					num7 = seat.CFrame.LookVector
					seat.CFrame = CFrame.lookAt(vector4, vector4 + num7)
					seat.AssemblyLinearVelocity = Vector3.zero
					seat.AssemblyAngularVelocity = Vector3.zero
					return
				end

				seat.CFrame = CFrame.lookAt(vector4, vector4 + num7)
				seat.AssemblyLinearVelocity = Vector3.zero
				seat.AssemblyAngularVelocity = Vector3.zero
			end

			connection = RunService.Heartbeat:Connect(function(deltaTime)
				-- proto t5603
				if fn42(arg.travelToken) then
					fn52()
					return
				end

				if seat:IsDescendantOf(workspace) then
					local ok, result = pcall(fn54, deltaTime)
					if ok then
						return
					end
					warn("Boat Flight Failed: " .. tostring(result))
					fn52()
					return
				end

				fn52()
			end)

			connection2 = RunService.Stepped:Connect(function()
				-- proto t5615
				if arg.humanoid.SeatPart ~= seat then
					return
				end
				pcall(fn53, arg.character:GetChildren())
			end)

			return fn52
		else
			maxForce2 = bodyPosition
			vector = Vector3.new(arg.destination.X, track2.CruiseHeight, arg.destination.Z)
			tbl6 = {}
			connection = nil
			connection2 = nil
			flag2 = false

			fn52 = function()
				-- proto t5567
				if flag2 then
					return
				end
				flag2 = true
				arg.isFlightFinished = true
				connection:Disconnect()
				connection2:Disconnect()

				for k in pairs(tbl6) do
					k.CanCollide = true
				end

				if bodyVelocity and maxForce then
					bodyVelocity.MaxForce = maxForce
				end

				if bodyPosition and maxForce2 then
					bodyPosition.MaxForce = maxForce2
					return
				end
			end

			fn53 = function(keys)
				-- proto t5579
				for _, key in ipairs(keys) do
					if key:IsA("BasePart") and key.CanCollide then
						tbl6[key] = true
						key.CanCollide = false
					end
				end
			end

			fn54 = function(num6)
				-- proto t5591
				if bodyVelocity then
					bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
				end

				if bodyPosition then
					bodyPosition.MaxForce = Vector3.zero
				end

				fn53(arg.boat:GetDescendants())
				local position = seat.Position
				local vector2 = Vector3.new(vector.X - position.X, 0, vector.Z - position.Z)
				local flag3 = vector2.Magnitude > 1
				local n21 = track2.ClimbSpeed * num6
				local n22 = math.clamp(track2.CruiseHeight, position.Y - n21, position.Y + n21)
				local vector3

				if flag3 then
					vector3 = vector2.Unit * math.min(vector2.Magnitude, track2.Speed * num6)
				else
					vector3 = Vector3.zero
				end

				local vector4 = Vector3.new(position.X + vector3.X, n22, position.Z + vector3.Z)
				local num7

				if flag3 then
					num7 = vector2.Unit or seat.CFrame.LookVector
				else
					num7 = seat.CFrame.LookVector
					seat.CFrame = CFrame.lookAt(vector4, vector4 + num7)
					seat.AssemblyLinearVelocity = Vector3.zero
					seat.AssemblyAngularVelocity = Vector3.zero
					return
				end

				seat.CFrame = CFrame.lookAt(vector4, vector4 + num7)
				seat.AssemblyLinearVelocity = Vector3.zero
				seat.AssemblyAngularVelocity = Vector3.zero
			end

			connection = RunService.Heartbeat:Connect(function(deltaTime)
				-- proto t5603
				if fn42(arg.travelToken) then
					fn52()
					return
				end

				if seat:IsDescendantOf(workspace) then
					local ok, result = pcall(fn54, deltaTime)
					if ok then
						return
					end
					warn("Boat Flight Failed: " .. tostring(result))
					fn52()
					return
				end

				fn52()
			end)

			connection2 = RunService.Stepped:Connect(function()
				-- proto t5615
				if arg.humanoid.SeatPart ~= seat then
					return
				end
				pcall(fn53, arg.character:GetChildren())
			end)

			return fn52
		end
	end

	vector = Vector3.new(arg.destination.X, track2.CruiseHeight, arg.destination.Z)
	tbl6 = {}
	connection = nil
	connection2 = nil
	flag2 = false

	fn52 = function()
		-- proto t5567
		if flag2 then
			return
		end
		flag2 = true
		arg.isFlightFinished = true
		connection:Disconnect()
		connection2:Disconnect()

		for k in pairs(tbl6) do
			k.CanCollide = true
		end

		if bodyVelocity and maxForce then
			bodyVelocity.MaxForce = maxForce
		end

		if bodyPosition and maxForce2 then
			bodyPosition.MaxForce = maxForce2
			return
		end
	end

	fn53 = function(keys)
		-- proto t5579
		for _, key in ipairs(keys) do
			if key:IsA("BasePart") and key.CanCollide then
				tbl6[key] = true
				key.CanCollide = false
			end
		end
	end

	fn54 = function(num6)
		-- proto t5591
		if bodyVelocity then
			bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
		end

		if bodyPosition then
			bodyPosition.MaxForce = Vector3.zero
		end

		fn53(arg.boat:GetDescendants())
		local position = seat.Position
		local vector2 = Vector3.new(vector.X - position.X, 0, vector.Z - position.Z)
		local flag3 = vector2.Magnitude > 1
		local n21 = track2.ClimbSpeed * num6
		local n22 = math.clamp(track2.CruiseHeight, position.Y - n21, position.Y + n21)
		local vector3

		if flag3 then
			vector3 = vector2.Unit * math.min(vector2.Magnitude, track2.Speed * num6)
		else
			vector3 = Vector3.zero
		end

		local vector4 = Vector3.new(position.X + vector3.X, n22, position.Z + vector3.Z)
		local num7

		if flag3 then
			num7 = vector2.Unit or seat.CFrame.LookVector
		else
			num7 = seat.CFrame.LookVector
			seat.CFrame = CFrame.lookAt(vector4, vector4 + num7)
			seat.AssemblyLinearVelocity = Vector3.zero
			seat.AssemblyAngularVelocity = Vector3.zero
			return
		end

		seat.CFrame = CFrame.lookAt(vector4, vector4 + num7)
		seat.AssemblyLinearVelocity = Vector3.zero
		seat.AssemblyAngularVelocity = Vector3.zero
	end

	connection = RunService.Heartbeat:Connect(function(deltaTime)
		-- proto t5603
		if fn42(arg.travelToken) then
			fn52()
			return
		end

		if seat:IsDescendantOf(workspace) then
			local ok, result = pcall(fn54, deltaTime)
			if ok then
				return
			end
			warn("Boat Flight Failed: " .. tostring(result))
			fn52()
			return
		end

		fn52()
	end)

	connection2 = RunService.Stepped:Connect(function()
		-- proto t5615
		if arg.humanoid.SeatPart ~= seat then
			return
		end
		pcall(fn53, arg.character:GetChildren())
	end)

	return fn52
end

local function fn52(arg)
	-- proto t3390
	local v = fn42(arg.travelToken)
	if v then
		return v
	end

	if arg.humanoid.Health > 0 then
		if arg.humanoid.SeatPart ~= arg.seat then
			return "Boat Failed: Unseated"
		end

		if not (track2.SeatStuds <= (arg.seat.Position - arg.rootPart.Position).Magnitude) then
			if arg.isFlightFinished then
				return "Boat Failed: Flight Ended"
			end

			if not (arg.deadline <= os.clock()) then
				return nil
			end
			return "Boat Failed: Timeout"
		end

		return "Boat Failed: Detached"
	end

	return "Boat Failed: Died"
end

local function fn53(arg)
	-- proto t542
	while true do
		local v = fn52(arg)

		if v then
			return v
		else
			local arrivalStuds = track2.ArrivalStuds
			if not (fn41(arg.destination, arg.seat.Position) <= arrivalStuds) then
				task.wait(track2.CheckInterval)
				continue
			end
			break
		end
	end

	return nil
end

local function fn54(arg, arg2)
	-- proto t1271
	local v, v2, v3 = fn38()

	if v then
		local v4, v5, v6 = fn49(arg2)

		if v4 then
			local sailSeconds = track2.SailSeconds

			local tbl6 = {
				travelToken = arg2,
				boat = v4,
				seat = v5,
				character = v,
				humanoid = v2,
				rootPart = v3,
				destination = arg,
				deadline = os.clock() + sailSeconds,
				isFlightFinished = false,
			}

			local v7, v8 = fn50(tbl6)

			if v7 then
				local fn55 = fn51(tbl6)
				local ok, result = pcall(fn53, tbl6)
				fn55()

				if ok then
					if result then
						return false, result
					end
					return true
				end

				warn("Boat Sail Failed: " .. tostring(result))
				return false, "Boat Failed: Sail Error"
			end

			return false, v8
		end

		return false, v6
	end

	return false, "Boat Failed: No Character"
end

local function fn55(instance2, arg, arg2)
	-- proto t294
	local list

	if arg2 then
		list = instance2.GetDescendants(instance2) or instance2.GetChildren(instance2)
	else
		list = instance2.GetChildren(instance2)
	end

	for _, instance3 in ipairs(list) do
		if instance3:IsA("MeshPart") then
			if instance3.MeshId ~= arg then
				continue
			end
			return instance3
		end
	end

	return nil
end

local function fn56()
	-- proto t2018
	local clockTime = Lighting.ClockTime
	local flag2 = clockTime >= tbl.DarkStartHour
	if flag2 then
		return flag2
	end
	return clockTime < tbl.DarkEndHour
end

spilled4.n21 = bit32.lshift(spilled4.n20, 9)

local function fn58(instance2, arg, arg2)
	-- proto t64
	local v = fn43()

	local function fn59()
		-- proto t5627
		while true do
			if getgenv().LeicaTravel ~= v then
				return
			else
				if instance2.IsDescendantOf(instance2, workspace) then
					task.wait(1)
					continue
				end
				break
			end
		end

		getgenv().LeicaTravel = nil
	end

	task.spawn(fn59)
	local v2, v3 = spilled3.fn57(arg, arg2, v)

	if getgenv().LeicaTravel == v then
		getgenv().LeicaTravel = nil
	end

	if instance2.IsDescendantOf(instance2, workspace) then
		if v2 then
			return v2
		end
		tbl2.Stage = "Mirage Travel Failed"
		warn(tostring(v3))
		fn11(tostring(v3))
		return v2
	end

	fn37(nil)
	tbl2.Stage = "Mirage Gone - Hopping"
	tbl2.NextHopAt = 0
	return false
end

local function fn59(parent2)
	-- proto t1113
	local race = localPlayer.Data:FindFirstChild("Race")

	if race then
		local name = tbl.MarkerNames[race.Value]

		if name then
			if parent2:FindFirstChild(name) then
				return
			end
			local attachment = Instance.new("Attachment")
			attachment.Name = "Attachment"
			local particleEmitter = Instance.new("ParticleEmitter")
			particleEmitter.Name = "Glow"
			particleEmitter.Rate = tbl.MarkerRate
			particleEmitter.Lifetime = tbl.MarkerLifetime
			particleEmitter.Parent = attachment
			attachment.Parent = parent2
			local particleEmitter2 = Instance.new("ParticleEmitter")
			particleEmitter2.Name = name
			particleEmitter2.Rate = tbl.MarkerRate
			particleEmitter2.Lifetime = tbl.MarkerLifetime
			particleEmitter2.Parent = parent2
			return
		end
	end
end

local function fn60(arg)
	-- proto t1739
	local v = fn55(arg, tbl.GearMeshId, false)
	local flag2 = v ~= nil
	if flag2 then
		return v.Transparency < 1
	end
	return flag2
end

local function fn61(instance2, part)
	-- proto t1389
	local currentCamera = workspace.CurrentCamera
	fn59(part)

	while part.Parent do
		if instance2:IsDescendantOf(workspace) and fn56() and not fn60(instance2) and not tbl2.TempleUnlocked then
			local moonDirection = Lighting:GetMoonDirection()
			local position = currentCamera.CFrame.Position
			currentCamera.CFrame = CFrame.new(position, position + moonDirection)
			part.CFrame = CFrame.new(part.Position, part.Position + moonDirection)
			RunService.RenderStepped:Wait()
			continue
		end

		break
	end
end

local function fn62(arg, part, instance2)
	-- proto t144
	tbl2.Stage = "Collecting Blue Gear"

	if not (tbl.ArriveStuds < (instance2.Position - part.Position).Magnitude) then
		fn37(nil)
		local parent = instance2.Parent; parent.PivotTo(parent, part.CFrame)
		tbl2.GearTouchedAt = os.clock()
		task.wait(tbl.GearPickupSeconds)
		tbl2.Stage = "Blue Gear - Waiting Temple Door"
		local now

		while true do
			if screenGui.Parent then
				if tbl2.TempleUnlocked then
					return
				end

				if fn13() then
					tbl2.TempleUnlocked = true
					fn11("Blue Gear Collected")
					return
				end

				if fn60(arg) then
					now = now or os.clock()
					if tbl.GearRetrySeconds <= os.clock() - now then
						break
					end
				else
					now = nil
				end

				local gearTouchedAt = tbl2.GearTouchedAt
				if not (tbl.GearDoorSeconds <= os.clock() - gearTouchedAt) then
					task.wait(tbl.GearConfirmInterval)
					continue
				end
				return
			else
				return
			end
		end

		return
	end

	fn58(arg, part.Position, 0)
end

local function fn63()
	-- proto t1202
	local gearTouchedAt = tbl2.GearTouchedAt

	if not (tbl.GearDoorSeconds <= os.clock() - gearTouchedAt) then
		tbl2.Stage = "Blue Gear - Waiting Temple Door"
		fn37(nil)

		if fn13() then
			tbl2.TempleUnlocked = true
			fn11("Blue Gear Collected")
			return true
		end

		return true
	end

	return false
end

local function fn64(model)
	-- proto t3961
	local v, humanoid, v2 = fn38()

	if v2 then
		local v3 = fn55(model, tbl.GearMeshId, false)
		if v3 and v3.Transparency < 1 then
			fn62(model, v3, v2)
			return
		end

		if fn63() then
			return
		end
		local clockTime = Lighting.ClockTime
		local flag2 = clockTime >= tbl.DawnHour and clockTime < tbl.NoonHour

		if not tbl2.ReachedMirage and flag2 then
			tbl2.Stage = "Mirage Day - Hopping"
			tbl2.NextHopAt = 0
			tbl2.SkipMirage = true
			return
		end

		local part = fn55(model, tbl.TopMeshId, true)

		if part then
			local position = (part.CFrame * CFrame.new(0, tbl.LookHeight, 0)).Position
			local n22 = humanoid.Health / math.max(humanoid.MaxHealth, 1)

			if not (n22 < tbl.RestHealth) then
				if tbl.BackHealth <= n22 then
					tbl2.Resting = false
				end
			else
				tbl2.Resting = true
			end

			if tbl2.Resting then
				tbl2.Stage = "Resting Above Mirage"
				local tbl6 = { Speed = track.Speed, Height = 0 }
				fn37(position + Vector3.new(0, tbl.RestHeight, 0), tbl6)
				return
			end

			if not (tbl.ArriveStuds < (v2.Position - position).Magnitude) then
				tbl2.ReachedMirage = true
				fn37(position, { Speed = track.Speed, Height = 0 })

				if fn56() then
					tbl2.Stage = "Looking At Moon"
					fn61(model, v2)
					return
				end

				tbl2.Stage = "Waiting for Dusk on Mirage"
				return
			end

			tbl2.Stage = "Going To Mirage"
			fn58(model, position, 0)
			return
		end

		tbl2.Stage = "Going To Mirage"
		local islandHeight = tbl.IslandHeight
		fn58(model, model:GetPivot().Position, islandHeight)
		return
	end
end

local tbl6 = {
	Center = Vector3.new(29000, 15000, 0),
	Studs = 2000,
	NpcPosition = Vector3.new(28611.3, 14896.2, 105.4),
	LeaveSeconds = 5,
	CheckInterval = 0.2,
}

local function fn65(num6)
	-- proto t3951
	return (num6 - tbl6.Center).Magnitude < tbl6.Studs
end

local function fn66(arg)
	-- proto t729
	local v, v2 = fn45(tbl6.NpcPosition, 0, arg)

	if v then
		local ok, result = pcall(commF.InvokeServer, commF, "RaceV4Progress", "TeleportBack")

		if ok then
			local leaveSeconds = tbl6.LeaveSeconds
			local n22 = os.clock() + leaveSeconds

			while true do
				if not (os.clock() < n22) then
					return false, "Leave Temple Failed: Still Inside"
				else
					local v3 = fn39()
					if v3 and not fn65(v3) then
						break
					end
					task.wait(tbl6.CheckInterval)
				end
			end

			return true
		end

		warn("Leave Temple Failed: " .. tostring(result))
		return false, "Leave Temple Failed: Remote Error"
	end

	return false, v2
end

local function fn67(num6, num7)
	-- proto t3061
	local worldOrigin = workspace:FindFirstChild("_WorldOrigin")

	if worldOrigin then
		local locations = worldOrigin:FindFirstChild("Locations")

		if locations then
			for _, child in ipairs(locations:GetChildren()) do
				if child:IsA("BasePart") and child.Name ~= track2.SeaLocationName then
					local specialMesh = child:FindFirstChildOfClass("SpecialMesh")

					if specialMesh then
						local n22 = specialMesh.Scale.X / 2
						local flag2 = (child.Position - num6).Magnitude <= n22
						local flag3 = (child.Position - num7).Magnitude <= n22

						if flag2 then
							if flag3 then
								return true
							end
							continue
						end

						continue
					end
				end
			end

			return false
		end
	end

	return nil
end

local function fn68(arg, arg2)
	-- proto t422
	if not (arg.Y < track2.UnderSeaHeight) then
		if not (arg2.Y < track2.UnderSeaHeight) then
			if fn65(arg) then
				return false
			end

			if fn65(arg2) then
				return false
			end
			local minimumStuds = track2.MinimumStuds
			if not (fn41(arg, arg2) <= minimumStuds) then
				return fn67(arg, arg2) == false
			end
			return false
		end

		return false
	end

	return false
end

local function fn69(arg, arg2)
	-- proto t798
	local v = fn39()

	if v then
		if fn68(v, arg) then
			return fn54(arg, arg2)
		end
		return true
	end

	return true
end

spilled4.n22 = spilled4.n16 + spilled4.n21
spilled4.n23 = spilled4.n22 % 4294967296 - spilled4.n22 % 4294967296 % 1 + num3
spilled4.n24 = spilled4.n23 % 4294967296 - spilled4.n23 % 4294967296 % 1

local tbl7 = {
	CostStuds = 300,
	ApproachHeight = 6,
	ApproachStuds = 20,
	SettleSeconds = 1,
	RetrySeconds = 60,
	MaxLinks = 2,
	ArrivalStuds = 30,
	UnlockSeconds = 60,
	UnlockCommand = "GetUnlockables",
	Unlocks = nil,
	UnlocksReadAt = -math.huge,
	FailedUntil = {},
}

spilled4.links = {}

do -- G1 · num4 ~= 379979874
	spilled4.tbl8 = {
		Sea = "Sea2",
		Unlock = "FlamingoAccess",
		DoorPath = { "Dressrosa", "FlamingoEntrance" },
		ArrivalPath = { "Dressrosa", "FlamingoExit" },
		ArrivalAhead = 5,
		DoorPosition = Vector3.new(-317, 331, 597),
		ArrivalPosition = Vector3.new(2283, 15, 867),
	}

	spilled4.tbl9 = {
		Sea = "Sea2",
		Unlock = "FlamingoAccess",
		DoorPath = { "Dressrosa", "FlamingoExit" },
		ArrivalPath = { "Dressrosa", "FlamingoEntrance" },
		ArrivalAhead = 5,
		DoorPosition = Vector3.new(2283, 15, 867),
		ArrivalPosition = Vector3.new(-317, 331, 597),
	}

	spilled4.tbl10 = {
		Sea = "Sea3",
		Unlock = "DefeatedIndraTrueForm",
		DoorPath = { "Turtle", "MapTeleportB", "Hitbox" },
		ArrivalPath = { "Boat Castle", "MapTeleportA", "Hitbox" },
		DoorPosition = Vector3.new(-12001, 332, -8861),
		ArrivalPosition = Vector3.new(-5092, 315, -3130),
	}

	spilled4.tbl11 = {
		Sea = "Sea3",
		Unlock = "DefeatedIndraTrueForm",
		DoorPath = { "Boat Castle", "MapTeleportA", "Hitbox" },
		ArrivalPath = { "Turtle", "MapTeleportB", "Hitbox" },
		DoorPosition = Vector3.new(-5092, 315, -3130),
		ArrivalPosition = Vector3.new(-12001, 332, -8861),
	}

	spilled4.tbl12 = {
		Sea = "Sea3",
		Unlock = "DefeatedIndraTrueForm",
		DoorPath = { "Boat Castle", "MapTeleportB", "Hitbox" },
		ArrivalPath = { "Waterfall", "MapTeleportA", "Hitbox" },
		DoorPosition = Vector3.new(-5092, 315, -3130),
		ArrivalPosition = Vector3.new(5659, 1013, -341),
	}

	spilled4.tbl13 = {
		Sea = "Sea3",
		Unlock = "DefeatedIndraTrueForm",
		DoorPath = { "Waterfall", "MapTeleportA", "Hitbox" },
		ArrivalPath = { "Boat Castle", "MapTeleportB", "Hitbox" },
		DoorPosition = Vector3.new(5659, 1013, -341),
	}

	spilled4.n25 = bit32.bor((spilled4.n16 + 1708460160) % 4294967296 - num3, spilled4.n24)

	do -- G2 · spilled4.n24 + 484288948 ~= 341251167
		
		spilled.n29 = bit32.bxor(spilled4.n25, num4)
		spilled4.tbl13.ArrivalPosition = Vector3.new(-5092, 315, -3130)
		spilled4.links[1] = spilled4.tbl8
		spilled4.links[2] = spilled4.tbl9
		spilled4.links[3] = spilled4.tbl10
		spilled4.links[4] = spilled4.tbl11
		spilled4.links[5] = spilled4.tbl12
		spilled4.links[6] = spilled4.tbl13

		spilled4.links[7] = {
			Sea = "Sea2",
			MinLevel = 1000,
			DoorPath = { "GhostShip", "Teleport" },
			ArrivalPath = { "GhostShipInterior", "TeleportSpawn" },
			DoorPosition = Vector3.new(-6496.9, 89.04, -116.51),
			ArrivalPosition = Vector3.new(923.21, 126.98, 32852.83),
		}

		spilled4.links[8] = {
			Sea = "Sea2",
			DoorPath = { "GhostShipInterior", "Teleport" },
			ArrivalPath = { "GhostShip", "TeleportSpawn" },
			DoorPosition = Vector3.new(920.48, 154.9, 32838.96),
			ArrivalPosition = Vector3.new(-6508.56, 89.04, -132.84),
		}

		tbl7.Links = spilled4.links

		local function readPath(list)
			-- proto t1005
			local map = workspace:FindFirstChild("Map")

			for _, v in ipairs(list) do
				map = map and map:FindFirstChild(v)
			end

			if map and map:IsA("BasePart") then
				return map
			end
			return nil
		end

		tbl7.ReadPath = readPath

		tbl7.ReadSea = function()
			-- proto t2366
			if tbl.SecondSeaPlaceIds[game.PlaceId] then
				return "Sea2"
			end

			if tbl.ThirdSeaPlaceIds[game.PlaceId] then
				return "Sea3"
			end
			return nil
		end

		tbl7.HasUnlock = function(arg)
			-- proto t2526
			local unlocksReadAt = tbl7.UnlocksReadAt

			if tbl7.UnlockSeconds <= os.clock() - unlocksReadAt then
				tbl7.UnlocksReadAt = os.clock()
				local ok, unlocks = pcall(commF.InvokeServer, commF, tbl7.UnlockCommand)

				if not ok or type(unlocks) ~= "table" then
					unlocks = nil
				end

				tbl7.Unlocks = unlocks
			end

			local flag2 = tbl7.Unlocks ~= nil
			if flag2 then
				return tbl7.Unlocks[arg] == true
			end
			return flag2
		end

		tbl7.ReadLink = function(arg)
			-- proto t492
			local currentSea = tbl7.ReadSea()
			if currentSea ~= arg.Sea then
				return nil, nil
			end

			if arg.Unlock and not tbl7.HasUnlock(arg.Unlock) then
				return nil, nil
			end

			if arg.MinLevel and localPlayer.Data.Level.Value < arg.MinLevel then
				return nil, nil
			end
			local path = tbl7.ReadPath(arg.DoorPath)
			local path2 = tbl7.ReadPath(arg.ArrivalPath)
			local v

			if path then
				v = path.Position or arg.DoorPosition
			else
				v = arg.DoorPosition
			end

			local n32 = arg.ArrivalPosition

			if path2 then
				if arg.ArrivalAhead then
					n32 = path2.CFrame * Vector3.new(0, 0, -arg.ArrivalAhead)

					if v then
						if n32 then
							return v, n32
						end
						return nil, nil
					end
				else
					n32 = path2.Position

					if v then
						if n32 then
							return v, n32
						end
						return nil, nil
					end
				end
			elseif v then
				if n32 then
					return v, n32
				end
				return nil, nil
			end

			return nil, nil
		end

		tbl7.IsArrived = function(num6)
			-- proto t324
			local num7 = fn39()
			local flag2 = num7 ~= nil
			if flag2 then
				return (num7 - num6).Magnitude <= tbl7.ArrivalStuds
			end
			return flag2
		end

		spilled4.n32 = spilled4.n24 + num3
		spilled.n31 = spilled4.n32 % 4294967296 - spilled4.n32 % 4294967296 % 1

		tbl7.IsReady = function(arg)
			-- proto t3648
			return os.clock() >= (tbl7.FailedUntil[arg] or 0)
		end

		tbl7.ReadCost = function(num6, num7, arg)
			-- proto t402
			local magnitude = (num7 - num6).Magnitude

			for _, link in ipairs(tbl7.Links) do
				local link2, num8 = tbl7.ReadLink(link)

				if link ~= arg and link2 and tbl7.IsReady(link) then
					magnitude = math.min(magnitude, (link2 - num6).Magnitude + (num7 - num8).Magnitude + tbl7.CostStuds)
				end
			end

			return magnitude
		end

		tbl7.Pick = function(num6, num7)
			-- proto t788
			local magnitude = (num7 - num6).Magnitude
			local v

			for _, link in ipairs(tbl7.Links) do
				local link2, v2 = tbl7.ReadLink(link)

				if link2 and tbl7.IsReady(link) then
					local n33 = (link2 - num6).Magnitude + tbl7.CostStuds + tbl7.ReadCost(v2, num7, link)

					if n33 < magnitude then
						magnitude = n33
						v = link
					end
				end
			end

			return v
		end

		tbl7.FlyToDoor = function(arg, arg2)
			-- proto t264
			local link = tbl7.ReadLink(arg)

			if link then
				local vector = Vector3.new(0, tbl7.ApproachHeight, 0)
				local v, v2 = fn69(link, arg2)

				if v then
					local v3, v4 = fn45(link + vector, 0, arg2)

					if v3 then
						local link2 = tbl7.ReadLink(arg)

						if link2 and tbl7.ApproachStuds < (link2 - link).Magnitude then
							local v5, v6 = fn45(link2 + vector, 0, arg2)
							if not v5 then
								return false, v6
							end
						end

						return true
					end

					return false, v4
				end

				return false, v2
			end

			return true
		end

		tbl7.UseLink = function(arg, arg2)
			-- proto t462
			local v, v2 = tbl7.FlyToDoor(arg, arg2)

			if v then
				local link, v3 = tbl7.ReadLink(arg)

				if link then
					fn37(nil)
					if tbl7.IsArrived(v3) then
						task.wait(tbl7.SettleSeconds)
						return true
					end
					local ok, result = pcall(commF.InvokeServer, commF, "requestEntrance", v3)
					local v4, v5, part = fn38()

					if ok then
						if typeof(result) ~= "Vector3" then
							if tbl7.IsArrived(v3) then
								task.wait(tbl7.SettleSeconds)
								return true
							end

							if ok and typeof(result) == "Vector3" and part then
								part.CFrame = CFrame.new(result)
								task.wait(tbl7.SettleSeconds)
								return true
							end
						elseif typeof(result) == "Vector3" and part then
							part.CFrame = CFrame.new(result)
							task.wait(tbl7.SettleSeconds)
							return true
						end
					else
						if tbl7.IsArrived(v3) then
							task.wait(tbl7.SettleSeconds)
							return true
						end

						if ok and typeof(result) == "Vector3" and part then
							part.CFrame = CFrame.new(result)
							task.wait(tbl7.SettleSeconds)
							return true
						end
					end

					local retrySeconds = tbl7.RetrySeconds
					tbl7.FailedUntil[arg] = os.clock() + retrySeconds
					warn("Gate Failed: " .. table.concat(arg.DoorPath, ".") .. " " .. tostring(result))
					return true
				end

				return true
			end

			return false, v2
		end

		local function useIfShorter(arg, arg2)
			-- proto t1519
			for i = 1, tbl7.MaxLinks do
				local v = fn39()

				if v then
					local v2 = tbl7.Pick(v, arg)

					if v2 then
						local v3, v4 = tbl7.UseLink(v2, arg2)
						if v3 then
							continue
						end
						return false, v4
					end

					return true
				end

				return true
			end

			return true
		end

		tbl7.UseIfShorter = useIfShorter

		spilled3.fn57 = function(arg, arg2, arg3, arg4)
			-- proto t4060
			local v = fn39()

			if v then
				if fn65(v) and not fn65(arg) then
					local v2, v3 = fn66(arg3)
					if not v2 then
						return false, v3
					end

					if not fn39() then
						return false, "Travel Failed: No Character"
					end
				end

				local v2, v3 = tbl7.UseIfShorter(arg, arg3)

				if v2 then
					local v4, v5 = fn69(arg, arg3)
					if v4 then
						return fn45(arg, arg2, arg3, arg4)
					end
					return false, v5
				end

				return false, v3
			end

			return false, "Travel Failed: No Character"
		end

		spilled4.n33 = spilled.n31 + 3618523471
		spilled.n30 = spilled4.n33 % 4294967296 - spilled4.n33 % 4294967296 % 1

		spilled3.tbl14 = {
			SwingInterval = 0.1,
			Range = 55,
			MaxComboIndex = 3,
			FallbackSwingLength = 0.5,
			HoverHeight = 25,
			WeaponType = "Melee",
			BusoCheckInterval = 1,
			BusoRequestCooldown = 3,
			HitPartNames = { "Head", "UpperTorso", "ModelHitbox" },
		}

		spilled3.tbl19 = { Modules = nil, ComboIndex = 0 }

		local function fn96(instance2)
			-- proto 57
			if instance2 then
				local humanoid = instance2.FindFirstChildOfClass(instance2, "Humanoid")

				if humanoid then
					if not (humanoid.Health > 0) then
						return false
					end
					local Buso = instance2.HasTag(instance2, "Buso")
					if Buso then
						return not instance2:FindFirstChild("HasBuso")
					end
					return Buso
				end

				return false
			end

			return false
		end

		local function fn97(arg)
			-- proto 56
			while getgenv().LeicaBusoLoop == arg do
				if screenGui.Parent then
					if fn96(localPlayer.Character) then
						pcall(commF.InvokeServer, commF, "Buso")
						task.wait(spilled3.tbl14.BusoRequestCooldown)
					else
						task.wait(spilled3.tbl14.BusoCheckInterval)
					end

					continue
				end

				break
			end
		end

		spilled.fn70 = function(seed)
			-- proto 55
			local leicaBusoLoop = {}
			local genv = getgenv()
			genv.LeicaBusoLoop = leicaBusoLoop
			task.spawn(fn97, leicaBusoLoop)
			local _state = bit32.bxor(seed, 289834445)
		end

		spilled3.fn71 = function(instance2)
			-- proto t3921
			if typeof(instance2) ~= "Instance" then
				return nil
			end

			if instance2:IsA("Model") then
				for _, hitPartName in ipairs(spilled3.tbl14.HitPartNames) do
					local instance3 = instance2:FindFirstChild(hitPartName)
					if instance3 and instance3:IsA("BasePart") then
						return instance3
					end
				end

				return nil
			end

			return nil
		end

		spilled3.fn72 = function(instance2)
			-- proto t3012
			if typeof(instance2) ~= "Instance" then
				return true
			end

			if instance2.Parent then
				local humanoid = instance2:FindFirstChildOfClass("Humanoid")
				local flag2 = not humanoid
				if humanoid then
					return not (humanoid.Health > 0)
				end
				return flag2
			end

			return true
		end

		spilled3.tbl15 = {
			Radius = 250,
			SecondRange = 30,
			LeftStuds = 60,
			UnownedHoldSeconds = 2,
			Anchor = nil,
			AnchorName = nil,
			UnownedSince = setmetatable({}, { __mode = "k" }),
			UpdateAnchor = function(instance2)
				-- proto t44
				local humanoidRootPart = instance2.FindFirstChild(instance2, "HumanoidRootPart")

				if humanoidRootPart then
					local anchor = spilled3.tbl15.Anchor
					local v = fn39()
					local flag2 = anchor ~= nil

					if flag2 then
						flag2 = v ~= nil

						if flag2 then
							flag2 = fn41(v, anchor.Position) > spilled3.tbl15.LeftStuds
							if anchor ~= nil and not flag2 and spilled3.tbl15.AnchorName == instance2.Name and not (spilled3.tbl15.Radius < (humanoidRootPart.Position - anchor.Position).Magnitude) then
								return
							end
						elseif anchor ~= nil and not flag2 and spilled3.tbl15.AnchorName == instance2.Name and not (spilled3.tbl15.Radius < (humanoidRootPart.Position - anchor.Position).Magnitude) then
							return
						end
					elseif anchor ~= nil and not flag2 and spilled3.tbl15.AnchorName == instance2.Name and not (spilled3.tbl15.Radius < (humanoidRootPart.Position - anchor.Position).Magnitude) then
						return
					end

					spilled3.tbl15.Anchor = humanoidRootPart.CFrame
					spilled3.tbl15.AnchorName = instance2.Name
					return
				end
			end,
		}

		local function chooseGoal(instance2, arg)
			-- proto t1044
			local anchor = spilled3.tbl15.Anchor
			local humanoidRootPart = instance2.FindFirstChild(instance2, "HumanoidRootPart")

			if anchor then
				if humanoidRootPart then
					if isnetworkowner then
						if isnetworkowner(humanoidRootPart) then
							spilled3.tbl15.UnownedSince[instance2] = nil
							return anchor.Position
						end
						local now = spilled3.tbl15.UnownedSince[instance2] or os.clock()
						spilled3.tbl15.UnownedSince[instance2] = now
						local unownedHoldSeconds = spilled3.tbl15.UnownedHoldSeconds

						if not (os.clock() - now < unownedHoldSeconds) then
							spilled3.tbl15.Anchor = humanoidRootPart.CFrame
							spilled3.tbl15.UnownedSince[instance2] = nil
							return arg
						end
						return anchor.Position
					end

					return arg
				end

				return arg
			end

			return arg
		end

		spilled3.tbl15.ChooseGoal = chooseGoal

		spilled3.tbl15.Pull = function(arg)
			-- proto t3370
			local enemies = workspace:FindFirstChild("Enemies")
			local anchor = spilled3.tbl15.Anchor

			if enemies then
				if anchor then
					if isnetworkowner then
						for _, child in ipairs(enemies:GetChildren()) do
							if child.Name == arg and not spilled3.fn72(child) then
								local humanoidRootPart = child:FindFirstChild("HumanoidRootPart")

								if humanoidRootPart and (humanoidRootPart.Position - anchor.Position).Magnitude < spilled3.tbl15.Radius and isnetworkowner(humanoidRootPart) then
									humanoidRootPart.CFrame = anchor
									humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
									humanoidRootPart.AssemblyAngularVelocity = Vector3.zero
								end
							end
						end

						return
					end

					return
				end

				return
			end
		end

		spilled3.tbl15.Start = function(instance2)
			-- proto t452
			spilled3.tbl15.UpdateAnchor(instance2)
			local name = instance2.Name
			local flag2

			return RunService.Heartbeat:Connect(function()
				-- proto t5639
				local ok, result = pcall(spilled3.tbl15.Pull, name)

				if not ok and not flag2 then
					flag2 = true
					warn("Bring Mobs Failed: " .. tostring(result))
					return
				end
			end)
		end

		spilled3.tbl15.FindSecond = function(instance2)
			-- proto t3180
			local enemies = workspace:FindFirstChild("Enemies")
			local humanoidRootPart = instance2.FindFirstChild(instance2, "HumanoidRootPart")

			if enemies then
				if humanoidRootPart then
					local secondRange = spilled3.tbl15.SecondRange
					local v

					for _, child in ipairs(enemies:GetChildren()) do
						if child ~= instance2 and child.Name == instance2.Name and not spilled3.fn72(child) then
							local humanoidRootPart2 = child:FindFirstChild("HumanoidRootPart")

							if humanoidRootPart2 then
								local magnitude = (humanoidRootPart2.Position - humanoidRootPart.Position).Magnitude

								if magnitude and magnitude < secondRange then
									secondRange = magnitude
									v = child
								end
							end
						end
					end

					return v
				end

				return nil
			end

			return nil
		end

		local function fn98(arg)
			-- proto t3380
			local instance2, humanoid = fn38()

			if humanoid then
				if not (humanoid.Health > 0) then
					return false, "Equip Failed: No Character"
				end
				local tool = instance2:FindFirstChildOfClass("Tool")
				if tool and tool:GetAttribute("WeaponType") == arg then
					return true
				end
				local backpack = localPlayer:FindFirstChildOfClass("Backpack")
				local children

				if backpack then
					children = backpack:GetChildren() or {}
				else
					children = {}
				end

				for _, child in ipairs(children) do
					if child:IsA("Tool") then
						if child:GetAttribute("WeaponType") ~= arg then
							continue
						end
						humanoid:EquipTool(child)
						if child.Parent ~= instance2 then
							return false, "Equip Failed: Not Equipped"
						end
						return true
					end
				end

				return false, "Equip Failed: No Weapon"
			end

			return false, "Equip Failed: No Character"
		end

		local function fn99()
			-- proto t3618
			if spilled3.tbl19.Modules then
				return spilled3.tbl19.Modules
			end
			local modules = ReplicatedStorage:WaitForChild("Modules")
			local Net = require(modules:WaitForChild("Net"))

			spilled3.tbl19.Modules = {
				CombatUtil = require(modules:WaitForChild("CombatUtil")),
				Global = require(ReplicatedStorage:WaitForChild("Global")),
				RegisterAttack = Net:RemoteEvent("RegisterAttack"),
			}

			return spilled3.tbl19.Modules
		end

		local function fn100(arg, arg2)
			-- proto t353
			local v = fn99()
			local instance2, v2 = fn38()
			local tool = instance2:FindFirstChildOfClass("Tool")
			local weaponName = v.CombatUtil:GetWeaponName(tool)
			spilled3.tbl19.ComboIndex = spilled3.tbl19.ComboIndex % math.clamp(#v.CombatUtil:GetWeaponData(weaponName).Moveset.Basic, 1, spilled3.tbl14.MaxComboIndex) + 1
			local instance3 = (v.CombatUtil:GetMovesetAnimCache(v2) or {})[v.CombatUtil:GetPureWeaponName(weaponName) .. "-basic" .. spilled3.tbl19.ComboIndex]
			local fallbackSwingLength = spilled3.tbl14.FallbackSwingLength

			if instance3 and instance3.Length > 0 then
				fallbackSwingLength = instance3.Length / (instance3:GetAttribute("SpeedMult") or 1)
			end

			v.RegisterAttack:FireServer(fallbackSwingLength, spilled3.tbl19.ComboIndex)
			local list = {}

			if arg2 then
				local v3 = spilled3.fn71(arg2)

				if v3 and not spilled3.fn72(arg2) then
					table.insert(list, { arg2, v3 })
				end
			end

			v.Global.SendHitsToServer(arg, list)
		end

		spilled2.fn73 = function(instance2, arg)
			-- proto t908
			local v = spilled3.fn71(instance2)

			if v then
				if spilled3.fn72(instance2) then
					return false, "Attack Failed: No Target"
				end

				if instance2:IsDescendantOf(workspace) then
					local num6 = fn39()

					if num6 then
						if not (spilled3.tbl14.Range < (v.Position - num6).Magnitude) then
							local v2, v3 = fn98(spilled3.tbl14.WeaponType)

							if v2 then
								local ok, result = pcall(fn100, v, arg)
								if ok then
									return true
								end
								warn("Attack Failed: Swing Error " .. tostring(result))
								return false, "Attack Failed: Swing Error"
							end

							return false, v3
						end

						return false, "Attack Failed: Out Of Range"
					end

					return false, "Attack Failed: No Character"
				end

				return false, "Attack Failed: No Target"
			end

			return false, "Attack Failed: No Target"
		end

		spilled2.fn74 = function()
			-- proto t1074
			local v, humanoid, v2 = fn38()

			if humanoid then
				if v2 then
					if not (humanoid.Health > 0) then
						fn37(nil)
						return
					end
					fn37(v2.Position, { Speed = track.Speed, Height = 0 })
					return
				end

				fn37(nil)
				return
			end

			fn37(nil)
		end

		spilled3.fn75 = function(arg, callback, arg2, arg3)
			-- proto t1789
			local connection = arg2 and spilled3.tbl15.Start(arg)
			local character = localPlayer.Character
			local str
			local exitTo

			while true do
				if spilled3.fn72(arg) then
					exitTo = 1
					break
				else
					if callback() then
						exitTo = 1
						break
					else
						local v, humanoid = fn38()

						if v == character and humanoid and humanoid.Health > 0 then
							local v2 = spilled3.fn71(arg)
							local v3

							if v2 then
								local v4

								if arg2 then
									v4 = spilled3.tbl15.ChooseGoal(arg, v2) or v2
								else
									v4 = v2
								end

								fn37(v4, { Speed = track.Speed, Height = arg3 or spilled3.tbl14.HoverHeight })

								if arg2 then
									v3 = spilled3.tbl15.FindSecond(arg) or nil
								else
									v3 = nil
								end
							elseif arg2 then
								v3 = spilled3.tbl15.FindSecond(arg) or nil
							else
								v3 = nil
							end

							local v4, v5 = spilled2.fn73(arg, v3)

							if not v4 then
								str = v5
							end

							task.wait(spilled3.tbl14.SwingInterval)
							continue
						end
					end

					break
				end
			end

			if exitTo == 1 then
				if connection then
					connection:Disconnect()
				end
			else
				str = "Fight Stopped: Player Died"

				if connection then
					connection:Disconnect()
					spilled2.fn74()
					return spilled3.fn72(arg), str
				end
			end

			spilled2.fn74()
			return spilled3.fn72(arg), str
		end

		spilled3.fn76 = function(instance2)
			-- proto t3071
			local humanoidRootPart = instance2.FindFirstChild(instance2, "HumanoidRootPart")
			local num6 = fn39()

			if humanoidRootPart then
				if num6 then
					if not ((humanoidRootPart.Position - num6).Magnitude <= tbl.BossArriveStuds) then
						tbl2.Stage = "Going To " .. instance2.Name
						local v = fn43()
						local v2, v3 = spilled3.fn57(humanoidRootPart.Position, spilled3.tbl14.HoverHeight, v)

						if getgenv().LeicaTravel ~= v then
							if v2 then
								return true
							end
						else
							getgenv().LeicaTravel = nil
							if v2 then
								return true
							end
						end

						tbl2.Stage = "Boss Travel Failed"
						warn(tostring(v3))
						fn11(tostring(v3))
						return false
					end

					return true
				end

				return false
			end

			return false
		end

		local function fn101(instance2, instance3)
			-- proto t642
			local name = instance2.Name
			tbl2.Stage = "Fighting " .. name

			local v, v2 = spilled3.fn75(instance2, function()
				-- proto t5651
				return not screenGui.Parent
			end)

			if v then
				tbl2.Stage = instance2.Name .. " Down - Checking " .. instance3.Name
				task.wait(tbl.DropCheckSeconds)
				if fn14(instance3.Name, instance3.Type) then
					fn11(instance3.Name .. " Obtained")
					return
				end
				tbl2.NextHopAt = 0
				return
			end

			if v2 then
				warn(tostring(v2))
				return
			end
		end

		spilled3.fn77 = function(num6, stage)
			-- proto t3871
			local settleSeconds = tbl.SettleSeconds

			if not (os.clock() - num6 < settleSeconds) then
				local nextHopAt = tbl2.NextHopAt

				if not (os.clock() < nextHopAt) then
					local hopRetrySeconds = tbl.HopRetrySeconds
					tbl2.NextHopAt = os.clock() + hopRetrySeconds
					return true
				end

				return false
			end

			tbl2.Stage = stage
			return false
		end

		spilled.fn78 = function(instance2, arg)
			-- proto t2933
			local v = fn19(instance2.Boss)

			if v then
				if spilled3.fn76(v) then
					fn101(v, instance2)
					return
				end
				return
			end

			local name = instance2.Name
			if spilled3.fn77(arg, "Missing " .. name .. " - Checking Boss") then
				fn35(instance2.FeedName)
				return
			end
		end

		local function fn102(arg)
			-- proto t2296
			local ok, result = pcall(commF.InvokeServer, commF, "RaceV4Progress", arg)

			if not ok then
				warn("Sealed King Failed: " .. arg .. " Error " .. tostring(result))
			end

			local RaceV4Progress = fn21("RaceV4Progress")

			if RaceV4Progress then
				local progressCode = tonumber(RaceV4Progress[1])
				if progressCode then
					tbl2.ProgressCode = progressCode
					return
				end
			end
		end

		spilled2.fn79 = function()
			-- proto t2466
			local map = workspace:FindFirstChild("Map")
			local mapStash = ReplicatedStorage:FindFirstChild("MapStash")
			local templeOfTime = mapStash and mapStash:FindFirstChild("Temple of Time")

			if map and templeOfTime then
				if map:FindFirstChild("Temple of Time") then
					return
				end
				templeOfTime.Parent = map

				localPlayer.CharacterAdded:Once(function()
					-- proto t5663
					if templeOfTime.Parent ~= map then
						return
					end
					templeOfTime.Parent = mapStash
				end)

				return
			end
		end

		spilled.fn80 = function()
			-- proto t2913
			local progressCode = tbl2.ProgressCode

			if progressCode ~= 0 then
				if progressCode ~= 1 then
					if progressCode == 3 then
						tbl2.Stage = "Sealed King - Continue"
						fn102("Continue")
						return
					end

					tbl2.Stage = "Going To Great Tree"
					local v = fn43()
					local v2, v3 = spilled3.fn57(tbl.GreatTreePosition, 0, v)

					if getgenv().LeicaTravel ~= v then
						if v2 then
							fn37(nil)
							spilled2.fn79()
							tbl2.Stage = "Sealed King - Teleport"
							fn102("Teleport")
							return
						end
					else
						getgenv().LeicaTravel = nil

						if v2 then
							fn37(nil)
							spilled2.fn79()
							tbl2.Stage = "Sealed King - Teleport"
							fn102("Teleport")
							return
						end
					end

					tbl2.Stage = "Great Tree Travel Failed"
					warn(tostring(v3))
					fn11(tostring(v3))
					return
				end

				tbl2.Stage = "Sealed King - Begin"
				fn102("Begin")
				return
			end

			tbl2.Stage = "Sealed King Locked"
		end

		spilled.n34 = spilled.n30 - 165723704

		local tbl20 = {
			BlueFlower = { PartName = "Flower1", ToolName = "Flower 1" },
			RedFlower = { PartName = "Flower2", ToolName = "Flower 2" },
			YellowToolName = "Flower 3",
			YellowMobName = "Swan Pirate",
			TouchSeconds = 10,
			ClaimSeconds = 1,
			CheckSeconds = 5,
			States = { NoBeli = -1, Offer = 0, Searching = 1, Payment = 2 },
		}

		spilled3.fn81 = function(arg)
			-- proto t2257
			local character = localPlayer.Character
			local backpack = localPlayer:FindFirstChildOfClass("Backpack")
			local flag2

			if character ~= nil then
				flag2 = character:FindFirstChild(arg) ~= nil

				if not flag2 then
					flag2 = backpack ~= nil
					if flag2 then
						return backpack:FindFirstChild(arg) ~= nil
					end
				end
			else
				flag2 = backpack ~= nil
				if flag2 then
					return backpack:FindFirstChild(arg) ~= nil
				end
			end

			return flag2
		end

		local function fn103(arg)
			-- proto t1449
			local instance2 = workspace:FindFirstChild(arg)
			if instance2 and instance2:IsA("BasePart") and instance2.Transparency < 1 then
				return instance2
			end
			return nil
		end

		local function fn104(arg, instance2)
			-- proto t4090
			tbl2.Stage = "V2 - Taking " .. arg.ToolName
			local v = fn43()
			local v2, v3 = spilled3.fn57(instance2.Position, 0, v)
			local touchSeconds, n35, v4, v5, v6

			if getgenv().LeicaTravel ~= v then
				if v2 then
					fn37(nil)
					touchSeconds = tbl20.TouchSeconds
					n35 = os.clock() + touchSeconds

					while true do
						local v7 = spilled3.fn81(arg.ToolName)

						if v7 then
							break
						else
							if os.clock() < n35 and instance2.Parent then
								v4, v5, v6 = fn38()

								if v6 and firetouchinterest then
									firetouchinterest(v6, instance2, 0)
									firetouchinterest(v6, instance2, 1)
								end

								task.wait(0.2)
								continue
							end

							break
						end
					end

					return
				end
			else
				getgenv().LeicaTravel = nil

				if v2 then
					fn37(nil)
					touchSeconds = tbl20.TouchSeconds
					n35 = os.clock() + touchSeconds

					while not spilled3.fn81(arg.ToolName) do
						if os.clock() < n35 and instance2.Parent then
							v4, v5, v6 = fn38()

							if v6 and firetouchinterest then
								firetouchinterest(v6, instance2, 0)
								firetouchinterest(v6, instance2, 1)
							end

							task.wait(0.2)
							continue
						end

						break
					end

					return
				end
			end

			warn(tostring(v3))
		end

		spilled2.fn82 = function(arg, num6, arg2)
			-- proto t532
			local enemies = workspace:FindFirstChild("Enemies")
			local huge, v, magnitude

			if num6 then
				if enemies then
					if num6 then
						huge = math.huge
						v = nil

						for _, child in ipairs(enemies:GetChildren()) do
							if child ~= arg2 and child.Name == arg and not spilled3.fn72(child) and spilled3.fn71(child) ~= nil then
								magnitude = (fn40(child) - num6).Magnitude

								if magnitude < huge then
									huge = magnitude
									v = child
								end
							end
						end

						return v
					end

					return nil
				end
			else
				num6 = fn39()

				if enemies then
					if num6 then
						huge = math.huge
						v = nil

						for _, child in ipairs(enemies:GetChildren()) do
							if child ~= arg2 and child.Name == arg and not spilled3.fn72(child) and spilled3.fn71(child) ~= nil then
								magnitude = (fn40(child) - num6).Magnitude

								if magnitude < huge then
									huge = magnitude
									v = child
								end
							end
						end

						return v
					end

					return nil
				end
			end

			return nil
		end

		spilled2.fn83 = function(arg)
			-- proto t3270
			local instance2 = workspace:FindFirstChild("_WorldOrigin")
			instance2 = instance2 and instance2:FindFirstChild("EnemySpawns")
			local str = arg .. " ["

			if instance2 then
				for _, child in ipairs(instance2:GetChildren()) do
					if child.Name:sub(1, #str) ~= str then
						continue
					end
					return fn40(child)
				end

				return nil
			end

			return nil
		end

		local function fn105()
			-- proto t3111
			local yellowMobName = tbl20.YellowMobName
			local v = spilled2.fn82(yellowMobName)

			if v then
				if spilled3.fn76(v) then
					tbl2.Stage = "V2 - Farming " .. yellowMobName

					spilled3.fn75(v, function()
						-- proto t5675
						local parent2 = screenGui.Parent
						local flag2 = not parent2
						if parent2 then
							return (spilled3.fn81(tbl20.YellowToolName))
						end
						return flag2
					end, true)

					return 0
				end

				return
			end

			local v2 = spilled2.fn83(yellowMobName)

			if v2 then
				tbl2.Stage = "V2 - Going To " .. yellowMobName
				local v3 = fn43()
				spilled3.fn57(v2, spilled3.tbl14.HoverHeight, v3)
				if getgenv().LeicaTravel ~= v3 then
					return
				end
				getgenv().LeicaTravel = nil
				return
			end

			tbl2.Stage = "V2 - No " .. yellowMobName .. " Spawn"
		end

		local function fn106()
			-- proto t1182
			local v = spilled3.fn81(tbl20.BlueFlower.ToolName) and spilled3.fn81(tbl20.RedFlower.ToolName) and spilled3.fn81(tbl20.YellowToolName)
			local flag2 = tbl2.AlchemistState == tbl20.States.Searching
			local alchemistCheckedAt = tbl2.AlchemistCheckedAt
			local flag3 = os.clock() - alchemistCheckedAt < tbl20.CheckSeconds
			if flag2 and flag3 and not v then
				return tbl2.AlchemistState
			end
			local ok, alchemistState = pcall(commF.InvokeServer, commF, "Alchemist", "1")
			tbl2.AlchemistCheckedAt = os.clock()

			if ok then
				alchemistState = alchemistState or nil
			else
				alchemistState = nil
				tbl2.AlchemistState = alchemistState
				return tbl2.AlchemistState
			end

			tbl2.AlchemistState = alchemistState
			return tbl2.AlchemistState
		end

		spilled.fn84 = function(arg)
			-- proto t3783
			local states = tbl20.States
			local v = fn106()

			if v ~= nil then
				if v ~= states.NoBeli then
					if v ~= states.Offer then
						if v == states.Payment then
							tbl2.Stage = "V2 - Claiming"
							pcall(commF.InvokeServer, commF, "Alchemist", "3")
							tbl2.AlchemistState = nil
							task.wait(tbl20.ClaimSeconds)
							tbl2.RaceTier = fn16() or tbl2.RaceTier
							return
						end

						if v ~= states.Searching then
							tbl2.Stage = "V2 - Unexpected State " .. tostring(v)
							return
						end
						local blueFlower = tbl20.BlueFlower

						if spilled3.fn81(blueFlower.ToolName) then
							local redFlower = tbl20.RedFlower

							if spilled3.fn81(redFlower.ToolName) then
								if spilled3.fn81(tbl20.YellowToolName) then
									tbl2.Stage = "V2 - Turning In Flowers"
									tbl2.AlchemistState = nil
									return nil
								end

								return fn105()
							end

							local v2 = fn103(redFlower.PartName)
							if v2 then
								fn104(redFlower, v2)
								return
							end
							tbl2.Stage = "V2 - Waiting Red Flower"
							return
						end

						local v2 = fn103(blueFlower.PartName)
						if v2 then
							fn104(blueFlower, v2)
							return
						end

						if spilled3.fn77(arg, "V2 - Checking Blue Flower") then
							tbl2.Stage = "V2 - Hopping For Blue Flower"
							fn32()
							return
						end

						return
					end

					tbl2.Stage = "V2 - Accepting Quest"
					pcall(commF.InvokeServer, commF, "Alchemist", "2")
					tbl2.AlchemistState = nil
					return
				end

				tbl2.Stage = "Need V2 - Need Beli"
				return
			end

			tbl2.Stage = "V2 - Quest Check Failed"
		end

		spilled.n26 = spilled.n29 - num5 + num5

		spilled3.tbl16 = {
			States = { Done = -2, NoBeli = -1, Offer = 0, Searching = 1, Payment = 2 },
			CheckSeconds = 5,
			ClaimSeconds = 1,
			HumanBosses = { "Diamond", "Jeremy", "Orbitus" },
			ChestTag = "_ChestTagged",
			ChestRange = 20000,
			ChestRetrySeconds = 60,
			TouchSeconds = 3,
			ChestSpeed = 350,
			ChestNearStuds = 50,
			FruitType = "PhysicalMoveset",
			FruitLoadSeconds = 5,
		}

		spilled.fn85 = function()
			-- proto t2823
			local flag2 = tbl2.WenlocktoadState == spilled3.tbl16.States.Searching
			local wenlocktoadCheckedAt = tbl2.WenlocktoadCheckedAt
			local flag3 = os.clock() - wenlocktoadCheckedAt < spilled3.tbl16.CheckSeconds
			if flag2 and flag3 then
				return tbl2.WenlocktoadState
			end
			local ok, wenlocktoadState = pcall(commF.InvokeServer, commF, "Wenlocktoad", "1")
			tbl2.WenlocktoadCheckedAt = os.clock()

			if ok then
				wenlocktoadState = wenlocktoadState or nil
			else
				wenlocktoadState = nil
				tbl2.WenlocktoadState = wenlocktoadState
				return tbl2.WenlocktoadState
			end

			tbl2.WenlocktoadState = wenlocktoadState
			return tbl2.WenlocktoadState
		end

		spilled.fn86 = function(arg)
			-- proto t966
			for _, key in ipairs(spilled3.tbl16.HumanBosses) do
				if tbl2.KilledBosses[key] then
					continue
				end

				if fn19(key) then
					continue
				end

				if spilled3.fn77(arg, "V3 - Missing " .. key) then
					tbl2.Stage = "V3 - Missing " .. key .. " - Hopping"
					fn32()
					return
				end

				return
			end

			local exitTo
			local flag2, selectedBossName -- Giữ tên đã chọn sau vòng lặp.

			for _, key in ipairs(spilled3.tbl16.HumanBosses) do
				local v = tbl2.KilledBosses[key]; selectedBossName = key
				flag2 = not v

				if v then
					if flag2 then
						exitTo = 1
						break
					end
				else
					flag2 = fn19(key)
					if flag2 then
						exitTo = 1
						break
					end
				end
			end

			if exitTo == 1 then
				if spilled3.fn76(flag2) then
					tbl2.Stage = "V3 - Fighting " .. selectedBossName

					tbl2.KilledBosses[selectedBossName] = spilled3.fn75(flag2, function()
						-- proto t5687
						return not screenGui.Parent
					end) or nil

					tbl2.WenlocktoadState = nil
					return
				end

				return
			end

			if spilled3.fn77(arg, "V3 - Checking Bosses") then
				tbl2.Stage = "V3 - Hopping For Bosses"
				fn32()
				return
			end
		end

		local function fn107(instance2)
			-- proto t4050
			if instance2.IsDescendantOf(instance2, workspace) then
				local flag2 = instance2:GetAttribute("IsDisabled") ~= true
				if flag2 then
					return instance2:FindFirstChildOfClass("TouchTransmitter") ~= nil
				end
				return flag2
			end

			local v = instance2.IsDescendantOf(instance2, ReplicatedStorage)
			if v then
				return instance2:GetAttribute("IsDisabled") ~= true
			end
			return v
		end

		spilled2.fn87 = function(callback)
			-- proto t691
			local num6 = fn39()

			if num6 then
				local chestRange = spilled3.tbl16.ChestRange
				local v = table.pack(CollectionService:GetTagged(spilled3.tbl16.ChestTag))
				v.n = 1 + v.n - 1
				table.move(v, 1, v.n, 1, v)
				local v2

				for _, key in ipairs(table.unpack(v, 1, v.n)) do
					local isBasePart = key:IsA("BasePart")

					if isBasePart then
						isBasePart = os.clock() >= (tbl2.ChestRetryAt[key] or 0)

						if isBasePart then
							isBasePart = fn107(key)

							if isBasePart then
								isBasePart = callback == nil
								if isBasePart and not isBasePart or not isBasePart and not callback(key) then
									continue
								end
							elseif not isBasePart then
								continue
							end
						elseif not isBasePart then
							continue
						end
					elseif not isBasePart then
						continue
					end

					local magnitude = (key.Position - num6).Magnitude

					if magnitude and magnitude < chestRange then
						chestRange = magnitude
						v2 = key
					end
				end

				return v2
			end

			return nil
		end

		spilled2.fn88 = function(arg, arg2)
			-- proto t94
			arg = arg or "V3"
			local instance2 = spilled2.fn87(arg2)

			if instance2 then
				tbl2.Stage = arg .. " - Taking Chest"
				local v = fn43()
				local num6 = fn39()
				local v2, v3

				if num6 then
					local vector = num6 - instance2.Position

					if not (spilled3.tbl16.ChestNearStuds < vector.Magnitude) then
						v2, v3 = spilled3.fn57(instance2.Position, 0, v)
					else
						v2, v3 = spilled3.fn57(instance2.Position + vector.Unit * spilled3.tbl16.ChestNearStuds, 0, v, spilled3.tbl16.ChestSpeed)

						if v2 then
							v2, v3 = spilled3.fn57(instance2.Position, 0, v)
						end
					end
				else
					v2, v3 = spilled3.fn57(instance2.Position, 0, v)
				end

				if getgenv().LeicaTravel == v then
					getgenv().LeicaTravel = nil
				end

				local chestRetrySeconds = spilled3.tbl16.ChestRetrySeconds
				tbl2.ChestRetryAt[instance2] = os.clock() + chestRetrySeconds

				if v2 then
					fn37(nil)
					local touchSeconds = spilled3.tbl16.TouchSeconds
					local n35 = os.clock() + touchSeconds

					while os.clock() < n35 do
						if instance2:IsDescendantOf(workspace) and fn107(instance2) then
							local v4, v5, v6 = fn38()

							if v6 and firetouchinterest then
								firetouchinterest(v6, instance2, 0)
								firetouchinterest(v6, instance2, 1)
							end

							task.wait(0.2)
							continue
						end

						break
					end

					tbl2.WenlocktoadState = nil
					return true
				end

				warn(tostring(v3))
				return false
			end

			tbl2.Stage = arg .. " - Waiting Chests"
			return false
		end

		local function fn108(arg)
			-- proto t2147
			local tbl21 = { localPlayer.Character, localPlayer:FindFirstChildOfClass("Backpack") }

			for i = 1, 2 do
				local instance2 = tbl21[i]
				local children

				if instance2 then
					children = instance2:GetChildren() or {}
				else
					children = {}
				end

				for _, child in ipairs(children) do
					if child:IsA("Tool") then
						local attribute = child:GetAttribute("OriginalName")

						if attribute then
							if arg ~= nil then
								if attribute ~= arg then
									continue
								end
								return child
							end

							return child
						end
					end
				end
			end

			return nil
		end

		local function fn109()
			-- proto t3400
			local itemReplicationService = ReplicatedStorage:WaitForChild("ItemReplicationService")
			local module = require(itemReplicationService)
			local KEYS = require(itemReplicationService:WaitForChild("KEYS"))
			local ItemId = require(ReplicatedStorage.Economy.ItemId)
			local tbl21 = {}
			local v = table.pack(module:GetItems(KEYS.QUANTITY))
			v.n = 1 + v.n - 1
			table.move(v, 1, v.n, 1, v)

			for _, v2 in ipairs(table.unpack(v, 1, v.n)) do
				local ok, result = pcall(function()
					-- proto t5699
					return ItemId.getDataFromId(v2.ItemId):unwrap()
				end)

				if ok and result.Type == spilled3.tbl16.FruitType and type(v2.Value) == "number" and v2.Value > 0 then
					tbl21[result.StorageKey] = true
				end
			end

			return tbl21
		end

		local function fn110()
			-- proto t4040
			local ok, list = pcall(commF.InvokeServer, commF, "GetFruits", false)
			local ok2, tbl21 = pcall(fn109)

			if ok then
				if type(list) ~= "table" then
					return nil
				end

				if ok2 then
					local v, v2, v3 = ipairs(list)
					local huge = math.huge
					local name

					for _, instance2 in v, v2, v3 do
						local num6 = tonumber(instance2.Price)
						if fn108(instance2.Name) == nil and tbl21[instance2.Name] ~= true then
							continue
						end

						if num6 and num6 < huge then
							name = instance2.Name
							huge = num6
						end
					end

					return name
				end

				return nil
			end

			return nil
		end

		spilled2.fn89 = function()
			-- proto t2426
			local v = fn110()

			if v then
				tbl2.Stage = "V3 - Giving " .. v

				if not fn108(v) then
					pcall(commF.InvokeServer, commF, "LoadFruit", v)
				end

				local fruitLoadSeconds = spilled3.tbl16.FruitLoadSeconds
				local n35 = os.clock() + fruitLoadSeconds
				local v2 = fn108(v)

				while not v2 do
					if os.clock() < n35 then
						task.wait(0.25)
						v2 = fn108(v)
						continue
					end

					break
				end

				local v3, humanoid = fn38()

				if v2 then
					if humanoid then
						humanoid:EquipTool(v2)
						task.wait(0.5)
						pcall(commF.InvokeServer, commF, "Wenlocktoad", "3")
						tbl2.WenlocktoadState = nil
						return
					end

					tbl2.Stage = "V3 - Fruit Load Failed"
					return
				end

				tbl2.Stage = "V3 - Fruit Load Failed"
				return
			end

			tbl2.Stage = "V3 - No Fruit To Give"
		end

		spilled3.tbl17 = {
			ZonePosition = Vector3.new(-64, 34, 6348),
			ZoneStuds = 400,
			FindStuds = 2000,
			FightStuds = 400,
			FlySpeed = 350,
			StandHeight = 100,
			StandStuds = 100,
			DeepHeight = 140,
			AimHeight = 40,
			SurfaceMiddle = -60,
			SurfaceStuds = 175,
			DodgeHeight = 600,
			DodgeLimit = 10,
		}

		spilled4.dodgeDelays = { ["rbxassetid://8708221792"] = 1.9 }
		spilled4.dodgeDelays["rbxassetid://8708222556"] = 0.7
		spilled3.tbl17.DodgeDelays = spilled4.dodgeDelays
		spilled3.tbl17.AimMinStuds = 0.01
		spilled3.tbl17.EventStuds = 2000
		spilled3.tbl17.EventFolders = { "Enemies", "Boats", "NPCs" }

		spilled3.tbl17.EventNames = {
			piratebrigade = true,
			pirategrandbrigade = true,
			terrorshark = true,
			fishboat = true,
		}

		spilled4.n35 = bit32.band(num4, 4294967295)
		spilled4.n36 = bit32.band(1433954313, 65535) -- Đối chiếu thanh ghi 218/262
		spilled4.n37 = bit32.rshift(1433954313, 16)
		spilled4.n38 = bit32.band(spilled4.n35, 65535)
		spilled4.n39 = bit32.band(spilled4.n36 * spilled4.n38 + bit32.lshift(bit32.band(spilled4.n36 * bit32.rshift(spilled4.n35, 16) + spilled4.n37 * spilled4.n38, 65535), 16), 4294967295)
		spilled.n27 = spilled4.n39 % 4294967296 - spilled4.n39 % 4294967296 % 1
		spilled3.tbl17.EscapeHeight = 2000
		spilled3.tbl17.HopWaitSeconds = 300
		spilled3.tbl17.MobStuds = 500
		spilled3.tbl17.WeaponTypes = { "Blox Fruit", "Sword", "Gun", "Melee" }
		spilled3.tbl17.SkillKeys = { "Z", "X", "C", "V", "F" }
		spilled3.tbl17.HoldSeconds = 0.1
		spilled3.tbl17.ReleaseSeconds = 0.05
		spilled3.tbl17.EquipWaitSeconds = 0.5
		spilled3.tbl17.EquipSettleSeconds = 0.05
		spilled4.n40 = spilled.n34 + num3
		spilled2.n28 = spilled4.n40 % 4294967296 - spilled4.n40 % 4294967296 % 1
		spilled3.tbl17.SkipSeconds = 1
		spilled3.tbl17.LockedSkipSeconds = 300
		spilled3.tbl17.StepDelay = 0.1
		spilled3.tbl17.AimBinding = "LeicaSkillAim"

		spilled3.tbl17.ReadSkillLevels = function(instance2)
			-- proto t2416
			local movesetModules = localPlayer.PlayerGui:FindFirstChild("MovesetModules")

			if movesetModules then
				local instance3 = movesetModules:FindFirstChild(instance2.Name)

				if instance3 then
					local legacyDataAggregate = instance3.FindFirstChild(instance3, "LegacyDataAggregate")

					if legacyDataAggregate then
						if legacyDataAggregate:IsA("ModuleScript") then
							local ok, result = pcall(require, legacyDataAggregate)

							if ok then
								if type(result) ~= "table" then
									return nil
								end

								if type(result.Lvl) ~= "table" then
									return nil
								end
								return result.Lvl
							end

							return nil
						end

						return nil
					end
				end
			end

			return nil
		end

		spilled3.tbl17.ReadMastery = function(instance2)
			-- proto t2336
			local level = instance2.FindFirstChild(instance2, "Level")
			local num6 = tonumber(instance2:GetAttribute("Level"))

			if not num6 then
				if level and level:IsA("ValueBase") then
					num6 = tonumber(level.Value)
					if num6 then
						return num6
					end
				end

				return nil
			end

			return num6
		end

		spilled3.tbl17.HasUnlockedSkill = function(arg)
			-- proto t1699
			local skillLevels = spilled3.tbl17.ReadSkillLevels(arg)
			local mastery = spilled3.tbl17.ReadMastery(arg)

			if skillLevels then
				if mastery then
					for _, key in ipairs(spilled3.tbl17.SkillKeys) do
						local num6 = tonumber(skillLevels[key])

						if num6 then
							if not (num6 <= mastery) then
								continue
							end
							return true
						end
					end

					return false
				end

				return true
			end

			return true
		end

		spilled3.tbl18 = {
			Modules = nil,
			WatchedBeast = nil,
			WatchConnection = nil,
			DodgeTracks = {},
			SkipUntil = {},
			WaitStartedAt = nil,
		}

		local function fn111(instance2)
			-- proto t710
			local healthBBG = instance2.FindFirstChild(instance2, "HealthBBG")

			if healthBBG then
				local textLabel = healthBBG:FindFirstChildWhichIsA("TextLabel", true)

				if textLabel then
					local text = string.match(textLabel.Text, "^([%d,]+)/")
					if text then
						local text2 = string.gsub(text, ",", "")
						return tonumber(text2)
					end
				end
			end

			return nil
		end

		spilled2.fn90 = function(instance2)
			-- proto t512
			local flag2 = instance2.Parent ~= nil

			if flag2 then
				flag2 = instance2:FindFirstChild("HumanoidRootPart") ~= nil
				if flag2 then
					return fn111(instance2) ~= 0
				end
			end

			return flag2
		end

		spilled2.fn91 = function(num6)
			-- proto t472
			local seaBeasts = workspace:FindFirstChild("SeaBeasts")
			local children

			if seaBeasts then
				children = seaBeasts:GetChildren() or {}
			else
				children = {}
			end

			local findStuds = spilled3.tbl17.FindStuds
			local v

			for _, child in ipairs(children) do
				if spilled2.fn90(child) then
					local magnitude = (child.HumanoidRootPart.Position - num6).Magnitude

					if magnitude and magnitude < findStuds then
						findStuds = magnitude
						v = child
					end
				end
			end

			return v
		end

		local function fn112(model)
			-- proto t2008
			if model.FindFirstChild(model, "Owner") then
				return nil
			end
			local engine = model.FindFirstChild(model, "Engine")
			local health = model:FindFirstChild("Health")

			if engine and engine:IsA("BasePart") and health and health:IsA("ValueBase") then
				if health.Value > 0 then
					local position = engine.Position
					if position then
						return position
					end
				end

				return nil
			end

			local lower = string.lower
			local text = string.gsub(model.Name, "[%s_%-]", "")

			if spilled3.tbl17.EventNames[lower(text)] then
				if spilled3.fn72(model) and model:FindFirstChildOfClass("Humanoid") then
					return nil
				end
				local ok, result = pcall(model.GetPivot, model)

				if ok then
					local position = result.Position
					if position then
						return position
					end
				end

				return nil
			end

			return nil
		end

		spilled2.fn92 = function(arg)
			-- proto t3598
			local list = { workspace }

			for _, eventFolder in ipairs(spilled3.tbl17.EventFolders) do
				local v = workspace:FindFirstChild(eventFolder)

				if v then
					table.insert(list, v)
				end
			end

			for _, instance2 in ipairs(list) do
				for _, child in ipairs(instance2:GetChildren()) do
					if child:IsA("Model") then
						local v = fn112(child)

						if v then
							local eventStuds = spilled3.tbl17.EventStuds
							if not (fn41(v, arg) < eventStuds) then
								continue
							end
							return child.Name
						end
					end
				end
			end

			return nil
		end

		spilled3.tbl17.FindMob = function(num6)
			-- proto t1709
			local enemies = workspace:FindFirstChild("Enemies")
			local mobStuds = spilled3.tbl17.MobStuds
			local children

			if enemies then
				children = enemies:GetChildren() or {}
			else
				children = {}
			end

			local v, v2, v3 = ipairs(children)
			local v4

			for _, v5 in v, v2, v3 do
				local v6 = spilled3.fn72(v5)
				local flag2 = not v6

				if v6 then
					if not flag2 then
						continue
					end
				else
					flag2 = spilled3.fn71(v5)
					if not flag2 then
						continue
					end
				end

				local magnitude = (flag2.Position - num6).Magnitude

				if magnitude and magnitude < mobStuds then
					mobStuds = magnitude
					v4 = v5
				end
			end

			return v4
		end

		spilled2.fn93 = function()
			-- proto t244
			if spilled3.tbl18.WatchConnection then
				spilled3.tbl18.WatchConnection:Disconnect()
			end

			spilled3.tbl18.WatchConnection = nil
			spilled3.tbl18.WatchedBeast = nil
			table.clear(spilled3.tbl18.DodgeTracks)
		end

		local function fn113(track3)
			-- proto t1958
			if track3.Animation then
				local seconds = spilled3.tbl17.DodgeDelays[track3.Animation.AnimationId]

				if seconds then
					task.wait(seconds)

					if track3.IsPlaying then
						local dodgeLimit = spilled3.tbl17.DodgeLimit
						spilled3.tbl18.DodgeTracks[track3] = os.clock() + dodgeLimit
						return
					end

					return
				end
			end
		end

		spilled2.fn94 = function()
			-- proto t3707
			for k, dodgeTrack in pairs(spilled3.tbl18.DodgeTracks) do
				if not k.IsPlaying or dodgeTrack <= os.clock() then
					spilled3.tbl18.DodgeTracks[k] = nil
				end
			end

			return next(spilled3.tbl18.DodgeTracks) ~= nil
		end

		spilled2.fn95 = function(watchedBeast)
			-- proto t3578
			if spilled3.tbl18.WatchedBeast ~= watchedBeast then
				local animator = watchedBeast.FindFirstChildWhichIsA(watchedBeast, "Animator", true)

				if animator then
					spilled2.fn93()
					spilled3.tbl18.WatchedBeast = watchedBeast

					spilled3.tbl18.WatchConnection = animator.AnimationPlayed:Connect(function(arg)
						-- proto t5711
						task.spawn(pcall, fn113, arg)
					end)

					return
				end

				return
			end
		end

		local function fn117(arg)
			-- proto t2326
			local tbl23 = { localPlayer.Character, localPlayer:FindFirstChildOfClass("Backpack") }

			for i = 1, 2 do
				local instance2 = tbl23[i]
				local children

				if instance2 then
					children = instance2:GetChildren() or {}
				else
					children = {}
				end

				for _, child in ipairs(children) do
					if child:IsA("Tool") then
						if child.ToolTip ~= arg then
							continue
						end
						return child
					end
				end
			end

			return nil
		end

		local function fn118(instance2)
			-- proto t2177
			local label2

			if instance2 then
				label2 = instance2.FindFirstChild(instance2, "Title")
				instance2 = instance2.FindFirstChild(instance2, "Cooldown")
			else
				label2 = instance2
			end

			local flag2 = label2 ~= nil

			if flag2 then
				flag2 = instance2 ~= nil

				if flag2 then
					flag2 = instance2.Size.X.Scale == 0
					if flag2 then
						return label2.TextColor3 == Color3.new(1, 1, 1)
					end
				end
			end

			return flag2
		end

		local function fn119(arg, arg2, num6, part)
			-- proto t382
			if not spilled3.tbl18.Modules then
				spilled3.tbl18.Modules = { Global = require(ReplicatedStorage:WaitForChild("Global")), Mouse = require(ReplicatedStorage:WaitForChild("Mouse")) }
			end

			local global = spilled3.tbl18.Modules.Global
			local mouse = spilled3.tbl18.Modules.Mouse
			if type(global.casFunc) ~= "function" then
				error("Skill Failed: No Function")
			end
			local v = Enum.KeyCode[arg2]
			local lookVector = num6 - part.Position
			local magnitude = lookVector.Magnitude
			local tbl23 = spilled3.tbl17

			if magnitude < tbl23.AimMinStuds then
				lookVector = part.CFrame.LookVector
			end

			local cframe = CFrame.lookAt(num6, num6 + lookVector)
			local bindableEvent = Instance.new("BindableEvent")

			local input = {
				KeyCode = v,
				UserInputState = Enum.UserInputState.Begin,
				Changed = bindableEvent.Event,
				Position = UserInputService:GetMouseLocation() - GuiService:GetGuiInset(),
			}

			RunService:BindToRenderStep(spilled3.tbl17.AimBinding, Enum.RenderPriority.First.Value, function()
				-- proto t5723
				mouse.Hit = cframe
			end)

			mouse.Hit = cframe

			local function fn120()
				-- proto t5735
				local ok, result = pcall(global.casFunc, "DevilFruit", Enum.UserInputState.Begin, input, v)
				if ok then
					return
				end
				warn("Skill Failed: " .. tostring(result))
			end

			task.spawn(fn120)
			task.wait(spilled3.tbl17.HoldSeconds)
			mouse.Hit = cframe
			input.UserInputState = Enum.UserInputState.End
			bindableEvent:Fire("UserInputState")
			task.wait(spilled3.tbl17.ReleaseSeconds)
			RunService:UnbindFromRenderStep(spilled3.tbl17.AimBinding)
			bindableEvent:Destroy()
		end

		spilled2.fn114 = function(arg, arg2)
			-- proto t1341 · F195
			local character, humanoid = fn38()
			local gui = localPlayer:FindFirstChildOfClass("PlayerGui")
			local main = gui and gui:FindFirstChild("Main")
			local skills = main and main:FindFirstChild("Skills")
			if not humanoid or not skills then
				return false
			end
			local config = spilled3.tbl17
			local skipUntil = spilled3.tbl18.SkipUntil
			for _, weaponType in ipairs(config.WeaponTypes) do
				local tool = fn117(weaponType)
				if not tool or os.clock() < (skipUntil[tool.Name] or 0) then
					continue
				end
				if not config.HasUnlockedSkill(tool) then
					skipUntil[tool.Name] = os.clock() + config.LockedSkipSeconds
					continue
				end

				local panel = skills:FindFirstChild(tool.Name)
				local ready = panel == nil
				for _, key in ipairs(config.SkillKeys) do
					ready = ready or fn118(panel:FindFirstChild(key))
				end
				if ready and tool.Parent ~= character then
					humanoid:EquipTool(tool)
					panel = skills:WaitForChild(tool.Name, config.EquipWaitSeconds)
					task.wait(config.EquipSettleSeconds)
				end

				local used = false
				for _, key in ipairs(config.SkillKeys) do
					if ready and panel and tool.Parent == character and fn118(panel:FindFirstChild(key)) then
						local ok, result = pcall(fn119, tool, key, arg, arg2)
						if ok then
							used = true
						else
							warn(tostring(result))
						end
					end
				end
				if used then
					return true
				end
				skipUntil[tool.Name] = os.clock() + config.SkipSeconds
			end
			return false
		end

		local function fn121(arg, arg2)
			-- proto t2546
			if not (spilled3.tbl17.SurfaceStuds < math.abs(arg.Y - spilled3.tbl17.SurfaceMiddle)) then
				local vector = Vector3.new(arg2.X - arg.X, 0, arg2.Z - arg.Z)
				local num6, n45

				if not (vector.Magnitude > 1) then
					num6 = Vector3.new(1, 0, 0)
				else
					num6 = vector.Unit

					if not num6 then
						num6 = Vector3.new(1, 0, 0)
						n45 = num6 * spilled3.tbl17.StandStuds
						return Vector3.new(arg.X, spilled3.tbl17.StandHeight, arg.Z) + n45
					end
				end

				n45 = num6 * spilled3.tbl17.StandStuds
				return Vector3.new(arg.X, spilled3.tbl17.StandHeight, arg.Z) + n45
			end

			return Vector3.new(arg.X, spilled3.tbl17.DeepHeight, arg.Z)
		end

		spilled.fn120 = function(character)
			-- proto t2993
			tbl2.Stage = "V3 - Fighting Sea Beast"
			getgenv().LeicaTravel = nil
			spilled2.fn95(character)
			fn44()

			while screenGui.Parent do
				if spilled2.fn90(character) then
					local v, humanoid, v2 = fn38()

					if humanoid and v2 and humanoid.Health > 0 then
						local position = character.HumanoidRootPart.Position
						local vector = fn121(position, v2.Position)
						local v3 = spilled2.fn92(v2.Position)
						local flag2 = v3 ~= nil

						if flag2 then
							if v3 then
								tbl2.Stage = "V3 - Avoiding " .. v3
								vector = Vector3.new(vector.X, spilled3.tbl17.EscapeHeight, vector.Z)
							elseif flag2 then
								tbl2.Stage = "V3 - Fighting Sea Beast"
								vector += Vector3.new(0, spilled3.tbl17.DodgeHeight, 0)
							else
								tbl2.Stage = "V3 - Fighting Sea Beast"
							end
						else
							flag2 = spilled2.fn94()

							if v3 then
								tbl2.Stage = "V3 - Avoiding " .. v3
								vector = Vector3.new(vector.X, spilled3.tbl17.EscapeHeight, vector.Z)
							elseif flag2 then
								tbl2.Stage = "V3 - Fighting Sea Beast"
								vector += Vector3.new(0, spilled3.tbl17.DodgeHeight, 0)
							else
								tbl2.Stage = "V3 - Fighting Sea Beast"
							end
						end

						fn37(vector, { Speed = spilled3.tbl17.FlySpeed, Height = 0 })
						local flag3 = (v2.Position - position).Magnitude <= spilled3.tbl17.FightStuds

						if not flag2 and flag3 then
							spilled2.fn114(Vector3.new(position.X, spilled3.tbl17.AimHeight, position.Z), v2)
						end
					end

					task.wait(spilled3.tbl17.StepDelay)
					continue
				end

				break
			end

			fn37(nil)
			spilled2.fn93()
			tbl2.WenlocktoadState = nil
		end

		local function fn122(arg, stage)
			-- proto t3941
			tbl2.Stage = stage
			getgenv().LeicaTravel = nil
			fn44()
			local tbl23 = { Speed = spilled3.tbl17.FlySpeed, Height = 0 }
			fn37(Vector3.new(arg.Position.X, spilled3.tbl17.EscapeHeight, arg.Position.Z), tbl23)
		end

		local function fn123(humanoid, arg)
			-- proto t3901
			local seatPart = humanoid.SeatPart
			local v, v2 = fn47(nil)
			local flag2 = seatPart ~= nil and seatPart == v2
			local zoneStuds = spilled3.tbl17.ZoneStuds
			local flag3 = fn41(arg.Position, spilled3.tbl17.ZonePosition) <= zoneStuds
			spilled2.fn93()

			if flag2 and flag3 then
				spilled3.tbl18.WaitStartedAt = spilled3.tbl18.WaitStartedAt or os.clock()
				local waitStartedAt = spilled3.tbl18.WaitStartedAt
				local n45 = os.clock() - waitStartedAt
				if not (spilled3.tbl17.HopWaitSeconds <= n45) then
					tbl2.Stage = "V3 - Waiting Sea Beast " .. math.floor(n45) .. "s"
					return
				end
				spilled3.tbl18.WaitStartedAt = nil
				tbl2.Stage = "V3 - No Sea Beast - Hopping"
				fn32()
				return
			end

			tbl2.Stage = "V3 - Sailing To Sea Beast Zone"
			fn37(nil)

			if not flag2 then
				fn44()
			end

			local v3 = fn43()
			local v4, v5 = fn54(spilled3.tbl17.ZonePosition, v3)

			if getgenv().LeicaTravel ~= v3 then
				if v4 then
					return
				end
			else
				getgenv().LeicaTravel = nil
				if v4 then
					return
				end
			end

			tbl2.Stage = "V3 - Boat Failed"
			warn(tostring(v5))
		end

		spilled2.n44 = spilled.n26 - num3 + spilled2.n28

		spilled3.tbl21 = {
			ToolName = "Sharkman Karate",
			TeacherName = "Sharkman Teacher",
			TeacherPosition = Vector3.new(-2599.6, 238.2, -10316),
			TeacherStuds = 20,
			BuySeconds = 1,
			RetrySeconds = 120,
			RetryAt = 0,
			BoughtCode = 1,
			Buy = function()
				-- proto t888
				pcall(commF.InvokeServer, commF, "BuySharkmanKarate", true)
				local ok, result = pcall(commF.InvokeServer, commF, "BuySharkmanKarate")
				task.wait(spilled3.tbl21.BuySeconds)
				if ok and result then
					return result
				end
				return nil
			end,
			FindTeacher = function()
				-- proto t3439
				local findFirstChild = ReplicatedStorage.FindFirstChild

				for _, instance2 in ipairs({ workspace:FindFirstChild("NPCs"), findFirstChild(ReplicatedStorage, "NPCs") }) do
					if instance2 then
						local model = instance2.FindFirstChild(instance2, spilled3.tbl21.TeacherName)
						if model and model.IsA(model, "Model") then
							return model:GetPivot().Position
						end
					end
				end

				return spilled3.tbl21.TeacherPosition
			end,
			Ensure = function(arg)
				-- proto t1888
				if spilled3.fn81(spilled3.tbl21.ToolName) then
					return true
				end
				local retryAt = spilled3.tbl21.RetryAt

				if not (os.clock() < retryAt) then
					local num6 = spilled3.tbl21.FindTeacher()

					if not ((arg.Position - num6).Magnitude <= spilled3.tbl21.TeacherStuds) then
						tbl2.Stage = "Going To Sharkman Teacher"
						local v = fn43()
						spilled3.fn57(num6, 0, v)
						if getgenv().LeicaTravel ~= v then
							return false
						end
						getgenv().LeicaTravel = nil
						return false
					end

					tbl2.Stage = "Learning Sharkman Karate"
					local v = spilled3.tbl21.Buy()
					if spilled3.fn81(spilled3.tbl21.ToolName) then
						return true
					end

					if v ~= spilled3.tbl21.BoughtCode then
						local retrySeconds = spilled3.tbl21.RetrySeconds
						spilled3.tbl21.RetryAt = os.clock() + retrySeconds
						warn("Sharkman Karate Failed: Code " .. tostring(v))
						fn11("Sharkman Karate Failed: Code " .. tostring(v))
						return true
					end

					return true
				end

				return true
			end,
		}

		spilled2.fn115 = function()
			-- proto t3991
			local v, humanoid, v2 = fn38()

			if humanoid then
				if not v2 then
					return
				end

				if not (humanoid.Health > 0) then
					return
				end

				if spilled3.tbl21.Ensure(v2) then
					local v3 = spilled2.fn91(v2.Position)

					if v3 then
						spilled3.tbl18.WaitStartedAt = nil
						spilled.fn120(v3)
						return
					end

					local v4 = spilled2.fn92(v2.Position)
					if v4 then
						fn122(v2, "V3 - Avoiding " .. v4)
						return
					end
					local instance2 = spilled3.tbl17.FindMob(v2.Position)

					if instance2 then
						tbl2.Stage = "V3 - Killing " .. instance2.Name
						getgenv().LeicaTravel = nil
						fn44()

						spilled3.fn75(instance2, function()
							-- proto t5747
							local parent2 = screenGui.Parent
							local flag2 = not parent2
							if parent2 then
								return spilled2.fn91(v2.Position) ~= nil
							end
							return flag2
						end, false)

						return
					end

					fn123(humanoid, v2)
					return
				end

				return
			end
		end

		spilled3.tbl22 = {
			RequiredRaces = { Skypiea = "Skypiea" },
			StayRaces = { Ghoul = true },
			StandHeight = 10,
			SkillStuds = 60,
			ProgressStuds = 10,
			StuckSeconds = 15,
			SkipSeconds = 60,
			EnableSeconds = 5,
			NoOpponentHopSeconds = 60,
			MaxStuds = 12000,
			SafeZoneMargin = 30,
			MinTargetHeight = -500,
			KenStuds = 300,
		}

		spilled3.tbl22.FarSpeed = 200
		spilled3.tbl22.NearStuds = 100
		spilled3.tbl22.SailRetrySeconds = 30
		spilled3.tbl22.SailFailedUntil = 0
		spilled3.tbl22.KenRetrySeconds = 3
		spilled4.n49 = spilled2.n28 + spilled2.n44
		spilled2.n48 = spilled4.n49 % 4294967296 - spilled4.n49 % 4294967296 % 1
		spilled.n41 = bit32.bor(spilled.n27, num5)
		spilled3.tbl22.CloseStuds = 8
		spilled3.tbl22.CloseWaitSeconds = 0.45
		spilled3.tbl22.AimSampleSeconds = 0.15
		spilled3.tbl22.AimTeleportSpeed = 450
		spilled3.tbl22.AimTeleportCount = 3
		spilled3.tbl22.AimBlend = 0.5
		spilled3.tbl22.AimNearStuds = 30
		spilled3.tbl22.AimLeadSeconds = 0.1
		spilled3.tbl22.AimMaxLeadStuds = 20
		spilled3.tbl22.BoostSeconds = 1

		spilled3.tbl22.DodgeSkills = {
			"Kitsune.C",
			"Kitsune.ZTransformed",
			"Ghoul.Grab",
			"Ghoul.Tentacle",
			"Portal.XInit",
			"Door.X",
			"CursedDualKatana.Z",
			"CursedDualKatana.X",
			"TrueTripleKatana.Skill2",
			"SoulGuitar.Z",
			"SoulGuitar.XChargeUp",
		}

		spilled3.tbl22.DodgeStuds = 150
		spilled3.tbl22.DodgeSeconds = 0.6
		spilled3.tbl22.DodgeAwayStuds = 40
		spilled4.n50 = bit32.band(spilled2.n48, 4294967295)
		spilled4.n51 = bit32.band(spilled4.n50, 65535)
		spilled4.n52 = bit32.band(53008 * spilled4.n51 + bit32.lshift(bit32.band(53008 * bit32.rshift(spilled4.n50, 16) + 65496 * spilled4.n51, 65535), 16), 4294967295)
		spilled.n45 = 3141924408 + spilled4.n52 % 4294967296 - spilled4.n52 % 4294967296 % 1
		spilled4.n53 = spilled4.num2 % 4294967296 - spilled4.num2 % 4294967296 % 1
		spilled4.n54 = bit32.band(spilled4.n53, 4294967295)
		spilled4.n55 = bit32.band(spilled4.n54, 65535)
		spilled4.n56 = bit32.band(33273 * spilled4.n55 + bit32.lshift(bit32.band(33273 * bit32.rshift(spilled4.n54, 16) + 18932 * spilled4.n55, 65535), 16), 4294967295)
		spilled.n46 = spilled4.n56 % 4294967296 - spilled4.n56 % 4294967296 % 1
		spilled4.n57 = bit32.band(bit32.bnot(spilled4.n53), 65535) -- Đối chiếu thanh ghi 207/2056
		spilled4.n58 = bit32.band(33273 * spilled4.n57 + bit32.lshift(bit32.band(33273 * bit32.rshift(bit32.bnot(spilled4.n53), 16) + 18932 * spilled4.n57, 65535), 16), 4294967295)
		spilled2.n47 = spilled4.n58 % 4294967296 - spilled4.n58 % 4294967296 % 1
		spilled4.n59 = bit32.band(bit32.bnot(spilled2.n48), 65535) -- Đối chiếu thanh ghi 207/2581
		spilled4.n60 = bit32.band(53007 * spilled4.n59 + bit32.lshift(bit32.band(53007 * bit32.rshift(bit32.bnot(spilled2.n48), 16) + 65496 * spilled4.n59, 65535), 16), 4294967295)
		spilled4.n61 = spilled.n45 + spilled.n46 + spilled2.n47 + spilled4.n60 % 4294967296 - spilled4.n60 % 4294967296 % 1
		spilled2.n42 = spilled4.n61 % 4294967296 - spilled4.n61 % 4294967296 % 1
		spilled2.n43 = spilled2.n44 + 3401744486
		spilled3.tbl22.DodgeUpStuds = 30
		spilled3.tbl22.KenAt = -math.huge
		spilled3.tbl22.SkippedUntil = setmetatable({}, { __mode = "k" })
		spilled3.tbl22.EnabledAt = -math.huge
		spilled3.tbl22.NoOpponentSince = nil

		local function fn124(player)
			-- proto t3881
			local v = CollectionService:HasTag(player, "Ally" .. localPlayer.Name) or CollectionService:HasTag(localPlayer, "Ally" .. player.Name)
			local flag2 = player.Team ~= nil

			if flag2 then
				flag2 = player.Team == localPlayer.Team

				if flag2 then
					local flag3 = player.Team.Name == "Marines"
					if not v then
						return flag3
					end
				elseif not v then
					return flag2
				end
			elseif not v then
				return flag2
			end

			return v
		end

		local function fn125(player, arg)
			-- proto t3822
			if player.Character and player.Character:GetAttribute("InCombat") then
				return false
			end

			if player.GetAttribute(player, "InSafeZone") ~= true then
				local worldOrigin = workspace:FindFirstChild("_WorldOrigin")
				local children

				if worldOrigin then
					local safeZones = worldOrigin:FindFirstChild("SafeZones")

					if safeZones then
						children = safeZones:GetChildren() or {}
					else
						children = {}
					end
				else
					children = {}
				end

				for _, child in ipairs(children) do
					local specialMesh = child:FindFirstChildOfClass("SpecialMesh")

					if specialMesh and child:IsA("BasePart") then
						if not ((arg.Position - child.Position).Magnitude < child.Size.X * specialMesh.Scale.X / 2 + spilled3.tbl22.SafeZoneMargin) then
							continue
						end
						return true
					end
				end

				return false
			end

			return true
		end

		spilled2.fn116 = function(player, arg)
			-- proto t412
			if player == localPlayer then
				return nil
			end

			if player.Parent then
				if player.Team then
					if fn124(player) then
						return nil
					end

					if player:GetAttribute("PvpDisabled") ~= true then
						if player:GetAttribute("IslandRaiding") ~= true then
							local instance2 = player:FindFirstChild("Data")
							local character, humanoid, humanoidRootPart

							if instance2 then
								instance2 = instance2:FindFirstChild("Race")

								if arg then
									if instance2 then
										if instance2.Value ~= arg then
											return nil
										end
										character = player.Character

										if character then
											humanoid = character:FindFirstChildOfClass("Humanoid")
											humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

											if humanoid then
												if humanoidRootPart then
													if not (humanoid.Health > 0) then
														return nil
													end

													if character:FindFirstChildOfClass("ForceField") then
														return nil
													end

													if humanoid.Sit then
														return nil
													end

													if not (humanoidRootPart.Position.Y < spilled3.tbl22.MinTargetHeight) then
														if fn125(player, humanoidRootPart) then
															return nil
														end
														return character, humanoid, humanoidRootPart
													end

													return nil
												end

												return nil
											end
										end

										return nil
									end

									return nil
								end

								character = player.Character

								if character then
									humanoid = character:FindFirstChildOfClass("Humanoid")
									humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

									if humanoid then
										if humanoidRootPart then
											if not (humanoid.Health > 0) then
												return nil
											end

											if character:FindFirstChildOfClass("ForceField") then
												return nil
											end

											if humanoid.Sit then
												return nil
											end

											if not (humanoidRootPart.Position.Y < spilled3.tbl22.MinTargetHeight) then
												if fn125(player, humanoidRootPart) then
													return nil
												end
												return character, humanoid, humanoidRootPart
											end

											return nil
										end

										return nil
									end
								end

								return nil
							end

							if arg then
								if instance2 then
									if instance2.Value ~= arg then
										return nil
									end
									character = player.Character

									if character then
										humanoid = character:FindFirstChildOfClass("Humanoid")
										humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

										if humanoid then
											if humanoidRootPart then
												if not (humanoid.Health > 0) then
													return nil
												end

												if character:FindFirstChildOfClass("ForceField") then
													return nil
												end

												if humanoid.Sit then
													return nil
												end

												if not (humanoidRootPart.Position.Y < spilled3.tbl22.MinTargetHeight) then
													if fn125(player, humanoidRootPart) then
														return nil
													end
													return character, humanoid, humanoidRootPart
												end

												return nil
											end

											return nil
										end
									end

									return nil
								end

								return nil
							end

							character = player.Character

							if character then
								humanoid = character:FindFirstChildOfClass("Humanoid")
								humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

								if humanoid then
									if humanoidRootPart then
										if not (humanoid.Health > 0) then
											return nil
										end

										if character:FindFirstChildOfClass("ForceField") then
											return nil
										end

										if humanoid.Sit then
											return nil
										end

										if not (humanoidRootPart.Position.Y < spilled3.tbl22.MinTargetHeight) then
											if fn125(player, humanoidRootPart) then
												return nil
											end
											return character, humanoid, humanoidRootPart
										end

										return nil
									end

									return nil
								end
							end

							return nil
						end

						return nil
					end

					return nil
				end

				return nil
			end

			return nil
		end

		local function fn130(arg, arg2)
			-- proto t134
			local huge = math.huge
			local v

			for _, key in ipairs(Players:GetPlayers()) do
				local v2, v3, v4 = spilled2.fn116(key, arg2)
				local flag2 = os.clock() < (spilled3.tbl22.SkippedUntil[key] or 0)
				local num6

				if v4 then
					num6 = tbl7.ReadCost(arg, v4.Position)

					if num6 then
						if flag2 then
							continue
						end
					else
						num6 = math.huge
						if flag2 then
							continue
						end
					end
				else
					num6 = math.huge
					if flag2 then
						continue
					end
				end

				if num6 <= spilled3.tbl22.MaxStuds and num6 < huge then
					huge = num6
					v = key
				end
			end

			return v
		end

		spilled2.fn126 = function()
			-- proto t3041
			if localPlayer:GetAttribute("PvpDisabled") ~= true then
				return true
			end
			local enabledAt = spilled3.tbl22.EnabledAt

			if not (os.clock() - enabledAt < spilled3.tbl22.EnableSeconds) then
				spilled3.tbl22.EnabledAt = os.clock()
				local ok, result = pcall(commF.InvokeServer, commF, "EnablePvp")
				if ok and result then
					return true
				end
				warn("Enable Pvp Failed: " .. tostring(result))
				return false
			end

			return false
		end

		local function fn131()
			-- proto t3498
			if localPlayer:GetAttribute("KenActive") then
				return
			end
			local kenAt = spilled3.tbl22.KenAt

			if not (os.clock() - kenAt < spilled3.tbl22.KenRetrySeconds) then
				spilled3.tbl22.KenAt = os.clock()
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")
				local commE = remotes and remotes:FindFirstChild("CommE")

				pcall(function()
					-- proto t5759
					local om = require(ReplicatedStorage:WaitForChild("Global")).OM

					if om then
						om:setActive(true)
					end

					if commE then
						commE:FireServer("Ken", true)
						return
					end
				end)

				return
			end
		end

		spilled3.part = {
			Part = nil,
			Last = nil,
			LastAt = 0,
			Velocity = Vector3.zero,
			FastCount = 0,
			ApproachAt = nil,
			BoostAt = 0,
			DodgeUntil = 0,
			DodgeFrom = nil,
			FxConnection = nil,
			WatchSkills = function()
				-- proto 58
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")

				if remotes then
					local fx = remotes:FindFirstChild("FX")

					if fx then
						if spilled3.part.FxConnection then
							return
						end

						spilled3.part.FxConnection = fx.OnClientEvent:Connect(function(_, tableValue)
							-- proto 100
							if screenGui.Parent then
								local sender = type(tableValue) == "table" and tableValue.Sender
								local name = type(tableValue) == "table" and tableValue.Name
								if typeof(sender) ~= "Instance" then
									return
								end

								if sender:IsA("Player") then
									if sender ~= localPlayer then
										if table.find(spilled3.tbl22.DodgeSkills, name) then
											local dodgeFrom = sender.Character
											dodgeFrom = dodgeFrom and dodgeFrom:FindFirstChild("HumanoidRootPart")
											local num6 = fn39()

											if dodgeFrom and num6 and (dodgeFrom.Position - num6).Magnitude <= spilled3.tbl22.DodgeStuds then
												local dodgeSeconds = spilled3.tbl22.DodgeSeconds
												spilled3.part.DodgeUntil = os.clock() + dodgeSeconds
												spilled3.part.DodgeFrom = dodgeFrom
												return
											end

											return
										end

										return
									end

									return
								end

								return
							end

							spilled3.part.FxConnection:Disconnect()
						end)

						return
					end
				end
			end,
			ReadDodgePoint = function(arg)
				-- proto t3832
				local dodgeFrom = spilled3.part.DodgeFrom

				if not (spilled3.part.DodgeUntil <= os.clock()) then
					if dodgeFrom then
						if dodgeFrom.Parent then
							local vector = (arg.Position - dodgeFrom.Position) * Vector3.new(1, 0, 1)
							local num6

							if not (vector.Magnitude > 0.1) then
								num6 = Vector3.new(1, 0, 0)
							else
								num6 = vector.Unit
								if not num6 then
									num6 = Vector3.new(1, 0, 0)
									return arg.Position + num6 * spilled3.tbl22.DodgeAwayStuds + Vector3.new(0, spilled3.tbl22.DodgeUpStuds, 0)
								end
							end

							return arg.Position + num6 * spilled3.tbl22.DodgeAwayStuds + Vector3.new(0, spilled3.tbl22.DodgeUpStuds, 0)
						end

						return nil
					end

					return nil
				end

				return nil
			end,
			Boost = function(instance2)
				-- proto t184
				local boostAt = spilled3.part.BoostAt
				if os.clock() < boostAt then
					return
				end
				local boostSeconds = spilled3.tbl22.BoostSeconds
				spilled3.part.BoostAt = os.clock() + boostSeconds
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")

				if remotes then
					local commE = remotes:FindFirstChild("CommE")

					if commE then
						pcall(commE.FireServer, commE, "ActivateAbility")
					end
				end

				local raceEnergy = instance2.FindFirstChild(instance2, "RaceEnergy")
				local raceTransformed = instance2.FindFirstChild(instance2, "RaceTransformed")
				local flag2 = raceEnergy ~= nil and raceEnergy.Value >= 1 and raceTransformed ~= nil and not raceTransformed.Value
				local v = ReplicatedStorage:FindFirstChild("Events")

				if v then
					v = v:FindFirstChild("ActivateRaceV4")
					if flag2 and v then
						v:Fire()
						return
					end
				elseif flag2 and v then
					v:Fire()
					return
				end
			end,
			Track = function(part2)
				-- proto t592
				if part2 ~= spilled3.part.Part then
					spilled3.part.Part = part2
					spilled3.part.Last = part2.Position
					spilled3.part.LastAt = os.clock()
					spilled3.part.Velocity = Vector3.zero
					spilled3.part.FastCount = 0
					spilled3.part.ApproachAt = nil
					return
				end

				local lastAt = spilled3.part.LastAt
				local n62 = os.clock() - lastAt

				if not (n62 < spilled3.tbl22.AimSampleSeconds) then
					local n63 = (part2.Position - spilled3.part.Last) / n62
					local flag2 = (n63 * Vector3.new(1, 0, 1)).Magnitude > spilled3.tbl22.AimTeleportSpeed
					local part3 = spilled3.part
					local fastCount

					if flag2 then
						fastCount = spilled3.part.FastCount + 1
					else
						fastCount = 0
					end

					part3.FastCount = fastCount

					if not (spilled3.tbl22.AimTeleportCount <= spilled3.part.FastCount) then
						if not flag2 then
							spilled3.part.Velocity = spilled3.part.Velocity:Lerp(n63, spilled3.tbl22.AimBlend)
						end
					else
						spilled3.part.Velocity = Vector3.zero
					end

					spilled3.part.Last = part2.Position
					spilled3.part.LastAt = os.clock()
					return
				end
			end,
			Predict = function(arg, arg2)
				-- proto t2605
				local position = arg.Position

				if not ((position - arg2.Position).Magnitude < spilled3.tbl22.AimNearStuds) then
					local velocity = spilled3.part.Velocity
					local aimLeadSeconds = spilled3.tbl22.AimLeadSeconds
					local vector = Vector3.new(velocity.X, velocity.Y * 0.5, velocity.Z) * (localPlayer:GetNetworkPing() + aimLeadSeconds)

					if spilled3.tbl22.AimMaxLeadStuds < vector.Magnitude then
						vector = vector.Unit * spilled3.tbl22.AimMaxLeadStuds
					end

					return position + vector
				end

				return position
			end,
			IsCloseEnough = function(arg, arg2)
				-- proto t1849
				if not (((arg2.Position - arg.Position) * Vector3.new(1, 0, 1)).Magnitude <= spilled3.tbl22.CloseStuds) then
					spilled3.part.ApproachAt = spilled3.part.ApproachAt or os.clock()
					local approachAt = spilled3.part.ApproachAt
					return os.clock() - approachAt >= spilled3.tbl22.CloseWaitSeconds
				end

				spilled3.part.ApproachAt = nil
				return true
			end,
		}

		spilled2.fn127 = function(instance2, _, instance3, num6)
			-- proto t1231
			local humanoidRootPart = instance2.FindFirstChild(instance2, "HumanoidRootPart")
			local humanoid = instance2:FindFirstChildOfClass("Humanoid")
			local dodgePoint = spilled3.part.ReadDodgePoint(instance3)
			if dodgePoint then
				fn37(dodgePoint, { Speed = spilled3.tbl17.FlySpeed, Height = 0 })
				return
			end
			local v

			if not ((instance3.Position - num6).Magnitude <= spilled3.tbl22.NearStuds) then
				v = spilled3.tbl22.FarSpeed
			else
				v = spilled3.tbl17.FlySpeed or spilled3.tbl22.FarSpeed
			end

			fn37(num6, { Speed = v, Height = spilled3.tbl22.StandHeight })

			if humanoidRootPart then
				if humanoid then
					spilled3.part.Track(humanoidRootPart)
					local parent2 = instance3.Parent

					if parent2 and (instance3.Position - humanoidRootPart.Position).Magnitude <= spilled3.tbl22.KenStuds then
						spilled3.part.Boost(parent2)
					end

					if (instance3.Position - num6).Magnitude > spilled3.tbl22.SkillStuds then
						spilled3.part.ApproachAt = nil
						return
					end

					if spilled3.part.IsCloseEnough(instance3, humanoidRootPart) and spilled2.fn114(spilled3.part.Predict(humanoidRootPart, instance3), instance3) then
						return
					end
					spilled2.fn73(instance2)
					return
				end

				return
			end
		end

		spilled3.tbl22.SailToward = function(instance2, arg, arg2)
			-- proto t522
			local v = tbl7.Pick(arg.Position, arg2)

			if v then
				tbl2.Stage = "V3 - Gate To " .. instance2.Name
				local v2 = fn43()
				tbl7.UseLink(v, v2)

				if getgenv().LeicaTravel == v2 then
					getgenv().LeicaTravel = nil
				end

				tbl2.Stage = "V3 - Fighting " .. instance2.Name
				return true
			end

			if not (spilled3.tbl22.SailFailedUntil <= os.clock()) then
				return false
			end

			if fn68(arg.Position, arg2) then
				tbl2.Stage = "V3 - Sailing To " .. instance2.Name
				local v2 = fn43()
				local v3 = fn54(arg2, v2)

				if getgenv().LeicaTravel == v2 then
					getgenv().LeicaTravel = nil
				end

				fn44()
				tbl2.Stage = "V3 - Fighting " .. instance2.Name
				if v3 then
					return v3
				end
				local sailRetrySeconds = spilled3.tbl22.SailRetrySeconds
				spilled3.tbl22.SailFailedUntil = os.clock() + sailRetrySeconds
				return v3
			end

			return false
		end

		local function fn132(instance2, arg)
			-- proto t54
			local v, humanoid = spilled2.fn116(instance2, arg)
			local health

			if humanoid then
				health = humanoid.Health or 0
			else
				health = 0
			end

			local now = os.clock()
			tbl2.Stage = "V3 - Fighting " .. instance2.Name
			getgenv().LeicaTravel = nil
			fn44()
			local huge = math.huge

			while screenGui.Parent do
				local v2, humanoid2, v3 = spilled2.fn116(instance2, arg)
				local v4, humanoid3, v5 = fn38()

				if v2 and humanoid3 and v5 and humanoid3.Health > 0 then
					if spilled2.fn126() then
						local magnitude = (v3.Position - v5.Position).Magnitude

						if magnitude < huge - spilled3.tbl22.ProgressStuds then
							huge = magnitude
							now = os.clock()
						elseif humanoid2.Health < health then
							now = os.clock()
						end

						health = humanoid2.Health

						if not (spilled3.tbl22.StuckSeconds <= os.clock() - now) then
							if magnitude < spilled3.tbl22.KenStuds then
								fn131()
							end

							if spilled3.tbl22.SailToward(instance2, v5, v3.Position) then
								now = os.clock()
							else
								spilled2.fn127(v2, humanoid3, v5, v3.Position)
							end
						else
							local skipSeconds = spilled3.tbl22.SkipSeconds
							spilled3.tbl22.SkippedUntil[instance2] = os.clock() + skipSeconds
							break
						end
					else
						now = os.clock()
					end

					task.wait(spilled3.tbl17.StepDelay)
					continue
				end

				break
			end

			spilled2.fn74()
			tbl2.WenlocktoadState = nil
		end

		spilled3.tbl22.HasRaceInServer = function(arg)
			-- proto t2346
			for _, player in ipairs(Players:GetPlayers()) do
				if player ~= localPlayer then
					local data = player:FindFirstChild("Data")

					if data then
						local race = data.FindFirstChild(data, "Race")

						if race then
							if race.Value ~= arg then
								continue
							end
							return true
						end
					end
				end
			end

			return false
		end

		spilled3.fn129 = function(arg, arg2)
			-- proto t3697
			local v, humanoid, v2 = fn38()

			if humanoid then
				if v2 then
					if not (humanoid.Health > 0) then
						return
					end
					local v3 = spilled3.tbl22.RequiredRaces[arg]
					local v4 = fn130(v2.Position, v3)

					if v4 then
						spilled3.tbl22.NoOpponentSince = nil
						fn132(v4, v3)
						return
					end

					spilled3.tbl22.NoOpponentSince = spilled3.tbl22.NoOpponentSince or os.clock()
					local stage

					if v3 then
						stage = "V3 - Waiting " .. v3 .. " Player"
					else
						stage = "V3 - Waiting Player"
					end

					tbl2.Stage = stage
					if spilled3.tbl22.StayRaces[arg] then
						return
					end
					local noOpponentSince

					if v3 ~= nil and not spilled3.tbl22.HasRaceInServer(v3) then
						tbl2.Stage = "V3 - No " .. v3 .. " In Server"
					else
						noOpponentSince = spilled3.tbl22.NoOpponentSince
						if os.clock() - noOpponentSince < spilled3.tbl22.NoOpponentHopSeconds then
							return
						end
					end

					if spilled3.fn77(arg2, tbl2.Stage) then
						tbl2.Stage = "V3 - Hopping For Players"
						fn32()
						return
					end

					return
				end

				return
			end
		end

		local function fn133(arg)
			-- proto t947
			local instance2 = localPlayer:FindFirstChild("Data")

			if instance2 then
				instance2 = instance2:FindFirstChild("Race")
				local flag2

				if instance2 then
					instance2 = instance2.Value

					if instance2 ~= "Human" then
						flag2 = instance2 == "Mink"
						if flag2 then
							spilled2.fn88()
							return
						end

						if instance2 ~= "Cyborg" then
							if instance2 ~= "Fishman" then
								if instance2 ~= "Ghoul" then
									if instance2 ~= "Skypiea" then
										tbl2.Stage = "V3 - " .. tostring(instance2) .. " Task Not Built"
										return
									end
									spilled3.fn129(instance2, arg)
									return
								end

								spilled3.fn129(instance2, arg)
								return
							end

							spilled2.fn115()
							return
						end

						spilled2.fn89()
						return
					end
				elseif instance2 ~= "Human" then
					flag2 = instance2 == "Mink"
					if flag2 then
						spilled2.fn88()
						return
					end

					if instance2 ~= "Cyborg" then
						if instance2 ~= "Fishman" then
							if instance2 ~= "Ghoul" then
								if instance2 ~= "Skypiea" then
									tbl2.Stage = "V3 - " .. tostring(instance2) .. " Task Not Built"
									return
								end
								spilled3.fn129(instance2, arg)
								return
							end

							spilled3.fn129(instance2, arg)
							return
						end

						spilled2.fn115()
						return
					end

					spilled2.fn89()
					return
				end
			elseif instance2 ~= "Human" then
				if instance2 == "Mink" then
					spilled2.fn88()
					return
				end

				if instance2 ~= "Cyborg" then
					if instance2 ~= "Fishman" then
						if instance2 ~= "Ghoul" then
							if instance2 ~= "Skypiea" then
								tbl2.Stage = "V3 - " .. tostring(instance2) .. " Task Not Built"
								return
							end
							spilled3.fn129(instance2, arg)
							return
						end

						spilled3.fn129(instance2, arg)
						return
					end

					spilled2.fn115()
					return
				end

				spilled2.fn89()
				return
			end

			spilled.fn86(arg)
		end

		spilled2.fn128 = function(arg)
			-- proto t868
			local states = spilled3.tbl16.States
			local v = spilled.fn85()

			if v ~= nil then
				if v ~= states.Done then
					if v ~= states.NoBeli then
						if v ~= states.Offer then
							if v ~= states.Payment then
								if v ~= states.Searching then
									tbl2.Stage = "V3 - Unexpected State " .. tostring(v)
									return
								end
								fn133(arg)
								return
							end

							tbl2.Stage = "V3 - Claiming"
							pcall(commF.InvokeServer, commF, "Wenlocktoad", "3")
							tbl2.WenlocktoadState = nil
							task.wait(spilled3.tbl16.ClaimSeconds)
							tbl2.RaceTier = fn16() or tbl2.RaceTier
							return
						end

						tbl2.Stage = "V3 - Accepting Quest"
						pcall(commF.InvokeServer, commF, "Wenlocktoad", "2")
						tbl2.WenlocktoadState = nil
						table.clear(tbl2.KilledBosses)
						return
					end

					tbl2.Stage = "Need V3 - Need Beli"
					return
				end

				tbl2.RaceTier = 3
				return
			end

			tbl2.Stage = "V3 - Quest Check Failed"
		end

		spilled3.player = {}
		spilled4.n64 = bit32.bxor(spilled2.n43 % 4294967296 - spilled2.n43 % 4294967296 % 1, spilled2.n42)

		spilled4.tuning = {
			GroupPath = accountRoster.filePrefix .. "TrialGroup.json",
			WantPath = accountRoster.filePrefix .. "TrialWant.json",
			CallCheckSeconds = 1,
			DoorPath = accountRoster.filePrefix .. "TrialDoor_%s.txt",
			DoorWriteSeconds = 2,
			DoorFreshSeconds = 6,
			FeedName = "Full Moon",
			FreshSeconds = 60,
			ClaimSeconds = 60,
			WriteSeconds = 10,
			JoinSeconds = 15,
			MaxPlayers = 9,
			FullSeconds = 5,
			BlockCheckSeconds = 1,
			TempleBlockedSeconds = 5,
			LatestHour = 1,
			FullMoonPhase = 5,
			TemplePosition = tbl6.Center,
			TempleStuds = tbl6.Studs,
			TrialStuds = 3000,
			DoorStuds = 75,
			ArriveStuds = 10,
			JumpStuds = 200,
			MobStuds = 500,
			BeastHeight = 200,
			NeededRaces = 3,
			StrangerSeconds = 15,
			ReadySeconds = 0.5,
			TouchSeconds = 3,
			ArenaSeconds = 300,
			MainOutSeconds = 10,
		}

		spilled4.n65 = bit32.band(spilled.n41 // 104, 4294967295)
		spilled4.n66 = bit32.band(num5, 4294967295)
		spilled4.n67 = bit32.band(spilled4.n65, 65535)
		spilled4.n68 = bit32.rshift(spilled4.n65, 16)
		spilled4.n69 = bit32.band(spilled4.n66, 65535)
		spilled4.n70 = bit32.band(spilled4.n67 * spilled4.n69 + bit32.lshift(bit32.band(spilled4.n67 * bit32.rshift(spilled4.n66, 16) + spilled4.n68 * spilled4.n69, 65535), 16), 4294967295)
		spilled2.n62 = spilled4.n70 % 4294967296 - spilled4.n70 % 4294967296 % 1
		spilled4.tuning.ResultSeconds = 15
		spilled4.tuning.ResultPollSeconds = 0.5
		spilled4.tuning.PointCheckSeconds = 0.5
		spilled4.tuning.HelpResetSeconds = 2.5
		spilled4.tuning.TeleportWaitSeconds = 3
		spilled4.tuning.HomeName = "GreatTree"
		spilled4.tuning.HomeMinStuds = 6000
		spilled4.tuning.HomeStuds = 3000
		spilled4.tuning.HomeSetSeconds = 1
		spilled2.n63 = spilled4.n64 // spilled2.n62
		spilled4.tuning.HomeNpcPosition = Vector3.new(2252, 30, -6874)
		spilled4.tuning.HomeArriveSeconds = 3
		spilled4.tuning.TeleportPollSeconds = 0.2
		spilled4.tuning.DeadPollSeconds = 0.25
		spilled4.tuning.StartDelaySeconds = 1
		spilled4.tuning.StartWindowSeconds = 6
		spilled4.tuning.V3RetrySeconds = 1
		spilled4.tuning.LostCode = 0
		spilled4.tuning.StepDelay = 0.1
		spilled4.tuning.WaitDelay = 1
		spilled4.tuning.RetryDelay = 2
		spilled4.tuning.LockedDelay = 5
		spilled3.player.Tuning = spilled4.tuning
		
		spilled3.player.Codes = { [0] = true, [5] = true }
		spilled4.n72 = spilled2.n42 + 42447181 + num4
		spilled2.n71 = spilled4.n72 % 4294967296 - spilled4.n72 % 4294967296 % 1
		spilled4.mapNames = { Human = "HumanTrial", Mink = "MinkTrial" }

		do -- G3 · spilled2.n71 ~= 229137540
			spilled4.mapNames.Fishman = "FishmanTrial"
			spilled4.mapNames.Skypiea = "SkyTrial"
			spilled4.mapNames.Cyborg = "CyborgTrial"
			spilled4.mapNames.Ghoul = "GhoulTrial"
			spilled3.player.MapNames = spilled4.mapNames

			spilled4.races = {
				Human = {
					Kind = "Mobs",
					LocationName = "Trial of Strength",
					Entrance = Vector3.new(29237, 14891, -206),
				},
				Ghoul = {
					Kind = "Mobs",
					LocationName = "Trial of Carnage",
					Entrance = Vector3.new(28673, 14890, 455),
				},
				Mink = {
					Kind = "Move",
					LocationName = "Trial of Speed",
					Entrance = Vector3.new(29021, 14891, -380),
					MapName = "MinkTrial",
					PartPath = { "Ceiling" },
					Offset = -20,
				},
				Skypiea = {
					Kind = "Touch",
					LocationName = "Trial of the King",
					Entrance = Vector3.new(28968, 14919, 234),
					MapName = "SkyTrial",
					PartPath = { "Model", "FinishPart" },
				},
			}

			spilled4.cyborg = { Kind = "Move" }

			do -- G4 · num ~= 399462853
				spilled4.cyborg.LocationName = "Trial of the Machine"
				spilled4.cyborg.Entrance = Vector3.new(28493, 14896, -423)
				spilled4.cyborg.MapName = "CyborgTrial"
				spilled4.cyborg.PartPath = { "Floor" }
				spilled4.cyborg.Offset = 500
				spilled4.races.Cyborg = spilled4.cyborg
				spilled4.n73 = spilled2.n63 // num3

				spilled4.races.Fishman = {
					Kind = "Beast",
					LocationName = "Trial of Water",
					Entrance = Vector3.new(28224, 14891, -212),
				}

				spilled3.player.Races = spilled4.races

				spilled3.player.V3ToolNames = {
					"Last Resort",
					"Agility",
					"Water Body",
					"Heavenly Blood",
					"Heightened Senses",
					"Energy Core",
					"Primordial Reign",
				}

				spilled3.player.Character = nil

				do -- G5 · spilled4.n73 + 483668230 == 483668230
					spilled3.player.EnteredAt = nil
					spilled3.player.ArenaAt = nil
					spilled3.player.MainOutAt = nil
					spilled3.player.BeastAt = nil
					spilled3.player.WasArenaOpen = false
					spilled3.player.MembersSeen = false
					spilled3.player.DoorReadyAt = nil
					spilled3.player.DoorWriteAt = 0
					spilled3.player.StartAt = nil
					spilled3.player.GiveUpAt = nil
					spilled3.player.TempleTryAt = nil
					spilled3.player.BlockedJobId = nil
					spilled3.player.TouchAt = 0
					spilled3.player.V3ReadyAt = 0
					spilled3.player.GroupWriteAt = 0
					spilled3.player.WantWriteAt = 0
					spilled3.player.CallCheckAt = 0
					spilled3.player.ReleaseCheckAt = 0
					spilled3.player.HasCall = false
					spilled3.player.JoinAt = 0
					spilled3.player.FullAt = nil
					spilled3.player.WonAt = nil
					spilled3.player.HadPointBefore = nil
					spilled3.player.PointCheckAt = 0
					spilled3.player.HasGuard = false

					spilled3.player.ReadHelpers = function()
						return accountRoster.helpers
					end

					spilled3.player.IsHelper = function()
						return accountRoster.role == "Helper"
					end

					spilled3.player.IsSolo = function()
						return #accountRoster.config.HelpAccounts == 0
					end

					spilled3.player.ReadScout = function()
						return accountRoster.config.HelpAccounts[1]
					end

					spilled3.player.Now = function()
						-- proto t2973
						return DateTime.now().UnixTimestampMillis / 1000
					end

					spilled3.player.IsFullMoon = function()
						-- proto t1133
						local v = fn56()
						if v then
							local fullMoonPhase = spilled3.player.Tuning.FullMoonPhase
							return Lighting:GetAttribute("MoonPhase") == fullMoonPhase
						end
						return v
					end

					spilled3.player.IsEarlyFullMoon = function()
						-- proto t2187
						local clockTime = Lighting.ClockTime
						local flag2 = spilled3.player.IsFullMoon()

						if flag2 then
							flag2 = clockTime >= tbl.DarkStartHour
							if not flag2 then
								return clockTime < spilled3.player.Tuning.LatestHour
							end
						end

						return flag2
					end

					spilled3.player.ReadGroup = function()
						-- proto t3538
						local ok, result = pcall(function()
							-- proto t5772
							return HttpService:JSONDecode(readfile(spilled3.player.Tuning.GroupPath))
						end)

						if ok then
							if type(result) ~= "table" then
								return nil
							end

							if result.Main ~= nil then
								if type(result.Main) ~= "string" or result.Main:lower() ~= accountRoster.config.MainAccount then
									return nil
								end
								if accountRoster.role == "Main" then
									result.Main = localPlayer.Name
								end
							end

							if type(result.JobId) ~= "string" then
								return nil
							end

							if type(result.Time) ~= "number" then
								return nil
							end
							local time = result.Time

							if not (spilled3.player.Tuning.FreshSeconds < os.time() - time) then
								if result.Blocked then
									spilled3.player.BlockedJobId = result.JobId
									return nil
								end

								if type(result.Done) ~= "table" then
									result.Done = {}
									return result
								end
								return result
							end

							return nil
						end

						return nil
					end

					spilled3.player.WriteGroup = function(arg)
						-- proto t3240
						local ok, result = pcall(writefile, spilled3.player.Tuning.GroupPath, HttpService:JSONEncode(arg))
						if ok then
							return
						end
						warn("Trial Group Write Failed: " .. tostring(result))
					end

					spilled3.player.WriteStart = function(startAt)
						-- proto t3667
						local group = spilled3.player.ReadGroup()

						if group then
							if group.JobId ~= game.JobId then
								return
							end

							if group.StartAt ~= startAt then
								group.StartAt = startAt
								group.Time = os.time()
								spilled3.player.WriteGroup(group)
								return
							end

							return
						end
					end

					spilled3.player.IsMember = function(instance2)
						-- proto t4010
						if instance2 ~= localPlayer then
							local helpers = spilled3.player.ReadHelpers()
							if helpers[instance2.Name:lower()] then
								return true
							end
							local group = spilled3.player.ReadGroup()
							local flag2 = group ~= nil
							if flag2 then
								return group.Main == instance2.Name
							end
							return flag2
						end

						return true
					end

					spilled3.player.FindMain = function()
						-- proto t3608
						local group = spilled3.player.ReadGroup()

						if group then
							if group.JobId ~= game.JobId then
								return nil, nil
							end

							if type(group.Main) ~= "string" then
								return nil, nil
							end
							local instance2 = Players:FindFirstChild(group.Main)

							if instance2 then
								if instance2:IsA("Player") then
									if instance2 ~= localPlayer then
										return instance2, tonumber(group.StartAt)
									end
									return nil, nil
								end

								return nil, nil
							end

							return nil, nil
						end

						return nil, nil
					end

					spilled3.player.Join = function(arg)
						-- proto t2953
						local joinAt = spilled3.player.JoinAt

						if not (os.clock() < joinAt) then
							local v = fn30()
							flag = false
							tbl2.TeleportResult = nil
							local joinSeconds = spilled3.player.Tuning.JoinSeconds
							spilled3.player.JoinAt = os.clock() + joinSeconds
							local v2 = fn26(arg) and fn31(v)

							if not v2 or v then
								spilled3.player.JoinAt = os.clock() + 2
							end

							local flag2 = tbl2.TeleportResult == Enum.TeleportResult.GameFull

							if flag2 then
								if not v2 and flag2 then
									spilled3.player.MarkFull(arg)
									return
								end
							else
								flag2 = not v

								if v then
									if not v2 and flag2 then
										spilled3.player.MarkFull(arg)
										return
									end
								else
									flag2 = fn30()
									if not v2 and flag2 then
										spilled3.player.MarkFull(arg)
										return
									end
								end
							end

							return
						end
					end

					local n74 = spilled4.n73 + 427297584

					local function markFull(blockedJobId)
						-- proto t304
						local group = spilled3.player.ReadGroup()

						if bit32.bxor(n74, 228933648) ~= 103965720 then
							if group and group.JobId == blockedJobId then
								group.Blocked = true
								group.Time = os.time()
								spilled3.player.WriteGroup(group)
							end
						else
							n74 = bit32.bxor(n74, 2067027243)

							if group and group.JobId == blockedJobId then
								group.Blocked = true
								group.Time = os.time()
								spilled3.player.WriteGroup(group)
							end
						end

						spilled3.player.BlockedJobId = blockedJobId
						tbl2.Stage = "Trial - Group Server Full"
						fn11("Trial Server Full: Changing Server")
					end

					spilled4.n75 = bit32.bxor(num3, 218006970)
					n74 = bit32.bxor(n74, spilled4.n75)
					spilled3.player.MarkFull = markFull

					spilled3.player.ReadLivingPart = function(player2)
						-- proto t4030
						local character = player2.Character

						if character then
							local humanoid = character:FindFirstChildOfClass("Humanoid")
							local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

							if humanoid then
								if humanoidRootPart then
									if not (humanoid.Health > 0) then
										return nil, nil
									end
									return humanoidRootPart, character
								end

								return nil, nil
							end
						end

						return nil, nil
					end

					spilled3.player.ReadRace = function(instance2)
						-- proto 62
						local instance3 = instance2.FindFirstChild(instance2, "Data")

						if instance3 then
							instance3 = instance3:FindFirstChild("Race")
							if instance3 then
								return instance3.Value
							end
						end

						return instance3
					end

					spilled3.player.MoveTo = function(arg, arg2)
						-- proto t1469
						fn37(arg, { Speed = spilled3.tbl17.FlySpeed, Height = arg2 })
					end

					local function isInTemple(num6)
						-- proto t3568
						return (num6 - spilled3.player.Tuning.TemplePosition).Magnitude < spilled3.player.Tuning.TempleStuds
					end

					spilled3.player.IsInTemple = isInTemple

					spilled3.player.FindForcefield = function()
						-- proto t3518
						local instance2 = workspace:FindFirstChild("Map")

						if instance2 then
							instance2 = instance2:FindFirstChild("Temple of Time")

							if instance2 then
								instance2 = instance2:FindFirstChild("FFABorder")
								if instance2 then
									return (instance2:FindFirstChild("Forcefield"))
								end
							end
						end

						return instance2
					end

					spilled3.player.IsInsidePart = function(part2, arg)
						-- proto t234
						local v = part2.CFrame:PointToObjectSpace(arg)
						local n76 = part2.Size / 2
						local x = n76.X
						local flag2 = math.abs(v.X) <= x

						if flag2 then
							local y = n76.Y
							flag2 = math.abs(v.Y) <= y
							if flag2 then
								local z = n76.Z
								return math.abs(v.Z) <= z
							end
						end

						return flag2
					end

					spilled3.player.IsArenaOpen = function()
						-- proto t3101
						local v = spilled3.player.FindForcefield()
						local flag2 = v ~= nil
						if flag2 then
							return v.Transparency < 0.5
						end
						return flag2
					end

					spilled3.player.FindLocation = function(arg)
						-- proto t2863
						local instance2 = workspace:FindFirstChild("_WorldOrigin")

						if instance2 then
							instance2 = instance2:FindFirstChild("Locations")
							if instance2 then
								return (instance2:FindFirstChild(arg.LocationName))
							end
						end

						return instance2
					end

					spilled3.player.IsInTrial = function(arg, num6)
						-- proto t1192
						local v = spilled3.player.FindLocation(arg)
						local flag2 = v ~= nil
						if flag2 then
							return (num6 - v.Position).Magnitude < spilled3.player.Tuning.TrialStuds
						end
						return flag2
					end

					spilled3.player.FindOpenMaps = function()
						-- proto t562
						local map = workspace:FindFirstChild("Map")
						local tbl23 = {}

						if map then
							for _, mapName in pairs(spilled3.player.MapNames) do
								if map:FindFirstChild(mapName) then
									tbl23[mapName] = true
								end
							end

							return tbl23
						end

						return tbl23
					end

					spilled3.player.HasStrangerMap = function()
						-- proto t3150
						local tbl23 = {}

						for _, player2 in ipairs(Players:GetPlayers()) do
							local v = spilled3.player.MapNames[spilled3.player.ReadRace(player2) or ""]

							if v and spilled3.player.IsMember(player2) then
								tbl23[v] = true
							end
						end

						for k in pairs(spilled3.player.FindOpenMaps()) do
							if tbl23[k] then
								continue
							end
							return true
						end

						return false
					end

					spilled3.player.HasRaceActive = function(instance2)
						-- proto t3459
						for _, v3ToolName in ipairs(spilled3.player.V3ToolNames) do
							if instance2.FindFirstChild(instance2, v3ToolName) then
								return true
							end
						end

						return false
					end

					spilled3.player.ReadDoorStrangers = function()
						-- proto t2028
						local n76 = 0
						local n77 = 0

						for _, player2 in ipairs(Players:GetPlayers()) do
							local v = spilled3.player.Races[spilled3.player.ReadRace(player2) or ""]
							local v2 = spilled3.player.IsMember(player2)
							local livingPart = not v2

							if v2 then
								if not v then
									continue
								end
							else
								livingPart = spilled3.player.ReadLivingPart(player2)
								if not v then
									continue
								end
							end

							if livingPart and (livingPart.Position - v.Entrance).Magnitude <= spilled3.player.Tuning.DoorStuds then
								n76 += 1

								if spilled3.player.HasRaceActive(livingPart) then
									n77 += 1
								end
							end
						end

						return n76, n77
					end

					spilled3.player.CountReadyRaces = function(arg)
						-- proto t1064
						local tbl23 = { [arg] = true }
						local n76 = 1

						for _, player2 in ipairs(Players:GetPlayers()) do
							local race = spilled3.player.ReadRace(player2)
							local race2 = race and spilled3.player.Races[race]
							local livingPart = spilled3.player.ReadLivingPart(player2)

							if race2 ~= nil and livingPart ~= nil and player2 ~= localPlayer and not tbl23[race] and spilled3.player.IsMember(player2) and (livingPart.Position - race2.Entrance).Magnitude <= spilled3.player.Tuning.DoorStuds then
								tbl23[race] = true
								n76 += 1
							end
						end

						local tbl24 = {}

						for _, player2 in ipairs(Players:GetPlayers()) do
							tbl24[player2.Name:lower()] = true
						end

						for k in pairs(spilled3.player.ReadHelpers()) do
							if tbl24[k] then
								local doorReady = spilled3.player.ReadDoorReady(k)

								if doorReady and spilled3.player.Races[doorReady] and not tbl23[doorReady] then
									tbl23[doorReady] = true
									n76 += 1
								end
							end
						end

						return n76
					end

					local function writeDoorReady(arg)
						-- proto t652
						if not (os.clock() < spilled3.player.DoorWriteAt) then
							local doorWriteSeconds = spilled3.player.Tuning.DoorWriteSeconds
							spilled3.player.DoorWriteAt = os.clock() + doorWriteSeconds
							local jobId = game.JobId
							local ok, result = pcall(writefile, string.format(spilled3.player.Tuning.DoorPath, localPlayer.Name:lower()), jobId .. "|" .. arg .. "|" .. os.time())
							if ok then
								return
							end
							warn("Door Save Failed: " .. tostring(result))
							return
						end
					end

					spilled3.player.WriteDoorReady = writeDoorReady

					spilled3.player.ReadDoorReady = function(arg)
						-- proto t2793
						local ok, text = pcall(readfile, string.format(spilled3.player.Tuning.DoorPath, arg))

						if ok then
							if type(text) ~= "string" then
								return nil
							end
							local match, v, text2 = text:match("^(.-)|(.-)|(%d+)$")
							local num6 = tonumber(text2)
							local flag2 = num6 ~= nil

							if flag2 then
								local doorFreshSeconds = spilled3.player.Tuning.DoorFreshSeconds
								flag2 = os.time() - num6 <= doorFreshSeconds
							end

							if match ~= game.JobId then
								return nil
							end

							if flag2 then
								return v
							end
							return nil
						end

						return nil
					end

					spilled3.player.StartGuard = function()
						-- proto t343
						if spilled3.player.HasGuard then
							return
						end
						spilled3.player.HasGuard = true
						local num6
						local connection

						connection = RunService.Heartbeat:Connect(function()
							-- proto t5784
							if screenGui.Parent then
								local num7 = fn39()

								if num7 and num6 and spilled3.player.Tuning.JumpStuds < (num7 - num6).Magnitude then
									fn37(nil)
								end

								num6 = num7
								return
							end

							connection:Disconnect()
						end)
					end

					spilled3.player.HasV3Ability = function(instance2)
						-- proto t2267
						local backpack = localPlayer:FindFirstChildOfClass("Backpack")

						for _, v3ToolName in ipairs(spilled3.player.V3ToolNames) do
							if instance2.FindFirstChild(instance2, v3ToolName) then
								return true
							end

							if backpack and backpack:FindFirstChild(v3ToolName) then
								return true
							end
						end

						return false
					end

					spilled3.player.UseV3 = function(instance2)
						-- proto t2783
						local v3ReadyAt = spilled3.player.V3ReadyAt

						if not (os.clock() < v3ReadyAt) then
							if spilled3.player.HasV3Ability(instance2) then
								local humanoidRootPart = instance2:FindFirstChild("HumanoidRootPart")
								if humanoidRootPart and spilled3.player.HasRaceActive(humanoidRootPart) then
									return
								end
								local remotes = ReplicatedStorage:FindFirstChild("Remotes")

								if remotes then
									local commE = remotes:FindFirstChild("CommE")

									if commE then
										local player2 = spilled3.player
										local v3RetrySeconds = spilled3.player.Tuning.V3RetrySeconds
										player2.V3ReadyAt = os.clock() + v3RetrySeconds
										commE.FireServer(commE, "ActivateAbility")
										return
									end
								end

								return
							end

							return
						end
					end

					spilled3.player.FindPart = function(arg)
						-- proto t3340
						local map = workspace:FindFirstChild("Map")
						map = map and map:FindFirstChild(arg.MapName)

						for _, v in ipairs(arg.PartPath) do
							map = map and map:FindFirstChild(v)
						end

						if map and map:IsA("BasePart") then
							return map
						end
						return nil
					end

					spilled3.player.FindMob = function(num6)
						-- proto t858
						local enemies = workspace:FindFirstChild("Enemies")
						local children

						if enemies then
							children = enemies:GetChildren() or {}
						else
							children = {}
						end

						local mobStuds = spilled3.player.Tuning.MobStuds
						local v, v2, v3 = ipairs(children)
						local v4

						for _, instance2 in v, v2, v3 do
							local humanoidRootPart = instance2:FindFirstChild("HumanoidRootPart")
							local num7

							if humanoidRootPart then
								num7 = (humanoidRootPart.Position - num6).Magnitude

								if num7 then
									if not (num7 < mobStuds) then
										continue
									end
								else
									num7 = (1 / 0.0)
									if not (num7 < mobStuds) then
										continue
									end
								end
							else
								num7 = (1 / 0.0)
								if not (num7 < mobStuds) then
									continue
								end
							end

							if not spilled3.fn72(instance2) then
								mobStuds = num7
								v4 = instance2
							end
						end

						return v4
					end

					spilled3.player.FightMobs = function(arg)
						-- proto t1878
						local character = spilled3.player.FindMob(arg.Position)

						if character then
							spilled3.player.MoveTo(character.HumanoidRootPart.Position, spilled3.tbl14.HoverHeight)
							spilled2.fn73(character)
							return spilled3.tbl14.SwingInterval
						end

						return spilled3.player.Tuning.StepDelay
					end

					spilled3.player.FightBeast = function(arg, _, arg3)
						-- proto t2645
						local v = spilled3.player.FindLocation(arg)
						local character = spilled2.fn91(v.Position)
						local beastAt

						if character then
							spilled2.fn95(character)
							beastAt = character.HumanoidRootPart.Position
							spilled3.player.BeastAt = beastAt
						else
							spilled2.fn93()
							beastAt = spilled3.player.BeastAt or Vector3.new(v.Position.X, spilled3.tbl17.SurfaceMiddle, v.Position.Z)
						end

						local flag2 = character ~= nil and spilled2.fn94()
						local n76 = beastAt + Vector3.new(0, spilled3.player.Tuning.BeastHeight, 0)
						if flag2 then
							spilled3.player.MoveTo(n76 + Vector3.new(0, spilled3.tbl17.DodgeHeight, 0), 0)
							return spilled3.player.Tuning.StepDelay
						end
						spilled3.player.MoveTo(n76, 0)

						if not (spilled3.tbl17.FightStuds < (arg3.Position - n76).Magnitude) then
							if spilled2.fn114(beastAt, arg3) then
								return 0
							end
							return spilled3.player.Tuning.StepDelay
						end

						return spilled3.player.Tuning.StepDelay
					end

					spilled3.player.Run = function(arg, arg2, arg3)
						-- proto t2068
						tbl2.Stage = "Trial - " .. arg.LocationName

						if arg.Kind ~= "Mobs" then
							if arg.Kind ~= "Beast" then
								local part2 = spilled3.player.FindPart(arg)

								if part2 then
									if arg.Kind ~= "Touch" then
										spilled3.player.MoveTo((part2.CFrame * CFrame.new(0, arg.Offset, 0)).Position, 0)
										return spilled3.player.Tuning.StepDelay
									end

									if spilled3.player.TouchAt <= os.clock() and firetouchinterest then
										local touchSeconds = spilled3.player.Tuning.TouchSeconds
										spilled3.player.TouchAt = os.clock() + touchSeconds
										firetouchinterest(arg3, part2, 0)
										task.wait()
										firetouchinterest(arg3, part2, 1)
									end

									return spilled3.player.Tuning.StepDelay
								end

								return spilled3.player.Tuning.StepDelay
							end

							return spilled3.player.FightBeast(arg, arg2, arg3)
						end

						return spilled3.player.FightMobs(arg3)
					end

					spilled3.player.Reset = function()
						-- proto t1399
						spilled3.player.Character = nil
						spilled3.player.ArenaAt = nil
						spilled3.player.MainOutAt = nil
						spilled3.player.BeastAt = nil
						spilled3.player.WasArenaOpen = false
						spilled3.player.MembersSeen = false
						spilled3.player.DoorReadyAt = nil
						spilled3.player.StartAt = nil
						spilled3.player.GiveUpAt = nil
						spilled3.player.HadPointBefore = nil
						spilled3.player.TempleTryAt = nil
					end

					spilled3.player.ReadHadPoint = function()
						-- proto t3320
						local ok, result = pcall(commF.InvokeServer, commF, "TempleClock", "Check")

						if ok then
							if type(result) ~= "table" then
								return nil
							end
							return result.HadPoint == true
						end

						return nil
					end

					spilled3.player.HasWonArena = function()
						-- proto t3300
						if spilled3.player.HadPointBefore ~= false then
							return false
						end
						local pointCheckAt = spilled3.player.PointCheckAt

						if not (os.clock() < pointCheckAt) then
							local pointCheckSeconds = spilled3.player.Tuning.PointCheckSeconds
							spilled3.player.PointCheckAt = os.clock() + pointCheckSeconds
							return spilled3.player.ReadHadPoint() == true
						end

						return false
					end

					spilled3.player.IsAnyoneInTrial = function()
						-- proto t3290
						for _, player2 in ipairs(Players:GetPlayers()) do
							local livingPart = spilled3.player.ReadLivingPart(player2)
							local v = spilled3.player.Races[spilled3.player.ReadRace(player2) or ""]
							if livingPart and v and spilled3.player.IsInTrial(v, livingPart.Position) then
								return true
							end
						end

						return false
					end

					spilled3.player.MarkBlocked = function()
						-- proto t3260
						local group = spilled3.player.ReadGroup()

						if group then
							if group.JobId ~= game.JobId then
								group = { JobId = game.JobId, Done = {} }
							end
						else
							group = { JobId = game.JobId, Done = {}, Blocked = true, Time = os.time() }
							spilled3.player.WriteGroup(group)
							spilled3.player.BlockedJobId = game.JobId
							return
						end

						group.Blocked = true
						group.Time = os.time()
						spilled3.player.WriteGroup(group)
						spilled3.player.BlockedJobId = game.JobId
					end

					spilled3.player.IsTempleBlocked = function()
						-- proto t3677
						spilled3.player.TempleTryAt = spilled3.player.TempleTryAt or os.clock()
						local templeTryAt = spilled3.player.TempleTryAt
						return os.clock() - templeTryAt >= spilled3.player.Tuning.TempleBlockedSeconds
					end

					local function isTrialLost()
						-- proto t3230
						local player2 = spilled3.player
						if player2.IsAnyoneInTrial() then
							spilled3.player.MainOutAt = nil
							return false
						end
						spilled3.player.MainOutAt = spilled3.player.MainOutAt or os.clock()
						local mainOutAt = spilled3.player.MainOutAt
						return os.clock() - mainOutAt > spilled3.player.Tuning.MainOutSeconds
					end

					spilled3.player.IsTrialLost = isTrialLost

					spilled3.player.EndFight = function(arg)
						-- proto t2873
						local hadPointBefore = spilled3.player.HadPointBefore
						spilled3.player.Reset()
						if arg then
							tbl2.Stage = "Help - Trial Done"
							return spilled3.player.Tuning.RetryDelay
						end
						local resultSeconds = spilled3.player.Tuning.ResultSeconds
						local n76 = os.clock() + resultSeconds
						local upgradeCode, flag2

						while true do
							task.wait(spilled3.player.Tuning.ResultPollSeconds)
							upgradeCode = fn21("UpgradeRace")
							upgradeCode = upgradeCode and (tonumber(upgradeCode[1]) or spilled3.player.Tuning.LostCode)
							flag2 = hadPointBefore == false

							if flag2 then
								flag2 = spilled3.player.ReadHadPoint() == true
								if flag2 then
									break
								end
							end

							if upgradeCode ~= nil and upgradeCode ~= spilled3.player.Tuning.LostCode then
								break
							end

							if not (n76 <= os.clock()) then
								continue
							end
							break
						end

						if upgradeCode ~= spilled3.player.Tuning.LostCode then
							tbl2.UpgradeCode = upgradeCode or tbl2.UpgradeCode
						end

						if upgradeCode == spilled3.player.Tuning.LostCode and not flag2 then
							tbl2.UpgradeCode = upgradeCode
							tbl2.Stage = "Trial Failed"
							return spilled3.player.Tuning.RetryDelay
						end

						local group = spilled3.player.ReadGroup()

						if group and group.JobId == game.JobId then
							group.Done[localPlayer.Name] = group.JobId
							group.Main = nil
							group.MainAt = nil
							group.StartAt = nil
							spilled3.player.WriteGroup(group)
						end

						tbl2.Stage = "Trial Done"
						fn11("Trial Done")
						spilled3.player.WonAt = os.clock()
						return 0
					end

					spilled3.player.FindArenaOpponent = function(arg, num6)
						-- proto t818
						local huge = (1 / 0.0)
						local v
						local v2

						for _, player2 in ipairs(Players:GetPlayers()) do
							local livingPart, v3 = spilled3.player.ReadLivingPart(player2)
							local num7

							if livingPart ~= nil and player2 ~= localPlayer and not spilled3.player.IsMember(player2) and spilled3.player.IsInsidePart(arg, livingPart.Position) then
								num7 = (livingPart.Position - num6).Magnitude

								if num7 then
									if not (num7 < huge) then
										continue
									end
								else
									num7 = (1 / 0.0)
									if not (num7 < huge) then
										continue
									end
								end
							else
								num7 = (1 / 0.0)
								if not (num7 < huge) then
									continue
								end
							end

							huge = num7
							v = v3
							v2 = livingPart
						end

						return v, v2
					end

					spilled3.player.CountMembersInArena = function(arg)
						-- proto t1
						local n76 = 0

						for _, player2 in ipairs(Players:GetPlayers()) do
							if player2 ~= localPlayer and spilled3.player.IsMember(player2) then
								local livingPart = spilled3.player.ReadLivingPart(player2)

								if livingPart and spilled3.player.IsInsidePart(arg, livingPart.Position) then
									n76 += 1
								end
							end
						end

						return n76
					end

					spilled3.player.IsMainInArena = function(arg)
						-- proto t1619
						local livingPart = spilled3.player.FindMain()
						livingPart = livingPart and spilled3.player.ReadLivingPart(livingPart)
						local flag2 = livingPart ~= nil
						if flag2 then
							return (spilled3.player.IsInsidePart(arg, livingPart.Position))
						end
						return flag2
					end

					spilled3.player.GiveUp = function(humanoid)
						-- proto t1579
						local player2 = spilled3.player
						local giveUpAt = spilled3.player.GiveUpAt

						if not giveUpAt then
							local helpResetSeconds = spilled3.player.Tuning.HelpResetSeconds
							giveUpAt = os.clock() + helpResetSeconds
						end

						player2.GiveUpAt = giveUpAt
						fn37(nil)
						local giveUpAt2 = spilled3.player.GiveUpAt

						if not (os.clock() < giveUpAt2) then
							tbl2.Stage = "Help - Giving Up Arena"
							spilled3.player.GiveUpAt = nil
							humanoid.Health = 0
							return spilled3.player.Tuning.RetryDelay
						end

						return spilled3.player.Tuning.WaitDelay
					end

					spilled3.player.StepArena = function(arg, arg2, arg3)
						-- proto t3200
						if not spilled3.player.ArenaAt then
							spilled3.player.ArenaAt = os.clock()
							spilled3.player.HadPointBefore = nil

							if not arg then
								spilled3.player.HadPointBefore = spilled3.player.ReadHadPoint() == true
							end

							fn37(nil)
						end

						if spilled3.player.IsArenaOpen() then
							local v = spilled3.player.FindForcefield()

							if spilled3.player.IsInsidePart(v, arg3.Position) then
								spilled3.player.WasArenaOpen = true

								if arg then
									if spilled3.player.IsMainInArena(v) then
										return spilled3.player.GiveUp(arg2)
									end
									fn37(nil)
									tbl2.Stage = "Help - Waiting Main In Arena"
									return spilled3.player.Tuning.WaitDelay
								end

								local v2, v3 = spilled3.player.FindArenaOpponent(v, arg3.Position)
								local num6 = spilled3.player.CountMembersInArena(v)

								if not (num6 > 0) then
									if v2 then
										if spilled2.fn126() then
											tbl2.Stage = "Trial - Arena Fight"
											spilled2.fn127(v2, arg2, arg3, v3.Position)
											return spilled3.player.Tuning.StepDelay
										end

										fn37(nil)
										tbl2.Stage = "Trial - Arena Waiting Opponent"
										return spilled3.player.Tuning.WaitDelay
									end
								else
									spilled3.player.MembersSeen = true

									if v2 then
										if spilled2.fn126() then
											tbl2.Stage = "Trial - Arena Fight"
											spilled2.fn127(v2, arg2, arg3, v3.Position)
											return spilled3.player.Tuning.StepDelay
										end

										fn37(nil)
										tbl2.Stage = "Trial - Arena Waiting Opponent"
										return spilled3.player.Tuning.WaitDelay
									end
								end

								fn37(nil)
								if spilled3.player.HasWonArena() then
									return spilled3.player.EndFight(false)
								end

								if spilled3.player.MembersSeen then
									if num6 ~= 0 then
										tbl2.Stage = "Trial - Arena Waiting Opponent"
									else
										tbl2.Stage = "Trial - Waiting Arena Close"
									end
								else
									tbl2.Stage = "Trial - Arena Waiting Opponent"
								end

								return spilled3.player.Tuning.StepDelay
							end

							if spilled3.player.WasArenaOpen and not arg then
								spilled3.player.MoveTo(v.Position, 0)
								return spilled3.player.Tuning.StepDelay
							end
							tbl2.Stage = "Trial - Waiting Arena"
							return spilled3.player.Tuning.WaitDelay
						end

						if spilled3.player.WasArenaOpen then
							return spilled3.player.EndFight(arg)
						end
						local arenaAt = spilled3.player.ArenaAt
						if not (spilled3.player.Tuning.ArenaSeconds < os.clock() - arenaAt) and not spilled3.player.IsTrialLost() then
							tbl2.Stage = "Trial - Waiting Arena"
							return spilled3.player.Tuning.WaitDelay
						end
						spilled3.player.Reset()
						return 0
					end

					spilled3.player.IsHomeSet = function()
						-- proto t3190
						local instance2 = localPlayer:FindFirstChild("Data")
						instance2 = instance2 and instance2:FindFirstChild("SpawnPoint")
						local flag2 = instance2 ~= nil
						if flag2 then
							return instance2.Value == spilled3.player.Tuning.HomeName
						end
						return flag2
					end

					spilled3.player.SetHome = function()
						-- proto t3170
						tbl2.Stage = "Trial - Setting Home Point"
						local v = fn43()
						spilled3.player.WatchBlocked(v)
						local v2, v3 = spilled3.fn57(spilled3.player.Tuning.HomeNpcPosition, 0, v)

						if getgenv().LeicaTravel == v then
							getgenv().LeicaTravel = nil
						end

						if spilled3.player.StopIfBlocked() then
							return spilled3.player.Tuning.RetryDelay
						end

						if v2 then
							spilled2.fn74()

							while true do
								pcall(commF.InvokeServer, commF, "SetSpawnPoint")
								task.wait(spilled3.player.Tuning.HomeSetSeconds)
								if spilled3.player.IsHomeSet() or not screenGui.Parent then
									break
								end
							end

							fn37(nil)
							return spilled3.player.Tuning.StepDelay
						end

						warn(tostring(v3))
						return spilled3.player.Tuning.RetryDelay
					end

					spilled3.player.IsNearTree = function(num6)
						-- proto t2097
						return (num6 - tbl.GreatTreePosition).Magnitude < spilled3.player.Tuning.HomeStuds
					end

					spilled3.player.ShouldGoHome = function()
						-- proto t3160
						local num6 = fn39()
						local flag2 = num6 ~= nil

						if flag2 then
							flag2 = spilled3.player.IsHomeSet()
							if flag2 then
								return (num6 - tbl.GreatTreePosition).Magnitude >= spilled3.player.Tuning.HomeMinStuds
							end
						end

						return flag2
					end

					spilled3.player.GoHome = function()
						-- proto t572
						tbl2.Stage = "Trial - Going Home"
						spilled2.fn74()
						local ok, result = pcall(commF.InvokeServer, commF, "TeleportToSpawn")
						fn37(nil)

						if ok then
							if type(result) ~= "number" then
								return spilled3.player.Tuning.WaitDelay
							end
							local homeArriveSeconds = spilled3.player.Tuning.HomeArriveSeconds
							local n76 = os.clock() + homeArriveSeconds

							while true do
								task.wait(spilled3.player.Tuning.TeleportPollSeconds)
								local v = fn39()
								if v and spilled3.player.IsNearTree(v) then
									break
								end

								if not (n76 <= os.clock()) then
									continue
								end
								break
							end

							return spilled3.player.Tuning.StepDelay
						end

						return spilled3.player.Tuning.WaitDelay
					end

					spilled3.player.WatchBlocked = function(arg)
						-- proto t3469
						task.spawn(function()
							-- proto t5796
							while true do
								if getgenv().LeicaTravel ~= arg then
									return
								else
									spilled3.player.ReadGroup()
									if spilled3.player.BlockedJobId ~= game.JobId then
										task.wait(spilled3.player.Tuning.BlockCheckSeconds)
										continue
									end
									break
								end
							end

							getgenv().LeicaTravel = nil
						end)
					end

					spilled3.player.StopIfBlocked = function()
						-- proto t2665
						if spilled3.player.BlockedJobId ~= game.JobId then
							return false
						end
						fn37(nil)
						tbl2.Stage = "Trial - Server Reported Full"
						return true
					end

					spilled3.player.GoToTemple = function(arg)
						-- proto t3140
						if spilled3.player.StopIfBlocked() then
							return spilled3.player.Tuning.RetryDelay
						end

						if spilled3.player.ShouldGoHome() then
							return spilled3.player.GoHome()
						end

						if spilled3.player.IsHomeSet() then
							tbl2.Stage = "Trial - Going To Temple"
							local v = fn43()
							spilled3.player.WatchBlocked(v)
							local v2, v3 = spilled3.fn57(tbl.GreatTreePosition, 0, v)

							if getgenv().LeicaTravel == v then
								getgenv().LeicaTravel = nil
							end

							if spilled3.player.StopIfBlocked() then
								return spilled3.player.Tuning.RetryDelay
							end

							if v2 then
								fn37(nil)

								if spilled3.player.IsTempleBlocked() then
									spilled3.player.TempleTryAt = nil
									spilled3.player.MarkBlocked()
									tbl2.Stage = "Trial - Temple Blocked"
									fn11("Trial Blocked: Changing Server")
									return spilled3.player.Tuning.RetryDelay
								end

								spilled2.fn79()
								pcall(commF.InvokeServer, commF, "RaceV4Progress", "Teleport")

								if arg then
									local teleportWaitSeconds = spilled3.player.Tuning.TeleportWaitSeconds
									local n76 = os.clock() + teleportWaitSeconds

									while true do
										task.wait(spilled3.player.Tuning.TeleportPollSeconds)
										local v4 = fn39()
										if v4 and spilled3.player.IsInTemple(v4) then
											return spilled3.player.Tuning.StepDelay
										end

										if not (n76 <= os.clock()) then
											continue
										end
										break
									end

									return spilled3.player.Tuning.StepDelay
								end

								return spilled3.player.Tuning.RetryDelay
							end

							warn(tostring(v3))
							return spilled3.player.Tuning.RetryDelay
						end

						return spilled3.player.SetHome()
					end

					local function clearStart(arg)
						-- proto t612
						spilled3.player.DoorReadyAt = nil
						spilled3.player.StartAt = nil
						if arg then
							return
						end
						spilled3.player.WriteStart(nil)
					end

					spilled3.player.ClearStart = clearStart

					spilled3.player.FollowMain = function(arg)
						-- proto t3588
						local instance2, num6 = spilled3.player.FindMain()
						local v, v2, v3, num7, name

						if instance2 then
							v = spilled3.player.ReadRace(instance2)

							if v then
								v2 = spilled3.player.Races[v]
								v3 = spilled3.player.ReadLivingPart(instance2)

								if v2 ~= nil then
									if v3 ~= nil then
										if (v3.Position - v2.Entrance).Magnitude <= spilled3.player.Tuning.DoorStuds then
											num7 = spilled3.player.Now()

											if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
												tbl2.Stage = "Trial - Starting"
												spilled3.player.UseV3(arg)
												return spilled3.player.Tuning.StepDelay
											end

											tbl2.Stage = "Help - Waiting Main Start"
											return spilled3.player.Tuning.StepDelay
										end

										if instance2 ~= nil and v ~= nil then
											name = instance2.Name

											if spilled3.player.ReadDoorReady(name:lower()) == v then
												num7 = spilled3.player.Now()

												if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
													tbl2.Stage = "Trial - Starting"
													spilled3.player.UseV3(arg)
													return spilled3.player.Tuning.StepDelay
												end

												tbl2.Stage = "Help - Waiting Main Start"
												return spilled3.player.Tuning.StepDelay
											end
										end
									elseif instance2 ~= nil and v ~= nil then
										name = instance2.Name

										if spilled3.player.ReadDoorReady(name:lower()) == v then
											num7 = spilled3.player.Now()

											if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
												tbl2.Stage = "Trial - Starting"
												spilled3.player.UseV3(arg)
												return spilled3.player.Tuning.StepDelay
											end

											tbl2.Stage = "Help - Waiting Main Start"
											return spilled3.player.Tuning.StepDelay
										end
									end
								elseif instance2 ~= nil and v ~= nil then
									name = instance2.Name

									if spilled3.player.ReadDoorReady(name:lower()) == v then
										num7 = spilled3.player.Now()

										if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
											tbl2.Stage = "Trial - Starting"
											spilled3.player.UseV3(arg)
											return spilled3.player.Tuning.StepDelay
										end

										tbl2.Stage = "Help - Waiting Main Start"
										return spilled3.player.Tuning.StepDelay
									end
								end
							else
								v2 = v

								if instance2 then
									v3 = spilled3.player.ReadLivingPart(instance2)

									if v2 ~= nil then
										if v3 ~= nil then
											if (v3.Position - v2.Entrance).Magnitude <= spilled3.player.Tuning.DoorStuds then
												num7 = spilled3.player.Now()

												if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
													tbl2.Stage = "Trial - Starting"
													spilled3.player.UseV3(arg)
													return spilled3.player.Tuning.StepDelay
												end

												tbl2.Stage = "Help - Waiting Main Start"
												return spilled3.player.Tuning.StepDelay
											end

											if instance2 ~= nil and v ~= nil then
												name = instance2.Name

												if spilled3.player.ReadDoorReady(name:lower()) == v then
													num7 = spilled3.player.Now()

													if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
														tbl2.Stage = "Trial - Starting"
														spilled3.player.UseV3(arg)
														return spilled3.player.Tuning.StepDelay
													end

													tbl2.Stage = "Help - Waiting Main Start"
													return spilled3.player.Tuning.StepDelay
												end
											end
										elseif instance2 ~= nil and v ~= nil then
											name = instance2.Name

											if spilled3.player.ReadDoorReady(name:lower()) == v then
												num7 = spilled3.player.Now()

												if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
													tbl2.Stage = "Trial - Starting"
													spilled3.player.UseV3(arg)
													return spilled3.player.Tuning.StepDelay
												end

												tbl2.Stage = "Help - Waiting Main Start"
												return spilled3.player.Tuning.StepDelay
											end
										end
									elseif instance2 ~= nil and v ~= nil then
										name = instance2.Name

										if spilled3.player.ReadDoorReady(name:lower()) == v then
											num7 = spilled3.player.Now()

											if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
												tbl2.Stage = "Trial - Starting"
												spilled3.player.UseV3(arg)
												return spilled3.player.Tuning.StepDelay
											end

											tbl2.Stage = "Help - Waiting Main Start"
											return spilled3.player.Tuning.StepDelay
										end
									end
								else
									v3 = instance2

									if v2 ~= nil then
										if v3 ~= nil then
											if (v3.Position - v2.Entrance).Magnitude <= spilled3.player.Tuning.DoorStuds then
												num7 = spilled3.player.Now()

												if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
													tbl2.Stage = "Trial - Starting"
													spilled3.player.UseV3(arg)
													return spilled3.player.Tuning.StepDelay
												end

												tbl2.Stage = "Help - Waiting Main Start"
												return spilled3.player.Tuning.StepDelay
											end

											if instance2 ~= nil and v ~= nil then
												name = instance2.Name

												if spilled3.player.ReadDoorReady(name:lower()) == v then
													num7 = spilled3.player.Now()

													if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
														tbl2.Stage = "Trial - Starting"
														spilled3.player.UseV3(arg)
														return spilled3.player.Tuning.StepDelay
													end

													tbl2.Stage = "Help - Waiting Main Start"
													return spilled3.player.Tuning.StepDelay
												end
											end
										elseif instance2 ~= nil and v ~= nil then
											name = instance2.Name

											if spilled3.player.ReadDoorReady(name:lower()) == v then
												num7 = spilled3.player.Now()

												if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
													tbl2.Stage = "Trial - Starting"
													spilled3.player.UseV3(arg)
													return spilled3.player.Tuning.StepDelay
												end

												tbl2.Stage = "Help - Waiting Main Start"
												return spilled3.player.Tuning.StepDelay
											end
										end
									elseif instance2 ~= nil and v ~= nil then
										name = instance2.Name

										if spilled3.player.ReadDoorReady(name:lower()) == v then
											num7 = spilled3.player.Now()

											if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
												tbl2.Stage = "Trial - Starting"
												spilled3.player.UseV3(arg)
												return spilled3.player.Tuning.StepDelay
											end

											tbl2.Stage = "Help - Waiting Main Start"
											return spilled3.player.Tuning.StepDelay
										end
									end
								end
							end
						else
							v = instance2
							v2 = v

							if instance2 then
								v3 = spilled3.player.ReadLivingPart(instance2)

								if v2 ~= nil then
									if v3 ~= nil then
										if (v3.Position - v2.Entrance).Magnitude <= spilled3.player.Tuning.DoorStuds then
											num7 = spilled3.player.Now()

											if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
												tbl2.Stage = "Trial - Starting"
												spilled3.player.UseV3(arg)
												return spilled3.player.Tuning.StepDelay
											end

											tbl2.Stage = "Help - Waiting Main Start"
											return spilled3.player.Tuning.StepDelay
										end

										if instance2 ~= nil and v ~= nil then
											name = instance2.Name

											if spilled3.player.ReadDoorReady(name:lower()) == v then
												num7 = spilled3.player.Now()

												if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
													tbl2.Stage = "Trial - Starting"
													spilled3.player.UseV3(arg)
													return spilled3.player.Tuning.StepDelay
												end

												tbl2.Stage = "Help - Waiting Main Start"
												return spilled3.player.Tuning.StepDelay
											end
										end
									elseif instance2 ~= nil and v ~= nil then
										name = instance2.Name

										if spilled3.player.ReadDoorReady(name:lower()) == v then
											num7 = spilled3.player.Now()

											if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
												tbl2.Stage = "Trial - Starting"
												spilled3.player.UseV3(arg)
												return spilled3.player.Tuning.StepDelay
											end

											tbl2.Stage = "Help - Waiting Main Start"
											return spilled3.player.Tuning.StepDelay
										end
									end
								elseif instance2 ~= nil and v ~= nil then
									name = instance2.Name

									if spilled3.player.ReadDoorReady(name:lower()) == v then
										num7 = spilled3.player.Now()

										if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
											tbl2.Stage = "Trial - Starting"
											spilled3.player.UseV3(arg)
											return spilled3.player.Tuning.StepDelay
										end

										tbl2.Stage = "Help - Waiting Main Start"
										return spilled3.player.Tuning.StepDelay
									end
								end
							else
								v3 = instance2

								if v2 ~= nil then
									if v3 ~= nil then
										if (v3.Position - v2.Entrance).Magnitude <= spilled3.player.Tuning.DoorStuds then
											num7 = spilled3.player.Now()

											if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
												tbl2.Stage = "Trial - Starting"
												spilled3.player.UseV3(arg)
												return spilled3.player.Tuning.StepDelay
											end

											tbl2.Stage = "Help - Waiting Main Start"
											return spilled3.player.Tuning.StepDelay
										end

										if instance2 ~= nil and v ~= nil then
											name = instance2.Name

											if spilled3.player.ReadDoorReady(name:lower()) == v then
												num7 = spilled3.player.Now()

												if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
													tbl2.Stage = "Trial - Starting"
													spilled3.player.UseV3(arg)
													return spilled3.player.Tuning.StepDelay
												end

												tbl2.Stage = "Help - Waiting Main Start"
												return spilled3.player.Tuning.StepDelay
											end
										end
									elseif instance2 ~= nil and v ~= nil then
										name = instance2.Name

										if spilled3.player.ReadDoorReady(name:lower()) == v then
											num7 = spilled3.player.Now()

											if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
												tbl2.Stage = "Trial - Starting"
												spilled3.player.UseV3(arg)
												return spilled3.player.Tuning.StepDelay
											end

											tbl2.Stage = "Help - Waiting Main Start"
											return spilled3.player.Tuning.StepDelay
										end
									end
								elseif instance2 ~= nil and v ~= nil and spilled3.player.ReadDoorReady(instance2.Name:lower()) == v then
									num7 = spilled3.player.Now()

									if num6 and not (num7 < num6) and not (num7 > num6 + spilled3.player.Tuning.StartWindowSeconds) then
										tbl2.Stage = "Trial - Starting"
										spilled3.player.UseV3(arg)
										return spilled3.player.Tuning.StepDelay
									end

									tbl2.Stage = "Help - Waiting Main Start"
									return spilled3.player.Tuning.StepDelay
								end
							end
						end

						tbl2.Stage = "Help - Waiting Main At Door"
						return spilled3.player.Tuning.StepDelay
					end

					spilled3.player.WaitAtDoor = function(arg, arg2, arg3, arg4, arg5)
						-- proto t84
						spilled3.player.MoveTo(arg.Entrance, 0)
						if (arg4.Position - arg.Entrance).Magnitude > spilled3.player.Tuning.ArriveStuds then
							tbl2.Stage = "Trial - Going To Door"
							return spilled3.player.Tuning.StepDelay
						end

						if spilled3.player.IsFullMoon() then
							spilled3.player.WriteDoorReady(arg2)
							if arg5 then
								return spilled3.player.FollowMain(arg3)
							end

							if spilled3.player.IsSolo() then
								local doorStrangers, num6 = spilled3.player.ReadDoorStrangers()

								if doorStrangers > 0 and num6 == 0 then
									spilled3.player.ClearStart(arg5)
									tbl2.Stage = "Trial - Waiting " .. doorStrangers .. " Players"
									return spilled3.player.Tuning.StepDelay
								end

								if num6 > 0 then
									tbl2.Stage = "Trial - Starting With " .. doorStrangers .. " Players"
									spilled3.player.UseV3(arg3)
									return spilled3.player.Tuning.StepDelay
								end
							elseif spilled3.player.CountReadyRaces(arg2) < spilled3.player.Tuning.NeededRaces then
								spilled3.player.ClearStart(arg5)
								tbl2.Stage = "Trial - Waiting Help Accounts"
								return spilled3.player.Tuning.StepDelay
							end

							local player2 = spilled3.player
							player2.DoorReadyAt = spilled3.player.DoorReadyAt or os.clock()
							local doorReadyAt = spilled3.player.DoorReadyAt
							if os.clock() - doorReadyAt < spilled3.player.Tuning.ReadySeconds then
								return spilled3.player.Tuning.StepDelay
							end
							local num6 = spilled3.player.Now()

							if not spilled3.player.StartAt or spilled3.player.StartAt + spilled3.player.Tuning.StartWindowSeconds < num6 then
								if next(spilled3.player.FindOpenMaps()) then
									spilled3.player.ClearStart(arg5)
									tbl2.Stage = "Trial - Waiting Other Trials"
									return spilled3.player.Tuning.WaitDelay
								end

								spilled3.player.StartAt = num6 + spilled3.player.Tuning.StartDelaySeconds
								spilled3.player.WriteStart(spilled3.player.StartAt)
							end

							if spilled3.player.StartAt <= num6 then
								tbl2.Stage = "Trial - Starting"
								spilled3.player.UseV3(arg3)
							end

							return spilled3.player.Tuning.StepDelay
						end

						spilled3.player.ClearStart(arg5)
						tbl2.Stage = "Trial - Waiting Full Moon"
						return spilled3.player.Tuning.WaitDelay
					end

					spilled3.player.Step = function(arg)
						-- proto t2376
						local v, humanoid, instance2 = fn38()

						if humanoid and instance2 and humanoid.Health > 0 then
							local parent2 = instance2.Parent
							local race = spilled3.player.ReadRace(localPlayer)
							local race2 = race and spilled3.player.Races[race]
							local position = instance2.Position

							if race2 then
								spilled3.player.StartGuard()

								if spilled3.player.IsInTrial(race2, position) then
									if spilled3.player.Character ~= parent2 then
										spilled3.player.EnteredAt = os.clock()
									end

									spilled3.player.Character = parent2
									spilled3.player.ArenaAt = nil

									if spilled3.player.EnteredAt then
										local enteredAt = spilled3.player.EnteredAt

										if os.clock() - enteredAt < spilled3.player.Tuning.StrangerSeconds and not spilled3.player.IsSolo() and spilled3.player.HasStrangerMap() then
											tbl2.Stage = "Trial - Stranger Joined"
											spilled3.player.EnteredAt = nil
											humanoid.Health = 0
											return spilled3.player.Tuning.RetryDelay
										end
									end

									return spilled3.player.Run(race2, humanoid, instance2)
								end

								spilled2.fn93()
								local v2 = spilled3.player.IsInTemple(position)

								if v2 then
									spilled3.player.TempleTryAt = nil
									spilled2.fn79()
								end

								if spilled3.player.Character then
									if spilled3.player.Character == parent2 and v2 then
										return spilled3.player.StepArena(arg, humanoid, instance2)
									end

									if spilled3.player.WasArenaOpen then
										return spilled3.player.EndFight(arg)
									end
									spilled3.player.Reset()
									tbl2.Stage = "Trial Failed"
								end

								if spilled3.player.HasV3Ability(parent2) then
									if race2.Kind ~= "Beast" then
										if v2 then
											return spilled3.player.WaitAtDoor(race2, race, parent2, instance2, arg)
										end
									else
										if not spilled3.tbl21.Ensure(instance2) then
											return spilled3.player.Tuning.StepDelay
										end

										if v2 then
											return spilled3.player.WaitAtDoor(race2, race, parent2, instance2, arg)
										end
									end

									return spilled3.player.GoToTemple(arg)
								end

								tbl2.Stage = "Trial - No V3 Ability"
								return spilled3.player.Tuning.LockedDelay
							end

							tbl2.Stage = "Trial - Race Not Supported"
							return spilled3.player.Tuning.LockedDelay
						end

						if arg then
							local deadPollSeconds = spilled3.player.Tuning.DeadPollSeconds
							if deadPollSeconds then
								return deadPollSeconds
							end
						end

						return spilled3.player.Tuning.WaitDelay
					end

					spilled3.player.StepMainServer = function()
						-- proto t3051
						local name = localPlayer.Name
						local group = spilled3.player.ReadGroup()
						local flag2 = group ~= nil
						local writeSeconds, mainAt, writeSeconds2, groupWriteAt, flag3

						if flag2 then
							flag2 = group.JobId == game.JobId

							if flag2 then
								if spilled3.player.IsFullMoon() then
									if group then
										if group.Done[name] ~= group.JobId then
											if group then
												if type(group.Main) ~= "string" then
													if flag2 then
														if not (spilled3.player.GroupWriteAt <= os.clock()) then
															return nil
														end
														writeSeconds = spilled3.player.Tuning.WriteSeconds
														spilled3.player.GroupWriteAt = os.clock() + writeSeconds
														group.Main = name
														group.MainAt = os.time()
														group.Time = os.time()
														spilled3.player.WriteGroup(group)
														return nil
													end
												elseif group.Main ~= name then
													if type(group.MainAt) == "number" then
														mainAt = group.MainAt

														if os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds then
															tbl2.Stage = "Trial - Waiting Turn"
															spilled3.player.WriteWant()
															return spilled3.player.Tuning.RetryDelay
														end
													end

													if flag2 then
														if not (spilled3.player.GroupWriteAt <= os.clock()) then
															return nil
														end
														writeSeconds = spilled3.player.Tuning.WriteSeconds
														spilled3.player.GroupWriteAt = os.clock() + writeSeconds
														group.Main = name
														group.MainAt = os.time()
														group.Time = os.time()
														spilled3.player.WriteGroup(group)
														return nil
													end
												elseif flag2 then
													if not (spilled3.player.GroupWriteAt <= os.clock()) then
														return nil
													end
													writeSeconds = spilled3.player.Tuning.WriteSeconds
													spilled3.player.GroupWriteAt = os.clock() + writeSeconds
													group.Main = name
													group.MainAt = os.time()
													group.Time = os.time()
													spilled3.player.WriteGroup(group)
													return nil
												end

												if group.Main ~= name then
													writeSeconds2 = spilled3.player.Tuning.WriteSeconds
													spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
													group.Main = name
													group.MainAt = os.time()
													spilled3.player.WriteGroup(group)
												else
													groupWriteAt = spilled3.player.GroupWriteAt
													flag3 = os.clock() >= groupWriteAt

													if flag3 then
														writeSeconds2 = spilled3.player.Tuning.WriteSeconds
														spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
														group.Main = name
														group.MainAt = os.time()
														spilled3.player.WriteGroup(group)
														tbl2.Stage = "Trial - Joining Group Server"
														spilled3.player.Join(group.JobId)
														return spilled3.player.Tuning.RetryDelay
													end
												end

												tbl2.Stage = "Trial - Joining Group Server"
												spilled3.player.Join(group.JobId)
												return spilled3.player.Tuning.RetryDelay
											end
										else
											if flag2 then
												tbl2.Stage = "Trial Done - Leaving Server"
												fn32()
												return spilled3.player.Tuning.LockedDelay
											end

											group = nil

											if group then
												if type(group.Main) ~= "string" then
													if flag2 then
														if not (spilled3.player.GroupWriteAt <= os.clock()) then
															return nil
														end
														writeSeconds = spilled3.player.Tuning.WriteSeconds
														spilled3.player.GroupWriteAt = os.clock() + writeSeconds
														group.Main = name
														group.MainAt = os.time()
														group.Time = os.time()
														spilled3.player.WriteGroup(group)
														return nil
													end
												elseif group.Main ~= name then
													if type(group.MainAt) == "number" then
														mainAt = group.MainAt

														if os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds then
															tbl2.Stage = "Trial - Waiting Turn"
															spilled3.player.WriteWant()
															return spilled3.player.Tuning.RetryDelay
														end
													end

													if flag2 then
														if not (spilled3.player.GroupWriteAt <= os.clock()) then
															return nil
														end
														writeSeconds = spilled3.player.Tuning.WriteSeconds
														spilled3.player.GroupWriteAt = os.clock() + writeSeconds
														group.Main = name
														group.MainAt = os.time()
														group.Time = os.time()
														spilled3.player.WriteGroup(group)
														return nil
													end
												elseif flag2 then
													if not (spilled3.player.GroupWriteAt <= os.clock()) then
														return nil
													end
													writeSeconds = spilled3.player.Tuning.WriteSeconds
													spilled3.player.GroupWriteAt = os.clock() + writeSeconds
													group.Main = name
													group.MainAt = os.time()
													group.Time = os.time()
													spilled3.player.WriteGroup(group)
													return nil
												end

												if group.Main ~= name then
													writeSeconds2 = spilled3.player.Tuning.WriteSeconds
													spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
													group.Main = name
													group.MainAt = os.time()
													spilled3.player.WriteGroup(group)
												else
													groupWriteAt = spilled3.player.GroupWriteAt
													flag3 = os.clock() >= groupWriteAt

													if flag3 then
														writeSeconds2 = spilled3.player.Tuning.WriteSeconds
														spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
														group.Main = name
														group.MainAt = os.time()
														spilled3.player.WriteGroup(group)
														tbl2.Stage = "Trial - Joining Group Server"
														spilled3.player.Join(group.JobId)
														return spilled3.player.Tuning.RetryDelay
													end
												end

												tbl2.Stage = "Trial - Joining Group Server"
												spilled3.player.Join(group.JobId)
												return spilled3.player.Tuning.RetryDelay
											end
										end
									elseif group then
										if type(group.Main) ~= "string" then
											if flag2 then
												if not (spilled3.player.GroupWriteAt <= os.clock()) then
													return nil
												end
												writeSeconds = spilled3.player.Tuning.WriteSeconds
												spilled3.player.GroupWriteAt = os.clock() + writeSeconds
												group.Main = name
												group.MainAt = os.time()
												group.Time = os.time()
												spilled3.player.WriteGroup(group)
												return nil
											end
										elseif group.Main ~= name then
											if type(group.MainAt) == "number" then
												mainAt = group.MainAt

												if os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds then
													tbl2.Stage = "Trial - Waiting Turn"
													spilled3.player.WriteWant()
													return spilled3.player.Tuning.RetryDelay
												end
											end

											if flag2 then
												if not (spilled3.player.GroupWriteAt <= os.clock()) then
													return nil
												end
												writeSeconds = spilled3.player.Tuning.WriteSeconds
												spilled3.player.GroupWriteAt = os.clock() + writeSeconds
												group.Main = name
												group.MainAt = os.time()
												group.Time = os.time()
												spilled3.player.WriteGroup(group)
												return nil
											end
										elseif flag2 then
											if not (spilled3.player.GroupWriteAt <= os.clock()) then
												return nil
											end
											writeSeconds = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds
											group.Main = name
											group.MainAt = os.time()
											group.Time = os.time()
											spilled3.player.WriteGroup(group)
											return nil
										end

										if group.Main ~= name then
											writeSeconds2 = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
											group.Main = name
											group.MainAt = os.time()
											spilled3.player.WriteGroup(group)
										else
											groupWriteAt = spilled3.player.GroupWriteAt
											flag3 = os.clock() >= groupWriteAt

											if flag3 then
												writeSeconds2 = spilled3.player.Tuning.WriteSeconds
												spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
												group.Main = name
												group.MainAt = os.time()
												spilled3.player.WriteGroup(group)
												tbl2.Stage = "Trial - Joining Group Server"
												spilled3.player.Join(group.JobId)
												return spilled3.player.Tuning.RetryDelay
											end
										end

										tbl2.Stage = "Trial - Joining Group Server"
										spilled3.player.Join(group.JobId)
										return spilled3.player.Tuning.RetryDelay
									end
								else
									pcall(delfile, spilled3.player.Tuning.GroupPath)
									group = nil
									flag2 = false

									if group then
										if group.Done[name] ~= group.JobId then
											if group then
												if type(group.Main) ~= "string" then
													if flag2 then
														if not (spilled3.player.GroupWriteAt <= os.clock()) then
															return nil
														end
														writeSeconds = spilled3.player.Tuning.WriteSeconds
														spilled3.player.GroupWriteAt = os.clock() + writeSeconds
														group.Main = name
														group.MainAt = os.time()
														group.Time = os.time()
														spilled3.player.WriteGroup(group)
														return nil
													end
												elseif group.Main ~= name then
													if type(group.MainAt) == "number" then
														mainAt = group.MainAt

														if os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds then
															tbl2.Stage = "Trial - Waiting Turn"
															spilled3.player.WriteWant()
															return spilled3.player.Tuning.RetryDelay
														end
													end

													if flag2 then
														if not (spilled3.player.GroupWriteAt <= os.clock()) then
															return nil
														end
														writeSeconds = spilled3.player.Tuning.WriteSeconds
														spilled3.player.GroupWriteAt = os.clock() + writeSeconds
														group.Main = name
														group.MainAt = os.time()
														group.Time = os.time()
														spilled3.player.WriteGroup(group)
														return nil
													end
												elseif flag2 then
													if not (spilled3.player.GroupWriteAt <= os.clock()) then
														return nil
													end
													writeSeconds = spilled3.player.Tuning.WriteSeconds
													spilled3.player.GroupWriteAt = os.clock() + writeSeconds
													group.Main = name
													group.MainAt = os.time()
													group.Time = os.time()
													spilled3.player.WriteGroup(group)
													return nil
												end

												if group.Main ~= name then
													writeSeconds2 = spilled3.player.Tuning.WriteSeconds
													spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
													group.Main = name
													group.MainAt = os.time()
													spilled3.player.WriteGroup(group)
												else
													groupWriteAt = spilled3.player.GroupWriteAt
													flag3 = os.clock() >= groupWriteAt

													if flag3 then
														writeSeconds2 = spilled3.player.Tuning.WriteSeconds
														spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
														group.Main = name
														group.MainAt = os.time()
														spilled3.player.WriteGroup(group)
														tbl2.Stage = "Trial - Joining Group Server"
														spilled3.player.Join(group.JobId)
														return spilled3.player.Tuning.RetryDelay
													end
												end

												tbl2.Stage = "Trial - Joining Group Server"
												spilled3.player.Join(group.JobId)
												return spilled3.player.Tuning.RetryDelay
											end
										else
											if flag2 then
												tbl2.Stage = "Trial Done - Leaving Server"
												fn32()
												return spilled3.player.Tuning.LockedDelay
											end

											group = nil

											if group then
												if type(group.Main) ~= "string" then
													if flag2 then
														if not (spilled3.player.GroupWriteAt <= os.clock()) then
															return nil
														end
														writeSeconds = spilled3.player.Tuning.WriteSeconds
														spilled3.player.GroupWriteAt = os.clock() + writeSeconds
														group.Main = name
														group.MainAt = os.time()
														group.Time = os.time()
														spilled3.player.WriteGroup(group)
														return nil
													end
												elseif group.Main ~= name then
													if type(group.MainAt) == "number" then
														mainAt = group.MainAt

														if os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds then
															tbl2.Stage = "Trial - Waiting Turn"
															spilled3.player.WriteWant()
															return spilled3.player.Tuning.RetryDelay
														end
													end

													if flag2 then
														if not (spilled3.player.GroupWriteAt <= os.clock()) then
															return nil
														end
														writeSeconds = spilled3.player.Tuning.WriteSeconds
														spilled3.player.GroupWriteAt = os.clock() + writeSeconds
														group.Main = name
														group.MainAt = os.time()
														group.Time = os.time()
														spilled3.player.WriteGroup(group)
														return nil
													end
												elseif flag2 then
													if not (spilled3.player.GroupWriteAt <= os.clock()) then
														return nil
													end
													writeSeconds = spilled3.player.Tuning.WriteSeconds
													spilled3.player.GroupWriteAt = os.clock() + writeSeconds
													group.Main = name
													group.MainAt = os.time()
													group.Time = os.time()
													spilled3.player.WriteGroup(group)
													return nil
												end

												if group.Main ~= name then
													writeSeconds2 = spilled3.player.Tuning.WriteSeconds
													spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
													group.Main = name
													group.MainAt = os.time()
													spilled3.player.WriteGroup(group)
												else
													groupWriteAt = spilled3.player.GroupWriteAt
													flag3 = os.clock() >= groupWriteAt

													if flag3 then
														writeSeconds2 = spilled3.player.Tuning.WriteSeconds
														spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
														group.Main = name
														group.MainAt = os.time()
														spilled3.player.WriteGroup(group)
														tbl2.Stage = "Trial - Joining Group Server"
														spilled3.player.Join(group.JobId)
														return spilled3.player.Tuning.RetryDelay
													end
												end

												tbl2.Stage = "Trial - Joining Group Server"
												spilled3.player.Join(group.JobId)
												return spilled3.player.Tuning.RetryDelay
											end
										end
									elseif group then
										if type(group.Main) ~= "string" then
											if flag2 then
												if not (spilled3.player.GroupWriteAt <= os.clock()) then
													return nil
												end
												writeSeconds = spilled3.player.Tuning.WriteSeconds
												spilled3.player.GroupWriteAt = os.clock() + writeSeconds
												group.Main = name
												group.MainAt = os.time()
												group.Time = os.time()
												spilled3.player.WriteGroup(group)
												return nil
											end
										elseif group.Main ~= name then
											if type(group.MainAt) == "number" then
												mainAt = group.MainAt

												if os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds then
													tbl2.Stage = "Trial - Waiting Turn"
													spilled3.player.WriteWant()
													return spilled3.player.Tuning.RetryDelay
												end
											end

											if flag2 then
												if not (spilled3.player.GroupWriteAt <= os.clock()) then
													return nil
												end
												writeSeconds = spilled3.player.Tuning.WriteSeconds
												spilled3.player.GroupWriteAt = os.clock() + writeSeconds
												group.Main = name
												group.MainAt = os.time()
												group.Time = os.time()
												spilled3.player.WriteGroup(group)
												return nil
											end
										elseif flag2 then
											if not (spilled3.player.GroupWriteAt <= os.clock()) then
												return nil
											end
											writeSeconds = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds
											group.Main = name
											group.MainAt = os.time()
											group.Time = os.time()
											spilled3.player.WriteGroup(group)
											return nil
										end

										if group.Main ~= name then
											writeSeconds2 = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
											group.Main = name
											group.MainAt = os.time()
											spilled3.player.WriteGroup(group)
										else
											groupWriteAt = spilled3.player.GroupWriteAt
											flag3 = os.clock() >= groupWriteAt

											if flag3 then
												writeSeconds2 = spilled3.player.Tuning.WriteSeconds
												spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
												group.Main = name
												group.MainAt = os.time()
												spilled3.player.WriteGroup(group)
												tbl2.Stage = "Trial - Joining Group Server"
												spilled3.player.Join(group.JobId)
												return spilled3.player.Tuning.RetryDelay
											end
										end

										tbl2.Stage = "Trial - Joining Group Server"
										spilled3.player.Join(group.JobId)
										return spilled3.player.Tuning.RetryDelay
									end
								end
							elseif group then
								if group.Done[name] ~= group.JobId then
									if group then
										if type(group.Main) ~= "string" then
											if flag2 then
												if not (spilled3.player.GroupWriteAt <= os.clock()) then
													return nil
												end
												writeSeconds = spilled3.player.Tuning.WriteSeconds
												spilled3.player.GroupWriteAt = os.clock() + writeSeconds
												group.Main = name
												group.MainAt = os.time()
												group.Time = os.time()
												spilled3.player.WriteGroup(group)
												return nil
											end
										elseif group.Main ~= name then
											if type(group.MainAt) == "number" then
												mainAt = group.MainAt

												if os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds then
													tbl2.Stage = "Trial - Waiting Turn"
													spilled3.player.WriteWant()
													return spilled3.player.Tuning.RetryDelay
												end
											end

											if flag2 then
												if not (spilled3.player.GroupWriteAt <= os.clock()) then
													return nil
												end
												writeSeconds = spilled3.player.Tuning.WriteSeconds
												spilled3.player.GroupWriteAt = os.clock() + writeSeconds
												group.Main = name
												group.MainAt = os.time()
												group.Time = os.time()
												spilled3.player.WriteGroup(group)
												return nil
											end
										elseif flag2 then
											if not (spilled3.player.GroupWriteAt <= os.clock()) then
												return nil
											end
											writeSeconds = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds
											group.Main = name
											group.MainAt = os.time()
											group.Time = os.time()
											spilled3.player.WriteGroup(group)
											return nil
										end

										if group.Main ~= name then
											writeSeconds2 = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
											group.Main = name
											group.MainAt = os.time()
											spilled3.player.WriteGroup(group)
										else
											groupWriteAt = spilled3.player.GroupWriteAt
											flag3 = os.clock() >= groupWriteAt

											if flag3 then
												writeSeconds2 = spilled3.player.Tuning.WriteSeconds
												spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
												group.Main = name
												group.MainAt = os.time()
												spilled3.player.WriteGroup(group)
												tbl2.Stage = "Trial - Joining Group Server"
												spilled3.player.Join(group.JobId)
												return spilled3.player.Tuning.RetryDelay
											end
										end

										tbl2.Stage = "Trial - Joining Group Server"
										spilled3.player.Join(group.JobId)
										return spilled3.player.Tuning.RetryDelay
									end
								else
									if flag2 then
										tbl2.Stage = "Trial Done - Leaving Server"
										fn32()
										return spilled3.player.Tuning.LockedDelay
									end

									group = nil

									if group then
										if type(group.Main) ~= "string" then
											if flag2 then
												if not (spilled3.player.GroupWriteAt <= os.clock()) then
													return nil
												end
												writeSeconds = spilled3.player.Tuning.WriteSeconds
												spilled3.player.GroupWriteAt = os.clock() + writeSeconds
												group.Main = name
												group.MainAt = os.time()
												group.Time = os.time()
												spilled3.player.WriteGroup(group)
												return nil
											end
										elseif group.Main ~= name then
											if type(group.MainAt) == "number" then
												mainAt = group.MainAt

												if os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds then
													tbl2.Stage = "Trial - Waiting Turn"
													spilled3.player.WriteWant()
													return spilled3.player.Tuning.RetryDelay
												end
											end

											if flag2 then
												if not (spilled3.player.GroupWriteAt <= os.clock()) then
													return nil
												end
												writeSeconds = spilled3.player.Tuning.WriteSeconds
												spilled3.player.GroupWriteAt = os.clock() + writeSeconds
												group.Main = name
												group.MainAt = os.time()
												group.Time = os.time()
												spilled3.player.WriteGroup(group)
												return nil
											end
										elseif flag2 then
											if not (spilled3.player.GroupWriteAt <= os.clock()) then
												return nil
											end
											writeSeconds = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds
											group.Main = name
											group.MainAt = os.time()
											group.Time = os.time()
											spilled3.player.WriteGroup(group)
											return nil
										end

										if group.Main ~= name then
											writeSeconds2 = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
											group.Main = name
											group.MainAt = os.time()
											spilled3.player.WriteGroup(group)
										else
											groupWriteAt = spilled3.player.GroupWriteAt
											flag3 = os.clock() >= groupWriteAt

											if flag3 then
												writeSeconds2 = spilled3.player.Tuning.WriteSeconds
												spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
												group.Main = name
												group.MainAt = os.time()
												spilled3.player.WriteGroup(group)
												tbl2.Stage = "Trial - Joining Group Server"
												spilled3.player.Join(group.JobId)
												return spilled3.player.Tuning.RetryDelay
											end
										end

										tbl2.Stage = "Trial - Joining Group Server"
										spilled3.player.Join(group.JobId)
										return spilled3.player.Tuning.RetryDelay
									end
								end
							elseif group then
								if type(group.Main) ~= "string" then
									if flag2 then
										if not (spilled3.player.GroupWriteAt <= os.clock()) then
											return nil
										end
										writeSeconds = spilled3.player.Tuning.WriteSeconds
										spilled3.player.GroupWriteAt = os.clock() + writeSeconds
										group.Main = name
										group.MainAt = os.time()
										group.Time = os.time()
										spilled3.player.WriteGroup(group)
										return nil
									end
								elseif group.Main ~= name then
									if type(group.MainAt) == "number" then
										mainAt = group.MainAt

										if os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds then
											tbl2.Stage = "Trial - Waiting Turn"
											spilled3.player.WriteWant()
											return spilled3.player.Tuning.RetryDelay
										end
									end

									if flag2 then
										if not (spilled3.player.GroupWriteAt <= os.clock()) then
											return nil
										end
										writeSeconds = spilled3.player.Tuning.WriteSeconds
										spilled3.player.GroupWriteAt = os.clock() + writeSeconds
										group.Main = name
										group.MainAt = os.time()
										group.Time = os.time()
										spilled3.player.WriteGroup(group)
										return nil
									end
								elseif flag2 then
									if not (spilled3.player.GroupWriteAt <= os.clock()) then
										return nil
									end
									writeSeconds = spilled3.player.Tuning.WriteSeconds
									spilled3.player.GroupWriteAt = os.clock() + writeSeconds
									group.Main = name
									group.MainAt = os.time()
									group.Time = os.time()
									spilled3.player.WriteGroup(group)
									return nil
								end

								if group.Main ~= name then
									writeSeconds2 = spilled3.player.Tuning.WriteSeconds
									spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
									group.Main = name
									group.MainAt = os.time()
									spilled3.player.WriteGroup(group)
								else
									groupWriteAt = spilled3.player.GroupWriteAt
									flag3 = os.clock() >= groupWriteAt

									if flag3 then
										writeSeconds2 = spilled3.player.Tuning.WriteSeconds
										spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
										group.Main = name
										group.MainAt = os.time()
										spilled3.player.WriteGroup(group)
										tbl2.Stage = "Trial - Joining Group Server"
										spilled3.player.Join(group.JobId)
										return spilled3.player.Tuning.RetryDelay
									end
								end

								tbl2.Stage = "Trial - Joining Group Server"
								spilled3.player.Join(group.JobId)
								return spilled3.player.Tuning.RetryDelay
							end
						elseif group then
							if group.Done[name] ~= group.JobId then
								if group then
									if type(group.Main) ~= "string" then
										if flag2 then
											if not (spilled3.player.GroupWriteAt <= os.clock()) then
												return nil
											end
											writeSeconds = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds
											group.Main = name
											group.MainAt = os.time()
											group.Time = os.time()
											spilled3.player.WriteGroup(group)
											return nil
										end
									elseif group.Main ~= name then
										if type(group.MainAt) == "number" then
											mainAt = group.MainAt

											if os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds then
												tbl2.Stage = "Trial - Waiting Turn"
												spilled3.player.WriteWant()
												return spilled3.player.Tuning.RetryDelay
											end
										end

										if flag2 then
											if not (spilled3.player.GroupWriteAt <= os.clock()) then
												return nil
											end
											writeSeconds = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds
											group.Main = name
											group.MainAt = os.time()
											group.Time = os.time()
											spilled3.player.WriteGroup(group)
											return nil
										end
									elseif flag2 then
										if not (spilled3.player.GroupWriteAt <= os.clock()) then
											return nil
										end
										writeSeconds = spilled3.player.Tuning.WriteSeconds
										spilled3.player.GroupWriteAt = os.clock() + writeSeconds
										group.Main = name
										group.MainAt = os.time()
										group.Time = os.time()
										spilled3.player.WriteGroup(group)
										return nil
									end

									if group.Main ~= name then
										writeSeconds2 = spilled3.player.Tuning.WriteSeconds
										spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
										group.Main = name
										group.MainAt = os.time()
										spilled3.player.WriteGroup(group)
									else
										groupWriteAt = spilled3.player.GroupWriteAt
										flag3 = os.clock() >= groupWriteAt

										if flag3 then
											writeSeconds2 = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
											group.Main = name
											group.MainAt = os.time()
											spilled3.player.WriteGroup(group)
											tbl2.Stage = "Trial - Joining Group Server"
											spilled3.player.Join(group.JobId)
											return spilled3.player.Tuning.RetryDelay
										end
									end

									tbl2.Stage = "Trial - Joining Group Server"
									spilled3.player.Join(group.JobId)
									return spilled3.player.Tuning.RetryDelay
								end
							else
								if flag2 then
									tbl2.Stage = "Trial Done - Leaving Server"
									fn32()
									return spilled3.player.Tuning.LockedDelay
								end

								group = nil

								if group then
									if type(group.Main) ~= "string" then
										if flag2 then
											if not (spilled3.player.GroupWriteAt <= os.clock()) then
												return nil
											end
											writeSeconds = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds
											group.Main = name
											group.MainAt = os.time()
											group.Time = os.time()
											spilled3.player.WriteGroup(group)
											return nil
										end
									elseif group.Main ~= name then
										if type(group.MainAt) == "number" then
											mainAt = group.MainAt

											if os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds then
												tbl2.Stage = "Trial - Waiting Turn"
												spilled3.player.WriteWant()
												return spilled3.player.Tuning.RetryDelay
											end
										end

										if flag2 then
											if not (spilled3.player.GroupWriteAt <= os.clock()) then
												return nil
											end
											writeSeconds = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds
											group.Main = name
											group.MainAt = os.time()
											group.Time = os.time()
											spilled3.player.WriteGroup(group)
											return nil
										end
									elseif flag2 then
										if not (spilled3.player.GroupWriteAt <= os.clock()) then
											return nil
										end
										writeSeconds = spilled3.player.Tuning.WriteSeconds
										spilled3.player.GroupWriteAt = os.clock() + writeSeconds
										group.Main = name
										group.MainAt = os.time()
										group.Time = os.time()
										spilled3.player.WriteGroup(group)
										return nil
									end

									if group.Main ~= name then
										writeSeconds2 = spilled3.player.Tuning.WriteSeconds
										spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
										group.Main = name
										group.MainAt = os.time()
										spilled3.player.WriteGroup(group)
									else
										groupWriteAt = spilled3.player.GroupWriteAt
										flag3 = os.clock() >= groupWriteAt

										if flag3 then
											writeSeconds2 = spilled3.player.Tuning.WriteSeconds
											spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
											group.Main = name
											group.MainAt = os.time()
											spilled3.player.WriteGroup(group)
											tbl2.Stage = "Trial - Joining Group Server"
											spilled3.player.Join(group.JobId)
											return spilled3.player.Tuning.RetryDelay
										end
									end

									tbl2.Stage = "Trial - Joining Group Server"
									spilled3.player.Join(group.JobId)
									return spilled3.player.Tuning.RetryDelay
								end
							end
						elseif group then
							if type(group.Main) ~= "string" then
								if flag2 then
									if not (spilled3.player.GroupWriteAt <= os.clock()) then
										return nil
									end
									writeSeconds = spilled3.player.Tuning.WriteSeconds
									spilled3.player.GroupWriteAt = os.clock() + writeSeconds
									group.Main = name
									group.MainAt = os.time()
									group.Time = os.time()
									spilled3.player.WriteGroup(group)
									return nil
								end
							elseif group.Main ~= name then
								if type(group.MainAt) == "number" then
									mainAt = group.MainAt

									if os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds then
										tbl2.Stage = "Trial - Waiting Turn"
										spilled3.player.WriteWant()
										return spilled3.player.Tuning.RetryDelay
									end
								end

								if flag2 then
									if not (spilled3.player.GroupWriteAt <= os.clock()) then
										return nil
									end
									writeSeconds = spilled3.player.Tuning.WriteSeconds
									spilled3.player.GroupWriteAt = os.clock() + writeSeconds
									group.Main = name
									group.MainAt = os.time()
									group.Time = os.time()
									spilled3.player.WriteGroup(group)
									return nil
								end
							elseif flag2 then
								if not (spilled3.player.GroupWriteAt <= os.clock()) then
									return nil
								end
								writeSeconds = spilled3.player.Tuning.WriteSeconds
								spilled3.player.GroupWriteAt = os.clock() + writeSeconds
								group.Main = name
								group.MainAt = os.time()
								group.Time = os.time()
								spilled3.player.WriteGroup(group)
								return nil
							end

							if group.Main ~= name then
								writeSeconds2 = spilled3.player.Tuning.WriteSeconds
								spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
								group.Main = name
								group.MainAt = os.time()
								spilled3.player.WriteGroup(group)
							else
								groupWriteAt = spilled3.player.GroupWriteAt

								if os.clock() >= groupWriteAt then
									writeSeconds2 = spilled3.player.Tuning.WriteSeconds
									spilled3.player.GroupWriteAt = os.clock() + writeSeconds2
									group.Main = name
									group.MainAt = os.time()
									spilled3.player.WriteGroup(group)
									tbl2.Stage = "Trial - Joining Group Server"
									spilled3.player.Join(group.JobId)
									return spilled3.player.Tuning.RetryDelay
								end
							end

							tbl2.Stage = "Trial - Joining Group Server"
							spilled3.player.Join(group.JobId)
							return spilled3.player.Tuning.RetryDelay
						end

						local scout = spilled3.player.ReadScout()

						if scout and scout ~= name:lower() then
							tbl2.Stage = "Trial - Waiting Scout"
							spilled3.player.WriteWant()
							return spilled3.player.Tuning.LockedDelay
						end

						if spilled3.player.BlockedJobId ~= game.JobId then
							if spilled3.player.IsEarlyFullMoon() then
								spilled3.player.WriteGroup({ JobId = game.JobId, Time = os.time(), Done = {}, Main = name, MainAt = os.time() })
								local writeSeconds3 = spilled3.player.Tuning.WriteSeconds
								spilled3.player.GroupWriteAt = os.clock() + writeSeconds3
								return nil
							end

							tbl2.Stage = "Trial - Finding Full Moon"
							spilled3.player.HopToFullMoon()
							return spilled3.player.Tuning.LockedDelay
						end

						tbl2.Stage = "Trial - Temple Blocked - Hopping"
						spilled3.player.HopToFullMoon()
						return spilled3.player.Tuning.LockedDelay
					end

					spilled3.player.HopToFullMoon = function()
						-- proto t3031
						if not (tbl2.NextHopAt <= os.clock()) then
							return
						end
						local hopRetrySeconds = tbl.HopRetrySeconds
						tbl2.NextHopAt = os.clock() + hopRetrySeconds
						fn35(spilled3.player.Tuning.FeedName, nil, spilled3.player.Tuning.MaxPlayers)
					end

					spilled3.player.IsServerBlocked = function(arg)
						-- proto t2983
						local tbl23 = {}

						for _, player2 in ipairs(Players:GetPlayers()) do
							tbl23[player2.Name:lower()] = true
						end

						local exitTo, missingCount = nil, 0 -- Suy ra từ hai nhánh đếm.

						for k in pairs(spilled3.player.ReadHelpers()) do
							if not tbl23[k] then
								missingCount += 1
								exitTo = 1
							end
						end

						local n76, player2, fullAt, fullAt2

						if exitTo == 1 then
							n76 = missingCount -- Đếm các tên còn thiếu trong một lượt.

							arg = arg and arg.Main

							if type(arg) ~= "string" then
								n76 += 1

								if not (n76 <= Players.MaxPlayers - #Players:GetPlayers()) then
									player2 = spilled3.player
									fullAt = spilled3.player.FullAt or os.clock()
									player2.FullAt = fullAt
									fullAt2 = spilled3.player.FullAt
									return os.clock() - fullAt2 >= spilled3.player.Tuning.FullSeconds
								end
							elseif tbl23[arg:lower()] then
								if not (n76 <= Players.MaxPlayers - #Players:GetPlayers()) then
									player2 = spilled3.player
									fullAt = spilled3.player.FullAt or os.clock()
									player2.FullAt = fullAt
									fullAt2 = spilled3.player.FullAt
									return os.clock() - fullAt2 >= spilled3.player.Tuning.FullSeconds
								end
							else
								n76 += 1

								if not (n76 <= Players.MaxPlayers - #Players:GetPlayers()) then
									player2 = spilled3.player
									fullAt = spilled3.player.FullAt or os.clock()
									player2.FullAt = fullAt
									fullAt2 = spilled3.player.FullAt
									return os.clock() - fullAt2 >= spilled3.player.Tuning.FullSeconds
								end
							end
						else
							arg = arg and arg.Main

							if type(arg) ~= "string" then
								n76 = 1

								if not (n76 <= Players.MaxPlayers - #Players:GetPlayers()) then
									player2 = spilled3.player
									fullAt = spilled3.player.FullAt or os.clock()
									player2.FullAt = fullAt
									fullAt2 = spilled3.player.FullAt
									return os.clock() - fullAt2 >= spilled3.player.Tuning.FullSeconds
								end
							elseif tbl23[arg:lower()] then
								if not (Players.MaxPlayers - #Players:GetPlayers() >= 0) then
									player2 = spilled3.player
									fullAt = spilled3.player.FullAt or os.clock()
									player2.FullAt = fullAt
									fullAt2 = spilled3.player.FullAt
									return os.clock() - fullAt2 >= spilled3.player.Tuning.FullSeconds
								end
							elseif not (Players.MaxPlayers - #Players:GetPlayers() >= 1) then
								spilled3.player.FullAt = spilled3.player.FullAt or os.clock()
								fullAt2 = spilled3.player.FullAt
								return os.clock() - fullAt2 >= spilled3.player.Tuning.FullSeconds
							end
						end

						spilled3.player.FullAt = nil
						return false
					end

					spilled3.player.StepScout = function()
						-- proto t2356
						local group = spilled3.player.ReadGroup()
						local flag2 = group ~= nil

						if flag2 then
							flag2 = group.JobId == game.JobId

							if flag2 then
								if spilled3.player.IsFullMoon() then
									if group then
										if not flag2 then
											tbl2.Stage = "Help - Joining Main"
											spilled3.player.Join(group.JobId)
											return spilled3.player.Tuning.LockedDelay
										end
									else
										if not spilled3.player.IsFullMoon() then
											tbl2.Stage = "Help - Finding Full Moon"
											spilled3.player.HopToFullMoon()
											return spilled3.player.Tuning.LockedDelay
										end

										if spilled3.player.BlockedJobId == game.JobId then
											tbl2.Stage = "Help - Temple Blocked - Hopping"
											spilled3.player.HopToFullMoon()
											return spilled3.player.Tuning.LockedDelay
										end
									end
								else
									pcall(delfile, spilled3.player.Tuning.GroupPath)
									group = nil
									flag2 = false

									if group then
										if not flag2 then
											tbl2.Stage = "Help - Joining Main"
											spilled3.player.Join(group.JobId)
											return spilled3.player.Tuning.LockedDelay
										end
									else
										if not spilled3.player.IsFullMoon() then
											tbl2.Stage = "Help - Finding Full Moon"
											spilled3.player.HopToFullMoon()
											return spilled3.player.Tuning.LockedDelay
										end

										if spilled3.player.BlockedJobId == game.JobId then
											tbl2.Stage = "Help - Temple Blocked - Hopping"
											spilled3.player.HopToFullMoon()
											return spilled3.player.Tuning.LockedDelay
										end
									end
								end
							elseif group then
								if not flag2 then
									tbl2.Stage = "Help - Joining Main"
									spilled3.player.Join(group.JobId)
									return spilled3.player.Tuning.LockedDelay
								end
							else
								if not spilled3.player.IsFullMoon() then
									tbl2.Stage = "Help - Finding Full Moon"
									spilled3.player.HopToFullMoon()
									return spilled3.player.Tuning.LockedDelay
								end

								if spilled3.player.BlockedJobId == game.JobId then
									tbl2.Stage = "Help - Temple Blocked - Hopping"
									spilled3.player.HopToFullMoon()
									return spilled3.player.Tuning.LockedDelay
								end
							end
						elseif group then
							if not flag2 then
								tbl2.Stage = "Help - Joining Main"
								spilled3.player.Join(group.JobId)
								return spilled3.player.Tuning.LockedDelay
							end
						else
							if not spilled3.player.IsFullMoon() then
								tbl2.Stage = "Help - Finding Full Moon"
								spilled3.player.HopToFullMoon()
								return spilled3.player.Tuning.LockedDelay
							end

							if spilled3.player.BlockedJobId == game.JobId then
								tbl2.Stage = "Help - Temple Blocked - Hopping"
								spilled3.player.HopToFullMoon()
								return spilled3.player.Tuning.LockedDelay
							end
						end

						if spilled3.player.IsServerBlocked(group) then
							pcall(delfile, spilled3.player.Tuning.GroupPath)
							tbl2.Stage = "Help - Server Full - Hopping"
							spilled3.player.HopToFullMoon()
							return spilled3.player.Tuning.LockedDelay
						end

						local v = fn39()
						local writeSeconds

						if spilled3.player.FullAt then
							if v and spilled3.player.IsInTemple(v) then
								local groupWriteAt = spilled3.player.GroupWriteAt
								if not (groupWriteAt <= os.clock()) then
									return nil
								end
								writeSeconds = spilled3.player.Tuning.WriteSeconds
								spilled3.player.GroupWriteAt = os.clock() + writeSeconds
								group = group or { JobId = game.JobId, Done = {} }
								group.Time = os.time()
								spilled3.player.WriteGroup(group)
								return nil
							end

							tbl2.Stage = "Help - Server Full - Waiting"
							return spilled3.player.Tuning.WaitDelay
						end

						if not (spilled3.player.GroupWriteAt <= os.clock()) then
							return nil
						end
						writeSeconds = spilled3.player.Tuning.WriteSeconds
						spilled3.player.GroupWriteAt = os.clock() + writeSeconds
						group = group or { JobId = game.JobId, Done = {} }
						group.Time = os.time()
						spilled3.player.WriteGroup(group)
						return nil
					end

					local function stepHelperServer(arg)
						-- proto t1769
						local group = spilled3.player.ReadGroup()
						local v = spilled3.player.IsNeeded(group)
						local name = localPlayer.Name

						if spilled3.player.ReadScout() ~= name:lower() then
							if group then
								if v then
									if group.JobId ~= game.JobId then
										tbl2.Stage = "Help - Joining Main"
										spilled3.player.Join(group.JobId)
										return spilled3.player.Tuning.LockedDelay
									end

									return nil
								end

								return spilled3.player.StepIdle(arg)
							end

							return spilled3.player.StepIdle(arg)
						end

						if v then
							return spilled3.player.StepScout()
						end
						return spilled3.player.StepIdle(arg)
					end

					spilled3.player.StepHelperServer = stepHelperServer
					
					spilled3.player.IsBusy = function()
						-- proto t3638
						local livingPart = spilled3.player.ReadLivingPart(localPlayer)
						local v = spilled3.player.Races[spilled3.player.ReadRace(localPlayer) or ""]
						local flag2 = spilled3.player.Character ~= nil

						if not flag2 then
							flag2 = livingPart ~= nil

							if flag2 then
								flag2 = v ~= nil
								if flag2 then
									return (spilled3.player.IsInTrial(v, livingPart.Position))
								end
							end
						end

						return flag2
					end

					spilled3.player.KeepClaim = function()
						-- proto t2923
						local groupWriteAt = spilled3.player.GroupWriteAt

						if not (os.clock() < groupWriteAt) then
							local group = spilled3.player.ReadGroup()

							if group then
								if group.JobId ~= game.JobId then
									return
								end

								if group.Main ~= localPlayer.Name then
									return
								end
								local writeSeconds = spilled3.player.Tuning.WriteSeconds
								spilled3.player.GroupWriteAt = os.clock() + writeSeconds
								group.MainAt = os.time()
								group.Time = os.time()
								spilled3.player.WriteGroup(group)
								return
							end

							return
						end
					end

					spilled3.player.StepMain = function()
						-- proto t2903
						if spilled3.player.IsBusy() then
							spilled3.player.KeepClaim()
						else
							local v = spilled3.player.StepMainServer()
							if v then
								return v
							end
						end

						return spilled3.player.Step(false)
					end

					spilled3.player.StepHelper = function(arg)
						-- proto t1152
						if tbl2.TempleUnlocked then
							if not spilled3.player.IsBusy() then
								local v = spilled3.player.StepHelperServer(arg)
								if v then
									return v
								end
							end

							return spilled3.player.Step(true)
						end

						tbl2.Stage = "Help - Temple Locked"
						return spilled3.player.Tuning.LockedDelay
					end

					spilled3.tbl23 = {
						Tuning = {
							BossName = "Cake Prince",
							FeedName = "Cake Prince",
							FightHeight = -50,
							SpawnerCommand = "CakePrinceSpawner",
							ReadyText = "open the portal",
							SpawnerSeconds = 5,
							OpenSeconds = 10,
							MirrorCenter = Vector3.new(-2089.87, 4536.92, -14800.01),
							MirrorRadius = 1100,
							MirrorPath = { "Map", "CakeLoaf", "BigMirror", "Main" },
							MirrorFallback = Vector3.new(-2151.5, 149, -12404.5),
							MirrorApproachOffset = Vector3.new(40, 0, 0),
							MirrorEntrySeconds = 3,
							ExitWaitSeconds = 30,
						},
						SpawnerCheckedAt = -math.huge,
						SpawnerOpenedAt = -math.huge,
						OpenAttempts = 0,
						IsInMirror = function(num6)
							-- proto t2893
							return (num6 - spilled3.tbl23.Tuning.MirrorCenter).Magnitude < spilled3.tbl23.Tuning.MirrorRadius
						end,
						ReadMirrorPosition = function()
							-- proto t2883
							local workspaceRoot = workspace

							for _, v in ipairs(spilled3.tbl23.Tuning.MirrorPath) do
								workspaceRoot = workspaceRoot and workspaceRoot:FindFirstChild(v)
							end

							if workspaceRoot and workspaceRoot:IsA("BasePart") then
								return workspaceRoot.Position
							end
							return spilled3.tbl23.Tuning.MirrorFallback
						end,
					}

					spilled3.tbl23.EnterMirror = function()
						-- proto t3508
						tbl2.Stage = "Fragments - Entering Mirror"
						local mirrorPosition = spilled3.tbl23.ReadMirrorPosition()
						local n76 = mirrorPosition + spilled3.tbl23.Tuning.MirrorApproachOffset
						local v = fn43()
						local v2, v3 = spilled3.fn57(n76, 0, v)
						local mirrorEntrySeconds, n77, v4

						if getgenv().LeicaTravel ~= v then
							if v2 then
								fn37(mirrorPosition, { Speed = track.Speed, Height = 0 })
								mirrorEntrySeconds = spilled3.tbl23.Tuning.MirrorEntrySeconds
								n77 = os.clock() + mirrorEntrySeconds

								while os.clock() < n77 do
									v4 = fn39()
									if v4 and spilled3.tbl23.IsInMirror(v4) then
										break
									end
									task.wait(0.1)
								end

								fn37(nil)
								return
							end
						else
							getgenv().LeicaTravel = nil

							if v2 then
								fn37(mirrorPosition, { Speed = track.Speed, Height = 0 })
								mirrorEntrySeconds = spilled3.tbl23.Tuning.MirrorEntrySeconds
								n77 = os.clock() + mirrorEntrySeconds

								while os.clock() < n77 do
									v4 = fn39()
									if v4 and spilled3.tbl23.IsInMirror(v4) then
										break
									end
									task.wait(0.1)
								end

								fn37(nil)
								return
							end
						end

						warn(tostring(v3))
					end

					spilled3.tbl23.AwaitExit = function()
						-- proto t1409
						tbl2.Stage = "Fragments - Waiting Game Exit"
						fn37(nil)
						local exitWaitSeconds = spilled3.tbl23.Tuning.ExitWaitSeconds
						local n76 = os.clock() + exitWaitSeconds
						local exitTo

						while true do
							if not (os.clock() < n76) then
								exitTo = 1
								break
							else
								if screenGui.Parent then
									local v = fn39()

									if v then
										if spilled3.tbl23.IsInMirror(v) then
											task.wait(1)
											continue
										else
											exitTo = 2
											break
										end
									end
								else
									exitTo = 1
									break
								end

								break
							end
						end

						if exitTo == 1 then
							local humanoid
							humanoid, humanoid = fn38()

							if humanoid and humanoid.Health > 0 then
								tbl2.Stage = "Fragments - Resetting Out Of Mirror"
								humanoid.Health = 0
								return
							end

							return
						end
					end

					spilled3.tbl23.TryOpenPortal = function()
						-- proto t154
						local spawnerCheckedAt = spilled3.tbl23.SpawnerCheckedAt

						if not (os.clock() - spawnerCheckedAt < spilled3.tbl23.Tuning.SpawnerSeconds) then
							spilled3.tbl23.SpawnerCheckedAt = os.clock()
							local ok, text = pcall(commF.InvokeServer, commF, spilled3.tbl23.Tuning.SpawnerCommand)

							if ok then
								if type(text) ~= "string" then
									return
								end

								if string.find(text, spilled3.tbl23.Tuning.ReadyText, 1, true) ~= nil then
									local spawnerOpenedAt = spilled3.tbl23.SpawnerOpenedAt

									if not (os.clock() - spawnerOpenedAt < spilled3.tbl23.Tuning.OpenSeconds) then
										spilled3.tbl23.SpawnerOpenedAt = os.clock()
										spilled3.tbl23.OpenAttempts = spilled3.tbl23.OpenAttempts + 1
										if spilled3.tbl23.OpenAttempts % 2 ~= 1 then
											pcall(commF.InvokeServer, commF, spilled3.tbl23.Tuning.SpawnerCommand)
											return
										end
										pcall(commF.InvokeServer, commF, spilled3.tbl23.Tuning.SpawnerCommand, true)
										return
									end

									return
								end

								return
							end

							return
						end
					end

					spilled3.tbl23.Step = function(arg, runCost)
						-- proto t2396
						local v, humanoid, v2 = fn38()

						if humanoid then
							if v2 then
								if not (humanoid.Health > 0) then
									return spilled3.player.Tuning.WaitDelay
								end
								local v3 = spilled3.tbl23.IsInMirror(v2.Position)
								local character = fn19(spilled3.tbl23.Tuning.BossName)

								if character then
									spilled3.tbl23.OpenAttempts = 0

									if spilled3.tbl23.IsInMirror(character.HumanoidRootPart.Position) then
										if not v3 then
											spilled3.tbl23.RunCost = runCost
											spilled3.tbl23.EnterMirror()
											return spilled3.player.Tuning.StepDelay
										end
									elseif not spilled3.fn76(character) then
										return spilled3.player.Tuning.RetryDelay
									end

									tbl2.Stage = "Fragments - Fighting Cake Prince"

									if spilled3.fn75(character, function()
										-- proto t5808
										local parent2 = screenGui.Parent
										local flag2 = not parent2

										if parent2 then
											flag2 = runCost == nil
											if flag2 then
												return (spilled3.player.ReadCall())
											end
										end

										return flag2
									end, false, spilled3.tbl23.Tuning.FightHeight) then
										fn11("Cake Prince Down")
										spilled3.tbl23.AwaitExit()
									end

									return spilled3.player.Tuning.RetryDelay
								end

								if v3 then
									spilled3.tbl23.AwaitExit()
									return spilled3.player.Tuning.RetryDelay
								end
								spilled3.tbl23.TryOpenPortal()
								local str

								if runCost then
									str = "Fragments - Need " .. runCost .. " - Checking Cake Prince"
								else
									str = "Help Idle - Checking Cake Prince"
								end

								if spilled3.fn77(arg, str) then
									fn35(spilled3.tbl23.Tuning.FeedName)
								end

								return spilled3.player.Tuning.RetryDelay
							end

							return spilled3.player.Tuning.WaitDelay
						end

						return spilled3.player.Tuning.WaitDelay
					end

					spilled3.player.WriteWant = function()
						-- proto t2853
						local wantWriteAt = spilled3.player.WantWriteAt

						if not (os.clock() < wantWriteAt) then
							local writeSeconds = spilled3.player.Tuning.WriteSeconds
							spilled3.player.WantWriteAt = os.clock() + writeSeconds
							local ok, result = pcall(writefile, spilled3.player.Tuning.WantPath, HttpService:JSONEncode({ Name = localPlayer.Name, Time = os.time() }))
							if ok then
								return
							end
							warn("Trial Want Write Failed: " .. tostring(result))
							return
						end
					end

					spilled3.player.ClearWant = function()
						-- proto t1093
						local ok, instance2 = pcall(function()
							-- proto t5820
							return HttpService:JSONDecode(readfile(spilled3.player.Tuning.WantPath))
						end)

						if ok and type(instance2) == "table" and instance2.Name == localPlayer.Name then
							pcall(delfile, spilled3.player.Tuning.WantPath)
						end

						spilled3.player.WantWriteAt = 0
					end

					spilled3.player.ReleaseClaim = function()
						-- proto t442
						local releaseCheckAt = spilled3.player.ReleaseCheckAt

						if not (os.clock() < releaseCheckAt) then
							local callCheckSeconds = spilled3.player.Tuning.CallCheckSeconds
							spilled3.player.ReleaseCheckAt = os.clock() + callCheckSeconds
							local group = spilled3.player.ReadGroup()

							if group and group.Main == localPlayer.Name then
								group.Main = nil
								group.MainAt = nil
								group.StartAt = nil
								spilled3.player.WriteGroup(group)
							end

							spilled3.player.ClearWant()
							return
						end
					end

					local function isWanted()
						-- proto t2843
						local ok, result = pcall(function()
							-- proto t5832
							return HttpService:JSONDecode(readfile(spilled3.player.Tuning.WantPath))
						end)

						if ok then
							if type(result) ~= "table" then
								return false
							end

							if type(result.Name) ~= "string" or result.Name:lower() ~= accountRoster.config.MainAccount then
								return false
							end
							if type(result.Time) ~= "number" then
								return false
							end
							local time = result.Time
							return os.time() - time <= spilled3.player.Tuning.FreshSeconds
						end

						return false
					end

					do -- G6 · num + 203551386 ~= 132238505
						
						spilled3.player.IsWanted = isWanted

						spilled3.player.IsNeeded = function(arg)
							-- proto t2833
							if arg ~= nil and type(arg.MainAt) == "number" then
								local mainAt = arg.MainAt
								local flag2 = os.time() - mainAt < spilled3.player.Tuning.ClaimSeconds
								if flag2 then
									return flag2
								end
							end

							return (spilled3.player.IsWanted())
						end

						spilled3.player.ReadCall = function()
							-- proto t2813
							local callCheckAt = spilled3.player.CallCheckAt

							if not (os.clock() < callCheckAt) then
								local callCheckSeconds = spilled3.player.Tuning.CallCheckSeconds
								spilled3.player.CallCheckAt = os.clock() + callCheckSeconds
								local group = spilled3.player.ReadGroup()

								if group then
									spilled3.player.HasCall = group.JobId ~= game.JobId and spilled3.player.IsNeeded(group)
								else
									local player2 = spilled3.player
									local name = localPlayer.Name
									player2.HasCall = spilled3.player.ReadScout() == name:lower() and spilled3.player.IsWanted() and not spilled3.player.IsFullMoon()
								end

								return spilled3.player.HasCall
							end

							return spilled3.player.HasCall
						end

						spilled3.player.StepIdle = function(arg)
							-- proto t2803
							return spilled3.tbl23.Step(arg, nil)
						end

						spilled3.tbl24 = nil

						spilled3.tbl25 = {
							Tuning = {
								BoneCenter = Vector3.new(-9500, 170, 6000),
								BoneAreaStuds = 1000,
								BoneMobs = {
									"Reborn Skeleton",
									"Living Zombie",
									"Demonic Soul",
									"Posessed Mummy",
								},
								ConfirmSeconds = 10,
								GearRetrySeconds = 60,
								GearConfirmSeconds = 3,
								ClockCheckSeconds = 10,
								BranchLimit = 2,
								GearSlots = { "Gear2", "Gear3", "Gear4" },
								Branches = { "Alpha", "Omega" },
								ChangeOrder = { 2, 1 },
								V4RetrySeconds = 5,
								StrangerHopSeconds = 10,
								WinPointSeconds = 5,
								WinPollSeconds = 0.25,
								UpgradePrices = {
									1000,
									1500,
									2000,
									2250,
									2500,
									3000,
									3250,
									3500,
									3750,
									4000,
								},
								FullGearBuys = 5,
								ReadyPath = "Leica/FragmentReady_" .. localPlayer.Name .. ".txt",
							},
							TrainCodes = {
								true,
								[3] = true,
								[6] = true,
								[8] = true,
							},
						}

						spilled4.buyCodes = { [2] = true }
						spilled4.buyCodes[4] = true
						spilled4.buyCodes[7] = true
						spilled3.tbl25.BuyCodes = spilled4.buyCodes
						spilled3.tbl25.GearRetryAt = 0
						spilled3.tbl25.Clock = nil
						spilled3.tbl25.ClockAt = -math.huge
						spilled3.tbl25.BoughtKey = nil
						spilled3.tbl25.BoughtAt = 0
						spilled3.tbl25.V4TryAt = 0
						spilled3.tbl25.StrangerHopAt = 0

						spilled3.tbl25.ReadClock = function()
							-- proto t214
							local clockAt = spilled3.tbl25.ClockAt

							if not (os.clock() - clockAt < spilled3.tbl25.Tuning.ClockCheckSeconds) then
								local v, clock = pcall(commF.InvokeServer, commF, "TempleClock", "Check")
								v = v and type(clock) == "table" and clock.RaceDetails
								local flag2 = type(v) == "table" and type(v.A) == "number" and type(v.B) == "number"
								local tbl29 = spilled3.tbl25

								if flag2 then
									clock = clock or nil
								else
									clock = nil
									tbl29.Clock = clock
									spilled3.tbl25.ClockAt = os.clock()
									return spilled3.tbl25.Clock
								end

								tbl29.Clock = clock
								spilled3.tbl25.ClockAt = os.clock()
								return spilled3.tbl25.Clock
							end

							return spilled3.tbl25.Clock
						end

						spilled3.tbl25.PickGears = function(clock)
							-- proto t2117
							local details = clock.RaceDetails
							local slots = spilled3.tbl25.Tuning.GearSlots
							local limit = spilled3.tbl25.Tuning.BranchLimit
							local used = details.A + details.B
							local level = tonumber(clock.RaceLevel)

							if not level or level < 2 then
								return { {} }
							end

							if used < #slots then
								-- The VM consumes this draw even if the branch limit overrides it.
								local branches = spilled3.tbl25.Tuning.Branches
								local branch = branches[math.random(#branches)]
								if limit <= details.A then
									branch = "Omega"
								elseif limit <= details.B then
									branch = "Alpha"
								end
								return { { Slot = slots[used + 1], Branch = branch } }
							end

							local branch = if details.B < details.A then "Omega" else "Alpha"
							local choices = {}
							for _, key in ipairs(spilled3.tbl25.Tuning.ChangeOrder) do
								table.insert(choices, { Slot = slots[key], Branch = branch })
							end
							return choices
						end

						spilled3.tbl25.HasSpentPoint = function()
							-- proto t2595
							local gearConfirmSeconds = spilled3.tbl25.Tuning.GearConfirmSeconds
							local n76 = os.clock() + gearConfirmSeconds

							while true do
								task.wait(0.5)
								spilled3.tbl25.ClockAt = -math.huge
								local clock = spilled3.tbl25.ReadClock()
								if clock and clock.HadPoint ~= true then
									return true
								end

								if not (n76 <= os.clock()) then
									continue
								end
								break
							end

							return false
						end

						spilled3.tbl25.TrySpendGear = function()
							-- proto t2217
							local gearRetryAt = spilled3.tbl25.GearRetryAt

							if not (os.clock() < gearRetryAt) then
								local clock = spilled3.tbl25.ReadClock()

								if clock then
									if clock.HadPoint ~= true then
										return nil
									end
									tbl2.Stage = "V4 - Spending Gear"

									for _, v in ipairs(spilled3.tbl25.PickGears(clock)) do
										if v.Slot then
											pcall(commF.InvokeServer, commF, "TempleClock", "SpendPoint", v.Slot, v.Branch)
										else
											pcall(commF.InvokeServer, commF, "TempleClock", "SpendPoint")
										end

										if spilled3.tbl25.HasSpentPoint() then
											fn11("Gear Point Spent")
											return spilled3.player.Tuning.RetryDelay
										end
									end

									local gearRetrySeconds = spilled3.tbl25.Tuning.GearRetrySeconds
									spilled3.tbl25.GearRetryAt = os.clock() + gearRetrySeconds
									warn("Gear Failed: Point Not Spent")
									return spilled3.player.Tuning.RetryDelay
								end

								return nil
							end

							return nil
						end

						spilled3.tbl25.ReadReadyRace = function()
							-- proto t1689
							local ok, result = pcall(readfile, spilled3.tbl25.Tuning.ReadyPath)
							if ok and result then
								return result
							end
							return nil
						end

						spilled3.tbl25.SaveReadyRace = function(arg)
							-- proto t3350
							local ok, result = pcall(writefile, spilled3.tbl25.Tuning.ReadyPath, arg)
							if ok then
								return
							end
							warn("Fragment Check Save Failed: " .. tostring(result))
						end

						spilled3.tbl25.HasSpentGear = function()
							-- proto t2773
							local instance2 = localPlayer.Data:FindFirstChild("Race")
							local num6, n76

							if instance2 then
								local a = instance2:FindFirstChild("A")
								instance2 = instance2:FindFirstChild("B")

								if a then
									num6 = a.Value

									if num6 then
										if instance2 then
											n76 = instance2.Value or 0
										else
											n76 = 0
											return num6 + n76 > 0
										end
									else
										num6 = 0

										if instance2 then
											n76 = instance2.Value
											if not n76 then
												n76 = 0
												return num6 + n76 > 0
											end
										else
											n76 = 0
											return num6 + n76 > 0
										end
									end
								else
									num6 = 0

									if instance2 then
										n76 = instance2.Value
										if not n76 then
											n76 = 0
											return num6 + n76 > 0
										end
									else
										n76 = 0
										return num6 + n76 > 0
									end
								end
							else
								num6 = 0

								if instance2 then
									n76 = instance2.Value
									if not n76 then
										n76 = 0
										return num6 + n76 > 0
									end
								else
									n76 = 0
									return num6 + n76 > 0
								end
							end

							return num6 + n76 > 0
						end

						spilled3.tbl25.ReadPriceLimit = function()
							-- proto t937
							local config = accountRoster.config

							if config.FullTraining ~= true then
								if config.FullGear ~= true then
									return nil
								end
								return spilled3.tbl25.Tuning.FullGearBuys
							end

							return #spilled3.tbl25.Tuning.UpgradePrices
						end

						spilled3.tbl25.ReadRemainingCost = function(arg, arg2)
							-- proto t1291
							local n76 = 0

							-- F316 coerces the upper bound first and increments before testing.
							local last = arg2 + 0
							local i = arg - 1
							while i + 1 <= last do
								i += 1
								n76 += spilled3.tbl25.Tuning.UpgradePrices[i]
							end

							return n76
						end

						spilled3.tbl25.StepFragmentGoal = function(arg, num6)
							-- proto t2763
							local race = spilled3.player.ReadRace(localPlayer)
							local fragments = localPlayer.Data:FindFirstChild("Fragments")

							if fragments then
								local num7 = fragments.Value
								if num7 and not (num6 <= num7) or not num7 and not (num6 <= 0) then
									return spilled3.tbl23.Step(arg, num6)
								end
							elseif not (num6 <= 0) then
								return spilled3.tbl23.Step(arg, num6)
							end

							spilled3.tbl25.SaveReadyRace(race)
							return nil
						end

						spilled3.tbl25.IsReadyRace = function()
							-- proto t2744
							local race = spilled3.player.ReadRace(localPlayer)
							local flag2 = race == nil
							if flag2 then
								return flag2
							end
							return spilled3.tbl25.ReadReadyRace() == race
						end

						spilled3.tbl25.StepFullGearFragments = function(arg)
							-- proto t2734
							local priceLimit = spilled3.tbl25.ReadPriceLimit()

							if priceLimit then
								if spilled3.tbl25.IsReadyRace() then
									return nil
								end

								if spilled3.tbl25.HasSpentGear() then
									return nil
								end
								return spilled3.tbl25.StepFragmentGoal(arg, spilled3.tbl25.ReadRemainingCost(1, priceLimit))
							end

							return nil
						end

						local function stepBuyFragments(arg, arg2)
							-- proto t2724
							local priceLimit = spilled3.tbl25.ReadPriceLimit()

							if priceLimit then
								if spilled3.tbl25.IsReadyRace() then
									return nil
								end
								local num6 = table.find(spilled3.tbl25.Tuning.UpgradePrices, arg2)
								if num6 and not (priceLimit < num6) then
									return spilled3.tbl25.StepFragmentGoal(arg, spilled3.tbl25.ReadRemainingCost(num6, priceLimit))
								end
								spilled3.tbl25.SaveReadyRace(spilled3.player.ReadRace(localPlayer))
								return nil
							end

							return nil
						end

						spilled3.tbl25.StepBuyFragments = stepBuyFragments

						spilled3.tbl25.Buy = function(arg)
							-- proto t848
							local UpgradeRace = fn21("UpgradeRace")
							local UpgradeRace2, UpgradeRace3

							if UpgradeRace then
								UpgradeRace2 = tonumber(UpgradeRace[1])
								UpgradeRace3 = UpgradeRace[2]
								UpgradeRace = tonumber(UpgradeRace[3])
							else
								UpgradeRace2 = UpgradeRace
								UpgradeRace3 = UpgradeRace
							end

							local fragments = localPlayer.Data:FindFirstChild("Fragments")
							local flag2 = not UpgradeRace

							if UpgradeRace then
								flag2 = not (UpgradeRace > 0)
								if flag2 then
									tbl2.Stage = "V4 - Buy Failed: No Price"
									return spilled3.player.Tuning.LockedDelay
								end
							elseif flag2 then
								tbl2.Stage = "V4 - Buy Failed: No Price"
								return spilled3.player.Tuning.LockedDelay
							end

							local boughtKey = tostring(spilled3.player.ReadRace(localPlayer)) .. ":" .. tostring(UpgradeRace2) .. ":" .. tostring(UpgradeRace3)

							if spilled3.tbl25.BoughtKey == boughtKey then
								local boughtAt = spilled3.tbl25.BoughtAt

								if spilled3.tbl25.Tuning.ConfirmSeconds <= os.clock() - boughtAt then
									tbl2.Stage = "V4 - Buy Not Confirmed"
								end

								return spilled3.player.Tuning.LockedDelay
							end

							local v = spilled3.tbl25.StepBuyFragments(arg, UpgradeRace)
							if v then
								return v
							end

							if fragments then
								if not (fragments.Value < UpgradeRace) then
									spilled3.tbl25.BoughtKey = boughtKey
									spilled3.tbl25.BoughtAt = os.clock()
									tbl2.Stage = "V4 - Buying Upgrade"
									pcall(commF.InvokeServer, commF, "UpgradeRace", "Buy")
									task.wait(spilled3.player.Tuning.WaitDelay)
									local UpgradeRace4 = fn21("UpgradeRace")
									local upgradeCode

									if UpgradeRace4 then
										upgradeCode = tonumber(UpgradeRace4[1]) or tbl2.UpgradeCode
									else
										upgradeCode = tbl2.UpgradeCode
										tbl2.UpgradeCode = upgradeCode
										return spilled3.player.Tuning.RetryDelay
									end

									tbl2.UpgradeCode = upgradeCode
									return spilled3.player.Tuning.RetryDelay
								end

								return spilled3.tbl23.Step(arg, UpgradeRace)
							end

							return spilled3.tbl23.Step(arg, UpgradeRace)
						end

						spilled3.tbl25.UseV4 = function(instance2)
							-- proto t14
							local v4TryAt = spilled3.tbl25.V4TryAt

							if not (os.clock() < v4TryAt) then
								local raceEnergy = instance2.FindFirstChild(instance2, "RaceEnergy")
								local raceTransformed = instance2.FindFirstChild(instance2, "RaceTransformed")
								local stun = instance2:FindFirstChild("Stun")
								local busy = instance2:FindFirstChild("Busy")
								local flag2 = raceEnergy ~= nil

								if flag2 then
									flag2 = raceEnergy.Value >= 1

									if flag2 then
										flag2 = raceTransformed ~= nil

										if flag2 then
											flag2 = not raceTransformed.Value
										end
									end
								end

								stun = stun and stun.Value > 0
								local flag3 = not stun
								local events, activateRaceV4, v4RetrySeconds

								if stun then
									if flag2 then
										if flag3 then
											events = ReplicatedStorage:FindFirstChild("Events")

											if events then
												activateRaceV4 = events:FindFirstChild("ActivateRaceV4")

												if activateRaceV4 then
													v4RetrySeconds = spilled3.tbl25.Tuning.V4RetrySeconds
													spilled3.tbl25.V4TryAt = os.clock() + v4RetrySeconds
													activateRaceV4:Fire()
													return
												end
											end

											return
										end

										return
									end
								else
									flag3 = not (busy and busy.Value)

									if flag2 then
										if flag3 then
											events = ReplicatedStorage:FindFirstChild("Events")

											if events then
												activateRaceV4 = events:FindFirstChild("ActivateRaceV4")

												if activateRaceV4 then
													v4RetrySeconds = spilled3.tbl25.Tuning.V4RetrySeconds
													spilled3.tbl25.V4TryAt = os.clock() + v4RetrySeconds
													activateRaceV4:Fire()
													return
												end
											end

											return
										end

										return
									end
								end

								return
							end
						end

						spilled3.tbl25.HasStrangerAtBones = function()
							-- proto t2705
							for _, player2 in ipairs(Players:GetPlayers()) do
								local v = spilled3.player.IsMember(player2)
								local livingPart = not v

								if v then
									if not livingPart then
										continue
									end
								else
									livingPart = spilled3.player.ReadLivingPart(player2)
									if not livingPart then
										continue
									end
								end

								if not ((livingPart.Position - spilled3.tbl25.Tuning.BoneCenter).Magnitude <= spilled3.tbl25.Tuning.BoneAreaStuds) then
									continue
								end
								return true
							end

							return false
						end

						spilled3.tbl25.FindBoneMob = function()
							-- proto t74
							local num6 = fn39()

							if num6 then
								local anchor = spilled3.tbl15.Anchor
								local anchorName = spilled3.tbl15.AnchorName

								if anchor ~= nil and table.find(spilled3.tbl25.Tuning.BoneMobs, anchorName) ~= nil then
									local v = spilled2.fn82(anchorName, anchor.Position)

									if v then
										local position = anchor.Position
										if (fn40(v) - position).Magnitude < spilled3.tbl15.Radius then
											return v
										end
									end
								end

								local huge = (1 / 0.0)
								local v

								for _, boneMob in ipairs(spilled3.tbl25.Tuning.BoneMobs) do
									local v2 = spilled2.fn82(boneMob, num6)
									local num7

									if v2 then
										num7 = (fn40(v2) - num6).Magnitude

										if num7 then
											if not (num7 < huge) then
												continue
											end
										else
											num7 = (1 / 0.0)
											if not (num7 < huge) then
												continue
											end
										end
									else
										num7 = (1 / 0.0)
										if not (num7 < huge) then
											continue
										end
									end

									huge = num7
									v = v2
								end

								return v
							end

							return nil
						end

						spilled3.tbl25.Train = function()
							-- proto t1669
							local v, humanoid, instance2 = fn38()

							if humanoid then
								if instance2 then
									if not (humanoid.Health > 0) then
										return spilled3.player.Tuning.WaitDelay
									end
									local parent2 = instance2.Parent

									if (instance2.Position - spilled3.tbl25.Tuning.BoneCenter).Magnitude <= spilled3.tbl25.Tuning.BoneAreaStuds and spilled3.tbl25.HasStrangerAtBones() and spilled3.tbl25.StrangerHopAt <= os.clock() then
										local strangerHopSeconds = spilled3.tbl25.Tuning.StrangerHopSeconds
										spilled3.tbl25.StrangerHopAt = os.clock() + strangerHopSeconds
										tbl2.Stage = "V4 - Player Nearby - Hopping"
										fn32()
										return spilled3.player.Tuning.LockedDelay
									end

									local instance3 = spilled3.tbl25.FindBoneMob()

									if instance3 then
										if spilled3.fn76(instance3) then
											tbl2.Stage = "V4 - Training On " .. instance3.Name

											local function fn135()
												-- proto t5844
												local useV4 = spilled3.tbl25.UseV4
												pcall(useV4, parent2)
												return not screenGui.Parent
											end

											spilled3.fn75(instance3, fn135, true)
											return 0
										end

										return spilled3.player.Tuning.RetryDelay
									end

									local boneCenter = spilled2.fn83(spilled3.tbl25.Tuning.BoneMobs[1]) or spilled3.tbl25.Tuning.BoneCenter
									tbl2.Stage = "V4 - Going To Bone Mobs"
									local v2 = fn43()
									spilled3.fn57(boneCenter, spilled3.tbl14.HoverHeight, v2)

									if getgenv().LeicaTravel == v2 then
										getgenv().LeicaTravel = nil
									end

									return spilled3.player.Tuning.RetryDelay
								end

								return spilled3.player.Tuning.WaitDelay
							end

							return spilled3.player.Tuning.WaitDelay
						end

						spilled3.tbl25.FinishWin = function()
							-- proto t1321
							tbl2.Stage = "Trial Done - Choosing Gear"
							spilled3.tbl25.ClockAt = -math.huge
							local clock = spilled3.tbl25.ReadClock()
							local wonAt = spilled3.player.WonAt
							local flag2 = os.clock() - wonAt < spilled3.tbl25.Tuning.WinPointSeconds
							if clock and clock.HadPoint ~= true and flag2 or not clock and flag2 then
								return spilled3.tbl25.Tuning.WinPollSeconds
							end
							spilled3.player.WonAt = nil
							spilled3.tbl25.GearRetryAt = 0
							spilled3.tbl25.TrySpendGear()
							local group = spilled3.player.ReadGroup()

							if group and group.JobId == game.JobId then
								tbl2.Stage = "Trial Done - Leaving Server"
								local hopRetrySeconds = tbl.HopRetrySeconds
								tbl2.NextHopAt = os.clock() + hopRetrySeconds
								fn32()
								return spilled3.player.Tuning.LockedDelay
							end

							return 0
						end

						spilled3.tbl25.Step = function(arg)
							-- proto t2685
							if spilled3.player.IsBusy() then
								return spilled3.player.Step(false)
							end

							if spilled3.player.WonAt then
								return spilled3.tbl25.FinishWin()
							end
							local v = spilled3.tbl25.TrySpendGear()
							if v then
								return v
							end

							if spilled3.tbl24.IsCurrentFinished() then
								spilled3.player.ReleaseClaim()
								spilled3.tbl24.MarkCurrentDone()
								return spilled3.tbl24.Step(arg)
							end

							local upgradeCode = tbl2.UpgradeCode
							if spilled3.player.Codes[upgradeCode] then
								return spilled3.player.StepMain()
							end
							spilled3.player.ReleaseClaim()
							local group = spilled3.player.ReadGroup()

							if group and group.JobId == game.JobId then
								tbl2.Stage = "V4 - Leaving Trial Server"

								if tbl2.NextHopAt <= os.clock() then
									local hopRetrySeconds = tbl.HopRetrySeconds
									tbl2.NextHopAt = os.clock() + hopRetrySeconds
									fn32()
								end

								return spilled3.player.Tuning.LockedDelay
							end

							if spilled3.tbl25.TrainCodes[upgradeCode] then
								return spilled3.tbl25.Train()
							end

							if spilled3.tbl25.BuyCodes[upgradeCode] then
								return spilled3.tbl25.Buy(arg)
							end
							tbl2.Stage = "V4 - Unknown Upgrade State " .. tostring(upgradeCode)
							return spilled3.player.Tuning.LockedDelay
						end

						spilled3.fn134 = function(arg, arg2)
							-- proto t2675
							local seaTravelAt = tbl2.SeaTravelAt

							if not (os.clock() < seaTravelAt) then
								local seaTravelSeconds = tbl.SeaTravelSeconds
								tbl2.SeaTravelAt = os.clock() + seaTravelSeconds
								tbl2.Stage = "Going To " .. arg2
								local ok, result = pcall(commF.InvokeServer, commF, arg)
								if ok then
									return
								end
								warn("Sea Travel Failed: " .. tostring(result))
								fn11("Sea Travel Failed: Request Error")
								return
							end
						end

						spilled3.tbl26 = {
							RaceName = "Ghoul",
							ChangeOption = 4,
							EctoplasmGoal = 100,
							EctoplasmCheckSeconds = 5,
							TorchName = "Hellfire Torch",
							CaptainName = "Cursed Captain",
							CaptainFeedName = "Cursed Captain",
							MobNames = {
								"Ship Deckhand",
								"Ship Engineer",
								"Ship Steward",
								"Ship Officer",
							},
							ShipInterior = Vector3.new(923.2, 125.4, 32852.8),
							ExitDoorPath = { "GhostShipInterior", "Teleport" },
							DoorClearStuds = 8,
							InteriorStuds = 1500,
							CrowdStuds = 400,
							CrowdCheckSeconds = 1,
							CrowdCheckedAt = -math.huge,
							IsCrowdedNow = false,
							ActionSeconds = 1,
							ChangeRetrySeconds = 30,
							EctoplasmCount = nil,
							EctoplasmReadAt = -math.huge,
							ChangeTriedAt = -math.huge,
							IsCurrent = function()
								-- proto t1629
								local raceName = spilled3.tbl26.RaceName
								return spilled3.player.ReadRace(localPlayer) == raceName
							end,
							TryFreeChange = function()
								-- proto t3330
								local changeTriedAt = spilled3.tbl26.ChangeTriedAt

								if not (os.clock() - changeTriedAt < spilled3.tbl26.ChangeRetrySeconds) then
									spilled3.tbl26.ChangeTriedAt = os.clock()
									local ok, result = pcall(commF.InvokeServer, commF, "Ectoplasm", "Change", spilled3.tbl26.ChangeOption)
									if ok then
										task.wait(spilled3.tbl26.ActionSeconds)
										return spilled3.tbl26.IsCurrent()
									end
									warn("Ghoul Change Failed: " .. tostring(result))
									return false
								end

								return false
							end,
							ReadEctoplasm = function()
								-- proto t2625
								local ectoplasmReadAt = spilled3.tbl26.EctoplasmReadAt

								if not (os.clock() - ectoplasmReadAt < spilled3.tbl26.EctoplasmCheckSeconds) then
									spilled3.tbl26.EctoplasmReadAt = os.clock()
									local ok, text = pcall(commF.InvokeServer, commF, "Ectoplasm", "Check")
									local tbl29 = spilled3.tbl26
									local ectoplasmCount

									if ok then
										ectoplasmCount = tonumber(text) or nil
									else
										ectoplasmCount = nil
										tbl29.EctoplasmCount = ectoplasmCount
										return spilled3.tbl26.EctoplasmCount
									end

									tbl29.EctoplasmCount = ectoplasmCount
									return spilled3.tbl26.EctoplasmCount
								end

								return spilled3.tbl26.EctoplasmCount
							end,
							IsInsideShip = function(num6)
								-- proto t194
								return (num6 - spilled3.tbl26.ShipInterior).Magnitude < spilled3.tbl26.InteriorStuds
							end,
							IsSpawnSide = function(arg)
								-- proto t2615
								local path = tbl7.ReadPath(spilled3.tbl26.ExitDoorPath)

								if path then
									local x = path.CFrame:PointToObjectSpace(spilled3.tbl26.ShipInterior).X
									local x2 = path.CFrame:PointToObjectSpace(arg).X
									local n76 = path.Size.X / 2 + spilled3.tbl26.DoorClearStuds
									local flag2 = math.abs(x2) > n76
									if flag2 then
										return (x2 > 0) == (x > 0)
									end
									return flag2
								end

								return false
							end,
							FindShipMob = function()
								-- proto t2575
								local num6 = fn39()
								local enemies = workspace:FindFirstChild("Enemies")

								if num6 then
									if enemies then
										if spilled3.tbl26.IsInsideShip(num6) then
											if spilled3.tbl26.IsSpawnSide(num6) then
												local tbl29 = {}

												for _, key in ipairs(spilled3.tbl26.MobNames) do
													tbl29[key] = true
												end

												local huge = math.huge
												local v

												for _, child in ipairs(enemies:GetChildren()) do
													if tbl29[child.Name] and not spilled3.fn72(child) and spilled3.fn71(child) ~= nil then
														local num7 = fn40(child)

														if num7 and spilled3.tbl26.IsInsideShip(num7) and spilled3.tbl26.IsSpawnSide(num7) then
															local magnitude = (num7 - num6).Magnitude

															if magnitude < huge then
																huge = magnitude
																v = child
															end
														end
													end
												end

												return v
											end

											return nil
										end

										return nil
									end

									return nil
								end

								return nil
							end,
							IsCrowded = function()
								-- proto t1241
								if not (os.clock() - spilled3.tbl26.CrowdCheckedAt < spilled3.tbl26.CrowdCheckSeconds) then
									spilled3.tbl26.CrowdCheckedAt = os.clock()
									spilled3.tbl26.IsCrowdedNow = false
									local num6 = fn39()

									if num6 then
										for _, player2 in ipairs(Players:GetPlayers()) do
											if player2 ~= localPlayer and player2.Character then
												local num7 = fn40(player2.Character)
												if num7 and (num7 - num6).Magnitude < spilled3.tbl26.CrowdStuds then
													spilled3.tbl26.IsCrowdedNow = true
													break
												end
											end
										end

										return spilled3.tbl26.IsCrowdedNow
									end

									return false
								end

								return spilled3.tbl26.IsCrowdedNow
							end,
							GoToShip = function(stage)
								-- proto t1261
								tbl2.Stage = stage
								local v = fn43()
								local v2, v3 = spilled3.fn57(spilled3.tbl26.ShipInterior, spilled3.tbl14.HoverHeight, v)

								if getgenv().LeicaTravel ~= v then
									if not v2 and v3 then
										warn(tostring(v3))
										return
									end
								else
									getgenv().LeicaTravel = nil
									if not v2 and v3 then
										warn(tostring(v3))
										return
									end
								end
							end,
							FarmEctoplasm = function(arg, arg2)
								-- proto t2565
								local v = fn39()

								if v ~= nil and spilled3.tbl26.IsInsideShip(v) and spilled3.tbl26.IsCrowded() then
									if spilled3.fn77(arg2, "Ghoul - Player Nearby - Waiting Hop") then
										tbl2.Stage = "Ghoul - Player Nearby - Hopping"
										fn32()
										return
									end

									return
								end

								local v2 = spilled3.tbl26.FindShipMob()

								if v2 then
									if spilled3.fn76(v2) then
										tbl2.Stage = "Ghoul - Ectoplasm " .. arg .. "/" .. spilled3.tbl26.EctoplasmGoal

										spilled3.fn75(v2, function()
											-- proto t5856
											local parent2 = screenGui.Parent
											local flag2 = not parent2
											if parent2 then
												return (spilled3.tbl26.IsCrowded())
											end
											return flag2
										end, true)

										return 0
									end

									return
								end

								spilled3.tbl26.GoToShip("Ghoul - Going To Ghost Ship")
							end,
							FarmTorch = function(arg)
								-- proto t3981
								local v = fn19(spilled3.tbl26.CaptainName)

								if v then
									if spilled3.fn76(v) then
										tbl2.Stage = "Ghoul - Fighting " .. spilled3.tbl26.CaptainName

										spilled3.fn75(v, function()
											-- proto t5868
											local parent2 = screenGui.Parent
											local flag2 = not parent2
											if parent2 then
												return (spilled3.fn81(spilled3.tbl26.TorchName))
											end
											return flag2
										end)

										return
									end

									return
								end

								if spilled3.fn77(arg, "Ghoul - Checking " .. spilled3.tbl26.CaptainName) then
									fn35(spilled3.tbl26.CaptainFeedName)
									return
								end
							end,
							Buy = function()
								-- proto t1659
								tbl2.Stage = "Ghoul - Changing Race"
								local ok, result = pcall(commF.InvokeServer, commF, "Ectoplasm", "Buy", spilled3.tbl26.ChangeOption)

								if ok then
									task.wait(spilled3.tbl26.ActionSeconds)
									if spilled3.tbl26.IsCurrent() then
										return
									end
									warn("Ghoul Buy Failed: Race Not Changed " .. tostring(result))
									fn11("Ghoul Buy Failed: Race Not Changed")
									return
								end

								warn("Ghoul Buy Failed: " .. tostring(result))
							end,
							Step = function(arg)
								-- proto t2516
								if not spilled3.tbl26.IsCurrent() and not spilled3.tbl26.TryFreeChange() then
									local ectoplasm = spilled3.tbl26.ReadEctoplasm()

									if ectoplasm then
										if not (ectoplasm < spilled3.tbl26.EctoplasmGoal) then
											if spilled3.fn81(spilled3.tbl26.TorchName) then
												spilled3.tbl26.Buy()

												if spilled3.tbl26.IsCurrent() then
													fn11("Race Changed To Ghoul")
													tbl2.RaceTier = fn16()
													return nil
												end

												return nil
											end

											spilled3.tbl26.FarmTorch(arg)
											return
										end

										return spilled3.tbl26.FarmEctoplasm(ectoplasm, arg)
									end

									tbl2.Stage = "Ghoul - Reading Ectoplasm"
									return
								end

								fn11("Race Changed To Ghoul")
								tbl2.RaceTier = fn16()
							end,
						}

						spilled3.tbl27 = {
							RaceName = "Cyborg",
							BuyCost = 2500,
							MicrochipCost = 1000,
							FarmGoal = 10000,
							FistName = "Fist of Darkness",
							MicrochipName = "Microchip",
							CoreBrainName = "Core Brain",
							BossName = "Order",
							MachinePath = {
								"CircleIsland",
								"RaidSummon",
								"Button",
								"Main",
							},
							MachineStuds = 10,
							MachineHeight = 3,
							FistPath = "Leica/CyborgFist_" .. localPlayer.Name .. ".txt",
							ChestsPerServer = 20,
							ChestIslands = { "Kingdom of Rose", "Green Zone" },
							ChestFeedName = "Server 4 Hours",
							ChestsTaken = 0,
							ActionSeconds = 1,
							FarClickSeconds = 12,
							FarPollSeconds = 0.5,
							CheckSeconds = 10,
							IsUnlocked = nil,
							CheckedAt = -math.huge,
							IsCurrent = function()
								-- proto t1948
								local raceName = spilled3.tbl27.RaceName
								return spilled3.player.ReadRace(localPlayer) == raceName
							end,
							ReadUnlocked = function()
								-- proto t2506
								local checkedAt = spilled3.tbl27.CheckedAt

								if not (os.clock() - checkedAt < spilled3.tbl27.CheckSeconds) then
									spilled3.tbl27.CheckedAt = os.clock()
									local ok, result = pcall(commF.InvokeServer, commF, "CyborgTrainer", "Check")
									spilled3.tbl27.IsUnlocked = ok and result == true
									return spilled3.tbl27.IsUnlocked
								end

								return spilled3.tbl27.IsUnlocked
							end,
							ReadFragments = function()
								-- proto t1938
								local data = localPlayer:FindFirstChild("Data")

								if data then
									local fragments = data:FindFirstChild("Fragments")

									if fragments then
										local value = fragments.Value
										if value then
											return value
										end
									end
								end

								return 0
							end,
							HasInsertedFist = function()
								-- proto t2316
								local ok, text = pcall(readfile, spilled3.tbl27.FistPath)
								if ok then
									return text == "1"
								end
								return ok
							end,
							MarkFistInserted = function()
								-- proto t1609
								local ok, result = pcall(writefile, spilled3.tbl27.FistPath, "1")
								if ok then
									return
								end
								warn("Cyborg Fist Save Failed: " .. tostring(result))
							end,
							HasPuzzleItem = function()
								-- proto t808
								local v = spilled3.fn81(spilled3.tbl27.CoreBrainName)

								if not v then
									v = spilled3.fn81(spilled3.tbl27.MicrochipName)
									if not v then
										return fn19(spilled3.tbl27.BossName) ~= nil
									end
								end

								return v
							end,
							ReadFragmentNeed = function()
								-- proto t2446
								if spilled3.tbl27.ReadUnlocked() then
									return spilled3.tbl27.BuyCost
								end

								if spilled3.tbl27.HasInsertedFist() and not spilled3.tbl27.HasPuzzleItem() then
									return spilled3.tbl27.FarmGoal
								end
								return nil
							end,
							Buy = function()
								-- proto t2386
								tbl2.Stage = "Cyborg - Changing Race"
								local ok, result = pcall(commF.InvokeServer, commF, "CyborgTrainer", "Buy")

								if ok then
									task.wait(spilled3.tbl27.ActionSeconds)

									if spilled3.tbl27.IsCurrent() then
										fn11("Race Changed To Cyborg")
										tbl2.RaceTier = fn16()
										return
									end

									warn("Cyborg Buy Failed: Race Not Changed " .. tostring(result))
									fn11("Cyborg Buy Failed: Race Not Changed")
									return
								end

								warn("Cyborg Buy Failed: " .. tostring(result))
							end,
							FindMachine = function()
								-- proto t2436
								local map = workspace:FindFirstChild("Map")

								for _, v in ipairs(spilled3.tbl27.MachinePath) do
									map = map and map:FindFirstChild(v)
								end

								if map then
									return map, (map:FindFirstChildOfClass("ClickDetector"))
								end
								return map, map
							end,
							ClickFromAfar = function(arg, arg2)
								-- proto t1331
								local v, humanoid = fn38()
								local backpack = localPlayer:FindFirstChildOfClass("Backpack")
								local farClickSeconds, n76, flag2

								if backpack then
									backpack = backpack:FindFirstChild(arg2)

									if humanoid then
										if fireclickdetector then
											if backpack then
												humanoid.EquipTool(humanoid, backpack)
												task.wait(spilled3.tbl27.ActionSeconds)
											end

											pcall(fireclickdetector, arg)
											farClickSeconds = spilled3.tbl27.FarClickSeconds
											n76 = os.clock() + farClickSeconds

											while true do
												task.wait(spilled3.tbl27.FarPollSeconds)
												flag2 = arg2 == spilled3.tbl27.MicrochipName and fn19(spilled3.tbl27.BossName) ~= nil

												if spilled3.fn81(arg2) then
													if flag2 then
														return true
													end

													if not (n76 <= os.clock()) then
														if screenGui.Parent then
															continue
														end
														return false
													end

													return false
												end

												break
											end

											return true
										end

										return false
									end
								elseif humanoid then
									if fireclickdetector then
										if backpack then
											humanoid:EquipTool(backpack)
											task.wait(spilled3.tbl27.ActionSeconds)
										end

										pcall(fireclickdetector, arg)
										farClickSeconds = spilled3.tbl27.FarClickSeconds
										n76 = os.clock() + farClickSeconds

										while true do
											task.wait(spilled3.tbl27.FarPollSeconds)
											flag2 = arg2 == spilled3.tbl27.MicrochipName and fn19(spilled3.tbl27.BossName) ~= nil

											if spilled3.fn81(arg2) then
												if flag2 then
													return true
												end

												if not (n76 <= os.clock()) then
													if screenGui.Parent then
														continue
													end
													return false
												end

												return false
											end

											break
										end

										return true
									end

									return false
								end

								return false
							end,
							UseMachine = function(arg, stage)
								-- proto t482
								local v, v2 = spilled3.tbl27.FindMachine()

								if v then
									if v2 then
										tbl2.Stage = stage
										if spilled3.tbl27.ClickFromAfar(v2, arg) then
											return true
										end
										local num6 = fn39()
										local v3, humanoid, backpack, v4, ok, result

										if num6 then
											if not (spilled3.tbl27.MachineStuds < (num6 - v.Position).Magnitude) then
												fn37(nil)
												v3, humanoid = fn38()
												backpack = localPlayer:FindFirstChildOfClass("Backpack")

												if arg and backpack then
													v4 = backpack:FindFirstChild(arg)

													if v4 and humanoid then
														humanoid.EquipTool(humanoid, v4)
														task.wait(spilled3.tbl27.ActionSeconds)
													end
												end

												if fireclickdetector then
													ok, result = pcall(fireclickdetector, v2)
													if ok then
														task.wait(spilled3.tbl27.ActionSeconds)
														return true
													end
													warn("Cyborg Machine Failed: " .. tostring(result))
													return false
												end

												warn("Cyborg Machine Failed: No Click Function")
												return false
											end

											local v5 = fn43()
											local v6, v7 = spilled3.fn57(v.Position, spilled3.tbl27.MachineHeight, v5)

											if getgenv().LeicaTravel ~= v5 then
												if v6 then
													fn37(nil)
													v3, humanoid = fn38()
													backpack = localPlayer:FindFirstChildOfClass("Backpack")

													if arg and backpack then
														v4 = backpack:FindFirstChild(arg)

														if v4 and humanoid then
															humanoid.EquipTool(humanoid, v4)
															task.wait(spilled3.tbl27.ActionSeconds)
														end
													end

													if fireclickdetector then
														ok, result = pcall(fireclickdetector, v2)
														if ok then
															task.wait(spilled3.tbl27.ActionSeconds)
															return true
														end
														warn("Cyborg Machine Failed: " .. tostring(result))
														return false
													end

													warn("Cyborg Machine Failed: No Click Function")
													return false
												end
											else
												getgenv().LeicaTravel = nil

												if v6 then
													fn37(nil)
													v3, humanoid = fn38()
													backpack = localPlayer:FindFirstChildOfClass("Backpack")

													if arg and backpack then
														v4 = backpack:FindFirstChild(arg)

														if v4 and humanoid then
															humanoid.EquipTool(humanoid, v4)
															task.wait(spilled3.tbl27.ActionSeconds)
														end
													end

													if fireclickdetector then
														ok, result = pcall(fireclickdetector, v2)
														if ok then
															task.wait(spilled3.tbl27.ActionSeconds)
															return true
														end
														warn("Cyborg Machine Failed: " .. tostring(result))
														return false
													end

													warn("Cyborg Machine Failed: No Click Function")
													return false
												end
											end

											warn(tostring(v7))
											return false
										end

										fn37(nil)
										v3, humanoid = fn38()
										backpack = localPlayer:FindFirstChildOfClass("Backpack")

										if arg and backpack then
											v4 = backpack:FindFirstChild(arg)

											if v4 and humanoid then
												humanoid.EquipTool(humanoid, v4)
												task.wait(spilled3.tbl27.ActionSeconds)
											end
										end

										if fireclickdetector then
											ok, result = pcall(fireclickdetector, v2)
											if ok then
												task.wait(spilled3.tbl27.ActionSeconds)
												return true
											end
											warn("Cyborg Machine Failed: " .. tostring(result))
											return false
										end

										warn("Cyborg Machine Failed: No Click Function")
										return false
									end

									tbl2.Stage = "Cyborg - Machine Not Found"
									return false
								end

								tbl2.Stage = "Cyborg - Machine Not Found"
								return false
							end,
							FightOrder = function()
								-- proto t1123
								local v = fn19(spilled3.tbl27.BossName)

								if v then
									if spilled3.fn76(v) then
										tbl2.Stage = "Cyborg - Fighting " .. spilled3.tbl27.BossName

										spilled3.fn75(v, function()
											-- proto t5880
											return not screenGui.Parent
										end)

										return
									end

									return
								end
							end,
							IsChestIsland = function(arg)
								-- proto t3528
								local worldOrigin = workspace:FindFirstChild("_WorldOrigin")

								if worldOrigin then
									local locations = worldOrigin:FindFirstChild("Locations")

									if locations then
										for _, chestIsland in ipairs(spilled3.tbl27.ChestIslands) do
											local instance2 = locations:FindFirstChild(chestIsland)

											if instance2 then
												if instance2:IsA("BasePart") then
													local specialMesh = instance2:FindFirstChildOfClass("SpecialMesh")

													if specialMesh then
														if not ((instance2.Position - arg.Position).Magnitude <= specialMesh.Scale.X / 2) then
															continue
														end
														return true
													end

													continue
												end

												continue
											end
										end

										return false
									end
								end

								return false
							end,
							FindFist = function(arg)
								-- proto t2406
								if spilled3.tbl27.ChestsTaken < spilled3.tbl27.ChestsPerServer then
									if spilled2.fn88("Cyborg", spilled3.tbl27.IsChestIsland) then
										spilled3.tbl27.ChestsTaken = spilled3.tbl27.ChestsTaken + 1
										return 0
									end

									if fn39() == nil then
										return nil
									end

									if spilled2.fn87(spilled3.tbl27.IsChestIsland) then
										return nil
									end
								end

								if spilled3.fn77(arg, "Cyborg - No Fist - Checking Servers") then
									fn35(spilled3.tbl27.ChestFeedName)
									return nil
								end
								return nil
							end,
							Step = function(arg)
								-- proto t3911
								if spilled3.tbl27.IsCurrent() then
									tbl2.RaceTier = fn16()
									return
								end

								if spilled3.tbl27.ReadUnlocked() then
									if not (spilled3.tbl27.BuyCost <= spilled3.tbl27.ReadFragments()) then
										spilled3.fn134("TravelZou", "Third Sea")
										return
									end
									spilled3.tbl27.Buy()
									return
								end

								if spilled3.fn81(spilled3.tbl27.CoreBrainName) then
									if spilled3.tbl27.UseMachine(spilled3.tbl27.CoreBrainName, "Cyborg - Using Core Brain") then
										spilled3.tbl27.CheckedAt = -math.huge
										return
									end
									return
								end

								if fn19(spilled3.tbl27.BossName) then
									spilled3.tbl27.FightOrder()
									return
								end

								if spilled3.fn81(spilled3.tbl27.MicrochipName) then
									spilled3.tbl27.UseMachine(spilled3.tbl27.MicrochipName, "Cyborg - Using Microchip")
									return
								end

								if spilled3.tbl27.HasInsertedFist() then
									local microchipCost = spilled3.tbl27.MicrochipCost

									if not (spilled3.tbl27.ReadFragments() < microchipCost) then
										tbl2.Stage = "Cyborg - Buying Microchip"
										local ok, result = pcall(commF.InvokeServer, commF, "BlackbeardReward", "Microchip", "2")

										if not ok then
											warn("Microchip Buy Failed: " .. tostring(result))
										end

										task.wait(spilled3.tbl27.ActionSeconds)
										return nil
									end

									spilled3.fn134("TravelZou", "Third Sea")
									return
								end

								if spilled3.fn81(spilled3.tbl27.FistName) then
									if spilled3.tbl27.UseMachine(spilled3.tbl27.FistName, "Cyborg - Inserting Fist") and not spilled3.fn81(spilled3.tbl27.FistName) then
										spilled3.tbl27.MarkFistInserted()
										fn11("Fist Of Darkness Inserted")
										return
									end

									return
								end

								return spilled3.tbl27.FindFist(arg)
							end,
						}

						spilled3.tbl28 = {
							Allowed = { "Human", "Skypiea", "Ghoul", "Mink" },
							SharePath = accountRoster.filePrefix .. "Races.json",
							RerollPath = "Leica/HelperReroll_" .. localPlayer.Name .. ".txt",
							ShareSeconds = 20,
							FreshSeconds = 120,
							SharedAt = -math.huge,
							ReadShared = function()
								-- proto 70
								local ok, result = pcall(function()
									-- proto 71
									return HttpService:JSONDecode(readfile(spilled3.tbl28.SharePath))
								end)

								if ok then
									if type(result) ~= "table" then
										return {}
									end
									return result
								end

								return {}
							end,
							Share = function()
								-- proto 61
								local sharedAt = spilled3.tbl28.SharedAt

								if not (os.clock() - sharedAt < spilled3.tbl28.ShareSeconds) then
									local race = spilled3.player.ReadRace(localPlayer)

									if race then
										spilled3.tbl28.SharedAt = os.clock()
										local v = spilled3.player.IsHelper()
										local v2

										if v then
											v2 = nil
										else
											v2 = spilled3.tbl24.FindTarget(spilled3.tbl24.ReadDone()) or nil
										end

										local shared = spilled3.tbl28.ReadShared()
										shared[localPlayer.Name:lower()] = { Race = race, Target = v2, Helper = v, Active = v or v2 ~= nil, Time = os.time() }
										local ok, result = pcall(writefile, spilled3.tbl28.SharePath, HttpService:JSONEncode(shared))
										if ok then
											return
										end
										warn("Race Share Failed: " .. tostring(result))
										return
									end

									return
								end
							end,
							ReadHelperIndex = function(arg)
								if type(arg) ~= "string" then
									return math.huge
								end
								return table.find(accountRoster.config.HelpAccounts, arg:lower()) or math.huge
							end,
							ReadOthers = function()
								-- proto t2247
								local list = {}
								local current = localPlayer.Name:lower()
								local now = os.time()
								for name, entry in pairs(spilled3.tbl28.ReadShared()) do
									local helper = accountRoster.helpers[name] == true
									if name == current or (not helper and name ~= accountRoster.config.MainAccount) then
										continue
									end
									if type(entry) ~= "table" or entry.Helper ~= helper or type(entry.Time) ~= "number" then
										continue
									end
									local age = now - entry.Time
									if entry.Active and age >= 0 and age <= spilled3.tbl28.FreshSeconds then
										entry.Name = name
										table.insert(list, entry)
									end
								end

								return list
							end,
							HasConflict = function(arg, list)
								-- proto t1015
								local helperIndex = spilled3.tbl28.ReadHelperIndex(localPlayer.Name:lower())

								for _, mouse in ipairs(list) do
									if not mouse.Helper then
										local target = mouse.Target
										if target and target == arg or not target and mouse.Race == arg then
											return true
										end
									end

									if mouse.Helper then
										if mouse.Race ~= arg then
											continue
										end

										if not (spilled3.tbl28.ReadHelperIndex(mouse.Name) < helperIndex) then
											continue
										end
										return true
									end
								end

								return false
							end,
							ReadCandidates = function(arg, list)
								-- proto t2237
								local tbl29 = { [arg] = true }

								for _, mouse in ipairs(list) do
									local v

									if mouse.Helper then
										v = mouse.Race

										if not v then
											v = mouse.Target

											if not v then
												v = mouse.Race
												if not v then
													continue
												end
											end
										end
									else
										v = mouse.Target

										if not v then
											v = mouse.Race
											if not v then
												continue
											end
										end
									end

									tbl29[v] = true
								end

								local list2 = {}

								for _, key in ipairs(spilled3.tbl28.Allowed) do
									if not tbl29[key] then
										table.insert(list2, key)
									end
								end

								return list2
							end,
							IsRerolling = function()
								-- proto t2227
								local ok, text = pcall(readfile, spilled3.tbl28.RerollPath)
								if ok then
									return text == "1"
								end
								return ok
							end,
							SetRerolling = function(arg)
								-- proto t2476
								local rerollPath = spilled3.tbl28.RerollPath
								local str

								if arg then
									str = "1"
								else
									str = "0"
								end

								local ok, result = pcall(writefile, rerollPath, str)
								if ok then
									return
								end
								warn("Helper Reroll Save Failed: " .. tostring(result))
							end,
							Step = function(arg)
								-- proto t2157
								local race = spilled3.player.ReadRace(localPlayer)

								if race then
									local others = spilled3.tbl28.ReadOthers()
									local v = spilled3.tbl28.HasConflict(race, others)
									local v2 = spilled3.tbl28.IsRerolling()
									local flag2 = table.find(spilled3.tbl28.Allowed, race) ~= nil

									if not v then
										if not v2 then
											return nil
										end

										if flag2 then
											spilled3.tbl28.SetRerolling(false)
											fn11("Help Race Ready: " .. race)
											return nil
										end
									end

									if not v2 then
										spilled3.tbl28.SetRerolling(true)
									end

									local candidates = spilled3.tbl28.ReadCandidates(race, others)
									local n76 = #candidates

									if n76 ~= 0 then
										local flag3 = tbl.SecondSeaPlaceIds[game.PlaceId] == true

										if table.find(candidates, spilled3.tbl26.RaceName) ~= nil then
											if spilled3.tbl26.TryFreeChange() then
												fn11("Race Changed To Ghoul")
												tbl2.RaceTier = fn16()
												return spilled3.player.Tuning.RetryDelay
											end

											if flag3 then
												spilled3.tbl26.Step(arg)
												return spilled3.player.Tuning.StepDelay
											end
											spilled3.fn134("TravelDressrosa", "Second Sea")
											return spilled3.player.Tuning.RetryDelay
										end

										if flag3 then
											spilled3.fn134("TravelZou", "Third Sea")
											return spilled3.player.Tuning.RetryDelay
										end
										local instance2 = localPlayer:FindFirstChild("Data")
										instance2 = instance2 and instance2:FindFirstChild("Fragments")

										if instance2 and not (instance2.Value < spilled3.tbl24.RerollCost) then
											tbl2.Stage = "Help - Rerolling Race From " .. race
											pcall(commF.InvokeServer, commF, "BlackbeardReward", "Reroll", "1")
											pcall(commF.InvokeServer, commF, "BlackbeardReward", "Reroll", "2")
											task.wait(spilled3.tbl24.RerollSeconds)
											tbl2.RaceTier = fn16()
											return spilled3.player.Tuning.RetryDelay
										end

										return spilled3.tbl23.Step(arg, spilled3.tbl24.RerollCost)
									end

									tbl2.Stage = "Help - No Free Race"
									return spilled3.player.Tuning.LockedDelay
								end

								return nil
							end,
						}

						spilled3.tbl24 = {
							Order = {
								"Human",
								"Mink",
								"Fishman",
								"Skypiea",
								"Ghoul",
								"Cyborg",
							},
							FourOrder = { "Human", "Mink", "Fishman", "Skypiea" },
							MaxPicked = 3,
							DonePath = "Leica/RaceDone_" .. localPlayer.Name .. ".json",
							RerollCost = 3000,
							RerollSeconds = 2.5,
							CompleteCode = 5,
							TrialsDoneCode = 8,
							V4Level = 2,
							ReadConfig = function()
								return accountRoster.config
							end,
						}

						local function readDone()
							-- proto 65
							local ok, result = pcall(function()
								-- proto 66
								return HttpService:JSONDecode(readfile(spilled3.tbl24.DonePath))
							end)

							if not ok or type(result) ~= "table" then
								result = {}
							end

							if type(result.Done) ~= "table" then
								result.Done = {}
								return result
							end
							return result
						end

						spilled3.tbl24.ReadDone = readDone
						
						spilled3.tbl24.WriteDone = function(arg)
							-- proto t2087
							local ok, result = pcall(writefile, spilled3.tbl24.DonePath, HttpService:JSONEncode(arg))
							if ok then
								return
							end
							warn("Race Order Write Failed: " .. tostring(result))
						end

						spilled3.tbl24.ReadOrder = function()
							-- proto 68
							local config = spilled3.tbl24.ReadConfig()
							local list = {}

							if config["6V4"] ~= true then
								if config["4V4"] ~= true then
									if type(config.Races) ~= "table" then
										return list
									end

									for _, race in ipairs(config.Races) do
										for _, v in ipairs(spilled3.tbl24.Order) do
											if type(race) == "string" and string.lower(race) == string.lower(v) and not table.find(list, v) and #list < spilled3.tbl24.MaxPicked then
												table.insert(list, v)
											end
										end
									end

									return list
								end

								return spilled3.tbl24.FourOrder
							end

							return spilled3.tbl24.Order
						end

						spilled3.tbl24.FindTarget = function(arg)
							-- proto 67
							for _, key in ipairs(spilled3.tbl24.ReadOrder()) do
								if arg.Done[key] then
									continue
								end
								return key
							end

							return nil
						end

						spilled3.tbl24.NeedsReroll = function()
							-- proto t1351
							if spilled3.player.IsHelper() then
								return false
							end
							local race = spilled3.player.ReadRace(localPlayer)

							if race then
								if race ~= "Draco" then
									local v = spilled3.tbl24.FindTarget(spilled3.tbl24.ReadDone())
									local flag2 = v ~= nil
									if flag2 then
										return v ~= race
									end
									return flag2
								end

								return true
							end

							return false
						end

						spilled3.tbl24.IsCurrentFinished = function()
							-- proto t3851
							local config = spilled3.tbl24.ReadConfig()
							local upgradeCode = tbl2.UpgradeCode
							local flag2 = upgradeCode == spilled3.tbl24.TrialsDoneCode or upgradeCode == spilled3.tbl24.CompleteCode

							if config.FullTraining ~= true then
								if flag2 then
									return true
								end
								local clock = spilled3.tbl25.ReadClock()

								if clock then
									if type(clock.RaceLevel) ~= "number" then
										return false
									end

									if config.FullGear ~= true then
										return clock.RaceLevel >= spilled3.tbl24.V4Level
									end
									local raceDetails = clock.RaceDetails
									return raceDetails.A + raceDetails.B >= #spilled3.tbl25.Tuning.GearSlots
								end

								return false
							end

							return upgradeCode == spilled3.tbl24.CompleteCode
						end

						spilled3.tbl24.MarkCurrentDone = function()
							-- proto t632
							local race = spilled3.player.ReadRace(localPlayer)
							local done = spilled3.tbl24.ReadDone()

							if race then
								if done.Done[race] then
									return
								end
								done.Done[race] = true
								spilled3.tbl24.WriteDone(done)
								fn11(race .. " V4 Done")
								return
							end
						end

						spilled3.tbl24.Step = function(arg)
							-- proto t1998
							local race = spilled3.player.ReadRace(localPlayer)
							local done = spilled3.tbl24.ReadDone()
							local v = spilled3.tbl24.FindTarget(done)

							if v then
								if race ~= v then
									if v ~= spilled3.tbl27.RaceName then
										if v ~= spilled3.tbl26.RaceName then
											local fragments = localPlayer.Data:FindFirstChild("Fragments")

											if fragments and not (fragments.Value < spilled3.tbl24.RerollCost) then
												tbl2.Stage = "Race - Rerolling For " .. v
												pcall(commF.InvokeServer, commF, "BlackbeardReward", "Reroll", "1")
												pcall(commF.InvokeServer, commF, "BlackbeardReward", "Reroll", "2")
												task.wait(spilled3.tbl24.RerollSeconds)
												tbl2.RaceTier = fn16()
												return spilled3.player.Tuning.RetryDelay
											end

											return spilled3.tbl23.Step(arg, spilled3.tbl24.RerollCost)
										end

										if spilled3.tbl26.TryFreeChange() then
											fn11("Race Changed To Ghoul")
											tbl2.RaceTier = fn16()
											return spilled3.player.Tuning.RetryDelay
										end

										spilled3.fn134("TravelDressrosa", "Second Sea")
										return spilled3.player.Tuning.RetryDelay
									end

									local fragmentNeed = spilled3.tbl27.ReadFragmentNeed()
									local fragments = spilled3.tbl27.ReadFragments()
									if spilled3.tbl27.ReadUnlocked() and spilled3.tbl27.BuyCost <= fragments then
										spilled3.tbl27.Buy()
										return spilled3.player.Tuning.RetryDelay
									end

									if fragmentNeed and fragments < fragmentNeed then
										return spilled3.tbl23.Step(arg, fragmentNeed)
									end
									spilled3.fn134("TravelDressrosa", "Second Sea")
									return spilled3.player.Tuning.RetryDelay
								end

								return spilled3.player.Tuning.RetryDelay
							end

							local stage

							if #spilled3.tbl24.ReadOrder() ~= 0 then
								stage = "All Races Done"
							else
								stage = "Race - No Races In Config"
							end

							tbl2.Stage = stage
							return spilled3.player.Tuning.LockedDelay
						end

						local function fn136(arg)
							-- proto t1918
							local instance2 = localPlayer:FindFirstChild("Data")
							local v, v2

							if instance2 then
								v = instance2:FindFirstChild("Race")
								v2 = instance2:FindFirstChild("Beli")
								instance2 = instance2:FindFirstChild("Level")
							else
								v = instance2
								v2 = instance2
							end

							local v3 = tbl.TierCosts[arg]

							if v then
								if v2 then
									if instance2 then
										if v3 then
											if v.Value ~= "Draco" then
												if not (instance2.Value < v3.Level) then
													if not (v2.Value < v3.Beli) then
														return nil
													end
													return "Need Beli " .. v3.Beli
												end

												return "Need Level " .. v3.Level
											end

											return "Draco Not Supported"
										end

										return "Reading Data"
									end

									return "Reading Data"
								end

								return "Reading Data"
							end

							return "Reading Data"
						end

						local function fn137(arg)
							-- proto t1988
							if spilled3.tbl24.NeedsReroll() then
								local v = spilled3.tbl24.FindTarget(spilled3.tbl24.ReadDone())

								if v ~= spilled3.tbl26.RaceName then
									if v ~= spilled3.tbl27.RaceName then
										spilled3.fn134("TravelZou", "Third Sea")
										return
									end
									return spilled3.tbl27.Step(arg)
								end

								return spilled3.tbl26.Step(arg)
							end

							local raceTier = tbl2.RaceTier

							if raceTier ~= nil then
								if not (raceTier >= 3) then
									local v = fn136(raceTier)
									if v then
										tbl2.Stage = "Need V" .. raceTier + 1 .. " - " .. v
										return
									end

									if raceTier ~= 1 then
										spilled2.fn128(arg)
										return nil
									end
									return spilled.fn84(arg)
								end

								spilled3.fn134("TravelZou", "Third Sea")
								return
							end

							tbl2.Stage = "Reading Race"
						end

						local function fn138(arg)
							-- proto t1859
							if not spilled3.player.IsBusy() and spilled3.tbl24.NeedsReroll() then
								spilled3.player.ReleaseClaim()
								return spilled3.tbl24.Step(arg)
							end
							local raceTier = tbl2.RaceTier

							if raceTier ~= nil then
								if not (raceTier >= 3) then
									local v = fn136(raceTier)
									if v then
										tbl2.Stage = "Need V" .. raceTier + 1 .. " - " .. v
										return nil
									end
									spilled3.fn134("TravelDressrosa", "Second Sea")
									return nil
								end

								if tbl2.UpgradeCode ~= nil then
									local v = spilled3.player.IsBusy()
									local flag2 = not v

									if v then
										if flag2 then
											spilled3.player.ReleaseClaim()
											return flag2
										end
									else
										flag2 = spilled3.tbl25.StepFullGearFragments(arg)
										if flag2 then
											spilled3.player.ReleaseClaim()
											return flag2
										end
									end

									return spilled3.tbl25.Step(arg)
								end

								tbl2.Stage = "Reading Upgrade"
								return nil
							end

							tbl2.Stage = "Reading Race"
							return nil
						end

						local function fn139(arg)
							-- proto t927
							local v = spilled3.tbl28.Step(arg)
							if v then
								return v
							end
							local raceTier = tbl2.RaceTier

							if raceTier ~= nil then
								if not (raceTier >= 3) then
									if tbl.SecondSeaPlaceIds[game.PlaceId] then
										fn137(arg)
										return spilled3.player.Tuning.StepDelay
									end
									local v2 = fn136(raceTier)
									if v2 then
										tbl2.Stage = "Help - Need V" .. raceTier + 1 .. " - " .. v2
										return spilled3.player.Tuning.LockedDelay
									end
									spilled3.fn134("TravelDressrosa", "Second Sea")
									return spilled3.player.Tuning.RetryDelay
								end

								return nil
							end

							tbl2.Stage = "Help - Reading Race"
							return spilled3.player.Tuning.WaitDelay
						end

						spilled2.fn135 = function(arg)
							-- proto 60
							spilled3.tbl28.Share()

							if spilled3.player.IsHelper() then
								local v, humanoid, v2 = fn38()

								if humanoid and v2 and humanoid.Health > 0 and spilled3.tbl23.IsInMirror(v2.Position) then
									if spilled3.tbl23.RunCost == nil and spilled3.player.ReadCall() then
										tbl2.Stage = "Help - Leaving Cake Prince For Trial"
										return spilled3.player.StepHelperServer(arg)
									end
									return spilled3.tbl23.Step(arg, spilled3.tbl23.RunCost)
								end

								local v3 = spilled3.player.IsBusy()
								local flag2 = not v3

								if v3 then
									if flag2 then
										return flag2
									end
								else
									flag2 = fn139(arg)
									if flag2 then
										return flag2
									end
								end

								if tbl.SecondSeaPlaceIds[game.PlaceId] then
									spilled3.fn134("TravelZou", "Third Sea")
									return nil
								end
								local v4 = spilled3.player.IsBusy()
								local flag3 = not v4

								if v4 then
									if flag3 then
										return flag3
									end
								else
									flag3 = spilled3.tbl25.TrySpendGear()
									if flag3 then
										return flag3
									end
								end

								return spilled3.player.StepHelper(arg)
							end

							if tbl.SecondSeaPlaceIds[game.PlaceId] then
								return fn137(arg)
							end

							if tbl.ThirdSeaPlaceIds[game.PlaceId] then
								if tbl2.ProgressCode ~= nil then
									if not tbl2.TempleUnlocked and not tbl2.ItemsReady then
										local v = fn15()
										tbl2.ItemsReady = v == nil
										if v then
											spilled.fn78(v, arg)
											return nil
										end
									end

									if not (tbl2.ProgressCode < tbl.TrialReadyCode) then
										if tbl2.TempleUnlocked then
											return fn138(arg)
										end
										local v = fn17()
										if v and not tbl2.SkipMirage then
											fn64(v)
											return nil
										end

										if spilled3.fn77(arg, "Checking Mirage") then
											fn35(tbl.FeedName)
											return nil
										end
										return nil
									end

									spilled.fn80()
									return nil
								end

								tbl2.Stage = "Reading Progress"
								return nil
							end

							tbl2.Stage = "Unsupported Sea"
							return nil
						end

						spilled3.color = {}

						spilled4.tuning2 = {
							Base = "https://leicahub.xyz",
							Client = "BF1",
							OwnerPath = "Leica/FinderOwner.json",
							OwnerSeconds = 180,
							ProofSeconds = 35,
							CycleSeconds = 60,
							SlowSeconds = 90,
							BusySeconds = 300,
							BannedSeconds = 86400,
							ResolveLimit = 8,
							ResolveGapSeconds = 1.5,
						}

						do -- G7 · num == 500176505
							spilled4.tuning2.ListGapSeconds = 2
							spilled4.tuning2.FreeAgeSeconds = 11
							spilled4.tuning2.ResolvedSeconds = 900
							spilled4.tuning2.MatchSeconds = 3

							spilled4.tuning2.Targets = {
								{
									Name = "rip_indra",
									Terms = { "rip_indra" },
								},
								{
									Name = "Cursed Captain",
									Terms = { "Cursed Captain" },
								},
								{
									Name = "Dough King",
									Terms = { "Dough King" },
								},
								{
									Name = "Cake Prince",
									Terms = { "Cake Prince" },
								},
							}

							spilled4.tuning2.SeaPlaces = {
								85211729168715,
								79091703265657,
								100117331123089,
							}

							spilled3.color.Tuning = spilled4.tuning2
							spilled3.color.Since = 0
							spilled3.color.Offset = 0
							spilled3.color.Seq = 0
							spilled3.color.Token = nil
							spilled3.color.SessionKey = nil
							spilled3.color.PostedAt = nil
							spilled3.color.Resolved = {}

							-- G8 · num3 + 287686834 == 506874559 (false)

							spilled3.color.RoundConstants = {
								1116352408,
								1899447441,
								3049323471,
								3921009573,
								961987163,
								1508970993,
								2453635748,
								2870763221,
								3624381080,
								310598401,
								607225278,
								1426881987,
								1925078388,
								2162078206,
								2614888103,
								3248222580,
								3835390401,
								4022224774,
								264347078,
								604807628,
								770255983,
								1249150122,
								1555081692,
								1996064986,
								2554220882,
								2821834349,
								2952996808,
								3210313671,
								3336571891,
								3584528711,
								113926993,
								338241895,
								666307205,
								773529912,
								1294757372,
								1396182291,
								1695183700,
								1986661051,
								2177026350,
								2456956037,
								2730485921,
								2820302411,
								3259730800,
								3345764771,
								3516065817,
								3600352804,
								4094571909,
								275423344,
								430227734,
								506948616,
								659060556,
								883997877,
								958139571,
								1322822218,
								1537002063,
								1747873779,
								1955562222,
								2024104815,
								2227730452,
								2361852424,
								2428436474,
								2756734187,
								3204031479,
								3329325298,
							}

							spilled3.color.Breathe = function()
								-- proto 54
								local since = spilled3.color.Since

								if not (os.clock() - since < 0.004) then
									task.wait()
									spilled3.color.Since = os.clock()
									return
								end
							end

							spilled3.color.Sha256 = function(list)
								-- proto 53
								local state = 1; local forF5, forS5, forC5, forIter5
								local list2, str: string, tbl29, forIndex1, forLimit1, forStep1, forIndex, forIndex2, forLimit2, forStep2, forIndex5, forIndex3, forLimit3, forStep3, forIndex6, num6: number, num7: number, num8: number, num9: number, num10: number, num11: number, num12: number, num13: number, forIndex4, forLimit4, forStep4, forIndex7, tbl30, v, v2, num14

								while true do
									if state == 1 then
										list2 = {
											1779033703,
											3144134277,
											1013904242,
											2773480762,
											1359893119,
											2600822924,
											528734635,
											1541459225,
										}

										local n76 = #list * 8
										local n77 = (55 - #list) % 64
										local pack = string.pack
										str = list .. "\128" .. string.rep("\0", n77) .. pack(">I4I4", math.floor(n76 / 4294967296), n76 % 4294967296)
										tbl29 = {}
										forIndex1, forLimit1, forStep1 = 1, #str, 64
										state = 2
									elseif state == 2 then
										if forStep1 > 0 and forIndex1 <= forLimit1 or forStep1 <= 0 and forLimit1 <= forIndex1 then
											forIndex = forIndex1
											state = 4
										else
											state = 3
										end
									elseif state == 3 then
										return string.pack(">I4I4I4I4I4I4I4I4", table.unpack(list2))
									elseif state == 4 then
										spilled3.color.Breathe()
										forIndex2, forLimit2, forStep2 = 0, 15, 1
										state = 5
									elseif state == 5 then
										if forStep2 > 0 and forIndex2 <= forLimit2 or forStep2 <= 0 and forLimit2 <= forIndex2 then
											forIndex5 = forIndex2
											state = 15
										else
											state = 6
										end
									elseif state == 6 then
										forIndex3, forLimit3, forStep3 = 16, 63, 1
										state = 7
									elseif state == 7 then
										if forStep3 > 0 and forIndex3 <= forLimit3 or forStep3 <= 0 and forLimit3 <= forIndex3 then
											forIndex6 = forIndex3
											state = 14
										else
											state = 8
										end
									elseif state == 8 then
										num6, num7, num8, num9, num10, num11, num12, num13 = table.unpack(list2)
										forIndex4, forLimit4, forStep4 = 0, 63, 1
										state = 9
									elseif state == 9 then
										if forStep4 > 0 and forIndex4 <= forLimit4 or forStep4 <= 0 and forLimit4 <= forIndex4 then
											forIndex7 = forIndex4
											state = 13
										else
											state = 24
										end
									else

										if state == 10 then
											tbl30 = { num6, num7, num8, num9, num10, num11, num12, num13 }
											v = nil
											forF5, forS5, forC5 = tbl30, v, nil
											forIter5 = nil

											if forIter5 == nil then
												forIter5 = coroutine.wrap(function(f, s, c)
													for k, v3 in f, s, c do
														coroutine.yield(true, k, v3)
													end
												end)
											end

											local forOk5
											forOk5, v2, num14 = forIter5(forF5, forS5, forC5)

											if forOk5 then
												state = 11
											else
												forIter5 = nil
												state = 17
											end
										elseif state == 11 then
											list2[v2] = (list2[v2] + num14) % 4294967296
											local v3; v3, v2, num14 = forIter5(forF5, forS5, forC5)

											if v3 then
												state = 12
											else
												state = 17
											end
										elseif state == 12 then
											-- v2 và num14 đã được gán cùng bước lặp.

											state = 11
										elseif state == 13 then
											local rrotate = bit32.rrotate
											local band = bit32.band
											local n76 = (num13 + bit32.bxor(bit32.rrotate(num10, 6), bit32.rrotate(num10, 11), rrotate(num10, 25)) + bit32.bxor(bit32.band(num10, num11), band(bit32.bnot(num10), num12)) + spilled3.color.RoundConstants[forIndex7 + 1] + tbl29[forIndex7]) % 4294967296
											local rrotate2 = bit32.rrotate
											local n77 = bit32.bxor(bit32.rrotate(num6, 2), bit32.rrotate(num6, 13), rrotate2(num6, 22))
											local band2 = bit32.band
											local n78 = bit32.bxor(bit32.band(num6, num7), bit32.band(num6, num8), band2(num7, num8))
											local n79 = (num9 + n76) % 4294967296
											num13 = num12
											num9 = num8
											num12 = num11
											num8 = num7
											num11 = num10
											num7 = num6
											num10 = n79
											num6 = (n76 + n77 + n78) % 4294967296
											state = 23
										elseif state == 14 then
											local num15 = tbl29[forIndex6 - 15]
											local num16 = tbl29[forIndex6 - 2]
											local rshift = bit32.rshift
											local n76 = bit32.bxor(bit32.rrotate(num15, 7), bit32.rrotate(num15, 18), rshift(num15, 3))
											local rshift2 = bit32.rshift
											tbl29[forIndex6] = (tbl29[forIndex6 - 16] + n76 + tbl29[forIndex6 - 7] + bit32.bxor(bit32.rrotate(num16, 17), bit32.rrotate(num16, 19), rshift2(num16, 10))) % 4294967296
											state = 21
										elseif state == 15 then
											tbl29[forIndex5] = string.unpack(">I4", str, forIndex + forIndex5 * 4)
											state = 19
										elseif state == 16 then
											forIndex1, forLimit1, forStep1 = 1, #str, 64
											state = 2
										elseif state == 17 then
											forIndex1 += forStep1
											state = 2
										elseif state == 18 then
											forIndex2, forLimit2, forStep2 = 0, 15, 1
											state = 5
										elseif state == 19 then
											forIndex2 += forStep2
											state = 5
										elseif state == 20 then
											forIndex3, forLimit3, forStep3 = 16, 63, 1
											state = 7
										elseif state == 21 then
											forIndex3 += forStep3
											state = 7
										elseif state == 22 then
											forIndex4, forLimit4, forStep4 = 0, 63, 1
											state = 9
										elseif state == 23 then
											forIndex4 += forStep4
											state = 9
										elseif state == 24 then
											forF5, forS5, forC5 = tbl30, v, nil
											forIter5 = nil
											state = 10
										elseif state == 25 then
											state = 10
										end
									end
								end
							end

							spilled3.color.ToHex = function(text)
								-- proto 82
								return (string.gsub(text, ".", function(text2)
									-- proto 83
									return string.format("%02x", string.byte(text2))
								end))
							end

							spilled3.color.XorBytes = function(arg, text)
								-- proto t1978
								local list = table.create(#arg)

								for i = 1, #arg do
									if i % 4096 == 0 then
										spilled3.color.Breathe()
									end

									local byte = string.byte
									list[i] = string.char(bit32.bxor(string.byte(arg, i), byte(text, i)))
								end

								return table.concat(list)
							end

							spilled3.color.Hmac = function(list, arg)
								-- proto t224
								local str = list .. string.rep("\0", 64 - #list)
								local v = spilled3.color.Sha256(spilled3.color.XorBytes(str, string.rep("6", 64)) .. arg)
								return spilled3.color.ToHex(spilled3.color.Sha256(spilled3.color.XorBytes(str, string.rep("\\", 64)) .. v))
							end

							spilled3.color.KeyStream = function(arg, arg2, num6)
								-- proto 86
								local list = {}

								for i = 0, math.ceil(num6 / 32) - 1 do
									table.insert(list, spilled3.color.Sha256(arg .. arg2 .. i))
								end

								return string.sub(table.concat(list), 1, num6)
							end

							spilled3.color.SealWith = function(arg, list, arg2)
								-- proto 85
								local v = spilled3.color.ToHex(spilled3.color.XorBytes(list, spilled3.color.KeyStream(arg, arg2, #list)))
								return arg2 .. string.sub(spilled3.color.Hmac(arg, arg2 .. v), 1, 32) .. v
							end

							spilled3.color.OpenRaw = function(arg, arg2)
								-- proto t1829
								if type(arg2) ~= "string" then
									return nil
								end

								if not (#arg2 < 56) then
									local str = string.sub(arg2, 1, 24)
									local str2 = string.sub(arg2, 57)
									if string.sub(spilled3.color.Hmac(arg, str .. str2), 1, 32) ~= string.sub(arg2, 25, 56) then
										return nil
									end

									local list = string.gsub(str2, "%x%x", function(text)
										-- proto t5892
										local char = string.char
										local num6 = tonumber(text, 16)
										if num6 then
											return char(num6)
										end
										return char(0)
									end)

									return spilled3.color.XorBytes(list, spilled3.color.KeyStream(arg, str, #list))
								end

								return nil
							end

							spilled3.color.AppKey = function()
								-- proto 50
								local list = {
									99,
									57,
									107,
									60,
									109,
									59,
									105,
									63,
									111,
									62,
									104,
									56,
									98,
									106,
									110,
									108,
									60,
									59,
									106,
									57,
									99,
									107,
									63,
									109,
									62,
									110,
									56,
									108,
									105,
									98,
									111,
									104,
									107,
									109,
									98,
									63,
									59,
									104,
									57,
									60,
									108,
									56,
									99,
									111,
									62,
									105,
									106,
									107,
									63,
									110,
									60,
									98,
									104,
									59,
									109,
									57,
									105,
									56,
									107,
									62,
									108,
									63,
									110,
									99,
								}

								local list2 = table.create(#list)

								for i = 1, #list do
									list2[i] = string.char(bit32.bxor(list[i], 90))
								end

								return table.concat(list2)
							end

							spilled3.color.Random = function(num6)
								-- proto 52
								local userId = localPlayer.UserId
								local jobId = game.JobId
								return string.sub(spilled3.color.ToHex(spilled3.color.Sha256(HttpService:GenerateGUID(false) .. userId .. jobId .. os.clock())), 1, num6 * 2)
							end

							spilled3.color.Seal = function(arg, arg2)
								-- proto 84
								return spilled3.color.SealWith(arg, arg2, spilled3.color.Random(12))
							end

							spilled3.color.Open = function(arg, arg2)
								-- proto t24
								local v = spilled3.color.OpenRaw(arg, arg2)

								if v then
									local ok, result = pcall(HttpService.JSONDecode, HttpService, v)
									if ok and result then
										return result
									end
									return nil
								end

								return nil
							end

							spilled3.color.Now = function()
								-- proto 51
								local offset = spilled3.color.Offset
								return tostring(DateTime.now().UnixTimestamp + offset)
							end

							spilled3.color.Send = function(arg, arg2, arg3)
								-- proto t1749
								local callback = request or http_request
								if type(callback) ~= "function" then
									return nil, "http"
								end
								arg2["X-NH-Client"] = spilled3.color.Tuning.Client
								arg2["Content-Type"] = "text/plain"
								local ok, result = pcall(callback, { Url = arg, Method = "POST", Headers = arg2, Body = arg3 })

								if ok then
									if type(result) ~= "table" then
										return nil, "offline"
									end
									local ok2, result2 = pcall(HttpService.JSONDecode, HttpService, result.Body or "")

									if ok2 then
										if type(result2) ~= "table" then
											return nil, "offline"
										end

										if result2.code == "clock" then
											local num6 = tonumber(result2.t)
											if num6 then
												spilled3.color.Offset = num6 - DateTime.now().UnixTimestamp
												return result2
											end
										end

										return result2
									end

									return nil, "offline"
								end

								return nil, "offline"
							end

							spilled3.color.Start = function()
								-- proto 49
								local v = spilled3.color.AppKey()
								local ok = false
								local str = ""

								if type(gethwid) == "function" then
									ok, str = pcall(gethwid)
								end

								local v2
								local v3

								for i = 1, 2 do
									local v4 = spilled3.color.Now()
									local seal = spilled3.color.Seal
									local jsonEncode = HttpService.JSONEncode

									local tbl29 = {
										u = tostring(localPlayer.UserId),
										p = tostring(game.PlaceId),
										j = game.JobId,
										n = spilled3.color.Random(16),
										k = "",
									}

									local h

									if ok then
										h = tostring(str)
									else
										h = ""
									end

									tbl29.h = h
									local v5 = seal(v, jsonEncode(HttpService, tbl29))
									v2, v3 = spilled3.color.Send(spilled3.color.Tuning.Base .. "/BF/Servers/Session", { ["X-NH-Ts"] = v4, ["X-NH-Sig"] = spilled3.color.Hmac(v, "S|" .. v4 .. "|" .. v5) }, v5)
									if v2 and v2.code == "clock" then
										continue
									end
									break
								end

								if v2 then
									if v2.ok then
										local v4 = spilled3.color.Open(v, v2.d)
										if type(v4) ~= "table" then
											return false, "offline"
										end

										if v4.token then
											spilled3.color.Token = v4.token
											spilled3.color.SessionKey = v4.key
											spilled3.color.Seq = 0
											spilled3.color.PostedAt = nil
											return true
										end

										return false, "offline"
									end

									local code = v2.code
									if code then
										return false, code
									end
									return false, "offline"
								end

								return false, v3
							end

							spilled3.color.Call = function(arg, arg2, arg3, arg4)
								-- proto 48
								if not spilled3.color.Token then
									local v, v2 = spilled3.color.Start()
									if not v then
										return nil, v2
									end
								end

								spilled3.color.Seq = spilled3.color.Seq + 1
								local token = spilled3.color.Token
								local sessionKey = spilled3.color.SessionKey
								local str

								if arg2 then
									str = spilled3.color.Seal(sessionKey, HttpService:JSONEncode(arg2)) or ""
								else
									str = ""
								end

								local v = spilled3.color.Now()
								local v2 = spilled3.color.ToHex(spilled3.color.Sha256(str))
								local hmac = spilled3.color.Hmac
								local concat = table.concat
								local seq = spilled3.color.Seq
								local str2 = arg3 or ""
								local v3 = hmac(sessionKey, concat({ "POST", arg, v, seq, str2, v2 }, "|"))
								local base = spilled3.color.Tuning.Base
								local str3

								if arg3 then
									str3 = "&server=" .. arg3
								else
									str3 = ""
								end

								local v4, v5 = spilled3.color.Send(base .. arg .. "?token=" .. token .. "&hash=" .. v3 .. str3, { ["X-NH-Ts"] = v, ["X-NH-Seq"] = tostring(spilled3.color.Seq) }, str)

								if v4 then
									local flag2 = v4.code == "token"

									if flag2 then
										if spilled3.color.Token == token then
											spilled3.color.Token = nil
										end
									else
										flag2 = v4.code == "seq"

										if flag2 then
											if spilled3.color.Token == token then
												spilled3.color.Token = nil
											end
										else
											flag2 = v4.code == "hash"

											if flag2 and spilled3.color.Token == token then
												spilled3.color.Token = nil
											end
										end
									end

									local v6, code

									if v4.ok then
										if v4.ok then
											v6 = spilled3.color.Open(sessionKey, v4.d)
											if v6 then
												return v6
											end
											return {}
										end

										code = v4.code
										return nil, code
									end

									if arg4 then
										if v4.ok then
											v6 = spilled3.color.Open(sessionKey, v4.d)
											if v6 then
												return v6
											end
											return {}
										end

										code = v4.code
										return nil, code
									end

									if not flag2 and v4.code ~= "clock" then
										if v4.ok then
											v6 = spilled3.color.Open(sessionKey, v4.d)
											if v6 then
												return v6
											end
											return {}
										end

										return nil, v4.code
									end

									return spilled3.color.Call(arg, arg2, arg3, true)
								end

								return nil, v5
							end

							spilled3.color.Post = function()
								-- proto 47
								if game.JobId ~= "" then
									if spilled3.color.Call("/BF/Servers", { j = game.JobId, pl = #Players:GetPlayers(), mx = Players.MaxPlayers, b = {} }) then
										spilled3.color.PostedAt = os.clock()
										return true
									end
									return false
								end

								return false
							end

							spilled3.color.IsPoisoned = function(arg)
								-- proto t2536
								local list

								if arg then
									list = arg.list or {}
								else
									list = {}
								end

								for _, v in ipairs(list) do
									if type(v) ~= "table" then
										continue
									end

									if v.st ~= nil then
										continue
									end
									return true
								end

								return false
							end

							spilled3.color.List = function(arg)
								-- proto 46
								if not spilled3.color.Token or spilled3.color.Tuning.ProofSeconds < os.clock() - (spilled3.color.PostedAt or -1000) then
									spilled3.color.Post()
								end

								local List, v = spilled3.color.Call("/BF/Servers/List", { q = arg })

								if spilled3.color.IsPoisoned(List) then
									spilled3.color.Post()
									List, v = spilled3.color.Call("/BF/Servers/List", { q = arg })
								end

								if spilled3.color.IsPoisoned(List) then
									return nil, "poison"
								end
								return List, v
							end

							spilled3.color.MatchTarget = function(text)
								-- proto t124
								local text2 = string.lower(text)

								for _, target in ipairs(spilled3.color.Tuning.Targets) do
									if text2 ~= string.lower(target.Name) then
										for _, term in ipairs(target.Terms) do
											if string.find(text2, string.lower(term), 1, true) then
												return target
											end
										end

										continue
									end

									return target
								end

								return nil
							end

							spilled3.color.ReadItem = function(tableValue, text)
								-- proto t1649
								if type(tableValue) ~= "table" then
									return nil
								end

								if type(tableValue.s) ~= "string" then
									return nil
								end

								if type(tableValue.b) ~= "string" then
									return nil
								end
								local instance2 = spilled3.color.MatchTarget(tableValue.b)
								local seaPlaces = spilled3.color.Tuning.SeaPlaces
								local num6 = tonumber(tableValue.z)
								local v

								if num6 then
									v = seaPlaces[num6]
								else
									v = seaPlaces[0]
								end

								if instance2 then
									if v then
										local n76 = tonumber(tableValue.age) or 0
										local n77 = tonumber(tableValue.pl) or 0
										local max = math.max
										local num7 = tonumber(tableValue.mx)
										local n78

										if num7 then
											n78 = max(1, num7)
										else
											n78 = max(1, 12)
										end

										local detail

										if type(tableValue.st) ~= "string" then
											if string.lower(tableValue.b) ~= string.lower(instance2.Name) then
												detail = tableValue.b

												if detail then
													detail = string.sub(string.gsub(detail, "[^%w%s',%(%)%-_]", ""), 1, 120)
												else
													detail = nil
													detail = detail and string.sub(string.gsub(detail, "[^%w%s',%(%)%-_]", ""), 1, 120)
												end
											else
												detail = nil
												detail = detail and string.sub(string.gsub(detail, "[^%w%s',%(%)%-_]", ""), 1, 120)
											end
										elseif tableValue.st ~= "Alive" then
											detail = tableValue.st

											if detail then
												detail = string.sub(string.gsub(detail, "[^%w%s',%(%)%-_]", ""), 1, 120)
											elseif string.lower(tableValue.b) ~= string.lower(instance2.Name) then
												detail = tableValue.b

												if detail then
													detail = string.sub(string.gsub(detail, "[^%w%s',%(%)%-_]", ""), 1, 120)
												else
													detail = nil
													detail = detail and string.sub(string.gsub(detail, "[^%w%s',%(%)%-_]", ""), 1, 120)
												end
											else
												detail = nil
												detail = detail and string.sub(string.gsub(detail, "[^%w%s',%(%)%-_]", ""), 1, 120)
											end
										elseif string.lower(tableValue.b) ~= string.lower(instance2.Name) then
											detail = tableValue.b

											if detail then
												detail = string.sub(string.gsub(detail, "[^%w%s',%(%)%-_]", ""), 1, 120)
											else
												detail = nil
												detail = detail and string.sub(string.gsub(detail, "[^%w%s',%(%)%-_]", ""), 1, 120)
											end
										else
											detail = nil
											detail = detail and string.sub(string.gsub(detail, "[^%w%s',%(%)%-_]", ""), 1, 120)
										end

										local tbl29 = { Ref = tableValue.s, Name = instance2.Name, PlaceId = v, Age = n76, Players = n77, IsFull = n77 >= n78 }

										if detail ~= "" then
											detail = detail or nil
										else
											detail = nil
										end

										tbl29.Detail = detail
										local num8 = tonumber(text)
										local first

										if num8 then
											first = num8 - n76
										else
											first = 0 - n76
										end

										tbl29.First = first
										return tbl29
									end

									return nil
								end

								return nil
							end

							spilled3.color.FindResolved = function(instance2)
								-- proto t602
								local now = os.clock()

								for i = #spilled3.color.Resolved, 1, -1 do
									local instance3 = spilled3.color.Resolved[i]

									if not (instance3.Until <= now) then
										if instance3.Name ~= instance2.Name then
											continue
										end
										local matchSeconds = spilled3.color.Tuning.MatchSeconds
										if not (math.abs(instance3.First - instance2.First) <= matchSeconds) then
											continue
										end
										return instance3
									end

									table.remove(spilled3.color.Resolved, i)
								end

								return nil
							end

							spilled3.color.Resolve = function(arg)
								-- proto t3220
								local Join, text = spilled3.color.Call("/BF/Servers/Join", { s = arg.Ref, u = tostring(localPlayer.UserId), pn = localPlayer.DisplayName }, arg.Ref)
								local str

								if type(Join) ~= "table" or type(Join.j) ~= "string" then
									str = nil
									if not str and text ~= "gone" then
										return str, text
									end
								else
									str = Join.j:lower()

									if not str then
										str = nil
										if not str and text ~= "gone" then
											return str, text
										end
									end
								end

								local resolvedSeconds = spilled3.color.Tuning.ResolvedSeconds
								table.insert(spilled3.color.Resolved, { Name = arg.Name, First = arg.First, JobId = str, Until = os.clock() + resolvedSeconds })
								return str, text
							end

							spilled3.color.Report = function(instance2, arg)
								-- proto t2207
								if tbl.FeedDisabledReason then
									return
								end
								local callback = request or http_request
								if type(callback) ~= "function" then
									return
								end
								local json = HttpService:JSONEncode({
									name = instance2.Name,
									placeId = instance2.PlaceId,
									jobId = arg,
									players = instance2.Players,
									detail = instance2.Detail,
								})

								local ok, result = pcall(callback, {
									Url = string.gsub(tbl.FeedUrl, "/servers$", "/report"),
									Method = "POST",
									Headers = { Authorization = "Bearer " .. tbl.FeedKey, ["Content-Type"] = "application/json" },
									Body = json,
								})
								tbl.CheckFeedResponse(ok, result)
							end

							spilled3.color.IsOwner = function()
								-- proto 44
								local ownerPath = spilled3.color.Tuning.OwnerPath

								local ok, instance2 = pcall(function()
									-- proto 45
									return HttpService:JSONDecode(readfile(ownerPath))
								end)

								if ok and type(instance2) == "table" and instance2.Name ~= localPlayer.Name and type(instance2.Time) == "number" then
									local time = instance2.Time
									if os.time() - time < spilled3.color.Tuning.OwnerSeconds then
										return false
									end
								end

								pcall(writefile, ownerPath, HttpService:JSONEncode({ Name = localPlayer.Name, Time = os.time() }))
								return true
							end

							spilled3.color.WaitForCode = function(text)
								-- proto t274
								if text ~= "banned" then
									if text ~= "ip" then
										if text ~= "slow" then
											if text ~= "cool" then
												return spilled3.color.Tuning.CycleSeconds
											end
											return spilled3.color.Tuning.SlowSeconds
										end

										return spilled3.color.Tuning.SlowSeconds
									end

									return spilled3.color.Tuning.BusySeconds
								end

								warn("Finder Stopped: Banned")
								return spilled3.color.Tuning.BannedSeconds
							end

							spilled3.color.Cycle = function()
								-- proto 43
								if game.JobId == "" or not spilled3.color.IsOwner() then
									return spilled3.color.Tuning.CycleSeconds
								end

								local remaining = spilled3.color.Tuning.ResolveLimit
								local seen = {}
								for _, target in ipairs(spilled3.color.Tuning.Targets) do
									local page, code = spilled3.color.List(target.Terms)
									if not page and code ~= "poison" then
										return spilled3.color.WaitForCode(code)
									end

									local rows = if page and type(page.list) == "table" then page.list else {}
									for _, row in ipairs(rows) do
										local item = spilled3.color.ReadItem(row, page.at)
										if not item or item.IsFull or seen[item.Ref] then
											continue
										end
										seen[item.Ref] = true

										local cached = spilled3.color.FindResolved(item)
										local jobId
										if cached then
											jobId = cached.JobId
										elseif remaining > 0 and spilled3.color.Tuning.FreeAgeSeconds <= item.Age then
											remaining -= 1
											local status
											jobId, status = spilled3.color.Resolve(item)
											task.wait(spilled3.color.Tuning.ResolveGapSeconds)
											if status == "slow" or status == "cool" or status == "ip" or status == "banned" then
												return spilled3.color.WaitForCode(status)
											end
										end

										if jobId then
											spilled3.color.Report(item, jobId)
											if tbl.FeedDisabledReason then
												return spilled3.color.Tuning.CycleSeconds
											end
										end
									end
									task.wait(spilled3.color.Tuning.ListGapSeconds)
								end
								return spilled3.color.Tuning.CycleSeconds
							end

							task.spawn(function()
								-- proto 42
								while screenGui.Parent and not tbl.FeedDisabledReason do
									local ok, result = pcall(spilled3.color.Cycle)

									if not ok then
										warn("Finder Failed: " .. tostring(result))
										result = nil
									end

									task.wait(result or spilled3.color.Tuning.CycleSeconds)
								end
							end)

							spilled4.n76 = bit32.bxor(num3, 178849026)
							spilled.fn70(spilled4.n76)
							spilled3.part.WatchSkills()

							task.spawn(function()
								-- proto 59
								local now = os.clock()

								while screenGui.Parent do
									local ok, result = pcall(spilled2.fn135, now)

									if not ok then
										warn("Step Failed: " .. tostring(result))
										result = nil
									end

									task.wait(result or tbl.StepSeconds)
								end
							end)

							task.spawn(function()
								-- proto 72
								while screenGui.Parent do
									local ok, result = pcall(fn23)

									if not ok then
										warn("Status Refresh Failed: " .. tostring(result))
									end

									for i = 1, 15 do
										if screenGui.Parent then
											local ok2, result2 = pcall(fn24)

											if not ok2 then
												warn("Status Render Failed: " .. tostring(result2))
											end

											task.wait(1)
											continue
										end

										break
									end
								end
							end)

							return
						end
					end
				end
			end
		end
	end
end
