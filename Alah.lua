--[[
  MAP UPLOADER SL v2.0 — by gixss
  Compact GUI  •  rbxl + rbxm  •  Tekstur ✅
  Free 100% — Jangan Dijual!
]]

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local lp = Players.LocalPlayer or Players.PlayerAdded:Wait()
local pg = lp:WaitForChild("PlayerGui",10)
if not pg then pg = lp:FindFirstChildOfClass("PlayerGui") end
pcall(function() if pg:FindFirstChild("MUPSL") then pg.MUPSL:Destroy() end end)

-- ── SCAN PATHS ──────────────────────────────────────────
-- ✅ PATH UTAMA sesuai struktur Delta HP mas:
-- /storage/emulated/0/Delta/Workspace/Workspace/CopyMap.rbxl
local SCAN_DIRS = {
    -- ✅ PATH UTAMA
    "/storage/emulated/0/Delta/Workspace/Workspace",
    "/sdcard/Delta/Workspace/Workspace",
    "Workspace/Workspace",
    "workspace/Workspace",
    -- Fallback
    "/storage/emulated/0/Delta/Workspace/CopyMap",
    "/storage/emulated/0/Delta/Workspace",
    "/storage/emulated/0/Delta/workspace/Workspace",
    "/storage/emulated/0/Delta/workspace",
    "/storage/emulated/0/Delta/CopyMap",
    "/storage/emulated/0/Delta",
    "/sdcard/Delta/Workspace/CopyMap",
    "/sdcard/Delta/Workspace",
    "/sdcard/Delta/workspace/Workspace",
    "/sdcard/Delta/workspace",
    "/sdcard/Delta",
    "Workspace/CopyMap","workspace/CopyMap","CopyMap",
    "Workspace","workspace",
    "/storage/emulated/0/Download",
    "/sdcard/Download","",
}
local function isMap(n) local e=(n:match("%.(%w+)$") or ""):lower(); return e=="rbxl" or e=="rbxm" or e=="rbxlx" or e=="rbxmx" end
local function ext(n) return (n:match("%.(%w+)$") or ""):lower() end
local function scanAll()
    local files,seen={},{}
    for _,dir in ipairs(SCAN_DIRS) do
        local ok,list=pcall(function() return dir=="" and listfiles("") or listfiles(dir) end)
        if ok and list then
            for _,fp in ipairs(list) do
                local norm=fp:gsub("\\","/"); local fn=norm:match("([^/]+)$") or norm
                if isMap(fn) and not seen[norm] then seen[norm]=true; table.insert(files,{name=fn,path=fp,ext=ext(fn)}) end
            end
        end
    end
    table.sort(files,function(a,b) return a.name<b.name end)
    return files
end

-- ── TERRAIN ─────────────────────────────────────────────
local function applyTerrain(src)
    local dst=workspace.Terrain; if not src or not dst then return 0 end
    local vc=0
    for _,p in ipairs({"WaterColor","WaterReflectance","WaterTransparency","WaterWaveSize","WaterWaveSpeed","GrassLength","Decoration"}) do
        pcall(function() dst[p]=src[p] end)
    end
    pcall(function()
        local reg=src.MaxExtents
        if (reg.Max-reg.Min).Magnitude<4 then return end
        local mat,occ=src:ReadVoxels(reg,4)
        if mat and occ then
            dst:WriteVoxels(reg,4,mat,occ)
            local sz=mat.Size
            for x=1,sz.X do for y=1,sz.Y do for z=1,sz.Z do if occ[x][y][z]>0.1 then vc=vc+1 end end end end
        end
    end)
    for _,c in ipairs(src:GetChildren()) do pcall(function() c:Clone().Parent=dst end) end
    pcall(function() src:Destroy() end)
    return vc
end

