--// DRAGON - OUTFIT ONLY
--// เก็บเฉพาะระบบ UI ชุดแต่งตัวและฟังก์ชันที่เกี่ยวข้องจากไฟล์ต้นฉบับ

local Players = game:GetService("Players")
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Window = WindUI:CreateWindow({
    Title = "DRAGON HUB",
    Icon = "",
    IconSize = 40,
    Folder = "MyTestHub",
    Size = UDim2.fromOffset(500, 400),
    Theme = "Dark",
    Transparent = true,
})

local OutfitTab = Window:Tab({ Title = "ชุดแต่งตัว", Icon = "shirt" })
pcall(function() Window:SelectTab(1) end)

    do
        local InsertService      = game:GetService("InsertService")
        local AssetService       = game:GetService("AssetService")
        local MarketplaceService = game:GetService("MarketplaceService")
        local idText = ""
        local busy = false

        local BODY_PROPS = {
            [17] = "Head", [79] = "Head", [27] = "Torso", [28] = "RightArm",
            [29] = "LeftArm", [30] = "LeftLeg", [31] = "RightLeg",
            [11] = "Shirt", [12] = "Pants", [2] = "GraphicTShirt", [18] = "Face",
        }
        local CLASSIC = { [11] = "Shirt", [12] = "Pants", [2] = "ShirtGraphic" }

        -- ปิดการแจ้งเตือนของแท็บชุดแต่งตัวทั้งหมด (ฟังก์ชันว่าง)
        local function outfitNotify(text)
        end

        -- แจ้งเหตุผลเวลาใส่ไม่ได้ (เปิด/ปิดได้ที่สวิตช์ "แสดงเหตุผลที่ใส่ไม่ได้")
        local debugOn = true
        local function dbg(text)
            if not debugOn then return end
            pcall(function()
                WindUI:Notify({ Title = "DRAGON", Content = tostring(text), Duration = 6 })
            end)
        end

        -- เรียกฟังก์ชันพร้อมเวลาสูงสุด กันค้างตอนโหลดไอเท็ม (ไม่งั้น busy ค้างแล้วใส่อะไรไม่ได้อีก)
        local function callTimeout(sec, fn)
            local done, ok, res = false, false, nil
            task.spawn(function()
                ok, res = pcall(fn)
                done = true
            end)
            local t = 0
            while not done and t < sec do
                task.wait(0.1)
                t += 0.1
            end
            if not done then return false, "timeout" end
            return ok, res
        end

        local function getHumanoid()
            local char = Players.LocalPlayer.Character
            return char and char:FindFirstChildOfClass("Humanoid")
        end

        -- โหลดโมเดลจากไอดี: GetObjects ก่อน (ฝั่งไคลเอนต์ใช้ได้ดีกว่า) ถ้าไม่ได้ลอง LoadAsset
        local function loadModel(id)
            local ok, objs = callTimeout(10, function()
                return game:GetObjects("rbxassetid://" .. id)
            end)
            if ok and type(objs) == "table" and objs[1] then
                local holder = Instance.new("Model")
                for _, o in ipairs(objs) do o.Parent = holder end
                return holder
            end
            local ok2, model = callTimeout(10, function() return InsertService:LoadAsset(id) end)
            if ok2 and typeof(model) == "Instance" then return model end
            return nil
        end

        -- สำรองสุดท้ายของหน้า: ตั้ง Texture ของ Decal ตรง ๆ ด้วยไอดี (ไม่ต้องโหลดโมเดล)
        local function applyFaceByTexture(id)
            local char = Players.LocalPlayer.Character
            local head = char and char:FindFirstChild("Head")
            if not head then return false end
            local decal
            for _, d in ipairs(head:GetChildren()) do
                if d:IsA("Decal") and d.Name:lower() == "face" then decal = d break end
            end
            if not decal then
                decal = Instance.new("Decal")
                decal.Name = "face"
                decal.Face = Enum.NormalId.Front
                decal.Parent = head
            end
            return pcall(function() decal.Texture = "rbxassetid://" .. id end)
        end

        -- ใส่หน้าด้วยมือ: เอา Decal จากโมเดลไปแปะที่หัวตรง ๆ (ใช้ได้แม้ ApplyDescription ไม่ยอมเปลี่ยนหน้า)
        local function applyFaceFromModel(model)
            local char = Players.LocalPlayer.Character
            local head = char and char:FindFirstChild("Head")
            local decal = model and model:FindFirstChildWhichIsA("Decal", true)
            if not (head and decal) then return false end
            for _, d in ipairs(head:GetChildren()) do
                if d:IsA("Decal") and d.Name:lower() == "face" then d:Destroy() end
            end
            local new = decal:Clone()
            new.Name = "face"
            new.Face = Enum.NormalId.Front
            new.Transparency = 0
            new.Parent = head
            -- หัว Dynamic Head จะซ่อนหน้าธรรมดา ต้องทำให้หัวแสดง Decal ได้
            pcall(function() head.Transparency = 0 end)
            return true
        end

        -- หา "หัว" ในโมเดลที่โหลดมา (หัวธรรมดา / Dynamic Head)
        local function findHeadSource(model)
            if not model then return nil end
            local h = model:FindFirstChild("Head", true)
            if h and (h:IsA("MeshPart") or h:IsA("BasePart")) then return h end
            for _, d in ipairs(model:GetDescendants()) do
                if d:IsA("MeshPart") and d.Name ~= "Handle" and d.MeshId ~= "" then return d end
            end
            return nil
        end

        -- ใส่หัวด้วยมือ: สลับ "ชิ้นหัว" ทั้งชิ้น (MeshId เขียนทับตรง ๆ ไม่ได้ฝั่งไคลเอนต์)
        local function swapHeadPart(char, src)
            local old = char:FindFirstChild("Head")
            if not (old and src and src:IsA("BasePart")) then return false end
            local newHead = src:Clone()
            newHead.Name = "Head"
            newHead.Anchored = false
            newHead.CanCollide = false
            newHead.Transparency = 0
            newHead.CFrame = old.CFrame
            -- ย้ายตัวเชื่อมคอ/ที่ติดแอ็กเซสซอรี่จากหัวเดิม
            for _, c in ipairs(old:GetChildren()) do
                if c:IsA("Motor6D") or c:IsA("Attachment") then
                    local dup = newHead:FindFirstChild(c.Name)
                    if dup and dup.ClassName == c.ClassName then dup:Destroy() end
                    c.Parent = newHead
                end
            end
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("Motor6D") or d:IsA("Weld") or d:IsA("WeldConstraint") then
                    if d.Part0 == old then d.Part0 = newHead end
                    if d.Part1 == old then d.Part1 = newHead end
                end
            end
            -- หัว R6 แบบ SpecialMesh: เอา Decal หน้าเดิมมาใส่ถ้าหัวใหม่ไม่มี
            if not newHead:FindFirstChildWhichIsA("Decal") then
                for _, c in ipairs(old:GetChildren()) do
                    if c:IsA("Decal") then c.Parent = newHead end
                end
            end
            newHead.Parent = char
            old:Destroy()
            return true
        end

        local function applyHeadFromModel(model)
            local char = Players.LocalPlayer.Character
            local src = findHeadSource(model)
            if not (char and src) then return false end
            local changed = false

            local head = char:FindFirstChild("Head")
            if head and src:IsA("MeshPart") and head:IsA("MeshPart") then
                -- ลองเปลี่ยนเมชตรง ๆ ก่อน (บางตัวรันเนอร์ทำได้) แล้วเช็กว่าเปลี่ยนจริง
                pcall(function() head.MeshId = src.MeshId end)
                if head.MeshId == src.MeshId then
                    changed = true
                    pcall(function() head.TextureID = src.TextureID end)
                    pcall(function() head.Size = src.Size end)
                end
            end
            if not changed then
                changed = swapHeadPart(char, src)
            end
            head = char:FindFirstChild("Head")
            if not head then return changed end

            for _, c in ipairs(src:GetChildren()) do
                if c:IsA("SurfaceAppearance") or c:IsA("FaceControls") or c:IsA("WrapTarget")
                    or c:IsA("WrapLayer") or c:IsA("Decal") then
                    if c.Parent ~= head and not head:FindFirstChild(c.Name) then
                        for _, old in ipairs(head:GetChildren()) do
                            if old.ClassName == c.ClassName then old:Destroy() end
                        end
                        pcall(function() c:Clone().Parent = head end)
                    end
                end
            end
            pcall(function() head.Transparency = 0 end)
            return changed
        end

        -- ทางสำรองเมื่อดึงข้อมูลไอเท็มไม่ได้ (404): ลองยัดไอดีเป็น Head / Face ผ่าน ApplyDescription แล้วเช็กผล
        local function blindApply(id)
            local hum = getHumanoid()
            if not hum then return false end
            for _, prop in ipairs({ "Head", "Face" }) do
                local okD, desc = pcall(function() return hum:GetAppliedDescription() end)
                if okD and desc then
                    local before = desc[prop]
                    desc[prop] = id
                    callTimeout(12, function() hum:ApplyDescription(desc) end)
                    local okV, applied = pcall(function() return hum:GetAppliedDescription()[prop] end)
                    if okV and applied == id then return true, prop end
                    -- ไม่ติด: คืนค่าเดิม
                    pcall(function()
                        local d2 = hum:GetAppliedDescription()
                        d2[prop] = before
                        hum:ApplyDescription(d2)
                    end)
                end
            end
            return false
        end

        -- ใส่ไอเท็ม 1 ชิ้น คืนค่า true หรือ false + เหตุผล
        local function wearAsset(id, depth)
            depth = depth or 0
            local hum = getHumanoid()
            if not hum then return false, "ไม่พบตัวละคร" end

            local okInfo, info = callTimeout(6, function()
                return MarketplaceService:GetProductInfo(id, Enum.InfoType.Asset)
            end)
            local typeId = okInfo and type(info) == "table" and info.AssetTypeId or nil
            if not typeId then
                dbg("ดึงประเภทไอเท็ม " .. id .. " ไม่ได้ (" .. tostring(info) .. ") จะลองเดาจากโมเดล")
            end

            -- ส่วนร่างกาย / เสื้อ / กางเกง / หน้า
            local prop = typeId and BODY_PROPS[typeId]
            if prop then
                local descOk, descVerified = false, false
                local okD, desc = pcall(function() return hum:GetAppliedDescription() end)
                if okD and desc then
                    desc[prop] = id
                    descOk = callTimeout(12, function() hum:ApplyDescription(desc) end)
                    -- เช็กว่าเกมรับค่าจริงไหม
                    pcall(function()
                        descVerified = hum:GetAppliedDescription()[prop] == id
                    end)
                end
                -- หน้า: แปะ Decal ทับด้วยมืออีกที เผื่อเกม/หัวไดนามิกไม่แสดงหน้าที่ใส่
                if typeId == 18 then
                    local m = loadModel(id)
                    local faceOk = m and applyFaceFromModel(m)
                    if m then pcall(function() m:Destroy() end) end
                    if faceOk or descVerified then return true, nil, "body" end
                    -- โหลดโมเดลไม่ได้และเกมไม่รับค่า: ลองตั้ง Texture ตรง ๆ
                    if applyFaceByTexture(id) then return true, nil, "body" end
                    return false, "ใส่หน้าไม่ได้ (type=18, apply=" .. tostring(descOk)
                        .. ", เกมรับค่า=" .. tostring(descVerified) .. ", โหลดโมเดล=" .. tostring(m ~= nil) .. ")"
                end
                -- หัว: ApplyDescription ผ่านแต่เกมมักไม่เปลี่ยนให้จริง จึงใส่ทับด้วยมืออีกที
                if prop == "Head" then
                    local m = loadModel(id)
                    local headOk = m and applyHeadFromModel(m)
                    if m then pcall(function() m:Destroy() end) end
                    if headOk or descVerified then return true, nil, "body" end
                    return false, "ใส่หัวไม่ได้ (type=" .. tostring(typeId) .. ", apply=" .. tostring(descOk)
                        .. ", เกมรับค่า=" .. tostring(descVerified) .. ", โหลดโมเดล=" .. tostring(m ~= nil) .. ")"
                end
                if descOk then return true, nil, "body" end
                local cls = CLASSIC[typeId]
                if cls then
                    local m = loadModel(id)
                    local item = m and m:FindFirstChildWhichIsA(cls, true)
                    local char = Players.LocalPlayer.Character
                    if item and char then
                        for _, old in ipairs(char:GetChildren()) do
                            if old:IsA(cls) then old:Destroy() end
                        end
                        item.Parent = char
                        pcall(function() m:Destroy() end)
                        return true, item
                    end
                    if m then pcall(function() m:Destroy() end) end
                end
                return false, "ประเภท " .. tostring(typeId) .. " เกมไม่ให้เปลี่ยน"
            end

            -- แอ็กเซสซอรี่ / เสื้อผ้าเลเยอร์
            local model = loadModel(id)
            if not typeId and not model then
                local okB2, whichProp = blindApply(id)
                if okB2 then return true, nil, "body" end
            end
            local acc = model and model:FindFirstChildWhichIsA("Accessory", true)
            if acc then
                acc.Parent = nil
                local char = Players.LocalPlayer.Character
                local okAdd = pcall(function() hum:AddAccessory(acc) end)
                pcall(function() model:Destroy() end)
                if not okAdd then
                    pcall(function() acc.Parent = char end)
                end
                -- เช็กว่าติดตัวจริงไหม ถ้าไม่ติด (ไม่มี weld) ให้ติดเองด้วยมือ
                task.wait(0.15)
                local handle = acc:FindFirstChild("Handle")
                if not (char and acc:IsDescendantOf(char) and handle) then
                    return false, "ไอเท็มหลุดออกจากตัว (เกมลบทิ้ง)"
                end
                local welded = handle:FindFirstChildWhichIsA("Weld", true)
                    or handle:FindFirstChildWhichIsA("WeldConstraint", true)
                if not welded then
                    local att = handle:FindFirstChildOfClass("Attachment")
                    local target
                    if att then
                        for _, d in ipairs(char:GetDescendants()) do
                            if d:IsA("Attachment") and d.Name == att.Name and d.Parent ~= handle then
                                target = d
                                break
                            end
                        end
                    end
                    if att and target then
                        pcall(function()
                            handle.Anchored = false
                            local w = Instance.new("Weld")
                            w.Name = "AccessoryWeld"
                            w.Part0 = target.Parent
                            w.Part1 = handle
                            w.C0 = target.CFrame
                            w.C1 = att.CFrame
                            w.Parent = handle
                        end)
                    else
                        return false, "ไม่มีจุดติดบนตัว (อาจเป็นเสื้อผ้าเลเยอร์ที่ตัวละครนี้ไม่รองรับ)"
                    end
                end
                pcall(function() handle.Transparency = 0 end)
                return true, acc
            end
            -- ถ้า GetProductInfo พลาดแต่โมเดลเป็น Decal (หน้า) ให้ใส่เป็นหน้า
            if model and model:FindFirstChildWhichIsA("Decal", true) and applyFaceFromModel(model) then
                pcall(function() model:Destroy() end)
                return true, nil, "body"
            end
            -- ถ้า GetProductInfo พลาดแต่โมเดลมีหัว (MeshPart ชื่อ Head) ให้ใส่เป็นหัว
            if model and model:FindFirstChild("Head", true) and applyHeadFromModel(model) then
                pcall(function() model:Destroy() end)
                return true, nil, "body"
            end
            if model then pcall(function() model:Destroy() end) end

            -- ลองเป็นบันเดิล: ใส่ทุกชิ้นข้างใน (หัว/หน้า/แขนขา/แอ็กเซสซอรี่) ไม่ใช่แค่ UserOutfit
            local okB, details = callTimeout(8, function() return AssetService:GetBundleDetailsAsync(id) end)
            if okB and type(details) == "table" and depth < 2 then
                local anyOk, reasons = false, {}
                -- 1) ชุดสำเร็จรูปของบันเดิล (ถ้ามี)
                for _, item in ipairs(details.Items or {}) do
                    if item.Type == "UserOutfit" then
                        local okO, d = pcall(function()
                            return Players:GetHumanoidDescriptionFromOutfitId(item.Id)
                        end)
                        if okO and d and pcall(function() hum:ApplyDescription(d) end) then
                            anyOk = true
                        end
                    end
                end
                -- 2) ไอเท็มทีละชิ้น (บันเดิลหัว/หน้ามักเป็นชนิดนี้)
                for _, item in ipairs(details.Items or {}) do
                    if item.Type == "Asset" and tonumber(item.Id) then
                        local g, why = wearAsset(tonumber(item.Id), depth + 1)
                        if g then
                            anyOk = true
                        else
                            table.insert(reasons, tostring(item.Id) .. ": " .. tostring(why))
                        end
                        task.wait(0.2)
                    end
                end
                if anyOk then return true, nil, "body" end
                return false, "ใส่บันเดิลไม่ได้ (" .. table.concat(reasons, " | ") .. ")"
            end
            if not typeId and applyFaceByTexture(id) then
                dbg("ไม่พบข้อมูลไอเท็ม ลองตั้งเป็นรูปหน้าตรง ๆ แล้ว (ถ้าไม่เห็นหน้า แปลว่าไอดีนี้ไม่ใช่ไอดีไอเท็มหน้า/หัว)")
                return true, nil, "body"
            end
            return false, "ไม่พบไอดีนี้ / โหลดโมเดลไม่ได้ (type=" .. tostring(typeId) .. ", โหลดโมเดล=" .. tostring(model ~= nil) .. ")"
        end

        -- จำชุดที่ใส่สำเร็จไว้ เพื่อใส่ซ้ำเมื่อตาย/เกิดใหม่/ของหลุด
        local wornIds, wornObjs, wornKind = {}, {}, {}
        local keepOn = true

        local function remember(id, obj, kind)
            if not table.find(wornIds, id) then table.insert(wornIds, id) end
            wornObjs[id] = obj
            wornKind[id] = kind
        end

        local function wearAll(textOverride)
            if busy then return end
            local ids = {}
            local source = type(textOverride) == "string" and textOverride or idText
            for num in tostring(source):gmatch("%d+") do
                table.insert(ids, tonumber(num))
            end
            if #ids == 0 then
                outfitNotify("กรุณาใส่ไอดีก่อน")
                return
            end
            busy = true
            local okCount, fails = 0, {}
            local okRun, errRun = pcall(function()
                for _, id in ipairs(ids) do
                    local good, why, kind = wearAsset(id)
                    if good then
                        okCount += 1
                        remember(id, typeof(why) == "Instance" and why or nil, kind)
                    else
                        table.insert(fails, id .. " (" .. tostring(why) .. ")")
                    end
                    task.wait(0.2)
                end
            end)
            busy = false
            if not okRun then
                table.insert(fails, "error: " .. tostring(errRun))
            end
            if #fails == 0 then
                dbg("ใส่แล้ว " .. okCount .. " ชิ้น")
            else
                dbg("ใส่ได้ " .. okCount .. " ชิ้น ไม่ได้: " .. table.concat(fails, ", "))
            end
        end

        -- ใส่ชุดที่จำไว้กลับมา
        --   onlyMissing = false : ใส่ใหม่ทั้งหมด (ใช้ตอนเกิดใหม่)
        --   onlyMissing = true  : ใส่เฉพาะชิ้นที่หลุดออกจากตัว
        local restoring = false
        local function restoreWorn(onlyMissing)
            if restoring or busy or not keepOn or #wornIds == 0 then return nil end
            local char = Players.LocalPlayer.Character
            local hum = getHumanoid()
            if not char or not hum or hum.Health <= 0 then return nil end
            local okN, tryN = 0, 0
            restoring = true
            pcall(function()
            -- ส่วนร่างกาย/บันเดิลต้องมาก่อน ไม่งั้น ApplyDescription จะล้างแอ็กเซสซอรี่ที่เพิ่มไว้
            for pass = 1, 2 do
                for _, id in ipairs(wornIds) do
                    local isBody = wornKind[id] == "body"
                    if (pass == 1) == isBody then
                        local obj = wornObjs[id]
                        local missing = (not obj) or (not obj.Parent) or (not obj:IsDescendantOf(char))
                        if (not onlyMissing and true) or (onlyMissing and obj ~= nil and missing) then
                            tryN += 1
                            local good, ret = wearAsset(id)
                            if good then
                                okN += 1
                                wornObjs[id] = typeof(ret) == "Instance" and ret or nil
                            end
                            task.wait(0.15)
                        end
                    end
                end
            end
            end)
            restoring = false
            return okN, tryN
        end

        -- เกิดใหม่หลังตาย: รอเกมโหลดหน้าตาตัวละครเสร็จ แล้วใส่ชุดกลับให้ + เช็กซ้ำหลายรอบ
        Players.LocalPlayer.CharacterAdded:Connect(function(char)
            if not keepOn or #wornIds == 0 then return end
            task.spawn(function()
                local lp = Players.LocalPlayer
                char:WaitForChild("Humanoid", 10)
                char:WaitForChild("HumanoidRootPart", 10)
                local loaded = false
                local conn = lp.CharacterAppearanceLoaded:Connect(function() loaded = true end)
                local waited = 0
                while not loaded and waited < 3 do
                    task.wait(0.2)
                    waited += 0.2
                end
                conn:Disconnect()
                task.wait(0.3)
                if lp.Character ~= char then return end
                local okN, tryN = restoreWorn(false)
                if okN then
                    outfitNotify("ใส่ชุดกลับแล้ว " .. okN .. "/" .. tryN .. " ชิ้น")
                else
                    outfitNotify("ใส่ชุดกลับไม่ได้ (ระบบกำลังทำงานอยู่ หรือตัวละครยังไม่พร้อม)")
                end
                -- เผื่อเกมใส่ชุดทับ/ลบของทีหลัง ลองเช็กของที่หายอีก 3 รอบ
                for _, delay in ipairs({ 1.5, 2, 3 }) do
                    task.wait(delay)
                    if lp.Character ~= char then return end
                    restoreWorn(true)
                end
            end)
        end)

        -- ตัวเฝ้า: ถ้าของหลุดจากตัวระหว่างเล่น ใส่กลับให้ทุก 2 วินาที
        task.spawn(function()
            while true do
                task.wait(2)
                pcall(restoreWorn, true)
            end
        end)

        OutfitTab:Section({ Title = "ใส่ไอเท็มด้วยไอดี" })

        OutfitTab:Input({
            Title = "ไอดี",
            Desc = "ใส่ไอดีแล้วกด Enter ใส่ทันที (หลายไอดีคั่นด้วยเว้นวรรค)",
            Placeholder = "ID",
            Callback = function(text)
                text = tostring(text or "")
                if text == idText then return end   -- กันใส่ซ้ำเมื่อข้อความไม่เปลี่ยน
                idText = text
                if idText:find("%d") then
                    task.spawn(wearAll)
                end
            end,
        })

        OutfitTab:Button({
            Title = "ใส่เลย",
            Desc = "ใส่ไอดีที่กรอกไว้อีกครั้ง",
            Callback = function()
                task.spawn(wearAll)
            end,
        })

        OutfitTab:Section({ Title = "กันชุดหาย" })

        OutfitTab:Toggle({
            Title = "ใส่ชุดซ้ำอัตโนมัติ",
            Desc = "ตายหรือเกิดใหม่แล้วใส่ชุดกลับให้ และใส่ใหม่ถ้าของหลุดจากตัว",
            Default = true,
            Callback = function(state)
                keepOn = state
            end,
        })

        OutfitTab:Toggle({
            Title = "แสดงเหตุผลที่ใส่ไม่ได้",
            Desc = "ขึ้นข้อความแจ้งผลหลังใส่ (ปิดได้ถ้าไม่ต้องการ)",
            Default = true,
            Callback = function(state)
                debugOn = state
            end,
        })

        OutfitTab:Button({
            Title = "ล้างชุดที่จำไว้",
            Desc = "ลืมชุดที่ใส่ไว้ จะไม่ใส่ซ้ำให้อีก (ของที่ติดตัวอยู่ไม่ถูกถอด)",
            Callback = function()
                wornIds, wornObjs, wornKind = {}, {}, {}
                outfitNotify("ล้างชุดที่จำไว้แล้ว")
            end,
        })

        --------------------------------------------------
        -- ระบบบันทึกชุด: ตั้งชื่อ + เก็บไอดีไว้ในไฟล์ DRAGON_outfits.json
        --------------------------------------------------
        local HttpService = game:GetService("HttpService")
        local SAVE_FILE = "DRAGON_outfits.json"
        local savedOutfits = {}     -- [ชื่อ] = "ไอดี ไอดี ไอดี"
        local nameText = ""
        local selectedName = nil

        pcall(function()
            if isfile and isfile(SAVE_FILE) then
                local data = HttpService:JSONDecode(readfile(SAVE_FILE))
                if type(data) == "table" then savedOutfits = data end
            end
        end)

        local function persistOutfits()
            local ok = pcall(function()
                writefile(SAVE_FILE, HttpService:JSONEncode(savedOutfits))
            end)
            return ok
        end

        local function outfitNames()
            local names = {}
            for name in pairs(savedOutfits) do table.insert(names, name) end
            table.sort(names)
            return names
        end

        local EMPTY_LABEL = "(ยังไม่มีชุดที่บันทึก)"
        local function dropdownValues()
            local names = outfitNames()
            if #names == 0 then names = { EMPTY_LABEL } end
            return names
        end

        OutfitTab:Section({ Title = "บันทึกชุด" })

        OutfitTab:Input({
            Title = "ชื่อชุด",
            Desc = "ตั้งชื่อให้ชุดที่จะบันทึก (ชื่อซ้ำจะทับของเดิม)",
            Placeholder = "เช่น เจ้าหญิงไดโน",
            Callback = function(text)
                nameText = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
            end,
        })

        local savedDropdown

        local function refreshDropdown(selectName)
            local values = dropdownValues()
            selectedName = selectName or values[1]
            if selectedName == EMPTY_LABEL then selectedName = nil end
            pcall(function() savedDropdown:Refresh(values) end)
            pcall(function() savedDropdown:Select(selectedName or values[1]) end)
        end

        OutfitTab:Button({
            Title = "บันทึกชุด",
            Desc = "เก็บไอดีที่กรอกไว้ในช่อง \"ไอดี\" ด้านบน ไว้ใต้ชื่อนี้",
            Callback = function()
                local ids = {}
                for num in tostring(idText):gmatch("%d+") do table.insert(ids, num) end
                if #ids == 0 then
                    outfitNotify("ยังไม่มีไอดีให้บันทึก ใส่ไอดีในช่อง ไอดี ก่อน")
                    return
                end
                local name = nameText
                if name == "" then
                    local n = #outfitNames() + 1
                    name = "ชุด " .. n
                    while savedOutfits[name] do n += 1; name = "ชุด " .. n end
                end
                local existed = savedOutfits[name] ~= nil
                savedOutfits[name] = table.concat(ids, " ")
                local okSave = persistOutfits()
                refreshDropdown(name)
                outfitNotify((existed and "อัปเดตชุด " or "บันทึกชุด ") .. name
                    .. " (" .. #ids .. " ไอดี)"
                    .. (okSave and "" or " | เก็บในไฟล์ไม่ได้ จะหายเมื่อปิดสคริปต์"))
            end,
        })

        OutfitTab:Section({ Title = "ชุดที่บันทึกไว้" })

        local initial = dropdownValues()
        selectedName = (initial[1] ~= EMPTY_LABEL) and initial[1] or nil
        savedDropdown = OutfitTab:Dropdown({
            Title = "เลือกชุด",
            Desc = "เลือกชุดที่เคยบันทึกไว้",
            Values = initial,
            Value = initial[1],
            Callback = function(option)
                if type(option) == "table" then option = option.Title or option[1] end
                if option == EMPTY_LABEL then option = nil end
                selectedName = option
            end,
        })

        OutfitTab:Button({
            Title = "ใส่ชุดที่เลือก",
            Desc = "ใส่ไอดีทั้งหมดของชุดที่เลือกไว้",
            Callback = function()
                local ids = selectedName and savedOutfits[selectedName]
                if not ids then
                    outfitNotify("ยังไม่ได้เลือกชุด")
                    return
                end
                task.spawn(wearAll, ids)
            end,
        })

        OutfitTab:Button({
            Title = "ลบชุดที่เลือก",
            Desc = "ลบชุดที่เลือกออกจากรายการที่บันทึกไว้",
            Callback = function()
                if not (selectedName and savedOutfits[selectedName]) then
                    outfitNotify("ยังไม่ได้เลือกชุด")
                    return
                end
                local gone = selectedName
                savedOutfits[gone] = nil
                persistOutfits()
                refreshDropdown(nil)
                outfitNotify("ลบชุด " .. gone .. " แล้ว")
            end,
        })

        --------------------------------------------------
        -- หัวหาย (ซ่อนเฉพาะหัวเท่านั้น)
        --  - ซ่อนแค่ชิ้น Head (รวมหน้าที่แปะอยู่บนหัว) เฉพาะในเครื่องเรา
        --  - ไม่แตะส่วนอื่นเลย: ลำตัว แขน ขา คอ ผม หมวก แอ็กเซสซอรี่ ยังอยู่ครบ
        --  - ตั้งซ้ำทุกเฟรมกันเกมรีเซ็ตกลับ และเกิดใหม่/เปลี่ยนชุดแล้วหัวใหม่ก็ถูกซ่อนต่อเอง
        --  - ปิดสวิตช์แล้วหัวกลับมาเหมือนเดิม
        --  - เห็นเฉพาะในเครื่องเรา คนอื่นยังเห็นหัวปกติ
        --------------------------------------------------
        local RunService = game:GetService("RunService")

        local headHideEnabled = false
        local headHideConn
        local hiddenHead   -- ชิ้นหัวที่ถูกซ่อนอยู่ตอนนี้

        local function restoreHead()
            if hiddenHead and hiddenHead.Parent then
                pcall(function() hiddenHead.LocalTransparencyModifier = 0 end)
            end
            hiddenHead = nil
        end

        local function startHeadHide()
            if headHideConn then return end
            headHideConn = RunService.RenderStepped:Connect(function()
                if not headHideEnabled then return end
                local char = Players.LocalPlayer.Character
                local head = char and char:FindFirstChild("Head")
                if not (head and head:IsA("BasePart")) then return end

                -- หัวถูกเปลี่ยนชิ้น (เกิดใหม่ / ใส่หัวใหม่) -> คืนชิ้นเก่า แล้วซ่อนชิ้นใหม่
                if hiddenHead ~= head then
                    restoreHead()
                    hiddenHead = head
                end
                if head.LocalTransparencyModifier ~= 1 then
                    head.LocalTransparencyModifier = 1
                end
            end)
        end

        local function stopHeadHide()
            if headHideConn then
                headHideConn:Disconnect()
                headHideConn = nil
            end
            restoreHead()
        end

        OutfitTab:Section({ Title = "ปรับแต่งร่างกาย" })

        OutfitTab:Toggle({
            Title = "หัวหาย",
            Desc = "ซ่อนเฉพาะหัว ส่วนอื่นอยู่ครบ (เห็นเฉพาะในเครื่องเรา)",
            Default = false,
            Callback = function(state)
                headHideEnabled = state
                if state then
                    startHeadHide()
                else
                    stopHeadHide()
                end
            end,
        })
    end


