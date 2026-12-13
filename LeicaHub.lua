-- Leica Hub | Compact Gold UI v2, responsive layout and vector icons.
-- Original functional code retained except branding and Discord removal.
-- Static integration; Roblox runtime not tested.

-- Leica Hub | Local mobile/desktop interface, warm gold theme.
local MobileUI = (function()
    local Players = game:GetService("Players")
    local UIS = game:GetService("UserInputService")
    local parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    local UI = {}
    local C = {
        background = Color3.fromRGB(25,22,15), panel = Color3.fromRGB(41,38,30),
        card = Color3.fromRGB(58,54,44), accent = Color3.fromRGB(255,181,0),
        text = Color3.fromRGB(249,245,232), muted = Color3.fromRGB(189,178,154),
        off = Color3.fromRGB(88,84,71), selected = Color3.fromRGB(59,47,23),
        dropdown = Color3.fromRGB(24,20,12), field = Color3.fromRGB(91,77,51),
    }
    local TITLE = "Leica Hub - Tấn Giàu Đẹp Trai Nhất Vũ Trụ"
    local function make(class, props, p)
        local obj = Instance.new(class)
        for k,v in pairs(props or {}) do obj[k] = v end
        obj.Parent = p
        return obj
    end
    local function round(obj, radius)
        make("UICorner", {CornerRadius = UDim.new(0,radius or 10)},obj)
        return obj
    end
    local function stroke(obj,color,thick)
        return make("UIStroke", {Color=color, Thickness=thick or 1, ApplyStrokeMode=Enum.ApplyStrokeMode.Border},obj)
    end
    local function label(p, value, size, color)
        return make("TextLabel", {BackgroundTransparency=1, Text=tostring(value or ""), Font=Enum.Font.Gotham,
            TextSize=size or 14, TextColor3=color or C.text, TextXAlignment=Enum.TextXAlignment.Left,
            TextWrapped=true, BorderSizePixel=0},p)
    end
    local function button(p,value,color)
        return round(make("TextButton", {Text=tostring(value or ""), Font=Enum.Font.GothamMedium,
            TextSize=15, TextColor3=C.text, BackgroundColor3=color or C.card, AutoButtonColor=true,
            TextWrapped=true, BorderSizePixel=0},p),9)
    end
    local function icon(p, name, color, size)
        local box=make("Frame",{Name="Icon_"..name,BackgroundTransparency=1,Size=UDim2.fromOffset(size or 22,size or 22),BorderSizePixel=0},p)
        local function line(x1,y1,x2,y2,w)
            local dx,dy=x2-x1,y2-y1
            local len=math.sqrt(dx*dx+dy*dy)
            local f=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale((x1+x2)/48,(y1+y2)/48),Size=UDim2.new(len/24,0,0,w or 1.8),Rotation=math.deg(math.atan2(dy,dx)),BackgroundColor3=color,BorderSizePixel=0},box)
            round(f,2)
        end
        local function path(points,w)
            for n=1,#points-1 do local a,b=points[n],points[n+1];line(a[1],a[2],b[1],b[2],w) end
        end
        local function circle(x,y,r,filled)
            local f=round(make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x/24,y/24),Size=UDim2.fromScale(r/12,r/12),BackgroundColor3=color,BackgroundTransparency=filled and 0 or 1,BorderSizePixel=0},box),100)
            if not filled then stroke(f,color,1.6) end
        end
        if name=="Main" then
            path({{7,15},{17,3},{21,3},{21,7},{10,18}});line(5,13,12,20);line(8,17,3,22);line(2,19,5,22)
        elseif name=="Teleport" then
            path({{12,22},{5,12},{4,8},{6,4},{10,2},{14,2},{18,4},{20,8},{19,12},{12,22}});circle(12,9,3,false)
        elseif name=="Shop" then
            path({{2,3},{5,3},{8,16},{20,16},{22,6},{6,6}});circle(9,21,1.6,true);circle(19,21,1.6,true)
        elseif name=="Visual" then
            path({{2,12},{6,7},{12,5},{18,7},{22,12},{18,17},{12,19},{6,17},{2,12}});circle(12,12,3.2,false)
        elseif name=="Misc" then
            for _,x in ipairs({5,12,19}) do circle(x,12,1.7,true) end
        elseif name=="move" then
            line(12,3,12,21);line(3,12,21,12)
            path({{8,7},{12,3},{16,7}});path({{8,17},{12,21},{16,17}})
            path({{7,8},{3,12},{7,16}});path({{17,8},{21,12},{17,16}})
        elseif name=="close" then line(5,5,19,19);line(19,5,5,19)
        elseif name=="minus" then line(5,12,19,12)
        elseif name=="expand" then
            path({{9,4},{4,4},{4,9}});path({{15,4},{20,4},{20,9}});path({{4,15},{4,20},{9,20}});path({{15,20},{20,20},{20,15}})
        elseif name=="gear" then
            circle(12,12,7,false);circle(12,12,2.6,false)
            for j=0,7 do local a=j*math.pi/4;line(12+7*math.cos(a),12+7*math.sin(a),12+10*math.cos(a),12+10*math.sin(a)) end
        elseif name=="check" then
            circle(12,12,9,false);path({{6,12},{10,16},{19,6}},2.2)
        elseif name=="chevron" then
            path({{6,9},{12,3},{18,9}});path({{6,15},{12,21},{18,15}})
        elseif name=="up" then path({{5,15},{12,8},{19,15}})
        elseif name=="action" then
            path({{4,3},{21,12},{13,14},{10,22},{4,3}});line(2,1,5,4)
        end
        return box
    end
    local function call(fn,...)
        if type(fn)=="function" then
            local args=table.pack(...)
            task.spawn(function()
                local ok,err=pcall(fn,table.unpack(args,1,args.n))
                if not ok then warn("[Leica UI callback]",err) end
            end)
        end
    end
    local function layout(p,gap)
        return make("UIListLayout", {SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,gap or 8)},p)
    end
    local function row(p,h)
        local r=round(make("Frame", {Size=UDim2.new(1,-3,0,h), BackgroundColor3=C.card,
            BackgroundTransparency=.20, BorderSizePixel=0, LayoutOrder=#p:GetChildren()},p),14)
        return r
    end
    function UI:SetScale(value)
        self.compact=(tonumber(value) or 0)>=900
        if self.resize then self.resize() end
    end
    function UI:MakeWindow(opts)
        local title=opts.Name or opts.Title or opts[1] or TITLE
        local subtitle=opts.Subtitle or opts[2] or ""
        local old=parent:FindFirstChild("LeicaMobileMenu")
        if old then old:Destroy() end
        local screen=make("ScreenGui", {Name="LeicaMobileMenu",ResetOnSpawn=false,IgnoreGuiInset=true,
            DisplayOrder=50,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},parent)
        local panel=round(make("Frame",{Name="Window",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
            BackgroundColor3=C.background,BackgroundTransparency=.15,BorderSizePixel=0,ClipsDescendants=true},screen),20)
        local menuScale=make("UIScale",{Scale=1},panel)
        local header=label(panel,title,17); header.Font=Enum.Font.GothamMedium
        header.Position=UDim2.fromOffset(22,8);header.TextWrapped=false;header.TextScaled=true
        make("UITextSizeConstraint",{MinTextSize=10,MaxTextSize=17},header)
        local sub=label(panel,subtitle,13,C.accent); sub.Position=UDim2.fromOffset(22,34)
        local function headerButton(name,offset)
            local b=button(panel,"",C.background); b.BackgroundTransparency=1
            b.Position=UDim2.new(1,offset,0,12); b.Size=UDim2.fromOffset(42,40)
            local i=icon(b,name,C.accent,19);i.AnchorPoint=Vector2.new(.5,.5);i.Position=UDim2.fromScale(.5,.5)
            return b
        end
        local close=headerButton("close",-46)
        local expand=headerButton("expand",-93)
        local minimize=headerButton("minus",-140)
        local settings=button(panel,"",C.accent);settings.Position=UDim2.new(1,-221,0,15);settings.Size=UDim2.fromOffset(66,33)
        local gear=icon(settings,"gear",C.dropdown,20);gear.Position=UDim2.fromOffset(11,6)
        local k=label(settings,"K",16,C.dropdown);k.Position=UDim2.fromOffset(36,0);k.Size=UDim2.fromOffset(20,33)
        local pill=round(make("Frame",{Name="FloatingMenu",BackgroundColor3=C.dropdown,BackgroundTransparency=.12,
            BorderSizePixel=0,Position=UDim2.fromOffset(12,8),Visible=true,ZIndex=10},screen),100)
        local pillScale=make("UIScale",{Scale=1},pill)
        local outline=stroke(pill,Color3.new(1,1,1),1.7)
        make("UIGradient",{Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(0,208,255)),
            ColorSequenceKeypoint.new(.5,Color3.fromRGB(150,112,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(247,0,255))})},outline)
        local moveIcon=icon(pill,"move",C.accent,23);moveIcon.Position=UDim2.fromOffset(14,10)
        make("Frame",{BackgroundColor3=C.off,BackgroundTransparency=.5,BorderSizePixel=0,Position=UDim2.fromOffset(48,5),Size=UDim2.fromOffset(1,34)},pill)
        local open=label(pill,title,17);open.Position=UDim2.fromOffset(59,0);open.Size=UDim2.new(1,-70,1,0);open.TextWrapped=false;open.TextScaled=true
        make("UITextSizeConstraint",{MinTextSize=9,MaxTextSize=17},open)
        local hit=make("TextButton",{Name="TapOrHold",Text="",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),AutoButtonColor=false,Active=true,ZIndex=20},pill)
        local sidebar=make("Frame",{BackgroundTransparency=1},panel)
        local navTitle=label(sidebar,"Menu",14,C.muted); navTitle.Position=UDim2.fromOffset(13,0); navTitle.Size=UDim2.new(1,-26,0,28)
        local caret=icon(sidebar,"up",C.accent,14);caret.Position=UDim2.new(1,-26,0,7)
        local tabsBar=make("ScrollingFrame",{Position=UDim2.fromOffset(0,30),Size=UDim2.new(1,0,1,-30),
            BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,
            ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=0},sidebar)
        layout(tabsBar,5)
        local pages=round(make("Frame",{BackgroundColor3=C.panel,BackgroundTransparency=.20,BorderSizePixel=0,
            ClipsDescendants=true},panel),15)
        local full=false
        local activePopup
        local function closePopup()
            if activePopup then local p=activePopup; activePopup=nil; p:Destroy() end
        end
        local currentScale=1
        local placed=false
        local function boundPill(x,y)
            local s=screen.AbsoluteSize
            local pw,ph=520*pillScale.Scale,44*pillScale.Scale
            return UDim2.fromOffset(math.clamp(x,2,math.max(2,s.X-pw-2)),math.clamp(y,2,math.max(2,s.Y-ph-2)))
        end
        local function resize()
            closePopup()
            local s=screen.AbsoluteSize
            if s.X<1 or s.Y<1 then return end
            local portrait=s.X<s.Y
            local w,h=portrait and 500 or 720,570
            local factor=UI.compact and .84 or 1
            local targetW=s.X*(full and .96 or (portrait and .94 or .47))
            local targetH=s.Y*(full and .92 or .81)
            currentScale=math.min(targetW/w,targetH/h,1.5)*factor
            menuScale.Scale=currentScale
            panel.Size=UDim2.fromOffset(w,h)
            local sw=portrait and 145 or 250
            header.Size=UDim2.new(1,-251,0,27)
            sub.Size=UDim2.new(1,-250,0,17)
            sidebar.Position=UDim2.fromOffset(9,66); sidebar.Size=UDim2.new(0,sw-15,1,-76)
            pages.Position=UDim2.fromOffset(sw+6,65); pages.Size=UDim2.new(1,-sw-14,1,-74)
            pill.Size=UDim2.fromOffset(520,44)
            pillScale.Scale=math.min(math.max(.45,currentScale),s.X*.94/520,s.Y*.075/44,1.1)
            if not placed then
                pill.Position=boundPill((s.X-520*pillScale.Scale)/2,4)
                placed=true
            else
                pill.Position=boundPill(pill.Position.X.Offset,pill.Position.Y.Offset)
            end
        end
        self.resize=resize
        screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
        resize();task.defer(resize)
        local function visibility(show)
            closePopup();panel.Visible=show; pill.Visible=true
        end
        close.Activated:Connect(function() visibility(false) end)
        minimize.Activated:Connect(function() visibility(false) end)
        expand.Activated:Connect(function() full=not full; resize() end)
        -- One hit target for the whole pill. Short tap toggles; long hold drags.
        -- A move or hold must never also toggle on release.
        local dragInput,dragStart,dragOrigin,mouseDrag,started,held,moved,lastPos
        local HOLD, SLOP=.24,7
        local function updateDrag(position)
            lastPos=position
            local d=position-dragStart
            if d.Magnitude>SLOP then moved=true end
            if held or os.clock()-started>=HOLD then
                held=true
                pill.Position=boundPill(dragOrigin.X.Offset+d.X,dragOrigin.Y.Offset+d.Y)
            end
        end
        hit.InputBegan:Connect(function(i)
            if dragInput then return end
            if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
                dragInput=i;dragStart=i.Position;dragOrigin=pill.Position;mouseDrag=i.UserInputType==Enum.UserInputType.MouseButton1
                started=os.clock();held=false;moved=false;lastPos=i.Position
                local stamp=started
                task.delay(HOLD,function()
                    if dragInput==i and started==stamp and hit.Parent then held=true;updateDrag(lastPos) end
                end)
            end
        end)
        local moveConn=UIS.InputChanged:Connect(function(i)
            if dragInput and (i==dragInput or (mouseDrag and i.UserInputType==Enum.UserInputType.MouseMovement)) then updateDrag(i.Position) end
        end)
        local endConn=UIS.InputEnded:Connect(function(i)
            if not dragInput or not (i==dragInput or (mouseDrag and i.UserInputType==Enum.UserInputType.MouseButton1)) then return end
            if (i.Position-dragStart).Magnitude>SLOP then moved=true end
            local tap=not held and not moved and os.clock()-started<HOLD and i.UserInputState~=Enum.UserInputState.Cancel
            dragInput=nil;mouseDrag=false;held=false
            if tap then visibility(not panel.Visible) end
        end)
        local keyConn=UIS.InputBegan:Connect(function(i,processed)
            if not processed and i.KeyCode==Enum.KeyCode.K then visibility(not panel.Visible) end
        end)
        screen.Destroying:Connect(function() moveConn:Disconnect();endConn:Disconnect();keyConn:Disconnect() end)
        local window={tabs={}}
        
        settings.Activated:Connect(function() for _,t in ipairs(window.tabs) do if t.name=="Misc" then t.select() end end end)
        function window:MakeTab(topts)
            local name=topts.Name or topts[1] or "Tab"
            local tabButton=button(tabsBar,"",C.background); tabButton.Size=UDim2.new(1,-2,0,44)
            tabButton.LayoutOrder=#self.tabs; tabButton.BackgroundTransparency=1
            local tabIcon=icon(tabButton,name,C.accent,21);tabIcon.Position=UDim2.fromOffset(12,12)
            local tabText=label(tabButton,name,14); tabText.Position=UDim2.fromOffset(41,0); tabText.Size=UDim2.new(1,-44,1,0)
            local page=make("ScrollingFrame",{Name=name,Position=UDim2.fromOffset(22,14),Size=UDim2.new(1,-44,1,-22),
                BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,
                ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=3,ScrollBarImageColor3=C.accent,Visible=false},pages)
            layout(page,7)
            local tab={page=page,button=tabButton,name=name}
            table.insert(self.tabs,tab)
            local function selectTab()
                closePopup()
                for _,item in ipairs(window.tabs) do
                    item.page.Visible=item==tab
                    item.button.BackgroundColor3=item==tab and C.selected or C.background
                    item.button.BackgroundTransparency=item==tab and .20 or 1
                end
            end
            tab.select=selectTab
            tabButton.Activated:Connect(selectTab)
            if #self.tabs==1 or name=="Main" then selectTab() end
            local heading=label(page,name=="Main" and "Main Menu" or name,20); heading.Font=Enum.Font.GothamBold
            heading.Size=UDim2.new(1,-4,0,58); heading.LayoutOrder=-2
            make("Frame",{BackgroundColor3=C.off,BackgroundTransparency=.45,BorderSizePixel=0,Size=UDim2.new(1,-6,0,1),LayoutOrder=-1},page)
            local function cardText(r,titleText,desc,right)
                local t=label(r,titleText,16); t.Font=Enum.Font.GothamMedium
                t.Position=UDim2.fromOffset(12,desc and 6 or 0);t.Size=UDim2.new(1,-right,desc and 0 or 1,desc and 28 or 0)
                if desc then
                    local d=label(r,desc,12,C.accent);d.Position=UDim2.fromOffset(12,35);d.Size=UDim2.new(1,-right,1,-40);d.TextTruncate=Enum.TextTruncate.AtEnd
                end
                return t
            end
            function tab:AddSection(o)
                local text=label(page,o.Name or o[1],15,C.muted);text.Font=Enum.Font.GothamBold
                text.Size=UDim2.new(1,-4,0,28);text.LayoutOrder=#page:GetChildren();return text
            end
            function tab:AddParagraph(o)
                local r=row(page,0);r.AutomaticSize=Enum.AutomaticSize.Y
                make("UIPadding",{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12),PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8)},r)
                layout(r,4)
                local head=label(r,o.Name or o.Title or o[1],13,C.accent);head.Size=UDim2.new(1,0,0,18);head.LayoutOrder=0
                local body=label(r,o.Content or o.Description or o[2],14);body.Size=UDim2.new(1,0,0,20);body.AutomaticSize=Enum.AutomaticSize.Y;body.LayoutOrder=1
                local handle={};function handle:Set(value) body.Text=tostring(value or "") end;return handle
            end
            function tab:AddButton(o)
                local r=row(page,50);cardText(r,o.Name or o[1],nil,55)
                local b=button(r,"",C.card);b.BackgroundTransparency=1
                local arrow=icon(b,"action",C.accent,21);arrow.AnchorPoint=Vector2.new(1,.5);arrow.Position=UDim2.new(1,-13,.5,0)
                b.Size=UDim2.fromScale(1,1);b.TextXAlignment=Enum.TextXAlignment.Right
                make("UIPadding",{PaddingRight=UDim.new(0,15)},b)
                b.Activated:Connect(function() call(o.Callback or o[2]) end);return b
            end
            function tab:AddToggle(o)
                local state=o.Default==true
                local desc=o.Description
                local r=row(page,desc and 76 or 58);cardText(r,o.Name or o[1],desc,69)
                local b=button(r,"",C.off);b.AnchorPoint=Vector2.new(1,.5);b.Position=UDim2.new(1,-12,.5,0);b.Size=UDim2.fromOffset(36,36);b.TextSize=24
                local edge=stroke(b,C.off,1.5)
                local check=icon(b,"check",C.accent,27);check.AnchorPoint=Vector2.new(.5,.5);check.Position=UDim2.fromScale(.5,.5)
                local function render()
                    check.Visible=state;b.BackgroundColor3=state and C.dropdown or C.off;edge.Color=state and C.accent or C.off
                end
                b.Activated:Connect(function() state=not state;render();call(o.Callback or o[3],state) end)
                render();if state then call(o.Callback or o[3],state) end;return b
            end
            function tab:AddSlider(o)
                local lo=tonumber(o.Min or o[2]) or 0;local hi=tonumber(o.Max or o[3]) or 100
                local step=math.max(.001,tonumber(o.Increment or o.Step or o[4]) or 1);if hi<=lo then hi=lo+step end
                local value=math.clamp(tonumber(o.Default or o[5]) or lo,lo,hi);local cb=o.Callback or o[6]
                local r=row(page,64);local t=cardText(r,o.Name or o[1],o.Description,12);t.Size=UDim2.new(.49,-13,o.Description and 0 or 1,o.Description and 28 or 0)
                local number=label(r,"",13,C.muted);number.TextXAlignment=Enum.TextXAlignment.Center;number.Position=UDim2.new(.49,0,0,0);number.Size=UDim2.new(.15,0,1,0)
                local track=button(r,"",C.card);track.BackgroundTransparency=1;track.AnchorPoint=Vector2.new(0,.5);track.Position=UDim2.new(.65,2,.5,0);track.Size=UDim2.new(.35,-19,0,42)
                local line=round(make("Frame",{AnchorPoint=Vector2.new(0,.5),Position=UDim2.fromScale(0,.5),Size=UDim2.new(1,0,0,5),BackgroundColor3=C.dropdown,BorderSizePixel=0},track),4)
                local fill=round(make("Frame",{BackgroundColor3=C.field,BorderSizePixel=0,Size=UDim2.new(0,0,1,0)},line),4)
                local knob=round(make("Frame",{AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(18,18),BackgroundColor3=C.accent,BorderSizePixel=0},track),100)
                local function render() local f=(value-lo)/(hi-lo);number.Text=string.format("%.4g",value);fill.Size=UDim2.new(f,0,1,0);knob.Position=UDim2.fromScale(f,.5) end
                local function fromX(x)
                    if track.AbsoluteSize.X>0 then local v=lo+(hi-lo)*math.clamp((x-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1);value=math.clamp(lo+math.floor((v-lo)/step+.5)*step,lo,hi);render() end
                end
                local dragging,mouse
                track.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=i;mouse=i.UserInputType==Enum.UserInputType.MouseButton1;page.ScrollingEnabled=false;fromX(i.Position.X) end end)
                local c=UIS.InputChanged:Connect(function(i) if dragging and (i==dragging or (mouse and i.UserInputType==Enum.UserInputType.MouseMovement)) then fromX(i.Position.X) end end)
                local e=UIS.InputEnded:Connect(function(i) if dragging and (i==dragging or (mouse and i.UserInputType==Enum.UserInputType.MouseButton1)) then dragging=nil;mouse=false;page.ScrollingEnabled=true;call(cb,value) end end)
                screen.Destroying:Connect(function() c:Disconnect();e:Disconnect() end);render();return r
            end
            function tab:AddDropdown(o)
                local choices=o.Options or o[2] or {};local multi=o.MultiSelect==true;local selected={}
                if multi and type(o.Default)=="table" then for k,v in pairs(o.Default) do if type(k)=="number" then selected[v]=true elseif v then selected[k]=true end end end
                local value=not multi and o.Default or nil
                local r=row(page,68);local t=cardText(r,o.Name or o[1],o.Description,12);t.Size=UDim2.new(.51,-13,o.Description and 0 or 1,o.Description and 28 or 0)
                local b=button(r,"",C.field);b.AnchorPoint=Vector2.new(1,.5);b.Position=UDim2.new(1,-12,.5,0);b.Size=UDim2.new(.45,0,0,42);b.TextSize=13
                local choiceText=label(b,"--",13);choiceText.Position=UDim2.fromOffset(10,0);choiceText.Size=UDim2.new(1,-35,1,0);choiceText.TextWrapped=false;choiceText.TextTruncate=Enum.TextTruncate.AtEnd
                local arrow=icon(b,"chevron",C.accent,16);arrow.AnchorPoint=Vector2.new(1,.5);arrow.Position=UDim2.new(1,-10,.5,0)
                local function render()
                    local desc=value and tostring(value) or "--"
                    if multi then local names={};for _,v in ipairs(choices) do if selected[v] then table.insert(names,tostring(v)) end end;desc=#names>0 and table.concat(names,", ") or "--" end
                    choiceText.Text=desc
                end
                local ownPopup
                b.Activated:Connect(function()
                    if activePopup and activePopup==ownPopup then closePopup();return end
                    closePopup()
                    local ps=panel.AbsoluteSize/currentScale;local rp=(r.AbsolutePosition-panel.AbsolutePosition)/currentScale;local rs=r.AbsoluteSize/currentScale
                    local desired=math.min(math.max(46,#choices*44+12),230,math.max(46,ps.Y-82))
                    local below=ps.Y-(rp.Y+rs.Y)-7
                    local y=math.clamp(below>=desired and (rp.Y+rs.Y-2) or (rp.Y-desired+2),65,math.max(65,ps.Y-desired-5))
                    local popup=round(make("Frame",{BackgroundColor3=C.dropdown,BorderSizePixel=0,Position=UDim2.fromOffset(rp.X,y),Size=UDim2.fromOffset(rs.X,desired),ZIndex=20,ClipsDescendants=true},panel),15)
                    activePopup=popup;ownPopup=popup
                    local list=make("ScrollingFrame",{BackgroundTransparency=1,BorderSizePixel=0,Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,1,-12),CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,ScrollBarImageColor3=C.accent,ZIndex=21},popup)
                    layout(list,3)
                    for index,v in ipairs(choices) do
                        local item=button(list,tostring(v),C.dropdown);item.Size=UDim2.new(1,-4,0,41);item.LayoutOrder=index;item.ZIndex=22;item.TextXAlignment=Enum.TextXAlignment.Left
                        make("UIPadding",{PaddingLeft=UDim.new(0,12)},item)
                        local function paint() local on=(multi and selected[v]) or (not multi and value==v);item.TextColor3=on and C.accent or C.muted;item.BackgroundColor3=on and C.selected or C.dropdown end
                        item.Activated:Connect(function() if multi then selected[v]=not selected[v] or nil;call(o.Callback or o[3],table.clone(selected));paint() else value=v;call(o.Callback or o[3],value);closePopup() end;render() end)
                        paint()
                    end
                    if #choices==0 then local empty=label(list,"No options",14,C.muted);empty.Size=UDim2.new(1,0,0,38);empty.ZIndex=22 end
                end)
                page:GetPropertyChangedSignal("CanvasPosition"):Connect(function() if activePopup and activePopup==ownPopup then closePopup() end end)
                render();return r
            end
            return tab
        end
        return window
    end
    return UI
end)()