-- ── TEXTURE FIX ─────────────────────────────────────────
local function fixTex(obj)
    local cls=obj.ClassName
    if cls=="MeshPart" then pcall(function() local v=obj.TextureID; obj.TextureID=""; task.wait(); obj.TextureID=v end)
    elseif cls=="SpecialMesh" then
        pcall(function() local v=obj.TextureId; obj.TextureId=""; task.wait(); obj.TextureId=v end)
        pcall(function() local v=obj.MeshId; obj.MeshId=""; task.wait(); obj.MeshId=v end)
    elseif cls=="Decal" or cls=="Texture" then pcall(function() local v=obj.Texture; obj.Texture=""; task.wait(); obj.Texture=v end)
    elseif cls=="ImageLabel" or cls=="ImageButton" then pcall(function() local v=obj.Image; obj.Image=""; task.wait(); obj.Image=v end)
    elseif cls=="Sound" then pcall(function() local v=obj.SoundId; obj.SoundId=""; task.wait(); obj.SoundId=v end)
    end
    for _,c in ipairs(obj:GetChildren()) do pcall(function() fixTex(c) end) end
end

-- ── LOAD ENGINE ─────────────────────────────────────────
local SVC={Workspace=true,ReplicatedFirst=true,ReplicatedStorage=true,Lighting=true,StarterGui=true,StarterPlayer=true,ServerScriptService=true,ServerStorage=true}
local function parentAll(objs, doFix)
    local n=0; local hasTerr=false
    for _,o in ipairs(objs) do pcall(function()
        if o:IsA("Terrain") then applyTerrain(o); hasTerr=true; n=n+1
        elseif SVC[o.ClassName] then
            for _,ch in ipairs(o:GetChildren()) do pcall(function()
                if ch:IsA("Terrain") then applyTerrain(ch); hasTerr=true; n=n+1
                elseif ch.ClassName~="Camera" then ch.Parent=workspace; if doFix then task.spawn(fixTex,ch) end; n=n+1 end
            end) end
        elseif o.ClassName=="Model" then
            local had=false
            for _,ch in ipairs(o:GetChildren()) do pcall(function()
                if ch:IsA("Terrain") then applyTerrain(ch); hasTerr=true; n=n+1
                else ch.Parent=workspace; if doFix then task.spawn(fixTex,ch) end; n=n+1 end
            end); had=true end
            if not had then o.Parent=workspace; if doFix then task.spawn(fixTex,o) end; n=n+1 end
        elseif o.ClassName~="Camera" then o.Parent=workspace; if doFix then task.spawn(fixTex,o) end; n=n+1 end
    end) end
    return n,hasTerr
end

local function loadFile(path, doFix)
    local e=ext(path); local n=0; local ht=false; local m=""
    local ok1,o1=pcall(game.GetObjects,game,path)
    if ok1 and o1 and #o1>0 then n,ht=parentAll(o1,doFix); m="GetObjects"; if n>0 then return true,n,ht,m end end
    local ok2,o2=pcall(function()
        local c=readfile(path); if not c or #c<50 then error("empty") end
        local tmp="___mup."..e; writefile(tmp,c); local r=game:GetObjects(tmp); pcall(delfile,tmp); return r
    end)
    if ok2 and o2 and #o2>0 then n,ht=parentAll(o2,doFix); m="readfile"; if n>0 then return true,n,ht,m end end
    local ok3,r3=pcall(function()
        local IS=game:GetService("InsertService"); local mm=IS:LoadLocalAsset(path); if not mm then return 0 end
        if mm:IsA("Model") then for _,c in ipairs(mm:GetChildren()) do pcall(function()
            if c:IsA("Terrain") then applyTerrain(c); ht=true; n=n+1
            else c.Parent=workspace; if doFix then task.spawn(fixTex,c) end; n=n+1 end
        end) end; mm:Destroy() else mm.Parent=workspace; if doFix then task.spawn(fixTex,mm) end; n=n+1 end
        return n
    end)
    if ok3 and r3>0 then return true,n,ht,"InsertService" end
    return false,0,false,"failed"
end