--------------------------------------------------
-- แตะ 3 นิ้ว 2 ครั้ง เพื่อเปิด/ปิด UI
--  - แตะ 3 นิ้วพร้อมกันแล้วยกขึ้นเร็วๆ นับเป็น 1 ครั้ง
--  - แตะ 3 นิ้วอีกครั้งภายใน 0.6 วินาที -> สลับเปิด/ปิด UI
--  - เริ่มสคริปต์มา UI จะถูกซ่อนไว้ก่อน (ถ้าซ่อนไม่สำเร็จ UI จะค้างเปิดไว้ แล้วแตะเพื่อปิดได้)
--------------------------------------------------
do
    local UserInputService = game:GetService("UserInputService")

    local TAP_MAX_TIME   = 0.35   -- ค้างนิ้วนานสุดต่อ 1 แตะ (วินาที)
    local DOUBLE_WINDOW  = 0.6    -- ระยะห่างสูงสุดระหว่างสองแตะ (วินาที)

    local uiVisible = true

    local function setUI(show)
        local ok = pcall(function()
            if show then Window:Open() else Window:Close() end
        end)
        if ok then uiVisible = show end
    end

    local touches = {}        -- [InputObject] = true นิ้วที่แตะอยู่
    local touchCount = 0
    local tapStart = nil      -- เวลาที่นิ้วที่ 3 แตะลง
    local lastTap = 0

    UserInputService.TouchStarted:Connect(function(input)
        if not touches[input] then
            touches[input] = true
            touchCount = touchCount + 1
        end
        if touchCount >= 3 and not tapStart then
            tapStart = os.clock()
        end
    end)

    UserInputService.TouchEnded:Connect(function(input)
        if touches[input] then
            touches[input] = nil
            touchCount = math.max(0, touchCount - 1)
        end
        if touchCount == 0 and tapStart then
            local now = os.clock()
            local held = now - tapStart
            tapStart = nil
            if held <= TAP_MAX_TIME then
                if now - lastTap <= DOUBLE_WINDOW then
                    lastTap = 0
                    setUI(not uiVisible)
                else
                    lastTap = now
                end
            else
                lastTap = 0
            end
        end
    end)

    -- ซ่อน UI ตอนเริ่ม (รอให้ UI สร้างเสร็จก่อน)
    task.delay(0.5, function() setUI(false) end)
end