-- Project Remastered | Static recovery from the supplied README.md
-- Returns an initializer. Pass the audited UI library as its only argument.
-- External UI acquisition is recorded in IR.json, not executed here.
-- This program depends on Roblox and nonstandard host APIs. See the report.
local function initialize(uiLibrary)
    local uiLibraryCopy = uiLibrary
    local windowOptions = table.create(3)
    windowOptions[1] = "Leica Hub - Tấn Giàu Đẹp Trai Nhất Vũ Trụ"
    windowOptions[2] = "by azigtwn" -- Original script: AkatXD, zerozxk
    windowOptions[3] = "Leica Hub.json"
    local window = uiLibraryCopy:MakeWindow(windowOptions)
    local tabs = {
        Main = (window:MakeTab({"Main", "Home"})),
        Teleport = (window:MakeTab({"Teleport", "Locate"})),
        Shop = (window:MakeTab({"Shop", "Shoppingcart"})),
        Visual = (window:MakeTab({"Visual", "User"})),
        Misc = (window:MakeTab({"Misc", "Settings"})),
    }
    tabs.Teleport:AddSection({"Teleports"})
    tabs.Misc:AddSection({"Misc"})
    do
        local misc = tabs.Misc
        local uiSizeOptions = {Name = "UI Size", Options = {"Normal", "Small"}, Default = "Normal"}

        -- main_0
        local function applyUiScale(size)
            local scale = 450
            if ("Small" == size) then
                scale = 900
            elseif ("Normal" == size) then
                scale = 450
            end
            uiLibrary:SetScale(scale)
        end
        uiSizeOptions.Callback = applyUiScale
        misc:AddDropdown(uiSizeOptions)
    end
    local replicatedStorage = game:GetService("ReplicatedStorage")
    local tweenService = game:GetService("TweenService")
    local runService = game:GetService("RunService")
    local players2 = game:GetService("Players")
    local virtualInputManager = game:GetService("VirtualInputManager")
    local guiService = game:GetService("GuiService")
    local userInputService = game:GetService("UserInputService")
    local localPlayer = players2.LocalPlayer
    do
        local noclipEnabled = false

        -- main_1
        local function runNoclip(enabled)
            noclipEnabled = enabled
            while noclipEnabled do
                if localPlayer.Character then
                    local getDescendantsResult, getDescendantsResult2 = localPlayer.Character:GetDescendants()
                    for _, item in next, getDescendantsResult, nil do
                        if (item:IsA("BasePart") and item.CanCollide) then
                            item.CanCollide = false
                        end
                    end
                end
                runService.Stepped:Wait()
            end
        end
        local misc2 = tabs.Misc
        local noclipOptions = {Name = "Noclip", Default = false}

        -- main_2
        local function toggleNoclip(enabled)
            noclipEnabled = enabled
            if enabled then
                task.spawn(runNoclip, enabled)
            end
        end
        noclipOptions.Callback = toggleNoclip
        misc2:AddToggle(noclipOptions)
    end
    do
        local walkSpeed = -1
        local userInputService2 = game:GetService("UserInputService")
        local misc3 = tabs.Misc
        local items = {}

        -- main_3
        local function setWalkSpeed(speed)
            walkSpeed = speed
            local character = (localPlayer.Character or localPlayer.CharacterAdded:Wait())
            local humanoidRootPart = character:WaitForChild("HumanoidRootPart")
            local humanoid = character:WaitForChild("Humanoid")
            while (((speed == walkSpeed) and humanoid) and (0 < humanoid.Health)) do
                local moveDirection = humanoid.MoveDirection
                if (0 < moveDirection.Magnitude) then
                    local velocity = (moveDirection * speed)
                    humanoidRootPart.AssemblyLinearVelocity = (Vector3.new(velocity.X, humanoidRootPart.AssemblyLinearVelocity.Y, velocity.Z))
                end
                task.wait()
            end
        end
        items[1] = "Walk Speed"
        items[2] = 16
        items[3] = 200
        items[4] = 1
        items[5] = 16
        items[6] = setWalkSpeed
        misc3:AddSlider(items)
    end
    do
        local maxFps = 60
        local misc4 = tabs.Misc
        local maxFPSOptions = {Name = "Max FPS", Min = 5, Max = 240, Default = 60}

        -- main_4
        local function setFrameLimit(fps)
            maxFps = fps
            if setfpscap then
                setfpscap(fps)
            end
        end
        maxFPSOptions.Callback = setFrameLimit
        misc4:AddSlider(maxFPSOptions)
    end
    do
        local antiIdle = false

        -- main_5
        local function antiIdleLoop()
            local virtualUser = game:GetService("VirtualUser")
            local idlePosition = Vector2.new(math.huge, math.huge)
            while antiIdle do
                virtualUser:CaptureController()
                virtualUser:ClickButton1(idlePosition)
                task.wait(600)
            end
        end
        local misc5 = tabs.Misc
        local antiAfkOptions = {Name = "Anti-Afk", Default = true}

        -- main_6
        local function toggleAntiIdle(enabled)
            antiIdle = enabled
            if enabled then
                task.spawn(antiIdleLoop)
            end
        end
        antiAfkOptions.Callback = toggleAntiIdle
        misc5:AddToggle(antiAfkOptions)
    end
    do
        local misc6 = tabs.Misc
        local autoResetOptions = {
            Name = "Auto Reset",
            Description = "Resets your character every 10 minutes",
            Default = false,
        }

        -- main_7
        local function toggleReset(enabled)
            autoResetEnabled = enabled
            if enabled then
                (game.Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")).Health = 0
                local spawn = task.spawn

                -- main_7_0
                local function resetLoop()
                    local resetEnabledAtStart = autoResetEnabled  -- cached across waits by opcode 26
                    while resetEnabledAtStart do
                        task.wait(600)
                        if resetEnabledAtStart then
                            (game.Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")).Health = 0
                        end
                    end
                end
                spawn(resetLoop)
            end
        end
        autoResetOptions.Callback = toggleReset
        misc6:AddToggle(autoResetOptions)
    end
    do
        local misc7 = tabs.Misc
        local items2 = {}

        -- main_8
        local function rejoin()
            if ((localPlayer and localPlayer.Character) and localPlayer.Character:FindFirstChild("HumanoidRootPart")) then
                local teleportService = game:GetService("TeleportService")
                teleportService.TeleportToPlaceInstance(teleportService, game.PlaceId, game.JobId, localPlayer)
            else
                warn("Jogador ou personagem não encontrado para teletransportar.")
            end
        end
        items2[1] = "Rejoin"
        items2[2] = rejoin
        misc7:AddButton(items2)
    end
    if _G.ESPCleanup then
        if _G.ESPCleanup.resetLoop then
            _G.ESPCleanup.resetLoop:Disconnect()
        end
        if _G.ESPCleanup.addConn then
            _G.ESPCleanup.addConn:Disconnect()
        end
        if _G.ESPCleanup.remConn then
            _G.ESPCleanup.remConn:Disconnect()
        end
        if _G.ESPCleanup.holder then
            _G.ESPCleanup.holder:Destroy()
        end
    end
    _G.ESPCleanup = {}
    _G.ESPCleanup.enabled = false
    _G.ESPCleanup.addConn = nil
    _G.ESPCleanup.remConn = nil
    _G.ESPCleanup.resetLoop = nil
    _G.ESPCleanup.holder = nil
    do
        local players = game:GetService("Players")
        local espRunService = game:GetService("RunService")
        local espPlayer = players.LocalPlayer

        -- main_9
        local function teamColor(player)
            if not (player.Team and espPlayer.Team) then
                return Color3.fromRGB(255, 255, 255)
            end
            return (((espPlayer.Team == player.Team) and Color3.fromRGB(0, 255, 0)) or Color3.fromRGB(255, 0, 0))
        end

        -- main_10
        local function makeEspFolder()
            local folder = Instance.new("Folder")
            folder.Name = "ESPHolder"
            folder.Parent = (game:GetService("CoreGui"))
            _G.ESPCleanup.holder = folder
            return folder
        end

        -- main_11
        local function removeMarker(player)
            local holder = _G.ESPCleanup.holder
            if not holder then
                return
            end
            local marker = holder.FindFirstChild(holder, player.Name)
            if marker then
                marker:Destroy()
            end
        end

        -- main_12
        local function drawMarker(player)
            if (espPlayer == player) then
                return
            end
            local holder = _G.ESPCleanup.holder
            if not holder then
                return
            end
            removeMarker(player)
            local character = player.Character
            if not character then
                return
            end
            local head = character:FindFirstChild("Head")
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
            if ((not head or not humanoid) or not humanoidRootPart) then
                return
            end
            if (humanoid.Health <= 0) then
                return
            end
            local color = teamColor(player)
            local folder = Instance.new("Folder")
            folder.Name = player.Name
            folder.Parent = holder
            local highlight = Instance.new("Highlight")
            highlight.Name = "ESPHighlight"
            highlight.Adornee = character
            highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            highlight.FillColor = color
            highlight.FillTransparency = 0.6
            highlight.OutlineColor = color
            highlight.OutlineTransparency = 0
            highlight.Parent = folder
            local billboard = Instance.new("BillboardGui")
            billboard.Name = "ESPBillboard"
            billboard.Adornee = head
            billboard.AlwaysOnTop = true
            billboard.Size = (UDim2.new(0, 200, 0, 50))
            billboard.StudsOffset = (Vector3.new(0, 2.5, 0))
            billboard.Parent = folder
            local label = Instance.new("TextLabel")
            label.Name = "ESPLabel"
            label.Size = (UDim2.new(1, 0, 1, 0))
            label.BackgroundTransparency = 1
            label.TextColor3 = color
            label.TextStrokeColor3 = (Color3.new(0, 0, 0))
            label.TextStrokeTransparency = 0.4
            label.TextSize = 14
            label.Font = Enum.Font.GothamBold
            label.Text = player.Name
            label.Parent = billboard
            local localRoot = (espPlayer.Character and (espPlayer.Character:FindFirstChild("HumanoidRootPart")))
            if localRoot then
                label.Text = (string.format("%s [%dm]", player.Name, math.floor((localRoot.Position - humanoidRootPart.Position).Magnitude)))
            end
        end

        -- main_13
        local function refreshMarkers()
            if not _G.ESPCleanup.enabled then
                return
            end
            local holder = _G.ESPCleanup.holder
            if holder then
                holder:Destroy()
            end
            makeEspFolder()
            for _, item in ipairs(players:GetPlayers()) do
                local defer = task.defer

                -- main_13_0
                local function deferredMarker()
                    if _G.ESPCleanup.enabled then
                        drawMarker(item)
                    end
                end
                defer(deferredMarker)
            end
        end
        local lastRefresh = 0

        -- main_14
        local function setEsp(enabled)
            _G.ESPCleanup.enabled = enabled
            if enabled then
                makeEspFolder()
                for _, item in ipairs(players:GetPlayers()) do
                    drawMarker(item)
                end
                local playerAdded = players.PlayerAdded

                -- main_14_0
                local function onPlayerAdded(player)
                    local characterAdded = player.CharacterAdded

                    -- main_14_0_0
                    local function onSpawn()
                        task.wait(1)
                        if _G.ESPCleanup.enabled then
                            drawMarker(player)
                        end
                    end
                    characterAdded:Connect(onSpawn)
                    drawMarker(player)
                end
                _G.ESPCleanup.addConn = (playerAdded:Connect(onPlayerAdded))
                local playerRemoving = players.PlayerRemoving

                -- main_14_1
                local function onPlayerRemoving(player)
                    removeMarker(player)
                end
                _G.ESPCleanup.remConn = (playerRemoving:Connect(onPlayerRemoving))
                local heartbeat = espRunService.Heartbeat

                -- main_14_2
                local function refreshOnHeartbeat()
                    local result = tick()
                    if ((result - lastRefresh) < 1) then
                        return
                    end
                    lastRefresh = result
                    refreshMarkers()
                end
                _G.ESPCleanup.resetLoop = (heartbeat:Connect(refreshOnHeartbeat))
            else
                if _G.ESPCleanup.resetLoop then
                    _G.ESPCleanup.resetLoop:Disconnect()
                end
                if _G.ESPCleanup.addConn then
                    _G.ESPCleanup.addConn:Disconnect()
                end
                if _G.ESPCleanup.remConn then
                    _G.ESPCleanup.remConn:Disconnect()
                end
                if _G.ESPCleanup.holder then
                    _G.ESPCleanup.holder:Destroy()
                end
                _G.ESPCleanup.holder = nil
                _G.ESPCleanup.resetLoop = nil
                _G.ESPCleanup.addConn = nil
                _G.ESPCleanup.remConn = nil
            end
        end
        tabs.Visual:AddSection({"ESP"})
        local visual = tabs.Visual
        local espPlayersOptions = {Name = "ESP Players", Default = false}

        -- main_15
        local function toggleEsp(enabled)
            setEsp(enabled)
        end
        espPlayersOptions.Callback = toggleEsp
        visual:AddToggle(espPlayersOptions)
    end
    do
        local lighting = game:GetService("Lighting")
        local fogDisabled = false
        local oldFogEnd, oldFogStart

        -- main_16
        local function applyFogSettings()
            if not fogDisabled then
                return
            end
            lighting.FogEnd = 1000000
            lighting.FogStart = 0
        end
        local getPropertyChangedSignalResult = lighting:GetPropertyChangedSignal("FogEnd")

        -- main_17
        local function watchFogEnd()
            if (fogDisabled and (1000000 ~= lighting.FogEnd)) then
                applyFogSettings()
            end
        end
        getPropertyChangedSignalResult:Connect(watchFogEnd)
        local getPropertyChangedSignalResult2 = lighting:GetPropertyChangedSignal("FogStart")

        -- main_18
        local function watchFogStart()
            if (fogDisabled and (0 ~= lighting.FogStart)) then
                applyFogSettings()
            end
        end
        getPropertyChangedSignalResult2:Connect(watchFogStart)
        local visual2 = tabs.Visual
        local noFogOptions = {Name = "No Fog", Default = false}

        -- main_19
        local function toggleFog(enabled)
            fogDisabled = enabled
            if enabled then
                oldFogEnd = lighting.FogEnd
                oldFogStart = lighting.FogStart
                applyFogSettings()
            else
                if oldFogEnd then
                    lighting.FogEnd = oldFogEnd
                end
                if oldFogStart then
                    lighting.FogStart = oldFogStart
                end
            end
        end
        noFogOptions.Callback = toggleFog
        visual2:AddToggle(noFogOptions)
    end
    do

        -- main_20
        local function getMapPosition(model)
            if model.PrimaryPart then
                return model.PrimaryPart.Position
            end
            for _, item in ipairs(model:GetDescendants()) do
                if (item:IsA("BasePart")) then
                    return item.Position
                end
            end
            return nil
        end

        -- main_21
        local function teleportAbove(position)
            local localPlayer = game.Players.LocalPlayer;
            ((localPlayer.Character or localPlayer.CharacterAdded:Wait()):WaitForChild("HumanoidRootPart")).CFrame = (CFrame.new((position + (Vector3.new(0, 50, 0)))))
        end
        for _, mapEntry in ipairs(workspace.Map:GetChildren()) do
            if (mapEntry:IsA("Model") or mapEntry:IsA("Folder")) then
                local teleport = tabs.Teleport
                local items3 = {Name = ("Teleport to " .. mapEntry.Name)}

                -- main_22
                local function teleportToMap()
                    local result = getMapPosition(mapEntry)
                    if result then
                        teleportAbove(result)
                    end
                end
                items3.Callback = teleportToMap
                teleport:AddButton(items3)
            end
        end
    end
    local busoRemotes = (game:GetService("ReplicatedStorage")):WaitForChild("Remotes")
    local busoPlayer = (game:GetService("Players")).LocalPlayer
    local equipBuso = busoRemotes:WaitForChild("EquipBuso")
    local unequipBuso = busoRemotes:WaitForChild("UnequipBuso")
    local autoBuso = false

    -- main_23
    local function hasBusoFlag()
        local hasBuso = busoPlayer:FindFirstChild("HasBuso")
        return ((hasBuso and hasBuso:IsA("BoolValue")) and (true == hasBuso.Value))
    end

    -- main_24
    local function hasBusoEffect()
        local character = busoPlayer.Character
        return (character and (true == (character:GetAttribute("BusoVisualActive"))))
    end

    -- main_25
    local function activateBuso()
        if ((not busoPlayer.Character or not (hasBusoFlag())) or hasBusoEffect()) then
            return
        end
        equipBuso:FireServer()
    end

    -- main_26
    local function deactivateBuso()
        if not (hasBusoEffect()) then
            return
        end
        unequipBuso:FireServer()
    end
    do
        local spawn = task.spawn

        -- main_27
        local function busoLoop()
            while (task.wait(0.5)) do
                if autoBuso then
                    activateBuso()
                end
            end
        end
        spawn(busoLoop)
    end
    do
        local characterAdded = busoPlayer.CharacterAdded

        -- main_28
        local function onCharacterAdded(character)
            if autoBuso then
                task.wait(1)
                activateBuso()
            end
        end
        characterAdded:Connect(onCharacterAdded)
    end
    local autoPuzzle = false
    local autoKen = false
    local runService2 = game:GetService("RunService")
    local replicatedStorage2 = game:GetService("ReplicatedStorage")
    local farmPlayer = (game:GetService("Players")).LocalPlayer
    local remotes = replicatedStorage2:WaitForChild("Remotes")
    local questRequest = remotes:WaitForChild("QuestRequest")
    local questEvent = remotes:WaitForChild("QuestEvent")
    local enemies = workspace:WaitForChild("Enemies")
    do
        local previousEnvironment = ((getgenv and getgenv()) or _G)
        if previousEnvironment.prf then
            pcall(previousEnvironment.prf.stop)
        end
    end
    local farmSettings = {farm = false, wep = nil, h = 10}
    local running = true
    local connections = {}
    local currentQuest
    local questCooldown = {}
    local requestPending = false
    local targetEnemy
    local enemyGroup = {}
    local targetPosition
    local heightCache = {}
    local enemyCache = {}
    local collisionCache = {}
    local targetState = {}
    local attackIndex = 1
    local paused = false
    local lastAttack = 0
    local spawnCache = {}
    local farmStatus = "Auto Farm is OFF"
    local puzzleStatus = "None"

    -- main_29
    local function connectEvent(signal, callback)
        table.insert(connections, signal:Connect(callback))
    end

    -- main_30
    local function readLevel()
        local level = farmPlayer:FindFirstChild("Level")
        return ((level and level.Value) or 0)
    end

    -- main_31
    local function targetHeight(enemyName)
        return math.min(farmSettings.h, (heightCache[enemyName] or farmSettings.h))
    end

    -- main_32
    local function horizontalPosition(position)
        return Vector3.new(position.X, 0, position.Z)
    end
    local questNames = {
        "BanditQuest1",
        "MarineQuest",
        "JungleQuest",
        "BuggyQuest1",
        "DesertQuest",
        "SnowQuest",
        "MarineQuest2",
        "SkyQuest",
        "ImpelQuest",
        "ColosseumQuest",
        "MagmaQuest",
        "FishmanQuest",
        "SkyExp1Quest",
        "SkyExp2Quest",
        "FountainQuest",
        "Area1Quest",
        "Area2Quest",
        "MarineQuest3",
        "ZombieQuest",
        "SnowMountainQuest",
        "IceSideQuest",
        "FireSideQuest",
        "ShipQuest1",
        "ShipQuest2",
        "FrostQuest",
        "ForgottenQuest",
        "PiratePortQuest",
        "DragonCrewQuest",
        "VenomCrewQuest",
        "MarineTreeIsland",
        "DeepForestIsland3",
        "DeepForestIsland",
        "DeepForestIsland2",
        "HauntedQuest1",
        "HauntedQuest2",
        "NutsIslandQuest",
        "IceCreamIslandQuest",
        "CakeQuest1",
        "CakeQuest2",
        "ChocQuest1",
        "ChocQuest2",
        "CandyQuest1",
        "TikiQuest1",
        "TikiQuest2",
        "TikiQuest3",
        "SubmergedQuest1",
        "SubmergedQuest2",
        "SubmergedQuest3",
    }
    local questLevels = {
        BanditQuest1 = {{LevelReq = 0}},
        MarineQuest = {{LevelReq = 0}},
        JungleQuest = {{LevelReq = 10}, {LevelReq = 15}, {LevelReq = 20}},
        BuggyQuest1 = {{LevelReq = 30}, {LevelReq = 40}, {LevelReq = 55}},
        DesertQuest = {{LevelReq = 60}, {LevelReq = 75}},
        SnowQuest = {{LevelReq = 90}, {LevelReq = 100}, {LevelReq = 105}},
        MarineQuest2 = {{LevelReq = 120}, {LevelReq = 130}},
        SkyQuest = {{LevelReq = 150}, {LevelReq = 175}},
        ImpelQuest = {{LevelReq = 200}, {LevelReq = 225}, {LevelReq = 250}},
        ColosseumQuest = {{LevelReq = 250}, {LevelReq = 275}},
        MagmaQuest = {{LevelReq = 300}, {LevelReq = 325}, {LevelReq = 350}},
        FishmanQuest = {{LevelReq = 375}, {LevelReq = 400}, {LevelReq = 425}},
        SkyExp1Quest = {{LevelReq = 450}, {LevelReq = 475}, {LevelReq = 500}},
        SkyExp2Quest = {{LevelReq = 525}, {LevelReq = 550}, {LevelReq = 575}},
        FountainQuest = {{LevelReq = 625}, {LevelReq = 650}, {LevelReq = 675}},
        Area1Quest = {{LevelReq = 700}, {LevelReq = 725}, {LevelReq = 750}},
        Area2Quest = {{LevelReq = 775}, {LevelReq = 800}, {LevelReq = 850}},
        MarineQuest3 = {{LevelReq = 875}, {LevelReq = 900}, {LevelReq = 925}},
        ZombieQuest = {{LevelReq = 950}, {LevelReq = 975}},
        SnowMountainQuest = {{LevelReq = 1000}, {LevelReq = 1050}},
        IceSideQuest = {{LevelReq = 1100}, {LevelReq = 1125}, {LevelReq = 1150}},
        FireSideQuest = {{LevelReq = 1175}, {LevelReq = 1200}},
        ShipQuest1 = {{LevelReq = 1250}, {LevelReq = 1275}},
        ShipQuest2 = {{LevelReq = 1300}, {LevelReq = 1325}},
        FrostQuest = {{LevelReq = 1350}, {LevelReq = 1375}, {LevelReq = 1400}},
        ForgottenQuest = {{LevelReq = 1425}, {LevelReq = 1450}, {LevelReq = 1475}},
        PiratePortQuest = {{LevelReq = 1500}, {LevelReq = 1525}, {LevelReq = 1550}},
        DragonCrewQuest = {{LevelReq = 1575}, {LevelReq = 1600}},
        VenomCrewQuest = {{LevelReq = 1625}, {LevelReq = 1650}, {LevelReq = 1675}},
        MarineTreeIsland = {{LevelReq = 1700}, {LevelReq = 1725}, {LevelReq = 1750}},
        DeepForestIsland3 = {{LevelReq = 1775}, {LevelReq = 1800}},
        DeepForestIsland = {{LevelReq = 1825}, {LevelReq = 1850}, {LevelReq = 1875}},
        DeepForestIsland2 = {{LevelReq = 1900}, {LevelReq = 1925}, {LevelReq = 1950}},
        HauntedQuest1 = {{LevelReq = 1975}, {LevelReq = 2000}},
        HauntedQuest2 = {{LevelReq = 2025}, {LevelReq = 2050}},
        NutsIslandQuest = {{LevelReq = 2075}, {LevelReq = 2100}},
        IceCreamIslandQuest = {{LevelReq = 2125}, {LevelReq = 2150}, {LevelReq = 2175}},
        CakeQuest1 = {{LevelReq = 2200}, {LevelReq = 2225}},
        CakeQuest2 = {{LevelReq = 2250}, {LevelReq = 2275}},
        ChocQuest1 = {{LevelReq = 2300}, {LevelReq = 2325}},
        ChocQuest2 = {{LevelReq = 2350}, {LevelReq = 2375}},
        CandyQuest1 = {{LevelReq = 2400}, {LevelReq = 2425}},
        TikiQuest1 = {{LevelReq = 2450}, {LevelReq = 2475}},
        TikiQuest2 = {{LevelReq = 2500}, {LevelReq = 2525}},
        TikiQuest3 = {{LevelReq = 2550}, {LevelReq = 2575}},
        SubmergedQuest1 = {{LevelReq = 2600}, {LevelReq = 2625}},
        SubmergedQuest2 = {{LevelReq = 2650}, {LevelReq = 2675}},
        SubmergedQuest3 = {{LevelReq = 2675}, {LevelReq = 2700}},
    }
    local quests = {}
    do
        local loadedQuests, questModule = pcall(require, (replicatedStorage2:WaitForChild("Modules")):WaitForChild("Quests"))
        for _, questName in ipairs(questNames) do
            local levels = questLevels[questName]
            for questIndex, requirement in ipairs(levels) do
                local definition = (((loadedQuests and ("table" == (type(questModule)))) and ("table" == (type(questModule[questName])))) and questModule[questName][questIndex])
                local mobName, amountNeeded
                if (("table" == (type(definition))) and ("table" == (type(definition.Task)))) then
                    local taskValue = definition.Task
                    for taskName, quantity in pairs(taskValue) do
                        if ("SpecificPlayer" ~= taskName) then
                            local amount = (tonumber(quantity) or 0)
                            mobName = taskName
                            amountNeeded = amount
                            break
                        end
                    end
                end
                if mobName then
                    table.insert(quests, {
                        t = questName,
                        n = questIndex,
                        lv = requirement.LevelReq,
                        mob = mobName,
                        boss = (amountNeeded <= 1),
                        need = amountNeeded,
                        o = (#quests + 1),
                    })
                end
            end
        end
    end
    do
        local sort = table.sort
        local questsCopy = quests

        -- main_33
        local function compareQuestLevels(left, right)
            if (right.lv == left.lv) then
                return (left.o < right.o)
            end
            return (right.lv < left.lv)
        end
        sort(questsCopy, compareQuestLevels)
    end
    do
        local onClientEvent = questEvent.OnClientEvent

        -- main_34
        local function onQuestEvent(event, data)
            if ((("Start" == event) or ("Update" == event)) and ("table" == (type(data)))) then
                currentQuest = (currentQuest or {})
                local result = tostring(data.Mob)
                local choice = (tonumber(data.Progress) or 0)
                currentQuest.mob = result
                currentQuest.prog = choice
                currentQuest.need = (questNeed(currentQuest.mob))
            elseif (("Complete" == event) or ("Abandon" == event)) then
                currentQuest = nil
            end
        end
        connectEvent(onClientEvent, onQuestEvent)
    end
    local lastQuestAction
    local nextQuestRead = 0

    -- main_35
    local function hasLivingEnemy(mobName)
        for _, item in ipairs(enemies:GetChildren()) do
            if (mobName == item.Name) then
                local humanoid = item:FindFirstChildOfClass("Humanoid")
                if ((humanoid and (0 < humanoid.Health)) and item:FindFirstChild("HumanoidRootPart")) then
                    return true
                end
            end
        end
        return false
    end

    -- main_36
    local function isBossQuest(mobName)
        local questsValue = quests
        for _, item in ipairs(questsValue) do
            if (mobName == item.mob) then
                return item.boss
            end
        end
        return false
    end

    -- main_37
    local function requiredCount(mobName)
        local questsValue = quests
        for _, item in ipairs(questsValue) do
            if (mobName == item.mob) then
                return item.need
            end
        end
        return nil
    end

    -- main_38
    local function readQuestDisplay()
        if ((os.clock()) < nextQuestRead) then
            return
        end
        local playerGui = farmPlayer:FindFirstChild("PlayerGui")
        local questGui = playerGui
        if questGui then
            questGui = playerGui:FindFirstChild("Main")
        end
        if questGui then
            questGui = playerGui.Main:FindFirstChild("Quest")
        end
        if (not questGui or not questGui.Visible) then
            return
        end

        -- main_38_0
        local function readTitle()
            return questGui.Container.QuestTitle.Title.Text
        end
        local ok, title = pcall(readTitle)
        if (not ok or ("string" ~= (type(title)))) then
            return
        end
        local mobText, progress, required = title:match("^Defeat (.-) %((%d+)/(%d+)%)$")
        if not mobText then
            return
        end
        local mobName = mobText:gsub("^%d+ ", "")
        if ((currentQuest and currentQuest.mob) and ((currentQuest.mob == mobName) or ((currentQuest.mob .. "s") == mobName))) then
            currentQuest.prog = (tonumber(progress) or currentQuest.prog)
            currentQuest.need = (tonumber(required) or currentQuest.need)
            return
        end
        local questsValue = quests
        for _, item in ipairs(questsValue) do
            if ((item.mob == mobName) or ((item.mob .. "s") == mobName)) then
                currentQuest = {
                    mob = item.mob,
                    prog = (tonumber(progress) or 0),
                    need = (tonumber(required) or item.need),
                }
                return
            end
        end
    end

    -- main_39
    local function hasSpawn(mobName)
        for _, item in ipairs(enemies:GetChildren()) do
            if (mobName == item.Name) then
                return true
            end
        end
        local match = (workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("EnemySpawns"))
        if match then
            for _, item2 in ipairs(match:GetChildren()) do
                if (mobName == (item2.Name:match("^(.-) %[") or item2.Name)) then
                    return true
                end
            end
        end
        return false
    end

    -- main_40
    local function requestQuest()
        if requestPending then
            return
        end
        local level = readLevel()
        local now = os.clock()
        local questsValue = quests
        for _, quest in ipairs(questsValue) do
            local key = (quest.t .. ("#" .. quest.n))
            local eligible = (quest.lv <= level)
            if eligible then
                eligible = ((questCooldown[key] or 0) < now)
            end
            if eligible then
                eligible = (not quest.boss or hasLivingEnemy(quest.mob))
            end
            if eligible then
                eligible = hasSpawn(quest.mob)
            end
            if eligible then
                farmStatus = (string.format("Requesting quest: %s", quest.mob))
                local requestToken = {}
                requestPending = requestToken
                local spawn = task.spawn

                -- main_40_0
                local function submitQuest()
                    local ok, result = pcall(questRequest.InvokeServer, questRequest, "StartQuest", {Table = quest.t, Number = quest.n})
                    if (requestToken ~= requestPending) then
                        return
                    end
                    requestPending = false
                    if (ok and ("Accepted" == result)) then
                        currentQuest = (currentQuest or {mob = quest.mob, prog = 0})
                    else
                        questCooldown[key] = ((os.clock()) + 60)
                    end
                end
                spawn(submitQuest)
                local delay = task.delay

                -- main_40_1
                local function expireRequest()
                    if (requestToken == requestPending) then
                        requestPending = false
                    end
                end
                delay(6, expireRequest)
                return
            end
        end
    end

    -- main_41
    local function getCharacterParts()
        local character = farmPlayer.Character
        local humanoid = (character and character:FindFirstChildOfClass("Humanoid"))
        local rootPart = (character and character:FindFirstChild("HumanoidRootPart"))
        if not ((humanoid and rootPart) and (0 < humanoid.Health)) then
            return
        end
        return character, humanoid, rootPart
    end

    -- main_42
    local function listTools()
        local toolNames = {}
        local seen = {}
        local containers = table.pack(farmPlayer.Character, farmPlayer:FindFirstChildOfClass("Backpack"))
        local n = containers.n
        local sources = table.create(n)
        table.move(containers, 1, n, 1, sources)
        for _, container in pairs(sources) do
            for _, tool in ipairs(container:GetChildren()) do
                if (tool:IsA("Tool") and not seen[tool.Name]) then
                    seen[tool.Name] = true
                    table.insert(toolNames, tool.Name)
                end
            end
        end
        table.sort(toolNames)
        return toolNames
    end

    -- main_43
    local function equipSelectedTool(character, humanoid)
        local skipEquip = not farmSettings.wep
        if not skipEquip then
            skipEquip = character.FindFirstChild(character, farmSettings.wep)
        end
        if skipEquip then
            return
        end
        local backpack = farmPlayer.Backpack
        local tool = backpack.FindFirstChild(backpack, farmSettings.wep)
        if tool then
            humanoid:EquipTool(tool)
        end
    end

    -- main_44
    local function setCollision(character, enabled)
        for _, item in ipairs(character:GetDescendants()) do
            if (item:IsA("BasePart")) then
                if enabled then
                    if (nil == collisionCache[item]) then
                        collisionCache[item] = item.CanCollide
                    end
                    item.CanCollide = false
                elseif (nil ~= collisionCache[item]) then
                    item.CanCollide = collisionCache[item]
                end
            end
        end
        if not enabled then
            table.clear(collisionCache)
        end
    end

    -- main_45
    local function isAlive(enemy)
        local humanoid = ((enemy and enemy.Parent) and enemy:FindFirstChildOfClass("Humanoid"))
        return (((humanoid and (0 < humanoid.Health)) and (nil ~= (enemy:FindFirstChild("HumanoidRootPart")))) or false)
    end

    -- main_46
    local function matchesTarget(enemy, level)
        if ((os.clock()) < (enemyCache[enemy] or 0)) then
            return false
        end
        if not (currentQuest and currentQuest.mob) then
            return (((tonumber(enemy:GetAttribute("Level")) or math.huge) <= level) and not (enemy:GetAttribute("IsBoss")))
        end
        return (currentQuest.mob == enemy.Name)
    end

    -- main_47
    local function groupEnemies(rootPart)
        local level, initialEnemy, initialDistance = readLevel()
        local nearest = initialEnemy
        local nearestDistance = initialDistance
        for _, enemy in ipairs(enemies:GetChildren()) do
            if (isAlive(enemy) and matchesTarget(enemy, level)) then
                local magnitude = (enemy.HumanoidRootPart.Position - rootPart.Position).Magnitude
                if (not nearestDistance or (magnitude < nearestDistance)) then
                    nearest = enemy
                    nearestDistance = magnitude
                end
            end
        end
        if not nearest then
            return nil, {}
        end
        spawnCache[nearest.Name] = nearest.HumanoidRootPart.Position
        local candidates = {}
        local origin = nearest.HumanoidRootPart.Position
        for _, candidate in ipairs(enemies:GetChildren()) do
            if ((((nearest.Name == candidate.Name) and isAlive(candidate)) and matchesTarget(candidate, level)) and ((candidate.HumanoidRootPart.Position - origin).Magnitude <= 30)) then
                table.insert(candidates, candidate)
            end
        end
        local centerEnemy = nearest
        local largestGroup = table.create(1)
        largestGroup[1] = nearest
        for _, center in ipairs(candidates) do
            local centerPosition = horizontalPosition(center.HumanoidRootPart.Position)
            local group = {}
            for _, other in ipairs(candidates) do
                if (((horizontalPosition(other.HumanoidRootPart.Position)) - centerPosition).Magnitude <= 9) then
                    table.insert(group, other)
                end
            end
            if (#largestGroup < #group) then
                centerEnemy = center
                largestGroup = group
            end
        end
        return centerEnemy, largestGroup
    end

    -- main_48
    local function groupCenter()
        local total = Vector3.zero
        local count = 0
        local maxY = -math.huge
        local enemyGroupValue = enemyGroup
        for _, enemy in ipairs(enemyGroupValue) do
            if (isAlive(enemy)) then
                local position = enemy.HumanoidRootPart.Position
                local newTotal = (total + position)
                local nextCount = (count + 1)
                local nextMaxY = math.max(maxY, position.Y)
                total = newTotal
                count = nextCount
                maxY = nextMaxY
            end
        end
        if not (0 < count) then
            return
        end
        return Vector3.new((total.X / count), maxY, (total.Z / count))
    end

    -- main_49
    local function countAlive()
        local count = 0
        local enemyGroupValue = enemyGroup
        for _, enemy in ipairs(enemyGroupValue) do
            if (isAlive(enemy)) then
                count = (count + 1)
            end
        end
        return count
    end
    local loadedSwords, swordModule = pcall(require, (replicatedStorage2:WaitForChild("Modules")):WaitForChild("SwordData"))
    local swordData = loadedSwords
    if swordData then
        swordData = ("table" == (type(swordModule)))
    end
    if swordData then
        swordData = ("table" == (type(swordModule.Swords)))
    end
    if swordData then
        swordData = swordModule.Swords
    end
    if not swordData then
        swordData = {}
    end
    do

        -- main_50
        local function activateTool(tool)
            if (((("Electric" == tool.Name) or ("Light-Light" == tool.Name)) or ("Water Kung Fu" == tool.Name)) or swordData[tool.Name]) then
                local remote = tool:FindFirstChild("Remote")
                if (remote and remote:IsA("RemoteEvent")) then
                    remote:FireServer(((attackIndex % 2) + 1))
                    attackIndex = ((attackIndex % 2) + 1)
                    return
                end
            end
            local remoteEvent = tool:FindFirstChild("RemoteEvent")
            if ((("Black Leg" == tool.Name) and remoteEvent) and remoteEvent:IsA("RemoteEvent")) then
                remoteEvent:FireServer("M1", ((attackIndex % 2) + 1))
                attackIndex = ((attackIndex % 2) + 1)
                return
            end
            if (remoteEvent and remoteEvent:IsA("RemoteEvent")) then
                remoteEvent:FireServer("M1", attackIndex)
                attackIndex = ((attackIndex % 3) + 1)
                return
            end
            local remote2 = tool:FindFirstChild("Remote")
            if not (remote2 and remote2:IsA("RemoteEvent")) then
                tool:Activate()
                return
            end
            remote2:FireServer(attackIndex)
            attackIndex = ((attackIndex % 5) + 1)
        end
        local heartbeat = runService2.Heartbeat

        -- main_51
        local function onHeartbeat()

            -- main_51_0
            local function updatePosition()
                if not farmSettings.farm then
                    return
                end
                local character, humanoid, rootPart = getCharacterParts()
                if not character then
                    return
                end
                setCollision(character, true)
                targetPosition = (isAlive(targetEnemy) and groupCenter())
                if targetPosition then
                    rootPart.CFrame = ((CFrame.new((targetPosition + (Vector3.new(0, (targetHeight(targetEnemy.Name)), 0))))) * (CFrame.Angles((math.rad(-90)), 0, 0)))
                    rootPart.AssemblyAngularVelocity = Vector3.zero
                end
                rootPart.AssemblyLinearVelocity = Vector3.zero
                local now = os.clock()
                local tool = character:FindFirstChildOfClass("Tool")
                local skipAttack = ((not targetPosition or paused) or not tool)
                if not skipAttack then
                    skipAttack = ((now - lastAttack) < ((((("Black Leg" == tool.Name) and 0.54) or ((("Water Kung Fu" == tool.Name) or swordData[tool.Name]) and 0.1)) or ((("Electric" == tool.Name) or ("Light-Light" == tool.Name)) and 0.26)) or 0.22))
                end
                if skipAttack then
                    return
                end
                lastAttack = now
                activateTool(tool)
            end
            pcall(updatePosition)
        end
        connectEvent(heartbeat, onHeartbeat)

        -- main_52
        local function findSpawn(mobName)
            local spawns = (workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("EnemySpawns"))
            if not spawns then
                return
            end
            for _, item in ipairs(spawns:GetChildren()) do
                if (mobName == (item.Name:match("^(.-) %[") or item.Name)) then
                    return item.Position
                end
            end
        end

        -- main_53
        local function chooseMob()
            local level = readLevel()
            local now = os.clock()
            local questsValue = quests
            for _, item in ipairs(questsValue) do
                local eligible = (item.lv <= level)
                if eligible then
                    eligible = ((questCooldown[(item.t .. ("#" .. item.n))] or 0) < now)
                end
                if eligible then
                    eligible = (not item.boss or hasLivingEnemy(item.mob))
                end
                if eligible then
                    eligible = hasSpawn(item.mob)
                end
                if eligible then
                    return item.mob
                end
            end
        end

        -- main_54
        local function moveToSpawn(mobName)
            local character, humanoid, rootPart = getCharacterParts()
            if not character then
                return
            end
            local position = (spawnCache[mobName] or (findSpawn(mobName)))
            if not position then
                return
            end
            rootPart.CFrame = (CFrame.new((position + (Vector3.new(0, 5, 0)))))
            rootPart.AssemblyLinearVelocity = Vector3.zero
            rootPart.AssemblyAngularVelocity = Vector3.zero
        end

        -- main_55
        local function farmStep()
            if not farmSettings.farm then
                return
            end
            local character, humanoid, rootPart = getCharacterParts()
            if not character then
                local items = {}
                targetEnemy = nil
                enemyGroup = items
                targetPosition = nil
                farmStatus = "Waiting for character to respawn"
                return
            end
            if (not currentQuest or not currentQuest.need) then
                readQuestDisplay()
            end
            if ((currentQuest and currentQuest.mob) and isBossQuest(currentQuest.mob)) then
                if (hasLivingEnemy(currentQuest.mob)) then
                    lastQuestAction = nil
                else
                    lastQuestAction = (lastQuestAction or os.clock())
                    if (3 < ((os.clock()) - lastQuestAction)) then
                        lastQuestAction = nil
                        pcall(questRequest.InvokeServer, questRequest, "AbandonQuest")
                        local items2 = {}
                        currentQuest = nil
                        targetEnemy = nil
                        enemyGroup = items2
                        targetPosition = nil
                        nextQuestRead = ((os.clock()) + 3)
                    end
                end
            else
                lastQuestAction = nil
            end
            if ((currentQuest and currentQuest.mob) and not (hasSpawn(currentQuest.mob))) then
                pcall(questRequest.InvokeServer, questRequest, "AbandonQuest")
                local items3 = {}
                currentQuest = nil
                targetEnemy = nil
                enemyGroup = items3
                targetPosition = nil
                nextQuestRead = ((os.clock()) + 3)
            end
            if not currentQuest then
                requestQuest()
            end
            local candidate, group = groupEnemies(rootPart)
            if ((not (isAlive(targetEnemy)) or (currentQuest and (currentQuest.mob ~= targetEnemy.Name))) or ((candidate and (targetEnemy.Name == candidate.Name)) and (#enemyGroup < #group))) then
                targetEnemy = candidate
                enemyGroup = group
            end
            equipSelectedTool(character, humanoid)
            local healthRatio = (humanoid.Health / (math.max(humanoid.MaxHealth, 1)))
            if (healthRatio < 0.35) then
                paused = true
            elseif (0.8 <= healthRatio) then
                paused = false
            end
            if paused then
                targetState.t = nil
                farmStatus = "Low HP, pausing attacks"
                return
            end
            if not (isAlive(targetEnemy)) then
                targetState.t = nil
                local mobName = ((currentQuest and currentQuest.mob) or chooseMob())
                if mobName then
                    moveToSpawn(mobName)
                    if (currentQuest and currentQuest.mob) then
                        farmStatus = (string.format("Quest: %s (%d/%s) - heading to mob", currentQuest.mob, (currentQuest.prog or 0), (currentQuest.need or "?")))
                    else
                        farmStatus = (string.format("Heading to mob: %s", mobName))
                    end
                else
                    farmStatus = "No available quest or mob for current level"
                end
                return
            end
            if (currentQuest and currentQuest.mob) then
                farmStatus = (string.format("Quest: %s (%d/%s) | Target: %s | Group: %d alive", currentQuest.mob, (currentQuest.prog or 0), (currentQuest.need or "?"), targetEnemy.Name, countAlive()))
            else
                farmStatus = (string.format("Target: %s | Group: %d alive", targetEnemy.Name, countAlive()))
            end
            local now = os.clock()
            local totalHealth = 0
            local enemyGroupValue = enemyGroup
            for _, enemy in ipairs(enemyGroupValue) do
                if (isAlive(enemy)) then
                    totalHealth = (totalHealth + enemy.Humanoid.Health)
                end
            end
            local groupHealth = totalHealth
            if (targetEnemy == targetState.t) then
                if (groupHealth < targetState.s) then
                    targetState.s = groupHealth
                    targetState.d = now
                    targetState.since = now
                else
                    targetState.s = groupHealth
                    if (1.2 < (now - targetState.d)) then
                        heightCache[targetEnemy.Name] = (math.max(3, ((targetHeight(targetEnemy.Name)) - 0.5)))
                        targetState.d = now
                    end
                    if (6 < (now - targetState.since)) then
                        enemyCache[targetEnemy] = (now + 15)
                        local items4 = {}
                        targetEnemy = nil
                        enemyGroup = items4
                        targetPosition = nil
                        targetState.t = nil
                    end
                end
            else
                targetState = {t = targetEnemy, s = groupHealth, d = now, since = now}
            end
        end
        local spawn2 = task.spawn

        -- main_56
        local function farmLoop()
            while running do
                pcall(farmStep)
                task.wait(0.1)
            end
        end
        spawn2(farmLoop)
        local kenReady = false
        local savedFarm
        local nextKenCheck = 0
        local puzzleMap = workspace:WaitForChild("Map")

        -- main_57
        local function findItem(itemName)
            local character = farmPlayer.Character
            return (farmPlayer.Backpack:FindFirstChild(itemName) or (character and character:FindFirstChild(itemName)))
        end

        -- main_58
        local function moveUntil(position, timeout, done)
            local startTime = os.clock()
            while (autoPuzzle and (((os.clock()) - startTime) < timeout)) do
                local character, humanoid, rootPart = getCharacterParts()
                if not character then
                    return false
                end
                rootPart.CFrame = (CFrame.new(position))
                rootPart.AssemblyLinearVelocity = Vector3.zero
                rootPart.AssemblyAngularVelocity = Vector3.zero
                if (done and done()) then
                    return true
                end
                task.wait()
            end
            return ((done and done()) or false)
        end

        -- main_59
        local function equipItem(itemName)
            local character, humanoid = getCharacterParts()
            local result = findItem(itemName)
            if ((character and result) and (character ~= result.Parent)) then
                humanoid:EquipTool(result)
                task.wait(0.3)
            end
            return result
        end

        -- main_60
        local function unequipTools()
            local character, humanoid = getCharacterParts()
            if character then
                humanoid:UnequipTools()
            end
        end

        -- main_61
        local function findEnemy(mobName)
            for _, item in ipairs(enemies:GetChildren()) do
                if ((mobName == item.Name) and isAlive(item)) then
                    return item
                end
            end
        end

        -- main_62
        local function fightTarget(mobName, position)
            local enemy = findEnemy(mobName)
            if not enemy then
                puzzleStatus = (string.format("Waiting for %s to spawn", mobName))
                moveUntil(position, 2)
                return
            end
            unequipTools()
            while (autoPuzzle and isAlive(enemy)) do
                local character, humanoid, rootPart = getCharacterParts()
                if not character then
                    return
                end
                setCollision(character, true)
                equipSelectedTool(character, humanoid)
                puzzleStatus = (string.format("Fighting %s | HP: %d", mobName, enemy.Humanoid.Health))
                rootPart.CFrame = ((CFrame.new((enemy.HumanoidRootPart.Position + (Vector3.new(0, farmSettings.h, 0))))) * (CFrame.Angles((math.rad(-90)), 0, 0)))
                rootPart.AssemblyLinearVelocity = Vector3.zero
                rootPart.AssemblyAngularVelocity = Vector3.zero
                local tool = character:FindFirstChildOfClass("Tool")
                local now = os.clock()
                local shouldAttack = tool
                if shouldAttack then
                    shouldAttack = (((((("Black Leg" == tool.Name) and 0.54) or ((("Water Kung Fu" == tool.Name) or swordData[tool.Name]) and 0.1)) or ((("Electric" == tool.Name) or ("Light-Light" == tool.Name)) and 0.26)) or 0.22) <= (now - lastAttack))
                end
                if shouldAttack then
                    lastAttack = now
                    activateTool(tool)
                end
                task.wait()
            end
        end
        local puzzlePosition = Vector3.new(-906.8, 15, 4081)

        -- main_63
        local function solvePuzzle()
            if (findItem("Relic")) then
                puzzleStatus = "Puzzle: delivering Relic"
                local trigger = puzzleMap.Jungle:FindFirstChild("Final")
                if trigger then
                    trigger = puzzleMap.Jungle.Final:FindFirstChild("Invis", true)
                end
                if not trigger then
                    return
                end
                local relic = equipItem("Relic")
                local relicHandle = relic
                if relicHandle then
                    relicHandle = relic:FindFirstChild("Handle")
                end
                local moveUntilValue = moveUntil
                local position = trigger.Position

                -- main_63_0
                local function deliveredRelic()
                    if not trigger.Parent then
                        return true
                    end
                    local character, humanoid, rootPart = getCharacterParts()
                    if relicHandle then
                        firetouchinterest(relicHandle, trigger, 0)
                        firetouchinterest(relicHandle, trigger, 1)
                    end
                    if rootPart then
                        firetouchinterest(rootPart, trigger, 0)
                        firetouchinterest(rootPart, trigger, 1)
                    end
                    return (true == (farmPlayer:GetAttribute("ShanksPuzzleComplete")))
                end
                moveUntilValue(position, 15, deliveredRelic)
                unequipTools()
                return
            end
            local cupItem = findItem("Cup")
            if (cupItem and (true == (cupItem:GetAttribute("HasWater")))) then
                puzzleStatus = "Puzzle: delivering water to Rich Man"
                equipItem("Cup")
                moveUntil((Vector3.new(1461.7, 88, -1386)), 1.5)
                pcall(remotes.ShankPuzzleRequest.InvokeServer, remotes.ShankPuzzleRequest)
                unequipTools()
                moveUntil(puzzlePosition, 1.5)
                pcall(remotes.RichManRequest.InvokeServer, remotes.RichManRequest, "Talk")
                return
            end
            if cupItem then
                puzzleStatus = "Puzzle: filling Cup with water"
                local equippedCup = equipItem("Cup")
                local water = puzzleMap.Ice.ParticleDrop.Water
                local cupHandle = equippedCup
                if cupHandle then
                    cupHandle = equippedCup:FindFirstChild("Handle")
                end
                local moveUntilValue2 = moveUntil
                local sum = (water.Position + (Vector3.new(0, -1, 0)))

                -- main_63_1
                local function filledCup()
                    if cupHandle then
                        firetouchinterest(cupHandle, water, 0)
                        firetouchinterest(cupHandle, water, 1)
                    end
                    return (true == (equippedCup:GetAttribute("HasWater")))
                end
                moveUntilValue2(sum, 30, filledCup)
                unequipTools()
                return
            end
            if (findItem("Torch")) then
                puzzleStatus = "Puzzle: lighting Torch"
                equipItem("Torch")
                local fire = puzzleMap.Desert.Burn.Fire
                local moveUntilValue3 = moveUntil
                local sum2 = (fire.Position + (Vector3.new(0, 1.5, 0)))

                -- main_63_2
                local function fireState()
                    return fire.Particles.Enabled
                end
                moveUntilValue3(sum2, 10, fireState)
                local cup = puzzleMap.Desert:FindFirstChild("Cup")
                if cup then
                    puzzleStatus = "Puzzle: picking up Cup in Desert"
                    local moveUntilValue4 = moveUntil
                    local sum3 = (cup.Position + (Vector3.new(0, 1, 0)))

                    -- main_63_3
                    local function pickedUpCup()
                        if (cup.Parent and cup:FindFirstChildOfClass("TouchTransmitter")) then
                            local character, humanoid, rootPart = getCharacterParts()
                            if rootPart then
                                firetouchinterest(rootPart, cup, 0)
                                firetouchinterest(rootPart, cup, 1)
                            end
                        end
                        return (nil ~= (findItem("Cup")))
                    end
                    moveUntilValue4(sum3, 15, pickedUpCup)
                end
                unequipTools()
                return
            end
            puzzleStatus = "Puzzle: talking to Rich Man"
            moveUntil(puzzlePosition, 1.5)
            local ok, response = pcall(remotes.RichManRequest.InvokeServer, remotes.RichManRequest, "Talk")
            if not ok then
                return
            end
            if ("NeedKillMobLeader" == response) then
                puzzleStatus = "Puzzle: need to defeat Mob Leader"
                fightTarget("Mob Leader", Vector3.new(-2881, 20, 5430))
                if not (findEnemy("Mob Leader")) then
                    unequipTools()
                    moveUntil(puzzlePosition, 1.5)
                    pcall(remotes.RichManRequest.InvokeServer, remotes.RichManRequest, "Talk")
                end
            elseif ("NoShankPuzzle2" == response) then
                puzzleStatus = "Puzzle: pressing Jungle quest plates"
                local questPlates = puzzleMap.Jungle.QuestPlates
                for index = 1, 5, 1 do
                    moveUntil((questPlates[("Plate" .. index)].Button.Position + (Vector3.new(0, 3, 0))), 1.5)
                end
                local torch = puzzleMap.Jungle:FindFirstChild("Torch")
                if torch then
                    puzzleStatus = "Puzzle: picking up Torch in Jungle"
                    local moveUntilValue5 = moveUntil
                    local sum4 = (torch.Position + (Vector3.new(0, 2, 0)))

                    -- main_63_4
                    local function pickedUpTorch()
                        local character, humanoid, rootPart = getCharacterParts()
                        if (rootPart and torch.Parent) then
                            firetouchinterest(rootPart, torch, 0)
                            firetouchinterest(rootPart, torch, 1)
                        end
                        return (nil ~= (findItem("Torch")))
                    end
                    moveUntilValue5(sum4, 5, pickedUpTorch)
                end
            end
        end

        -- main_64
        local function kenStep()
            if not (getCharacterParts()) then
                puzzleStatus = "Waiting for character to respawn"
                return
            end
            if (true ~= (farmPlayer:GetAttribute("ShanksPuzzleComplete"))) then
                farmSettings.farm = false
                solvePuzzle()
                return
            end
            if (true ~= (farmPlayer:GetAttribute("KilledSaberExpert"))) then
                farmSettings.farm = false
                fightTarget("Saber Expert", Vector3.new(-1484, 35, -90))
                return
            end
            if ((os.clock()) < nextKenCheck) then
                return
            end
            nextKenCheck = ((os.clock()) + 5)
            puzzleStatus = "Checking KenTalk status"
            local ok, response = pcall(remotes.COMMMMMM.InvokeServer, remotes.COMMMMMM, "KenTalk", "Start")
            if not ok then
                return
            end
            if ((0 == response) or (true == (farmPlayer:GetAttribute("KenUnlocked")))) then
                kenReady = true
                return
            end
            local beli = ((farmPlayer:FindFirstChild("Data")) and (farmPlayer.Data:FindFirstChild("Beli")))
            if not (((1 == response) and beli) and (750000 <= beli.Value)) then
                puzzleStatus = (string.format("Farming Beli for Ken Haki: %d / 750000", ((beli and beli.Value) or 0)))
                farmSettings.farm = true
                return
            end
            puzzleStatus = "Buying Ken Haki"
            pcall(remotes.COMMMMMM.InvokeServer, remotes.COMMMMMM, "KenTalk", "Buy")
            nextKenCheck = 0
        end
        local spawn3 = task.spawn

        -- main_65
        local function puzzleLoop()
            while running do
                if (autoPuzzle and (kenReady or (true == (farmPlayer:GetAttribute("KenUnlocked"))))) then
                    puzzleStatus = "Ken Haki unlocked"
                    if (nil ~= savedFarm) then
                        farmSettings.farm = savedFarm
                        savedFarm = nil
                        if not farmSettings.farm then
                            local items2 = {}
                            targetEnemy = nil
                            enemyGroup = items2
                            targetPosition = nil
                            if farmPlayer.Character then
                                setCollision(farmPlayer.Character, false)
                            end
                        end
                    end
                elseif (autoPuzzle and not kenReady) then
                    if (nil == savedFarm) then
                        savedFarm = farmSettings.farm
                    end
                    pcall(kenStep)
                elseif (nil ~= savedFarm) then
                    farmSettings.farm = savedFarm
                    savedFarm = nil
                    if not farmSettings.farm then
                        local items = {}
                        targetEnemy = nil
                        enemyGroup = items
                        targetPosition = nil
                        if farmPlayer.Character then
                            setCollision(farmPlayer.Character, false)
                        end
                    end
                    puzzleStatus = "None"
                end
                task.wait(0.2)
            end
        end
        spawn3(puzzleLoop)
    end
    do
        local spawn4 = task.spawn

        -- main_66
        local function kenLoop()
            local value = 0
            while running do
                if autoKen then
                    local character = getCharacterParts()
                    if (((character and (true ~= (farmPlayer:GetAttribute("KenActive")))) and not (character:FindFirstChild("KenDisabled"))) and (value <= (os.clock()))) then
                        value = ((os.clock()) + 2)

                        -- main_66_0
                        local function requestKen()
                            local contextActionService = game:GetService("ContextActionService")
                            contextActionService.CallFunction(contextActionService, "BoundActionKen", Enum.UserInputState.Begin, nil)
                        end
                        pcall(requestKen)
                    end
                end
                task.wait(0.2)
            end
        end
        spawn4(kenLoop)
    end
    do

        -- main_67
        local function clearTarget()
            local items = {}
            targetEnemy = nil
            enemyGroup = items
            targetPosition = nil
            if farmPlayer.Character then
                setCollision(farmPlayer.Character, false)
            end
        end
        tabs.Main:AddSection({"Auto Farm"})
        local main = tabs.Main
        local result = table.create(2)
        result[1] = "Status"
        result[2] = farmStatus
        local farmParagraph = main:AddParagraph(result)
        local spawn5 = task.spawn

        -- main_68
        local function updateFarmLabel()
            while (task.wait(0.3)) do

                -- main_68_0
                local function renderFarmStatus()
                    if not farmSettings.farm then
                        farmParagraph:Set("Auto Farm is OFF")
                    else
                        farmParagraph:Set(farmStatus)
                    end
                end
                pcall(renderFarmStatus)
            end
        end
        spawn5(updateFarmLabel)
        local main2 = tabs.Main
        local autoFarmLevelOptions = {Name = "Auto Farm Level", Default = false}

        -- main_69
        local function toggleFarm(enabled)
            farmSettings.farm = enabled
            if not enabled then
                clearTarget()
                farmStatus = "Auto Farm is OFF"
            end
        end
        autoFarmLevelOptions.Callback = toggleFarm
        main2:AddToggle(autoFarmLevelOptions)
    end
    tabs.Main:AddSection({"Farm Settings"})
    do
        local main3 = tabs.Main
        local distanceOptions = {Name = "Distance", Min = 3, Max = 25, Default = 10}

        -- main_70
        local function setDistance(distance)
            farmSettings.h = distance
            table.clear(heightCache)
        end
        distanceOptions.Callback = setDistance
        main3:AddSlider(distanceOptions)
    end
    do
        local main4 = tabs.Main
        local selectWeaponOptions = {Name = "Select Weapon", Options = (listTools())}

        -- main_71
        local function selectTool(name)
            farmSettings.wep = name
        end
        selectWeaponOptions.Callback = selectTool
        main4:AddDropdown(selectWeaponOptions)
    end
    do
        local main5 = tabs.Main
        local autoActiveBusoOptions = {Name = "Auto Active Buso", Default = false}

        -- main_72
        local function toggleBuso(enabled)
            autoBuso = enabled
            if enabled then
                activateBuso()
            else
                deactivateBuso()
            end
        end
        autoActiveBusoOptions.Callback = toggleBuso
        main5:AddToggle(autoActiveBusoOptions)
    end
    do
        local main6 = tabs.Main
        local autoActiveKenOptions = {Name = "Auto Active Ken", Default = false}

        -- main_73
        local function toggleKen(enabled)
            autoKen = enabled
        end
        autoActiveKenOptions.Callback = toggleKen
        main6:AddToggle(autoActiveKenOptions)
    end
    tabs.Main:AddSection({"Auto Puzzles"})
    do
        local main7 = tabs.Main
        local result2 = table.create(2)
        result2[1] = "Status"
        result2[2] = puzzleStatus
        local puzzleParagraph = main7:AddParagraph(result2)
        local spawn6 = task.spawn

        -- main_74
        local function updatePuzzleLabel()
            while (task.wait(0.3)) do

                -- main_74_0
                local function renderPuzzleStatus()
                    if not autoPuzzle then
                        puzzleParagraph:Set("None")
                    else
                        puzzleParagraph:Set(puzzleStatus)
                    end
                end
                pcall(renderPuzzleStatus)
            end
        end
        spawn6(updatePuzzleLabel)
    end
    do
        local main8 = tabs.Main
        local autoKenPuzzleOptions = {Name = "Auto Ken Puzzle", Default = false}

        -- main_75
        local function togglePuzzle(enabled)
            autoPuzzle = enabled
            if not enabled then
                puzzleStatus = "None"
            end
        end
        autoKenPuzzleOptions.Callback = togglePuzzle
        main8:AddToggle(autoKenPuzzleOptions)
    end
    do
        local statsPlayer = (game:GetService("Players")).LocalPlayer
        local statsRemotes = (game:GetService("ReplicatedStorage")):WaitForChild("Remotes")
        local statsRunning = true
        local statsSettings = {stats = false, sel = {"Melee"}}

        -- main_76
        local function distributeStats()
            local availablePoints = statsPlayer:FindFirstChild("AvailablePoints")
            local points = ((availablePoints and availablePoints.Value) or 0)
            local selected = statsSettings.sel
            if ((not statsSettings.stats or (points <= 0)) or (0 == #selected)) then
                return
            end
            local perStat = math.floor((points / #selected))
            local remainder = (points % #selected)
            for index, stat in ipairs(selected) do
                local amount = (perStat + (((index <= remainder) and 1) or 0))
                if (0 < amount) then
                    statsRemotes.RequestAddStat:FireServer(stat, amount)
                end
            end
        end
        local spawn7 = task.spawn

        -- main_77
        local function statsLoop()
            while statsRunning do
                pcall(distributeStats)
                task.wait(1)
            end
        end
        spawn7(statsLoop)
        tabs.Main:AddSection({"Stats"})
        local main9 = tabs.Main
        local selectStatsOptions = {
            Name = "Select Stats",
            Options = {"Melee", "Defense", "Sword", "Gun", "Blox Fruit"},
            Default = {"Melee"},
            MultiSelect = true,
        }

        -- main_78
        local function selectStats(selection)
            local selected = {}
            for index, item in pairs(selection) do
                if item then
                    table.insert(selected, index)
                end
            end
            statsSettings.sel = selected
        end
        selectStatsOptions.Callback = selectStats
        main9:AddDropdown(selectStatsOptions)
        local main10 = tabs.Main
        local autoStatsOptions = {Name = "Auto Stats", Default = false}

        -- main_79
        local function toggleStats(enabled)
            statsSettings.stats = enabled
        end
        autoStatsOptions.Callback = toggleStats
        main10:AddToggle(autoStatsOptions)
    end
    tabs.Main:AddSection({"Chests/Fruits"})
    do
        local chestParagraph = tabs.Main:AddParagraph({"Chests Spawned", "0"})
        local spawn8 = task.spawn

        -- main_80
        local function updateChestCount()
            while (task.wait(0.5)) do

                -- main_80_0
                local function showChestCount()
                    local paragraph = chestParagraph
                    paragraph.Set(paragraph, tostring(#(workspace.Chests:GetChildren())))
                end
                pcall(showChestCount)
            end
        end
        spawn8(updateChestCount)
    end
    do
        local autoChests = false

        -- main_81
        local function collectChest(chest)
            local localPlayer = game.Players.LocalPlayer
            local humanoidRootPart = (localPlayer.Character or localPlayer.CharacterAdded:Wait()):WaitForChild("HumanoidRootPart")
            local choice = ((chest:IsA("BasePart") and chest) or chest:FindFirstChildWhichIsA("BasePart", true))
            if choice then
                firetouchinterest(humanoidRootPart, choice, 0)
                task.wait()
                firetouchinterest(humanoidRootPart, choice, 1)
            end
        end
        local spawn9 = task.spawn

        -- main_82
        local function chestLoop()
            while (task.wait(0.5)) do
                if autoChests then
                    local chests = workspace.Chests
                    for _, item in ipairs(chests:GetChildren()) do
                        if autoChests then
                            pcall(collectChest, item)
                        end
                    end
                end
            end
        end
        spawn9(chestLoop)
        local main11 = tabs.Main
        local autoCollectChestsOptions = {Name = "Auto Collect Chests", Default = false}

        -- main_83
        local function toggleChests(enabled)
            autoChests = enabled
        end
        autoCollectChestsOptions.Callback = toggleChests
        main11:AddToggle(autoCollectChestsOptions)
    end
    do
        local autoFruits = false
        local spawn10 = task.spawn

        -- main_84
        local function fruitLoop()
            while (task.wait()) do
                if autoFruits then

                    -- main_84_0
                    local function scanFruits()
                        local character = game.Players.LocalPlayer.Character
                        local rootPart = (character and character:FindFirstChild("HumanoidRootPart"))
                        if not rootPart then
                            return
                        end
                        for _, item in ipairs(workspace:GetChildren()) do
                            if (item:IsA("Tool")) then
                                for _, item2 in ipairs(item:GetDescendants()) do
                                    if (item2:IsA("TouchTransmitter") and item2.Parent:IsA("BasePart")) then
                                        firetouchinterest(rootPart, item2.Parent, 0)
                                        firetouchinterest(rootPart, item2.Parent, 1)
                                    end
                                end
                            end
                        end
                    end
                    pcall(scanFruits)
                end
            end
        end
        spawn10(fruitLoop)
        local main12 = tabs.Main
        local autoCollectFruitsOptions = {Name = "Auto Collect Fruits", Default = false}

        -- main_85
        local function toggleFruits(enabled)
            autoFruits = enabled
        end
        autoCollectFruitsOptions.Callback = toggleFruits
        main12:AddToggle(autoCollectFruitsOptions)
    end
    local shopRemotes = (game:GetService("ReplicatedStorage")):WaitForChild("Remotes")
    local styleRequest = shopRemotes:WaitForChild("FightStyleRequest")
    local gunRequest = shopRemotes:WaitForChild("GunDealerRequest")
    local abilityRequest = shopRemotes:WaitForChild("AbilityTeacherRequest")
    local swordRequest = shopRemotes:WaitForChild("SwordDealerRequest")
    local commmmmm = shopRemotes:WaitForChild("COMMMMMM")

    -- main_86
    local function buyStyle(name)
        styleRequest:InvokeServer("Buy", name)
    end

    -- main_87
    local function buyGun(name)
        gunRequest:InvokeServer("Buy", name)
    end

    -- main_88
    local function buyAbility(name)
        abilityRequest:InvokeServer("Buy", name)
    end

    -- main_89
    local function buySword(name)
        swordRequest:InvokeServer("Buy", name)
    end
    tabs.Shop:AddSection({"Fighting Styles"})
    do
        local shop = tabs.Shop
        local buyWaterKungFuOptions = {Name = "Buy Water Kung Fu"}

        -- main_90
        local function buyWaterKungFu()
            buyStyle("Water Kung Fu")
        end
        buyWaterKungFuOptions.Callback = buyWaterKungFu
        shop:AddButton(buyWaterKungFuOptions)
    end
    do
        local shop2 = tabs.Shop
        local buyBlackLegOptions = {Name = "Buy Black Leg"}

        -- main_91
        local function buyBlackLeg()
            buyStyle("Black Leg")
        end
        buyBlackLegOptions.Callback = buyBlackLeg
        shop2:AddButton(buyBlackLegOptions)
    end
    do
        local shop3 = tabs.Shop
        local buyElectricOptions = {Name = "Buy Electric"}

        -- main_92
        local function buyElectric()
            buyStyle("Electric")
        end
        buyElectricOptions.Callback = buyElectric
        shop3:AddButton(buyElectricOptions)
    end
    tabs.Shop:AddSection({"Weapons"})
    do
        local shop4 = tabs.Shop
        local buySlingshotOptions = {Name = "Buy Slingshot"}

        -- main_93
        local function buySlingshot()
            buyGun("Slingshot")
        end
        buySlingshotOptions.Callback = buySlingshot
        shop4:AddButton(buySlingshotOptions)
    end
    do
        local shop5 = tabs.Shop
        local buyMusketOptions = {Name = "Buy Musket"}

        -- main_94
        local function buyMusket()
            buyGun("Musket")
        end
        buyMusketOptions.Callback = buyMusket
        shop5:AddButton(buyMusketOptions)
    end
    do
        local shop6 = tabs.Shop
        local buyFlintlockOptions = {Name = "Buy Flintlock"}

        -- main_95
        local function buyFlintlock()
            buyGun("Flintlock")
        end
        buyFlintlockOptions.Callback = buyFlintlock
        shop6:AddButton(buyFlintlockOptions)
    end
    do
        local shop7 = tabs.Shop
        local buyRefinedSlingshotOptions = {Name = "Buy Refined Slingshot"}

        -- main_96
        local function buyRefinedSlingshot()
            buyGun("Refined Slingshot")
        end
        buyRefinedSlingshotOptions.Callback = buyRefinedSlingshot
        shop7:AddButton(buyRefinedSlingshotOptions)
    end
    do
        local shop8 = tabs.Shop
        local buyRefinedFlintlockOptions = {Name = "Buy Refined Flintlock"}

        -- main_97
        local function buyRefinedFlintlock()
            buyGun("Refined Flintlock")
        end
        buyRefinedFlintlockOptions.Callback = buyRefinedFlintlock
        shop8:AddButton(buyRefinedFlintlockOptions)
    end
    do
        local shop9 = tabs.Shop
        local buyCannonOptions = {Name = "Buy Cannon"}

        -- main_98
        local function buyCannon()
            buyGun("Cannon")
        end
        buyCannonOptions.Callback = buyCannon
        shop9:AddButton(buyCannonOptions)
    end
    tabs.Shop:AddSection({"Swords"})
    do
        local shop10 = tabs.Shop
        local buyKatanaOptions = {Name = "Buy Katana"}

        -- main_99
        local function buyKatana()
            buySword("Katana")
        end
        buyKatanaOptions.Callback = buyKatana
        shop10:AddButton(buyKatanaOptions)
    end
    do
        local shop11 = tabs.Shop
        local buyCutlassOptions = {Name = "Buy Cutlass"}

        -- main_100
        local function buyCutlass()
            buySword("Cutlass")
        end
        buyCutlassOptions.Callback = buyCutlass
        shop11:AddButton(buyCutlassOptions)
    end
    do
        local shop12 = tabs.Shop
        local buyDualKatanaOptions = {Name = "Buy Dual Katana"}

        -- main_101
        local function buyDualKatana()
            buySword("Dual Katana")
        end
        buyDualKatanaOptions.Callback = buyDualKatana
        shop12:AddButton(buyDualKatanaOptions)
    end
    do
        local shop13 = tabs.Shop
        local buyIronMaceOptions = {Name = "Buy Iron Mace"}

        -- main_102
        local function buyIronMace()
            buySword("Iron Mace")
        end
        buyIronMaceOptions.Callback = buyIronMace
        shop13:AddButton(buyIronMaceOptions)
    end
    do
        local shop14 = tabs.Shop
        local buyDualHeadedBladeOptions = {Name = "Buy Dual-Headed Blade"}

        -- main_103
        local function buyDualHeadedBlade()
            buySword("Dual-Headed Blade")
        end
        buyDualHeadedBladeOptions.Callback = buyDualHeadedBlade
        shop14:AddButton(buyDualHeadedBladeOptions)
    end
    do
        local shop15 = tabs.Shop
        local buyBisentoOptions = {Name = "Buy Bisento"}

        -- main_104
        local function buyBisento()
            buySword("Bisento")
        end
        buyBisentoOptions.Callback = buyBisento
        shop15:AddButton(buyBisentoOptions)
    end
    do
        local shop16 = tabs.Shop
        local buyTripleKatanaOptions = {Name = "Buy Triple Katana"}

        -- main_105
        local function buyTripleKatana()
            buySword("Triple Katana")
        end
        buyTripleKatanaOptions.Callback = buyTripleKatana
        shop16:AddButton(buyTripleKatanaOptions)
    end
    do
        local shop17 = tabs.Shop
        local buyPipeOptions = {Name = "Buy Pipe"}

        -- main_106
        local function buyPipe()
            buySword("Pipe")
        end
        buyPipeOptions.Callback = buyPipe
        shop17:AddButton(buyPipeOptions)
    end
    tabs.Shop:AddSection({"Abilities"})
    do
        local shop18 = tabs.Shop
        local buyGeppoOptions = {Name = "Buy Geppo"}

        -- main_107
        local function buyGeppo()
            buyAbility("Geppo")
        end
        buyGeppoOptions.Callback = buyGeppo
        shop18:AddButton(buyGeppoOptions)
    end
    do
        local shop19 = tabs.Shop
        local buySoruOptions = {Name = "Buy Soru"}

        -- main_108
        local function buyFlashStep()
            buyAbility("FlashStep")
        end
        buySoruOptions.Callback = buyFlashStep
        shop19:AddButton(buySoruOptions)
    end
    tabs.Shop:AddSection({"Haki"})
    do
        local shop20 = tabs.Shop
        local buyBusoHakiOptions = {Name = "Buy Buso Haki"}

        -- main_109
        local function buyBuso()
            buyAbility("Buso")
        end
        buyBusoHakiOptions.Callback = buyBuso
        shop20:AddButton(buyBusoHakiOptions)
    end
end

initialize(MobileUI)