-- ── WARNA ───────────────────────────────────────────────
local BG    = Color3.fromRGB(10, 12, 20)
local PNL   = Color3.fromRGB(16, 19, 30)
local PNL2  = Color3.fromRGB(20, 24, 36)
local PNL3  = Color3.fromRGB(26, 30, 44)
local GRN   = Color3.fromRGB(38, 210, 90)
local GRN2  = Color3.fromRGB(16,  90, 40)
local BLU   = Color3.fromRGB(55, 130,255)
local GOLD  = Color3.fromRGB(255,198, 55)
local GOLD2 = Color3.fromRGB(85,  62, 10)
local RED   = Color3.fromRGB(255, 60, 60)
local TEAL  = Color3.fromRGB(35, 200,175)
local TXT   = Color3.fromRGB(215,220,238)
local DIM   = Color3.fromRGB(95, 100,125)
local STR   = Color3.fromRGB(28,  34, 56)

-- ── GUI ─────────────────────────────────────────────────
local sg=Instance.new("ScreenGui")
sg.Name="MUPSL"; sg.ResetOnSpawn=false; sg.DisplayOrder=9999
sg.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; sg.Parent=pg

local W=270
local win=Instance.new("Frame")
win.Size=UDim2.new(0,W,0,10)
win.Position=UDim2.new(0.5,-W/2,0.5,-220)
win.BackgroundColor3=BG; win.BorderSizePixel=0
win.Active=true; win.Draggable=true; win.Parent=sg
Instance.new("UICorner",win).CornerRadius=UDim.new(0,12)
local wSK=Instance.new("UIStroke",win); wSK.Color=GRN2; wSK.Thickness=1.5

-- Top glow
local gl=Instance.new("Frame",win); gl.Size=UDim2.new(0.5,0,0,1); gl.Position=UDim2.new(0.25,0,0,1)
gl.BackgroundColor3=GRN2; gl.BorderSizePixel=0; Instance.new("UICorner",gl).CornerRadius=UDim.new(0,99)

-- HEADER
local hdr=Instance.new("Frame",win)
hdr.Size=UDim2.new(1,0,0,38); hdr.BackgroundColor3=Color3.fromRGB(6,8,16); hdr.BorderSizePixel=0
Instance.new("UICorner",hdr).CornerRadius=UDim.new(0,12)
local hFix=Instance.new("Frame",hdr); hFix.Size=UDim2.new(1,0,0.5,0); hFix.Position=UDim2.new(0,0,0.5,0)
hFix.BackgroundColor3=Color3.fromRGB(6,8,16); hFix.BorderSizePixel=0

local hIco=Instance.new("Frame",hdr); hIco.Size=UDim2.new(0,24,0,24); hIco.Position=UDim2.new(0,8,0.5,-12)
hIco.BackgroundColor3=GRN2; hIco.BorderSizePixel=0; Instance.new("UICorner",hIco).CornerRadius=UDim.new(0,6)
local hIcoL=Instance.new("TextLabel",hIco); hIcoL.Size=UDim2.new(1,0,1,0); hIcoL.BackgroundTransparency=1
hIcoL.Text="📤"; hIcoL.TextSize=13; hIcoL.Font=Enum.Font.Gotham

local hTF=Instance.new("Frame",hdr); hTF.Size=UDim2.new(1,-72,1,0); hTF.Position=UDim2.new(0,36,0,0); hTF.BackgroundTransparency=1
local hT=Instance.new("TextLabel",hTF); hT.Text="MAP UPLOADER  v2  |  by gixss"
hT.Size=UDim2.new(1,0,0.55,0); hT.Position=UDim2.new(0,0,0.04,0)
hT.BackgroundTransparency=1; hT.TextColor3=TXT; hT.TextSize=10; hT.Font=Enum.Font.GothamBold
hT.TextXAlignment=Enum.TextXAlignment.Left
local hS=Instance.new("TextLabel",hTF); hS.Text="rbxl ✅  rbxm ✅  Tekstur ✅"
hS.Size=UDim2.new(1,0,0.38,0); hS.Position=UDim2.new(0,0,0.62,0)
hS.BackgroundTransparency=1; hS.TextColor3=GRN; hS.TextSize=8; hS.Font=Enum.Font.Gotham
hS.TextXAlignment=Enum.TextXAlignment.Left

