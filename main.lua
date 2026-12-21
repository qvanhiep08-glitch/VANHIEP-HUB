-- VANHIEP HUB 1.0 | Roblox Studio > Command Bar | Chạy khi đang ở chế độ sửa.
-- Đọc mã trước khi cài. Không cần key, HTTP hoặc plugin.
do
local service=game:GetService("ServerScriptService")
local starter=game:GetService("StarterPlayer").StarterPlayerScripts
assert(not game:GetService("RunService"):IsRunning(),"Dừng Play trước khi cài.")
assert(not service:FindFirstChild("VanHiepServer") and not starter:FindFirstChild("VanHiepClient"),"Đã có script trùng tên. Hãy kiểm tra bản cũ.")
local a,b=Instance.new("Script"),Instance.new("LocalScript")
a.Name,b.Name="VanHiepServer","VanHiepClient"
a.Source=[==[
-- VANHIEP HUB • Server
local ADMINS = { -- [123456789] = true,
}
local studio = game:GetService("RunService"):IsStudio()
local DEMO = studio -- tạo các điểm thử nếu chưa có bản đồ
local SAVE = not studio -- chỉ bật trong Studio trên bản test riêng có API
local Players = game:GetService("Players")
local store
if SAVE then
    store = game:GetService("DataStoreService"):GetDataStore("VanHiepPrefs1")
end
local function admin(p)
    return ADMINS[p.UserId] == true or (game.CreatorType == Enum.CreatorType.User and p.UserId == game.CreatorId)
end
local function folder(name)
    local f = workspace:FindFirstChild(name) or Instance.new("Folder")
    f.Name = name
    f.Parent = workspace
    return f
end
local islands, bosses = folder("VHIslands"), folder("VHBosses")
local function marker(parent,name,pos,color)
    local a = Instance.new("Part")
    a.Name, a.Anchored, a.CanCollide = name,true,false
    a.Size, a.Position, a.Color = Vector3.new(3,6,3),pos,color
    a.Material = Enum.Material.Neon
    a.Parent = parent
    return a
end
if DEMO and #islands:GetChildren()==0 then
    local spawnPart = workspace:FindFirstChildWhichIsA("SpawnLocation",true)
    local base = spawnPart and spawnPart.Position or Vector3.new()
    marker(islands,"Bến Ngọc",base+Vector3.new(32,3,0),Color3.fromRGB(65,235,204))
    marker(islands,"Đồi Tím",base+Vector3.new(-32,3,0),Color3.fromRGB(168,103,255))
    if #bosses:GetChildren()==0 then
        marker(bosses,"Bia tập",base+Vector3.new(0,3,-38),Color3.fromRGB(255,95,120)):SetAttribute("HP",100)
    end
end
local function point(a)
    if a:IsA("BasePart") or a:IsA("Model") then return a:GetPivot().Position end
end
local sessions = {}
local function join(p)
    if sessions[p] then return end
    local s = {last=-1,theme=1,rgb=false,done={},saveAt=-20}
    sessions[p]=s
    if DEMO and not p:FindFirstChild("VHFruits") then
        local f=Instance.new("Folder")
        f.Name="VHFruits"
        for _,name in ipairs({"Sương","Lửa","Gió"}) do
            local v=Instance.new("IntValue")
            v.Name,v.Value,v.Parent=name,1,f
        end
        f.Parent=p
    end
    if store then
        s.loading=true
        local ok,data=pcall(function() return store:GetAsync("p"..p.UserId) end)
        if ok and type(data)=="table" then
            if data.theme==2 or data.theme==3 then s.theme=data.theme end
            s.rgb=data.rgb==true
        end
        s.loading=false
        s.readError=not ok
    end
end
Players.PlayerAdded:Connect(join)
for _,p in ipairs(Players:GetPlayers()) do task.spawn(join,p) end
Players.PlayerRemoving:Connect(function(p) sessions[p]=nil end)
local remote=Instance.new("RemoteFunction")
remote.Name="VanHiepHubV1"
remote.OnServerInvoke=function(p,op,arg,rgb)
    local s=sessions[p]
    local now=os.clock()
    if not s or s.loading then return nil,"Đang tải hồ sơ" end
    if now-s.last<0.12 then return nil,"Hãy thử lại sau giây lát" end
    s.last=now
    local char=p.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local function distance(a)
        local pos=point(a)
        return pos and root and (pos-root.Position).Magnitude or math.huge
    end
    local msg
    local key=type(arg)=="string" and #arg<=256 and arg or ""
    local bag=p:FindFirstChild("VHFruits")
    local function owned(v)
        return v and v:IsA("IntValue") and v.Value>0
    end
    if op=="quest" then
        local a=islands:FindFirstChild(key)
        if a and point(a) and not s.done[key] then s.quest=key end
    elseif op=="cancel" then s.quest=nil
    elseif op=="fruit" then
        if key=="" or (bag and owned(bag:FindFirstChild(key))) then
            p:SetAttribute("VHSelectedFruit",key)
        end
    elseif op=="heal" or op=="reset" then
        if not admin(p) then return nil,"Bạn chưa có quyền quản trị" end
        local target=type(arg)=="number" and Players:GetPlayerByUserId(arg)
        if not target then return nil,"Người chơi đã rời phòng" end
        local h=target.Character and target.Character:FindFirstChildOfClass("Humanoid")
        if op=="heal" and h and h.Health>0 then
            h.Health=h.MaxHealth
            msg="Đã hồi máu cho "..target.Name
        elseif op=="reset" then
            local t=sessions[target]
            if t then t.quest=nil t.done={} msg="Đã đặt lại nhiệm vụ của "..target.Name end
        else msg="Nhân vật chưa sẵn sàng" end
    elseif op=="save" and (arg==1 or arg==2 or arg==3) and type(rgb)=="boolean" then
        s.theme,s.rgb=arg,rgb
        if not store then msg="Đã lưu trong phiên này"
        elseif now-s.saveAt<10 then msg="Chờ 10 giây giữa hai lần lưu"
        else
            s.saveAt=now
            local ok=pcall(function() store:SetAsync("p"..p.UserId,{theme=arg,rgb=rgb}) end)
            msg=ok and "Đã lưu giao diện" or "Lưu thất bại, hãy thử lại"
        end
    end
    if s.quest then
        local a=islands:FindFirstChild(s.quest)
        if not a then s.quest=nil
        elseif hum and hum.Health>0 and distance(a)<=12 then
            s.done[s.quest]=true
            msg="Hoàn thành • "..s.quest
            s.quest=nil
        end
    end
    local d={islands={},bosses={},fruits={},players={},admin=admin(p),theme=s.theme,rgb=s.rgb,
        quest=s.quest,selected=p:GetAttribute("VHSelectedFruit"),persistent=SAVE,readError=s.readError}
    for _,a in ipairs(islands:GetChildren()) do
        if point(a) then table.insert(d.islands,{name=a.Name,pos=point(a),done=s.done[a.Name]}) end
    end
    for _,a in ipairs(bosses:GetChildren()) do
        local h=a:FindFirstChildOfClass("Humanoid")
        local hp=h and h.Health or a:GetAttribute("HP")
        if point(a) and type(hp)=="number" then table.insert(d.bosses,{name=a.Name,pos=point(a),hp=math.ceil(hp)}) end
    end
    if bag then
        for _,v in ipairs(bag:GetChildren()) do
            if owned(v) then table.insert(d.fruits,{name=v.Name,count=v.Value}) end
        end
    end
    if d.admin then
        for _,v in ipairs(Players:GetPlayers()) do table.insert(d.players,{name=v.Name,id=v.UserId}) end
    end
    return d,msg
end
remote.Parent=game:GetService("ReplicatedStorage")
]==]
b.Source=[==[
-- VANHIEP HUB • LocalScript
local p=game:GetService("Players").LocalPlayer
local input=game:GetService("UserInputService")
local run=game:GetService("RunService")
local tween=game:GetService("TweenService")
local remote=game:GetService("ReplicatedStorage"):WaitForChild("VanHiepHubV1",15)
if not remote then warn("VANHIEP HUB: kiểm tra Script máy chủ") return end
local C=Color3.fromRGB
local U=UDim2.fromOffset
local white,muted,bg,card=C(246,245,255),C(185,185,210),C(17,16,30),C(39,37,60)
local palette={C(165,125,255),C(63,226,198),C(255,149,109)}
local function new(class,parent,props,r)
    local o=Instance.new(class)
    for k,v in pairs(props) do o[k]=v end
    if r then
        local c=Instance.new("UICorner")
        c.CornerRadius=UDim.new(0,r)
        c.Parent=o
    end
    o.Parent=parent
    return o
end
local gui=new("ScreenGui",p.PlayerGui,{Name="VanHiepHub",ResetOnSpawn=false,DisplayOrder=10})
local function label(parent,txt,x,y,w,h,size,button)
    return new(button and "TextButton" or "TextLabel",parent,{
        Text=txt,Position=U(x,y),Size=U(w,h),TextSize=size,Font=Enum.Font.GothamMedium,
        BackgroundColor3=card,BackgroundTransparency=button and 0 or 1,TextColor3=white,
        TextWrapped=true,BorderSizePixel=0},9)
end
local win=new("Frame",gui,{Size=U(580,382),BackgroundColor3=bg,BorderSizePixel=0},18)
local scale=new("UIScale",win,{Scale=1})
local outline=new("UIStroke",win,{Thickness=1.5,Transparency=0.28})
local title=label(win,"VANHIEP   /   HUB",18,7,220,46,21)
title.TextXAlignment=Enum.TextXAlignment.Left
title.Font=Enum.Font.GothamBold
title.Active=true
local status=label(win,"Đang kết nối…",236,8,280,44,13)
local hide=label(win,"−",525,11,40,36,23,true)
local open=label(gui,"VH",12,80,50,50,17,true)
open.Visible=false
local function toggle()
    win.Visible=not win.Visible
    open.Visible=not win.Visible
end
hide.Activated:Connect(toggle)
open.Activated:Connect(toggle)
input.InputBegan:Connect(function(i,used)
    if not used and i.KeyCode==Enum.KeyCode.RightShift then toggle() end
end)
local function place(x,y)
    local v=gui.AbsoluteSize
    local z=math.min(1.15,(v.X-12)/580,(v.Y-12)/382)
    z=math.max(0.1,z)
    scale.Scale=z
    local dx,dy=math.max(0,v.X-580*z),math.max(0,v.Y-382*z)
    win.Position=U(math.clamp(x or dx/2,0,dx),math.clamp(y or dy/2,0,dy))
end
place()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() place() end)
local drag,start,origin
title.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
        drag,start,origin=i,i.Position,win.AbsolutePosition
    end
end)
input.InputChanged:Connect(function(i)
    if drag and (i==drag or (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then
        local d=i.Position-start
        place(origin.X+d.X,origin.Y+d.Y)
    end
end)
input.InputEnded:Connect(function(i) if i==drag then drag=nil end end)
local page=new("ScrollingFrame",win,{Position=U(156,61),Size=U(410,306),CanvasSize=U(0,0),
    ScrollBarThickness=4,BackgroundTransparency=1,BorderSizePixel=0})
local tabs={"Home","Main","Stats","Island","Fruit","Boss","Settings","Admin"}
local nav,rows,actions={},{},{}
local tab,theme,rgb=1,1,false
local data,busy,untilTime=nil,false,0
local function notice(t)
    status.Text=t
    untilTime=os.clock()+3
end
local render
local function request(op,arg,flag)
    if busy then
        if op~="sync" then notice("Đang đồng bộ, hãy nhấn lại") end
        return
    end
    busy=true
    local ok,d,msg=pcall(function() return remote:InvokeServer(op,arg,flag) end)
    busy=false
    if not ok then notice("Mất kết nối máy chủ") return end
    if msg then notice(msg) end
    if not d then return end
    if not data then theme,rgb=d.theme,d.rgb end
    data=d
    render()
end
local function distance(pos)
    local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    return root and math.floor((root.Position-pos).Magnitude).." studs" or "—"
end
local function hp(h)
    return h and math.ceil(h.Health).." / "..math.ceil(h.MaxHealth) or "—"
end
local count=0
local function row(text,fn)
    count=count+1
    local i=count
    if not rows[i] then
        local b=label(page,"",0,(i-1)*56,400,50,15,true)
        b.TextXAlignment=Enum.TextXAlignment.Left
        new("UIPadding",b,{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,10)})
        b.Activated:Connect(function() if actions[i] then actions[i]() end end)
        rows[i]=b
    end
    local b=rows[i]
    b.Visible=true
    b.Text=text
    b.AutoButtonColor=fn~=nil
    b.BackgroundColor3=fn and card or C(27,26,44)
    b.TextColor3=fn and white or muted
    actions[i]=fn
end
render=function()
    count=0
    local d=data
    local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
    if not d then row("Đang tải dữ liệu…")
    elseif tab==1 then
        row(p.DisplayName.."   /   @"..p.Name)
        row("User ID    "..p.UserId.."     •     "..(d.admin and "Quản trị" or "Người chơi"))
        row("Máu    "..hp(h))
        row("Nhiệm vụ    "..(d.quest or "Chưa nhận"))
        row("Kéo tiêu đề để di chuyển. Bấm − hoặc Shift phải để ẩn.")
    elseif tab==2 then
        row("Đến cách mốc tối đa 12 studs và chờ 1 giây.")
        if d.quest then row("Hủy nhiệm vụ   /   "..d.quest,function() request("cancel") end) end
        for _,a in ipairs(d.islands) do
            local name=a.name
            if a.done then row("Đã xong   •   "..name)
            elseif name==d.quest then row(name.."    /    "..distance(a.pos))
            else row("Nhận nhiệm vụ   →   "..name,function() request("quest",name) end) end
        end
        if #d.islands==0 then row("Chưa có mốc trong VHIslands.") end
    elseif tab==3 then
        row("Máu    "..hp(h))
        row("Tốc độ đi    "..tostring(h and h.WalkSpeed or "—"))
        local n=0
        for _,a in ipairs(d.islands) do if a.done then n=n+1 end end
        row("Đảo đã đến    "..n.." / "..#d.islands)
        local stats=p:FindFirstChild("leaderstats")
        if stats then
            for _,v in ipairs(stats:GetChildren()) do
                if v:IsA("ValueBase") then row(v.Name.."    "..tostring(v.Value)) end
            end
        end
    elseif tab==4 then
        row("Các đảo   /   Khoảng cách và tọa độ X, Y, Z")
        for _,a in ipairs(d.islands) do
            local v=a.pos
            row(string.format("%s   •   %s\n%.0f, %.0f, %.0f",a.name,distance(v),v.X,v.Y,v.Z))
        end
        if #d.islands==0 then row("Chưa có đảo.") end
    elseif tab==5 then
        row("Chọn một trái hoặc nhấn lại để bỏ chọn.")
        for _,a in ipairs(d.fruits) do
            local name=a.name
            local active=d.selected==name
            row((active and "Đang chọn   •   " or "")..name.."    × "..a.count,
                function() request("fruit",active and "" or name) end)
        end
        if #d.fruits==0 then row("Kho trái đang trống.") end
    elseif tab==6 then
        row("Boss   /   Cập nhật mỗi giây")
        for _,a in ipairs(d.bosses) do
            row(a.name.."    •    "..(a.hp>0 and a.hp.." HP" or "Đã hạ").."    /    "..distance(a.pos))
        end
        if #d.bosses==0 then row("Chưa có boss trên bản đồ.") end
    elseif tab==7 then
        row("Màu    /    "..({"Tím","Ngọc","Cam"})[theme].."    →",function()
            theme=theme%3+1 rgb=false render()
        end)
        row("Viền RGB    /    "..(rgb and "Bật" or "Tắt"),function() rgb=not rgb render() end)
        row("Lưu giao diện",function() request("save",theme,rgb) end)
        row(d.persistent and "Lưu theo tài khoản. Chờ 10 giây giữa hai lần lưu." or "Chế độ thử • Chỉ lưu trong phiên hiện tại.")
        if d.readError then row("Chưa đọc được cấu hình đã lưu.") end
    elseif not d.admin then row("Chỉ chủ game hoặc UserId được cấp quyền mới dùng được.")
    else
        row("Quản trị   /   Máy chủ hiện tại")
        for _,v in ipairs(d.players) do
            local id=v.id
            row("Hồi đầy máu   •   @"..v.name,function() request("heal",id) end)
            row("Đặt lại nhiệm vụ   •   @"..v.name,function() request("reset",id) end)
        end
    end
    for i=count+1,#rows do rows[i].Visible=false actions[i]=nil end
    page.CanvasSize=U(0,count*56)
    if os.clock()>untilTime then status.Text=d and "V1   •   NO KEY" or "Đang tải…" end
end
for i,name in ipairs(tabs) do
    local b=label(win,name,14,61+(i-1)*39,128,33,15,true)
    nav[i]=b
    b.Activated:Connect(function()
        nav[tab].BackgroundColor3=card
        nav[tab].TextColor3=white
        tab=i
        page.CanvasPosition=Vector2.new()
        page.Position=U(168,61)
        tween:Create(page,TweenInfo.new(0.18),{Position=U(156,61)}):Play()
        render()
    end)
end
run.RenderStepped:Connect(function()
    local c=rgb and Color3.fromHSV((os.clock()/9)%1,0.55,1) or palette[theme]
    outline.Color=c
    title.TextColor3=c
    open.TextColor3=c
    nav[tab].BackgroundColor3=c
    nav[tab].TextColor3=bg
    page.ScrollBarImageColor3=c
end)
render()
while gui.Parent do
    request("sync")
    task.wait(1)
end
]==]
a.Parent=service
b.Parent=starter
print("Đã cài VANHIEP HUB. Bấm Play để thử.")
end
