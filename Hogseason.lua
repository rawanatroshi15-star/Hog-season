-- HogESP v2.2 | أسهم مرسومة + تقدير القيمة + سجل حصاد | قراءة فقط، لا ريموت ولا hooks
local env=(getgenv and getgenv()) or _G
if env.__HogESPKill then pcall(env.__HogESPKill) end
local Players,RS,UIS,CS,RepS,WS=game:GetService("Players"),game:GetService("RunService"),game:GetService("UserInputService"),game:GetService("CollectionService"),game:GetService("ReplicatedStorage"),game:GetService("Workspace")
local LP=Players.LocalPlayer
local alive,conns=true,{}
local function C(c) conns[#conns+1]=c return c end
local okH,hui=pcall(function() return gethui and gethui() end)
local HOST=(okH and hui) or LP:WaitForChild("PlayerGui")
for _,nm in ipairs({"HOGESP_UI","HOGESP_TOG","HOGESP_ARR","HOGESP_W"}) do
  for _,h in ipairs({HOST,LP:FindFirstChild("PlayerGui")}) do
    local o=h and h:FindFirstChild(nm) if o then pcall(function() o:Destroy() end) end
  end
end
local function root(name,order,ign)
  local g=Instance.new("ScreenGui") g.Name=name g.ResetOnSpawn=false g.DisplayOrder=order g.IgnoreGuiInset=ign or false
  pcall(function() if syn and syn.protect_gui then syn.protect_gui(g) end end)
  g.Parent=HOST return g
end
local folder=Instance.new("Folder") folder.Name="HOGESP_W" folder.Parent=HOST

local RANGES={500,1000,2000,4000,8000,1e9}
local RN={"500","1000","2000","4000","8000","∞"}
local MAX_LABELS,MAX_HL,ARROW_N=40,20,4
local cfg={esp=true,rare=false,arrows=1,hl=true,range=4,thr=6}
local STD={Body=1,Fur=1,Tusks=1,RootPart=1,HumanoidRootPart=1}
local S_WORDS={"albino","melanistic","piebald","leucistic","diamond","legendary","mythic","ghost","great one","greatone","ultra","boss"}
local A_WORDS={"gold","silver","elite","trophy","rare","crystal","shiny","epic"}
local FB={"hog","boar","pig","swine","warthog"}
local TC={[0]=Color3.fromRGB(70,220,130),Color3.fromRGB(90,170,255),Color3.fromRGB(255,170,50),Color3.fromRGB(255,215,0)}
local FONT=Enum.Font.SourceSansBold
local ents,list,attrSet,uiLog,uiSeen={}, {}, {}, {}, {}
local gone,harv={}, {}
local ST={n=0,min=0,med=0,max=0,vmax=0,vmed=0,tmax=0,tmed=0}
local lastErr,fbSet,lastFB=nil,{},-100
local hv,confL,snapFn=false,nil,nil
local function dg(s) s=tostring(s or "") return s:match("(%d+)%s*$") or s end
local function vis(o)
  local x=o
  while x and x~=game do
    if x:IsA("GuiObject") and not x.Visible then return false end
    if x:IsA("ScreenGui") and not x.Enabled then return false end
    x=x.Parent
  end
  return true
end

-- ===== تحليل الخنازير =====
local function analyse(e)
  local m=e.m
  local parts,txt,ex={}, {m.Name}, {}
  for k,v in pairs(m:GetAttributes()) do txt[#txt+1]=k.."="..tostring(v) attrSet["A:"..k]=true end
  for _,t in ipairs(CS:GetTags(m)) do txt[#txt+1]=t attrSet["T:"..t]=true end
  for _,d in ipairs(m:GetDescendants()) do
    if d:IsA("MeshPart") and STD[d.Name] and d.Name~="RootPart" then
      local sa=d:FindFirstChildOfClass("SurfaceAppearance")
      parts[#parts+1]=d.Name..":"..dg(d.MeshId)..(sa and ("/"..dg(sa.ColorMap)) or "")
    end
    txt[#txt+1]=d.Name
    if d:IsA("ValueBase") then txt[#txt+1]=tostring(d.Value) attrSet["V:"..d.Name]=true end
    for k,v in pairs(d:GetAttributes()) do txt[#txt+1]=k.."="..tostring(v) attrSet["A:"..k]=true end
  end
  for _,c in ipairs(m:GetChildren()) do
    if (c:IsA("BasePart") or c:IsA("Accessory") or c:IsA("Model") or c:IsA("Tool")) and not STD[c.Name] then ex[#ex+1]=c.Name end
  end
  table.sort(parts) table.sort(ex)
  e.sig=table.concat(parts,"|") e.extras=ex e.tusks=m:FindFirstChild("Tusks")~=nil
  local b,tk=m:FindFirstChild("Body"),m:FindFirstChild("Tusks")
  e.vol=(b and b:IsA("BasePart")) and b.Size.X*b.Size.Y*b.Size.Z or 0
  e.tuskV=(tk and tk:IsA("BasePart")) and tk.Size.X*tk.Size.Y*tk.Size.Z*1000 or 0
  local ok,s=pcall(function() return m:GetExtentsSize().Magnitude end)
  e.size=ok and s or 0
  local low=table.concat(txt," "):lower()
  for _,w in ipairs(S_WORDS) do if low:find(w,1,true) then e.sw=w break end end
  if not e.sw then for _,w in ipairs(A_WORDS) do if low:find(w,1,true) then e.aw=w break end end end
end
local function rescore()
  local n=#list ST.n=n
  if n==0 then return end
  local cnt,sz,vs,ts={}, {}, {}, {}
  for _,e in ipairs(list) do
    cnt[e.sig]=(cnt[e.sig] or 0)+1 sz[#sz+1]=e.size vs[#vs+1]=e.vol
    if e.tuskV>0 then ts[#ts+1]=e.tuskV end
  end
  table.sort(sz) table.sort(vs) table.sort(ts)
  ST.min,ST.max,ST.med=sz[1],sz[n],sz[math.ceil(n/2)]
  ST.vmax,ST.vmed=vs[n],vs[math.ceil(n/2)]
  ST.tmax,ST.tmed=ts[#ts] or 0,ts[math.ceil(math.max(#ts,1)/2)] or 0
  for _,e in ipairs(list) do
    local s,w=0,{}
    if e.sw then s=s+6 w[#w+1]="كلمة نادرة: "..e.sw elseif e.aw then s=s+3 w[#w+1]="كلمة مميّزة: "..e.aw end
    if #e.extras>0 then s=s+3 w[#w+1]="إكسسوار: "..table.concat(e.extras,",") end
    if n>=8 and ST.vmax>ST.vmed*1.3 and e.vol>=ST.vmax*0.9 then s=s+3 w[#w+1]="جسم كبير" end
    if e.tuskV>0 then
      if ST.tmax>ST.tmed*1.2 and e.tuskV>=ST.tmax*0.9 then s=s+3 w[#w+1]="أنياب كبيرة"
      else s=s+1 w[#w+1]="أنياب" end
    end
    local c=cnt[e.sig]
    if n>=8 and c<=2 then s=s+1 w[#w+1]="شكل نادر "..c.."/"..n end
    e.score,e.why,e.shapeN=s,w,c
    e.rare=s>=cfg.thr
    e.tier=(e.rare and 3) or (s>=cfg.thr-2 and 2) or (s>=2 and 1) or 0
  end
end

-- ===== جمع الكيانات =====
local function killEnt(e)
  if e.gui then pcall(function() e.gui:Destroy() end) end
  if e.hl then pcall(function() e.hl:Destroy() end) end
  ents[e.m]=nil
end
local function collect()
  local found={}
  local hf=WS:FindFirstChild("Hogs")
  if hf then for _,m in ipairs(hf:GetChildren()) do if m:IsA("Model") then found[m]=true end end end
  if next(found)==nil then
    if os.clock()-lastFB>20 then
      lastFB=os.clock() fbSet={}
      for _,m in ipairs(WS:GetChildren()) do
        if m:IsA("Model") then
          local n=m.Name:lower()
          for _,w in ipairs(FB) do if n:match("^"..w.."[%d_%s%-]*$") then fbSet[m]=true break end end
        end
      end
    end
    for m in pairs(fbSet) do if m.Parent then found[m]=true end end
  end
  for m in pairs(found) do
    if not ents[m] then
      local p=m.PrimaryPart or m:FindFirstChild("Body") or m:FindFirstChild("RootPart") or m:FindFirstChildWhichIsA("BasePart",true)
      if p then
        local e={m=m,p=p,name=m.Name,dist=0,tier=0,score=0,why={},extras={},vol=0,tuskV=0}
        analyse(e) ents[m]=e
      end
    end
  end
  for m,e in pairs(ents) do
    if not found[m] or not m.Parent or not e.p.Parent then
      if e.dist<300 then
        gone[#gone+1]={t=os.clock(),name=e.name,dist=e.dist,vol=e.vol,tuskV=e.tuskV,size=e.size,sig=e.sig}
        if #gone>20 then table.remove(gone,1) end
      end
      killEnt(e)
    end
  end
  list={} for _,e in pairs(ents) do list[#list+1]=e end
end

-- ===== عرض (BillboardGui + Highlight) =====
local function mkGui(e)
  local b=Instance.new("BillboardGui")
  b.Name="H_"..e.name b.Adornee=e.p b.AlwaysOnTop=true b.Size=UDim2.fromOffset(260,54)
  b.StudsOffset=Vector3.new(0,3.5,0) b.MaxDistance=math.huge b.ResetOnSpawn=false b.Active=false
  local function L(y,h)
    local t=Instance.new("TextLabel") t.BackgroundTransparency=1 t.Position=UDim2.new(0,0,y,0) t.Size=UDim2.new(1,0,h,0)
    t.Font=FONT t.TextSize=16 t.TextStrokeTransparency=0 t.TextColor3=Color3.new(1,1,1) t.Parent=b return t
  end
  e.l1=L(0,.42) e.l2=L(.42,.30) e.l3=L(.72,.28)
  b.Parent=folder e.gui=b
end
local function setGui(e,show,rare)
  if not show then if e.gui and e.gui.Enabled then e.gui.Enabled=false end return end
  if not e.gui then mkGui(e) end
  local col=rare and TC[3] or TC[e.tier]
  e.gui.Enabled=true
  e.gui.Size=rare and UDim2.fromOffset(280,64) or UDim2.fromOffset(260,54)
  e.l1.TextSize=rare and 21 or 17 e.l2.TextSize=rare and 15 or 13 e.l3.TextSize=14
  e.l1.Text=(rare and "💎 " or "")..e.name.." • "..math.floor(e.dist).."st"
  local why=(#e.why>0) and table.concat(e.why," + ") or "عادي"
  e.l2.Text=rare and ("نادر جدا: "..why) or why
  e.l3.Text="🔻"
  e.l1.TextColor3=col e.l2.TextColor3=col e.l3.TextColor3=col
end
local function setHL(e,col)
  if not col then if e.hl then e.hl.Enabled=false end return end
  if not e.hl then
    local h=Instance.new("Highlight") h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
    h.FillTransparency=0.65 h.OutlineTransparency=0 h.Adornee=e.m h.Parent=folder e.hl=h
  end
  e.hl.OutlineColor=col e.hl.FillColor=col e.hl.Enabled=true
end
local function upd()
  local ch=LP.Character local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
  local c=WS.CurrentCamera
  local origin=hrp and hrp.Position or (c and c.CFrame.Position) or Vector3.zero
  for _,e in ipairs(list) do if e.p.Parent then e.dist=(e.p.Position-origin).Magnitude end end
  table.sort(list,function(a,b) return a.dist<b.dist end)
  if hv then
    for _,e in ipairs(list) do setGui(e,false) setHL(e,nil) end
    return
  end
  local R=RANGES[cfg.range] local lab=0
  for _,e in ipairs(list) do
    local rs=cfg.rare and e.rare
    local gen=cfg.esp and e.dist<=R and lab<MAX_LABELS
    if gen then lab=lab+1 end
    setGui(e,rs or gen,rs)
  end
  local left,want=28,{}
  if cfg.rare then for _,e in ipairs(list) do if e.rare and left>0 then want[e]=TC[3] left=left-1 end end end
  if cfg.esp and cfg.hl then
    local n=0
    for _,e in ipairs(list) do
      if n>=MAX_HL or left<=0 then break end
      if e.dist<=R and not want[e] then want[e]=TC[e.tier] n=n+1 left=left-1 end
    end
  end
  for _,e in ipairs(list) do setHL(e,want[e]) end
end

-- ===== الأسهم (مرسومة بأشرطة، لا تعتمد على خط) =====
local aGui=root("HOGESP_ARR",60,true)
local arr={}
for i=1,ARROW_N+4 do
  local f=Instance.new("Frame") f.BackgroundTransparency=1 f.Size=UDim2.fromOffset(70,60) f.AnchorPoint=Vector2.new(.5,.5) f.Visible=false f.Parent=aGui
  local a=Instance.new("Frame") a.BackgroundTransparency=1 a.Size=UDim2.fromOffset(44,44) a.AnchorPoint=Vector2.new(.5,.5) a.Position=UDim2.fromOffset(35,22) a.Parent=f
  local bars={}
  local function bar(w,h,x,y,rot)
    local b=Instance.new("Frame") b.AnchorPoint=Vector2.new(.5,.5) b.Size=UDim2.fromOffset(w,h) b.Position=UDim2.fromOffset(x,y)
    b.Rotation=rot b.BorderSizePixel=0 b.Parent=a
    Instance.new("UICorner",b).CornerRadius=UDim.new(1,0)
    local s=Instance.new("UIStroke",b) s.Thickness=1.5 s.Color=Color3.new(0,0,0)
    bars[#bars+1]=b
  end
  bar(30,6,20,22,0) bar(16,6,32,17,40) bar(16,6,32,27,-40)
  local t=Instance.new("TextLabel") t.BackgroundTransparency=1 t.Size=UDim2.fromOffset(70,16) t.Position=UDim2.fromOffset(0,44)
  t.Font=FONT t.TextSize=14 t.TextStrokeTransparency=0 t.Parent=f
  arr[i]={f=f,r=a,bars=bars,t=t}
end
local function arrows()
  local used=0
  local c=WS.CurrentCamera
  if hv or not c then for i=1,#arr do arr[i].f.Visible=false end return end
  local vp=c.ViewportSize local cx,cy,mg=vp.X/2,vp.Y/2,50
  local function put(e,col,txt)
    if used>=#arr then return false end
    local p=c:WorldToViewportPoint(e.p.Position)
    if p.Z>0 and p.X>0 and p.X<vp.X and p.Y>0 and p.Y<vp.Y then return false end
    local dx,dy=p.X-cx,p.Y-cy
    if p.Z<=0 then dx,dy=-dx,-dy end
    if math.abs(dx)<1 and math.abs(dy)<1 then dy=1 end
    local sc=math.min((cx-mg)/math.max(math.abs(dx),0.001),(cy-mg)/math.max(math.abs(dy),0.001))
    used=used+1
    local a=arr[used]
    a.f.Position=UDim2.fromOffset(cx+dx*sc,cy+dy*sc) a.f.Visible=true
    a.r.Rotation=math.deg(math.atan2(dy,dx))
    for _,b in ipairs(a.bars) do b.BackgroundColor3=col end
    a.t.Text=txt a.t.TextColor3=col
    return true
  end
  if cfg.rare then
    local g=0
    for _,e in ipairs(list) do
      if g>=4 then break end
      if e.rare and put(e,TC[3],"💎 "..math.floor(e.dist).."st") then g=g+1 end
    end
  end
  if cfg.esp and cfg.arrows>0 then
    local R,k=RANGES[cfg.range],0
    for _,e in ipairs(list) do
      if k>=ARROW_N then break end
      if e.dist<=R and not (cfg.rare and e.rare) and (cfg.arrows==1 or e.tier>=2) then
        if put(e,TC[e.tier],math.floor(e.dist).."st") then k=k+1 end
      end
    end
  end
  for i=used+1,#arr do arr[i].f.Visible=false end
end

-- ===== مراقب نصوص الواجهة (سلبي) + لقطة الحصاد =====
local KW={"rare","legend","albino","melan","trophy","grade","harvest","weight","kg"," lb","great","gold","coat","variant","perfect","tier","quality","sold","payout","reward","bounty","worth","value","cash","earn"}
local uiRate={t=0,n=0}
local function chk(o)
  if not alive then return end
  local ok,tx=pcall(function() return o.Text end)
  if not ok or type(tx)~="string" or tx=="" or #tx>160 then return end
  if tx=="Confirm Harvest" then confL=o end
  if uiSeen[tx] then return end
  local low=tx:lower()
  for _,k in ipairs(KW) do
    if low:find(k,1,true) then
      local t=os.clock()
      if t-uiRate.t>1 then uiRate.t=t uiRate.n=0 end
      if uiRate.n>=4 then return end
      uiRate.n=uiRate.n+1 uiSeen[tx]=true
      if #uiLog<80 then uiLog[#uiLog+1]=string.format("[%s] %s: %s",os.date("%H:%M:%S"),o.Name,(tx:gsub("\n"," "))) end
      return
    end
  end
end
local function watch(o)
  if o:IsA("TextLabel") or o:IsA("TextButton") then
    local r=o:FindFirstAncestorOfClass("ScreenGui")
    if r and r.Name:sub(1,6)=="HOGESP" then return end
    chk(o) o:GetPropertyChangedSignal("Text"):Connect(function() chk(o) end)
  end
end
local pg=LP:FindFirstChild("PlayerGui")
if pg then
  for _,d in ipairs(pg:GetDescendants()) do pcall(watch,d) end
  C(pg.DescendantAdded:Connect(function(d) pcall(watch,d) end))
end

-- ===== التقرير =====
local function dump(i,d,o,lim)
  if #o>=lim then return end
  local s=string.rep("  ",d)..i.ClassName.." "..i.Name
  if i:IsA("BasePart") then
    local c=i.Color
    s=s..string.format(" sz=%.1f,%.1f,%.1f #%02X%02X%02X %s",i.Size.X,i.Size.Y,i.Size.Z,math.floor(c.R*255+.5),math.floor(c.G*255+.5),math.floor(c.B*255+.5),i.Material.Name)
    if i.Transparency>=1 then s=s.." tr=1" end
    if i:IsA("MeshPart") then s=s.." mesh="..dg(i.MeshId) end
  elseif i:IsA("SurfaceAppearance") then s=s.." color="..dg(i.ColorMap)
  elseif i:IsA("ValueBase") then s=s.." val="..tostring(i.Value) end
  local at=i:GetAttributes()
  if next(at) then local t={} for k,v in pairs(at) do t[#t+1]=k.."="..tostring(v):sub(1,30) end s=s.." {"..table.concat(t,",").."}" end
  o[#o+1]=s
  for _,c in ipairs(i:GetChildren()) do dump(c,d+1,o,lim) end
end
local function posOf(x)
  local ok,p=pcall(function()
    if x:IsA("Model") then return x:GetPivot().Position elseif x:IsA("BasePart") then return x.Position end
  end)
  return ok and p or nil
end
local function snapHarvest(o)
  local sg=o:FindFirstAncestorOfClass("ScreenGui") if not sg then return end
  local items={}
  for _,d in ipairs(sg:GetDescendants()) do
    if d:IsA("TextLabel") and d.Text~="" and #d.Text<=40 and vis(d) then
      items[#items+1]={y=d.AbsolutePosition.Y,x=d.AbsolutePosition.X,t=d.Text}
    end
  end
  table.sort(items,function(a,b)
    local ra,rb=math.floor(a.y/10),math.floor(b.y/10)
    if ra~=rb then return ra<rb end
    return a.x<b.x
  end)
  local rows,last={}, nil
  for _,it in ipairs(items) do
    local r=math.floor(it.y/10)
    if r~=last or #rows==0 then rows[#rows+1]=it.t last=r else rows[#rows]=rows[#rows].." | "..it.t end
  end
  local L={"["..os.date("%H:%M:%S").."] "..table.concat(rows," ; "):sub(1,500)}
  local now,best=os.clock(),nil
  for _,g in ipairs(gone) do if now-g.t<400 and (not best or g.dist<best.dist) then best=g end end
  if best then
    L[#L+1]=("  هدف محتمل: %s | آخر مسافة %dst | vol %.1f | tusk %.1f | size %.1f | %s"):format(best.name,best.dist,best.vol,best.tuskV,best.size,tostring(best.sig):sub(1,120))
  else L[#L+1]="  لا خنزير اختفى مؤخراً (قد يبقى في Hogs بعد القتل)" end
  local ch=LP.Character local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
  local hb=WS:FindFirstChild("HuntBodies")
  if hb and hrp then
    local bc,bd
    for _,c in ipairs(hb:GetChildren()) do
      local p=posOf(c)
      if p then local d=(p-hrp.Position).Magnitude if not bd or d<bd then bc,bd=c,d end end
    end
    if bc then
      L[#L+1]=("  أقرب جثة: %s %dst"):format(bc.Name,bd)
      local t={} dump(bc,2,t,22) for _,s in ipairs(t) do L[#L+1]=s end
    end
  end
  local ls=LP:FindFirstChild("leaderstats")
  if ls then local t={} for _,v in ipairs(ls:GetChildren()) do if v:IsA("ValueBase") then t[#t+1]=v.Name.."="..tostring(v.Value) end end L[#L+1]="  leaderstats: "..table.concat(t,", ") end
  harv[#harv+1]=table.concat(L,"\n")
  if #harv>12 then table.remove(harv,1) end
end
local function report()
  local o={}
  local function P(s) o[#o+1]=s end
  P("===== HogESP v2.2 | فحص شامل | "..os.date("%Y-%m-%d %H:%M:%S").." =====")
  P("PlaceId="..game.PlaceId.." | GameId="..game.GameId.." | لاعبين "..#Players:GetPlayers().." | حدّ النادر="..cfg.thr)
  local nr=0 for _,e in ipairs(list) do if e.rare then nr=nr+1 end end
  local groups,gi={}, {}
  for _,e in ipairs(list) do
    local g=gi[e.sig] if not g then g={n=0,names={},sig=e.sig} gi[e.sig]=g groups[#groups+1]=g end
    g.n=g.n+1 if #g.names<3 then g.names[#g.names+1]=e.name end
  end
  table.sort(groups,function(a,b) return a.n>b.n end)
  P(("حيوانات: %d | أشكال: %d | 💎 نادرة: %d"):format(#list,#groups,nr))
  P(("الحجم: أصغر %.1f | وسط %.1f | أكبر %.1f | vol وسط %.1f أكبر %.1f | tusk وسط %.1f أكبر %.1f"):format(ST.min,ST.med,ST.max,ST.vmed,ST.vmax,ST.tmed,ST.tmax))
  P("\n--- 🧾 سجل الحصاد (للمعايرة) ---")
  if #harv==0 then P("لا يوجد: احصد خنزيراً ثم افتح التقرير") else for _,h in ipairs(harv) do P(h) end end
  P("\n--- 💎 النادرة ---")
  local any=false
  for _,e in ipairs(list) do if e.rare then any=true P(("%s | %dst | vol %.1f | tusk %.1f | نقاط %d | %s"):format(e.name,e.dist,e.vol,e.tuskV,e.score,table.concat(e.why," + "))) end end
  if not any then P("لا يوجد") end
  P("\n--- أعلى 15 بالنقاط ---")
  local cp={} for _,e in ipairs(list) do cp[#cp+1]=e end
  table.sort(cp,function(a,b) return a.score>b.score end)
  for i=1,math.min(15,#cp) do local e=cp[i] P(("%s | نقاط %d | vol %.1f | tusk %.1f | مشابهة %d | %s"):format(e.name,e.score,e.vol,e.tuskV,e.shapeN or 0,table.concat(e.why," + "))) end
  P("\n--- الأشكال ---")
  for i=1,math.min(16,#groups) do local g=groups[i] P(g.n.."× "..g.sig:sub(1,150).." ("..table.concat(g.names,",")..")") end
  P("\n--- خصائص/قيم/وسوم داخل الخنازير ---")
  local ak={} for k in pairs(attrSet) do ak[#ak+1]=k end table.sort(ak)
  P(#ak==0 and "لا يوجد" or table.concat(ak,", "):sub(1,600))
  local ls=LP:FindFirstChild("leaderstats")
  if ls then local t={} for _,v in ipairs(ls:GetChildren()) do t[#t+1]=v.Name.."="..(v:IsA("ValueBase") and tostring(v.Value) or "?") end P("leaderstats: "..table.concat(t,", ")) end
  local la={} for k,v in pairs(LP:GetAttributes()) do if k:sub(1,4)=="Card" then la[#la+1]=k.."="..tostring(v):sub(1,30) end end
  table.sort(la) P("Card: "..table.concat(la,", "))
  if list[1] then
    P("\n--- شجرة أقرب خنزير: "..list[1].name.." ---")
    local t={} dump(list[1].m,0,t,60) for _,s in ipairs(t) do P(s) end
  end
  P("\n--- نصوص الواجهة الملتقطة ---")
  if #uiLog==0 then P("لا شيء بعد") else for _,s in ipairs(uiLog) do P(s) end end
  local txt=table.concat(o,"\n")
  pcall(function() writefile("HogESP_Report.txt",txt) end)
  local cp2=setclipboard or toclipboard or (Clipboard and Clipboard.set)
  local ok=false
  if cp2 then ok=pcall(cp2,txt) end
  return ok,#o
end

-- ===== الواجهة =====
local ui=root("HOGESP_UI",90)
local win=Instance.new("Frame") win.Size=UDim2.fromOffset(250,356) win.Position=UDim2.new(0,70,0.25,0)
win.BackgroundColor3=Color3.fromRGB(24,24,30) win.BorderSizePixel=0 win.Parent=ui
Instance.new("UICorner",win).CornerRadius=UDim.new(0,8)
local hd=Instance.new("Frame") hd.Size=UDim2.new(1,0,0,30) hd.BackgroundColor3=Color3.fromRGB(40,40,52) hd.BorderSizePixel=0 hd.Parent=win
Instance.new("UICorner",hd).CornerRadius=UDim.new(0,8)
local ttl=Instance.new("TextLabel") ttl.BackgroundTransparency=1 ttl.Size=UDim2.new(1,-40,1,0) ttl.Position=UDim2.fromOffset(10,0)
ttl.Font=FONT ttl.TextSize=17 ttl.TextXAlignment=Enum.TextXAlignment.Left ttl.TextColor3=Color3.new(1,1,1) ttl.Text="🐗 HogESP v2.2" ttl.Parent=hd
local xb=Instance.new("TextButton") xb.Size=UDim2.fromOffset(28,24) xb.Position=UDim2.new(1,-32,0,3) xb.BackgroundColor3=Color3.fromRGB(170,50,50)
xb.Text="X" xb.Font=FONT xb.TextSize=16 xb.TextColor3=Color3.new(1,1,1) xb.Parent=hd Instance.new("UICorner",xb)

local function drag(h,t,click)
  h.Active=true
  local dragging,start,orig,moved,inp=false
  C(h.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
      dragging=true moved=false inp=i start=i.Position orig=t.Position
      i.Changed:Connect(function()
        if i.UserInputState==Enum.UserInputState.End then
          if dragging and not moved and click then click() end
          dragging=false
        end
      end)
    end
  end))
  C(UIS.InputChanged:Connect(function(i)
    if dragging and (i==inp or i.UserInputType==Enum.UserInputType.MouseMovement) then
      local d=i.Position-start
      if d.Magnitude>6 then moved=true end
      if moved then t.Position=UDim2.new(orig.X.Scale,orig.X.Offset+d.X,orig.Y.Scale,orig.Y.Offset+d.Y) end
    end
  end))
end
drag(hd,win)

local tog=root("HOGESP_TOG",100)
local tb=Instance.new("TextButton") tb.Size=UDim2.fromOffset(46,46) tb.Position=UDim2.new(0,10,0.4,0)
tb.BackgroundColor3=Color3.fromRGB(30,30,38) tb.Text="🐗" tb.TextSize=26 tb.Font=FONT tb.AutoButtonColor=false tb.Parent=tog
Instance.new("UICorner",tb).CornerRadius=UDim.new(0,10)
local tbs=Instance.new("UIStroke",tb) tbs.Thickness=2 tbs.Color=Color3.fromRGB(70,220,130)
drag(tb,tb,function()
  win.Visible=not win.Visible
  tbs.Color=win.Visible and Color3.fromRGB(70,220,130) or Color3.fromRGB(255,170,50)
end)

local function mk(y,cb)
  local b=Instance.new("TextButton") b.Size=UDim2.new(1,-16,0,32) b.Position=UDim2.fromOffset(8,y)
  b.Font=FONT b.TextSize=16 b.TextColor3=Color3.new(1,1,1) b.BackgroundColor3=Color3.fromRGB(70,70,80) b.Parent=win
  Instance.new("UICorner",b).CornerRadius=UDim.new(0,6)
  b.Activated:Connect(cb) return b
end
local OFFC,ONC,GOLD=Color3.fromRGB(70,70,80),Color3.fromRGB(40,150,90),Color3.fromRGB(190,150,20)
local bEsp,bRare,bArr,bHl,bRng,bThr,bRep
local stL=Instance.new("TextLabel") stL.BackgroundTransparency=1 stL.Position=UDim2.fromOffset(8,304) stL.Size=UDim2.new(1,-16,0,48)
stL.Font=FONT stL.TextSize=14 stL.TextColor3=Color3.fromRGB(200,200,210) stL.TextWrapped=true stL.TextYAlignment=Enum.TextYAlignment.Top stL.Parent=win
local function refreshBtns()
  local nr=0 for _,e in ipairs(list) do if e.rare then nr=nr+1 end end
  bEsp.Text="ESP: "..(cfg.esp and "تشغيل ✓" or "إيقاف") bEsp.BackgroundColor3=cfg.esp and ONC or OFFC
  bRare.Text="💎 نادر جداً: "..(cfg.rare and "تشغيل ✓" or "إيقاف").." ("..nr..")" bRare.BackgroundColor3=cfg.rare and GOLD or OFFC
  bArr.Text="أسهم: "..({"إيقاف","الأقرب","المميّز"})[cfg.arrows+1] bArr.BackgroundColor3=cfg.arrows>0 and ONC or OFFC
  bHl.Text="تمييز: "..(cfg.hl and "تشغيل" or "إيقاف") bHl.BackgroundColor3=cfg.hl and ONC or OFFC
  bRng.Text="المدى: "..RN[cfg.range]
  bThr.Text="حدّ النادر: "..cfg.thr.." (أقل = أكثر)"
  local near=list[1]
  stL.Text=("حيوانات %d | 💎 %d%s\nالأقرب: %s %dst%s"):format(#list,nr,hv and " | شاشة حصاد" or "",near and near.name or "-",near and math.floor(near.dist) or 0,lastErr and ("\n⚠ "..lastErr:sub(1,40)) or "")
end
local function apply() pcall(upd) pcall(arrows) refreshBtns() end
bEsp=mk(38,function() cfg.esp=not cfg.esp apply() end)
bRare=mk(76,function() cfg.rare=not cfg.rare apply() end)
bArr=mk(114,function() cfg.arrows=(cfg.arrows+1)%3 apply() end)
bHl=mk(152,function() cfg.hl=not cfg.hl apply() end)
bRng=mk(190,function() cfg.range=cfg.range%#RANGES+1 apply() end)
bThr=mk(228,function() cfg.thr=cfg.thr+1 if cfg.thr>8 then cfg.thr=4 end pcall(rescore) apply() end)
bRep=mk(266,function()
  local ok,n=report()
  bRep.Text=ok and ("تم النسخ ✓ ("..n.." سطر)") or "حُفظ في HogESP_Report.txt"
  task.delay(2.5,function() if alive then bRep.Text="🩺 فحص شامل + نسخ التقرير" end end)
end)
bRep.Text="🩺 فحص شامل + نسخ التقرير"

-- ===== الإغلاق والحلقات =====
local function Kill()
  alive=false
  for _,c in ipairs(conns) do pcall(function() c:Disconnect() end) end
  for _,g in ipairs({ui,tog,aGui,folder}) do pcall(function() g:Destroy() end) end
  env.__HogESPKill=nil
end
env.__HogESPKill=Kill
xb.Activated:Connect(Kill)

local acc,syncT=0,-10
C(RS.Heartbeat:Connect(function(dt)
  if not alive then return end
  acc=acc+dt if acc<0.2 then return end acc=0
  local ok,err=pcall(function()
    local now=os.clock()
    local h=confL~=nil and confL.Parent~=nil and vis(confL)
    if h and not hv then
      local o=confL
      task.delay(1.6,function() if alive then pcall(snapHarvest,o) end end)
    end
    hv=h and true or false
    if now-syncT>=2 then syncT=now collect() rescore() end
    upd() refreshBtns()
  end)
  lastErr=(not ok) and tostring(err) or nil
end))
C(RS.RenderStepped:Connect(function()
  if not alive then return end
  local ok,err=pcall(arrows)
  if not ok then lastErr=tostring(err) end
end))
pcall(function() collect() rescore() upd() end)
refreshBtns()
print("[HogESP v2.2] جاهز | حيوانات: "..#list)