local xBtn=Instance.new("TextButton",hdr); xBtn.Text="✕"; xBtn.Size=UDim2.new(0,22,0,22)
xBtn.Position=UDim2.new(1,-28,0.5,-11); xBtn.BackgroundColor3=Color3.fromRGB(120,22,22)
xBtn.TextColor3=Color3.fromRGB(255,255,255); xBtn.TextSize=10; xBtn.Font=Enum.Font.GothamBold; xBtn.BorderSizePixel=0
Instance.new("UICorner",xBtn).CornerRadius=UDim.new(0,5)
xBtn.MouseButton1Click:Connect(function() sg:Destroy() end)

-- RULES
local rules=Instance.new("TextLabel",win)
rules.Text="✅ Free 100%  •  ❌ No Jual  •  💎 Ada Premium"
rules.Size=UDim2.new(1,-14,0,18); rules.Position=UDim2.new(0,7,0,43)
rules.BackgroundColor3=Color3.fromRGB(16,10,3); rules.TextColor3=GOLD
rules.TextSize=8.5; rules.Font=Enum.Font.GothamBold; rules.BorderSizePixel=0
rules.TextXAlignment=Enum.TextXAlignment.Center
Instance.new("UICorner",rules).CornerRadius=UDim.new(0,5)
Instance.new("UIStroke",rules).Color=GOLD2

-- PROGRESS BAR
local pBg=Instance.new("Frame",win); pBg.Size=UDim2.new(1,-14,0,5); pBg.Position=UDim2.new(0,7,0,66)
pBg.BackgroundColor3=PNL; pBg.BorderSizePixel=0; Instance.new("UICorner",pBg).CornerRadius=UDim.new(0,99)
local pFill=Instance.new("Frame",pBg); pFill.Size=UDim2.new(0,0,1,0); pFill.BackgroundColor3=GRN; pFill.BorderSizePixel=0
Instance.new("UICorner",pFill).CornerRadius=UDim.new(0,99)
local function setProgress(p) pFill.Size=UDim2.new(math.clamp(p,0,1),0,1,0); pFill.BackgroundColor3=p>=1 and GRN or BLU end

-- STATUS
local sLbl=Instance.new("TextLabel",win)
sLbl.Size=UDim2.new(1,-14,0,18); sLbl.Position=UDim2.new(0,7,0,73)
sLbl.BackgroundTransparency=1; sLbl.Text="📁  Scanning..."
sLbl.TextColor3=DIM; sLbl.TextSize=9; sLbl.Font=Enum.Font.GothamBold
sLbl.TextXAlignment=Enum.TextXAlignment.Left
local function setStatus(msg,col) sLbl.Text=msg; sLbl.TextColor3=col or DIM end

-- TEXTURE TOGGLE
local tCard=Instance.new("Frame",win)
tCard.Size=UDim2.new(1,-14,0,24); tCard.Position=UDim2.new(0,7,0,94)
tCard.BackgroundColor3=PNL2; tCard.BorderSizePixel=0
Instance.new("UICorner",tCard).CornerRadius=UDim.new(0,7)
Instance.new("UIStroke",tCard).Color=STR
local tIco=Instance.new("TextLabel",tCard); tIco.Size=UDim2.new(0,22,1,0); tIco.BackgroundTransparency=1
tIco.Text="🎨"; tIco.TextSize=12; tIco.Font=Enum.Font.Gotham
local tLbl=Instance.new("TextLabel",tCard); tLbl.Size=UDim2.new(1,-70,1,0); tLbl.Position=UDim2.new(0,22,0,0)
tLbl.BackgroundTransparency=1; tLbl.Text="Fix Tekstur & MeshId"
tLbl.TextColor3=TXT; tLbl.TextSize=9; tLbl.Font=Enum.Font.GothamBold; tLbl.TextXAlignment=Enum.TextXAlignment.Left
local fixTexOn=true
local tOut=Instance.new("Frame",tCard); tOut.Size=UDim2.new(0,32,0,16); tOut.Position=UDim2.new(1,-38,0.5,-8)
tOut.BackgroundColor3=TEAL; tOut.BorderSizePixel=0; Instance.new("UICorner",tOut).CornerRadius=UDim.new(0,99)
local tKnob=Instance.new("Frame",tOut); tKnob.Size=UDim2.new(0,12,0,12); tKnob.Position=UDim2.new(1,-14,0.5,-6)
tKnob.BackgroundColor3=Color3.fromRGB(255,255,255); tKnob.BorderSizePixel=0; Instance.new("UICorner",tKnob).CornerRadius=UDim.new(0,99)
local tHit=Instance.new("TextButton",tCard); tHit.Size=UDim2.new(1,0,1,0); tHit.BackgroundTransparency=1; tHit.Text=""
tHit.MouseButton1Click:Connect(function()
    fixTexOn=not fixTexOn
    tOut.BackgroundColor3=fixTexOn and TEAL or Color3.fromRGB(45,42,65)
    tKnob.Position=fixTexOn and UDim2.new(1,-14,0.5,-6) or UDim2.new(0,2,0.5,-6)
    tLbl.TextColor3=fixTexOn and TXT or DIM
end)

-- LIST HEADER
local lHdr=Instance.new("Frame",win); lHdr.Size=UDim2.new(1,-14,0,20); lHdr.Position=UDim2.new(0,7,0,123)
lHdr.BackgroundTransparency=1
local lTitle=Instance.new("TextLabel",lHdr); lTitle.Size=UDim2.new(0.6,0,1,0); lTitle.BackgroundTransparency=1
lTitle.Text="📁  File (klik LOAD):"; lTitle.TextColor3=BLU; lTitle.TextSize=9; lTitle.Font=Enum.Font.GothamBold
lTitle.TextXAlignment=Enum.TextXAlignment.Left
local rBox=Instance.new("Frame",lHdr); rBox.Size=UDim2.new(0,72,0,18); rBox.Position=UDim2.new(1,-72,0,1)
rBox.BackgroundColor3=PNL2; rBox.BorderSizePixel=0; Instance.new("UICorner",rBox).CornerRadius=UDim.new(0,5)
Instance.new("UIStroke",rBox).Color=BLU
local rBtn=Instance.new("TextButton",rBox); rBtn.Size=UDim2.new(1,0,1,0); rBtn.BackgroundTransparency=1
rBtn.Text="🔄 Refresh"; rBtn.TextColor3=BLU; rBtn.TextSize=9; rBtn.Font=Enum.Font.GothamBold

-- SCROLL
local scBg=Instance.new("Frame",win)
scBg.Size=UDim2.new(1,-14,0,220); scBg.Position=UDim2.new(0,7,0,145)
scBg.BackgroundColor3=PNL; scBg.BorderSizePixel=0
Instance.new("UICorner",scBg).CornerRadius=UDim.new(0,9)
Instance.new("UIStroke",scBg).Color=STR
local sc=Instance.new("ScrollingFrame",scBg)
sc.Size=UDim2.new(1,-4,1,-4); sc.Position=UDim2.new(0,2,0,2)
sc.BackgroundTransparency=1; sc.BorderSizePixel=0
sc.ScrollBarThickness=3; sc.ScrollBarImageColor3=BLU
sc.AutomaticCanvasSize=Enum.AutomaticSize.Y
sc.CanvasSize=UDim2.new(0,0,0,0)
sc.ScrollingDirection=Enum.ScrollingDirection.Y
Instance.new("UIListLayout",sc).Padding=UDim.new(0,4)
local scPad=Instance.new("UIPadding",sc); scPad.PaddingAll=UDim.new(0,5)

-- WM
local wm=Instance.new("TextLabel",win); wm.Size=UDim2.new(1,0,0,12); wm.Position=UDim2.new(0,0,0,370)
wm.BackgroundTransparency=1; wm.Text="© gixss — Free, No Jual, Ada Premium"
wm.TextColor3=DIM; wm.TextSize=8; wm.Font=Enum.Font.Gotham; wm.TextXAlignment=Enum.TextXAlignment.Center

win.Size=UDim2.new(0,W,0,386)

-- EXT CONFIG
local EC={rbxl=BLU,rbxlx=BLU,rbxm=Color3.fromRGB(150,60,240),rbxmx=Color3.fromRGB(150,60,240)}
local EI={rbxl="🗺️",rbxlx="🗺️",rbxm="📦",rbxmx="📦"}
local EL={rbxl=".RBXL",rbxlx=".RBXLX",rbxm=".RBXM",rbxmx=".RBXMX"}

-- MAKE CARD (compact)
local busy=false
local function makeCard(f,idx)
    local ec=EC[f.ext] or BLU
    local ei=EI[f.ext] or "📄"
    local el=EL[f.ext] or ("."..f.ext:upper())

    local card=Instance.new("Frame",sc)
    card.Size=UDim2.new(1,0,0,56); card.BackgroundColor3=PNL2
    card.BorderSizePixel=0; card.LayoutOrder=idx
    Instance.new("UICorner",card).CornerRadius=UDim.new(0,8)
    local cSK=Instance.new("UIStroke",card); cSK.Color=STR; cSK.Thickness=1

    -- Icon
    local iF=Instance.new("Frame",card); iF.Size=UDim2.new(0,38,0,38); iF.Position=UDim2.new(0,8,0.5,-19)
    iF.BackgroundColor3=ec; iF.BackgroundTransparency=0.78; iF.BorderSizePixel=0
    Instance.new("UICorner",iF).CornerRadius=UDim.new(0,8)
    local iL=Instance.new("TextLabel",iF); iL.Size=UDim2.new(1,0,1,0); iL.BackgroundTransparency=1
    iL.Text=ei; iL.TextSize=18; iL.Font=Enum.Font.Gotham

    -- Name
    local nL=Instance.new("TextLabel",card); nL.Size=UDim2.new(1,-118,0,18); nL.Position=UDim2.new(0,52,0,7)
    nL.BackgroundTransparency=1; nL.Text=f.name
    nL.TextColor3=TXT; nL.TextSize=9.5; nL.Font=Enum.Font.GothamBold
    nL.TextXAlignment=Enum.TextXAlignment.Left; nL.TextTruncate=Enum.TextTruncate.AtEnd

    -- Badges
    local bF=Instance.new("Frame",card); bF.Size=UDim2.new(0,36,0,14); bF.Position=UDim2.new(0,52,0,28)
    bF.BackgroundColor3=ec; bF.BackgroundTransparency=0.7; bF.BorderSizePixel=0
    Instance.new("UICorner",bF).CornerRadius=UDim.new(0,4)
    local bL=Instance.new("TextLabel",bF); bL.Size=UDim2.new(1,0,1,0); bL.BackgroundTransparency=1
    bL.Text=el; bL.TextColor3=ec; bL.TextSize=7; bL.Font=Enum.Font.GothamBold

    local sB=Instance.new("Frame",card); sB.Size=UDim2.new(0,52,0,14); sB.Position=UDim2.new(0,94,0,28)
    sB.BackgroundColor3=Color3.fromRGB(8,26,12); sB.BorderSizePixel=0
    Instance.new("UICorner",sB).CornerRadius=UDim.new(0,4)
    local sL_=Instance.new("TextLabel",sB); sL_.Size=UDim2.new(1,0,1,0); sL_.BackgroundTransparency=1
    sL_.Text="📜 Script"; sL_.TextColor3=GRN; sL_.TextSize=7; sL_.Font=Enum.Font.GothamBold

    -- Status
    local stL=Instance.new("TextLabel",card); stL.Size=UDim2.new(1,-118,0,12); stL.Position=UDim2.new(0,52,0,43)
    stL.BackgroundTransparency=1; stL.Text="Siap di-load"
    stL.TextColor3=DIM; stL.TextSize=8; stL.Font=Enum.Font.Gotham
    stL.TextXAlignment=Enum.TextXAlignment.Left

    -- LOAD BTN
    local lb=Instance.new("TextButton",card)
    lb.Size=UDim2.new(0,54,0,44); lb.Position=UDim2.new(1,-60,0,6)
    lb.BackgroundColor3=GRN2; lb.TextColor3=Color3.fromRGB(195,255,215)
    lb.Text="LOAD"; lb.TextSize=12; lb.Font=Enum.Font.GothamBold; lb.BorderSizePixel=0
    Instance.new("UICorner",lb).CornerRadius=UDim.new(0,8)

    -- Hover
    card.MouseEnter:Connect(function()
        TweenService:Create(card,TweenInfo.new(0.08),{BackgroundColor3=PNL3}):Play(); cSK.Color=ec
    end)
    card.MouseLeave:Connect(function()
        TweenService:Create(card,TweenInfo.new(0.08),{BackgroundColor3=PNL2}):Play(); cSK.Color=STR
    end)

    -- LOAD ACTION
    lb.MouseButton1Click:Connect(function()
        if busy then return end
        busy=true; lb.Text="⏳"; lb.BackgroundColor3=Color3.fromRGB(40,42,60); lb.TextColor3=TXT
        stL.Text="⏳ Loading..."; stL.TextColor3=GOLD
        setProgress(0.15); setStatus("⏳  "..f.name.."...",GOLD)

        task.spawn(function()
            setProgress(0.4)
            local ok,count,ht,method=loadFile(f.path,fixTexOn)
            setProgress(1)
            if ok and count>0 then
                stL.Text="✅ "..count.." obj"..(ht and " 🌍" or "")..(fixTexOn and " 🎨" or "")
                stL.TextColor3=GRN
                setStatus("✅  "..count.." obj — posisi & tekstur PERSIS 💯",GRN)
                wSK.Color=GRN; lb.Text="✅"; lb.BackgroundColor3=Color3.fromRGB(15,110,45); cSK.Color=GRN
                print("[MUP v2] ✅ "..count.." obj | "..tostring(method).." | "..f.path)
                task.wait(3); wSK.Color=GRN2; cSK.Color=STR
            else
                stL.Text="❌ Gagal"; stL.TextColor3=RED
                setStatus("❌  Gagal load: "..f.name,RED)
                wSK.Color=RED; lb.Text="❌"; lb.BackgroundColor3=Color3.fromRGB(80,15,15)
                task.wait(2); wSK.Color=GRN2
            end
            lb.Text="LOAD"; lb.BackgroundColor3=GRN2; lb.TextColor3=Color3.fromRGB(195,255,215); busy=false
        end)
    end)
end

-- BUILD LIST
local function buildList()
    for _,c in ipairs(sc:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    setProgress(0)
    local files=scanAll()
    if #files==0 then
        local e=Instance.new("Frame",sc); e.Size=UDim2.new(1,0,0,70); e.BackgroundColor3=PNL2
        e.BorderSizePixel=0; e.LayoutOrder=1; Instance.new("UICorner",e).CornerRadius=UDim.new(0,8)
        local eL=Instance.new("TextLabel",e); eL.Size=UDim2.new(1,-16,1,0); eL.Position=UDim2.new(0,8,0,0)
        eL.BackgroundTransparency=1; eL.Text="📭  Tidak ada file\nJalanin CopyMap v5 dulu!"
        eL.TextColor3=Color3.fromRGB(150,90,45); eL.TextSize=9; eL.Font=Enum.Font.Gotham
        eL.TextWrapped=true; eL.TextXAlignment=Enum.TextXAlignment.Center
        setStatus("⚠️  Tidak ada file — jalankan CopyMap v5!",GOLD)
        rBtn.Text="🔄 Refresh"; return
    end
    for i,f in ipairs(files) do makeCard(f,i) end
    setStatus("📦  "..#files.." file — klik LOAD!",GRN)
    rBtn.Text="🔄 Refresh"
    setProgress(0)
end

rBtn.MouseButton1Click:Connect(function()
    if busy then return end
    rBtn.Text="⏳"; setStatus("🔄 Scanning...",GOLD)
    task.spawn(function() buildList(); rBtn.Text="🔄 Refresh" end)
end)

task.delay(0.2,function() task.spawn(buildList) end)
setStatus("📁  Scanning...",GOLD)
print("[MapUploader SL v2.0] By gixss | FREE 100%")
