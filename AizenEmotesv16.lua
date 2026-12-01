local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "AizenEmotes"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

-- ========== Helpers ==========
local function getHumanoid()
    local char = player.Character or player.CharacterAdded:Wait()
    return char:WaitForChild("Humanoid")
end

local function corner(obj, r)
    local c = Instance.new("UICorner", obj)
    c.CornerRadius = UDim.new(0, r or 8)
end

-- ========== Head tag ==========
local function addHeadTag(char)
    local head = char:WaitForChild("Head", 5)
    if not head then return end
    local old = head:FindFirstChild("AizenTag")
    if old then old:Destroy() end

    local bb = Instance.new("BillboardGui")
    bb.Name = "AizenTag"
    bb.Adornee = head
    bb.Size = UDim2.new(0, 164, 0, 30)
    bb.StudsOffset = Vector3.new(0, 2.7, 0)
    bb.AlwaysOnTop = true
    bb.Parent = head

    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(1, 0, 1, 0)
    pill.BackgroundColor3 = Color3.fromRGB(16, 13, 25)
    pill.BackgroundTransparency = 0.18
    pill.BorderSizePixel = 0
    pill.Parent = bb
    corner(pill, 15)

    local pStroke = Instance.new("UIStroke", pill)
    pStroke.Color = Color3.fromRGB(175, 95, 255)
    pStroke.Thickness = 1.4
    pStroke.Transparency = 0.15

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -12, 1, 0)
    lbl.Position = UDim2.new(0, 6, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = "✦ AIZEN PANEL"
    lbl.Font = Enum.Font.GothamBlack
    lbl.TextSize = 13
    lbl.TextColor3 = Color3.fromRGB(220, 185, 255)
    lbl.TextStrokeColor3 = Color3.fromRGB(25, 10, 45)
    lbl.TextStrokeTransparency = 0.4
    lbl.Parent = pill
end

-- ========== RP name + bio (visible to everyone) ==========
local RP_NAME = "AIZEN PANEL"
local RP_BIO = "by ANSHUx"
local RP_COLOR = Color3.fromRGB(170, 90, 255)

local rpBusy = false
local function setRPInfo()
    if rpBusy then return end
    rpBusy = true

    -- Wait for the game's remotes instead of giving up if they aren't loaded yet
    local re = ReplicatedStorage:WaitForChild("RE", 15)
    local remote = re and re:WaitForChild("1RPNam1eTex1t", 15)
    if not remote then
        rpBusy = false
        return
    end

    -- Send a few times: the game can overwrite/reset the name right after spawn
    for _ = 1, 3 do
        pcall(function() remote:FireServer("RolePlayName", RP_NAME) end)
        task.wait(0.4)
        pcall(function() remote:FireServer("RolePlayBio", RP_BIO) end)
        task.wait(1.2)
    end
    rpBusy = false
end

if player.Character then
    task.spawn(addHeadTag, player.Character)
end
task.spawn(function()
    task.wait(2) -- let the game finish loading first
    setRPInfo()
end)

-- ========== Intro animation (anime-style opening) ==========
-- Letterbox bars, charging ring, radial speed lines, slashes, a glitchy chromatic title that
-- pops in letter by letter, drifting sparks, and a flash out. Tap the screen to skip.
local playIntro
do
    local ACCENT = Color3.fromRGB(170, 90, 255)
    local ACCENT_LIGHT = Color3.fromRGB(215, 170, 255)
    local WHITE = Color3.new(1, 1, 1)
    local LETTER_W, LETTER_H, LETTER_SIZE = 58, 84, 76

    -- Intro sound ("Yokoso Watashi no Soul Society"). Pick ONE of these:
    --  1) put your own clip in the executor's workspace folder named yokoso.mp3, or
    --  2) set INTRO_SOUND_ID to an audio id you uploaded / that is public, e.g. "rbxassetid://123456789"
    local INTRO_SOUND_FILE = "yokoso.mp3"
    local INTRO_SOUND_ID = ""
    local INTRO_SOUND_VOLUME = 1

    local function startIntroSound()
        local src
        pcall(function()
            if isfile and getcustomasset and isfile(INTRO_SOUND_FILE) then
                src = getcustomasset(INTRO_SOUND_FILE)
            end
        end)
        if not src and tostring(INTRO_SOUND_ID) ~= "" then
            local id = tostring(INTRO_SOUND_ID)
            src = id:find("rbxasset") and id or ("rbxassetid://" .. id)
        end
        if not src then return nil end
        local snd = Instance.new("Sound")
        snd.Name = "AizenIntroSound"
        snd.SoundId = src
        snd.Volume = INTRO_SOUND_VOLUME
        snd.Parent = game:GetService("SoundService")
        local ok = pcall(function() snd:Play() end)
        if not ok then snd:Destroy() return nil end
        snd.Ended:Once(function() snd:Destroy() end)
        game:GetService("Debris"):AddItem(snd, 60)
        return snd
    end

    playIntro = function()
        local skipped = false
        local introSound = startIntroSound()

        local root = Instance.new("Frame")
        root.Name = "AizenIntro"
        root.Size = UDim2.new(1, 0, 1, 0)
        root.BackgroundColor3 = Color3.new(0, 0, 0)
        root.BackgroundTransparency = 1
        root.ZIndex = 20
        root.ClipsDescendants = true
        root.Parent = gui

        local skipBtn = Instance.new("TextButton")
        skipBtn.Size = UDim2.new(1, 0, 1, 0)
        skipBtn.BackgroundTransparency = 1
        skipBtn.Text = ""
        skipBtn.ZIndex = 60
        skipBtn.Parent = root
        skipBtn.MouseButton1Click:Connect(function()
            skipped = true
            if introSound then introSound:Stop() end   -- tapping the screen skips the sound too
        end)

        -- waits, but returns early if the intro was skipped
        local function pause(t)
            local e = 0
            while e < t and not skipped do e += task.wait() end
        end
        local function tween(obj, time, props, style, dir)
            local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad,
                dir or Enum.EasingDirection.Out), props)
            t:Play()
            return t
        end
        local function make(class, props, parent)
            local o = Instance.new(class)
            for k, v in pairs(props) do o[k] = v end
            o.Parent = parent
            return o
        end

        -- Everything that fades/zooms out together lives in one CanvasGroup
        local stage = make("CanvasGroup", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 24,
        }, root)
        local stageScale = Instance.new("UIScale", stage)

        -- Letterbox bars
        local barTop = make("Frame", {
            Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel = 0, ZIndex = 35,
        }, root)
        local barBottom = make("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel = 0, ZIndex = 35,
        }, root)
        for _, bar in ipairs({barTop, barBottom}) do
            local edge = make("Frame", {
                Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = ACCENT, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0, bar == barTop and 1 or 0),
                Position = UDim2.new(0, 0, bar == barTop and 1 or 0, 0), ZIndex = 36,
            }, bar)
        end

        -- White flash overlay
        local flash = make("Frame", {
            Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE,
            BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 50,
        }, root)
        local function doFlash(strength, time)
            flash.BackgroundTransparency = 1 - strength
            tween(flash, time, {BackgroundTransparency = 1})
        end

        -- Radial speed lines bursting from the center
        local function burst(count, color, minLen, maxLen, dur)
            for i = 1, count do
                local ang = math.rad((i / count) * 360 + math.random(-5, 5))
                local r0 = math.random(30, 110)
                local line = make("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0.5, math.cos(ang) * r0, 0.5, math.sin(ang) * r0),
                    Size = UDim2.new(0, 0, 0, math.random(2, 4)),
                    Rotation = math.deg(ang),
                    BackgroundColor3 = (i % 4 == 0) and WHITE or color,
                    BorderSizePixel = 0, ZIndex = 22,
                }, root)
                local len = math.random(minLen, maxLen)
                tween(line, dur, {Size = UDim2.new(0, len, 0, 1), BackgroundTransparency = 1})
                task.delay(dur + 0.1, function() line:Destroy() end)
            end
        end

        -- Expanding / collapsing ring
        local function ring(fromSize, toSize, dur, style, dir)
            local r = make("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
                Size = UDim2.new(0, fromSize, 0, fromSize), BackgroundTransparency = 1,
                ZIndex = 23,
            }, root)
            make("UICorner", {CornerRadius = UDim.new(0.5, 0)}, r)
            local st = make("UIStroke", {Color = ACCENT_LIGHT, Thickness = 4, Transparency = 0.2}, r)
            tween(r, dur, {Size = UDim2.new(0, toSize, 0, toSize)}, style, dir)
            tween(st, dur, {Transparency = 1, Thickness = 1}, style, dir)
            task.delay(dur + 0.1, function() r:Destroy() end)
        end

        -- A quick diagonal slash across the screen
        local function slash(angle, color)
            local sl = make("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
                Size = UDim2.new(0, 0, 0, 5), Rotation = angle, BackgroundColor3 = color,
                BorderSizePixel = 0, ZIndex = 26,
            }, root)
            tween(sl, 0.16, {Size = UDim2.new(0, 1600, 0, 5)}, Enum.EasingStyle.Quint)
            task.delay(0.12, function()
                tween(sl, 0.3, {BackgroundTransparency = 1, Size = UDim2.new(0, 1600, 0, 1)})
            end)
            task.delay(0.5, function() sl:Destroy() end)
        end

        -- Letter-by-letter title builder
        local TITLE_Y = 0.44
        local function makeTitle(text, color, z)
            local holder = make("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, TITLE_Y, 0),
                Size = UDim2.new(0, #text * LETTER_W, 0, LETTER_H), BackgroundTransparency = 1,
                ZIndex = z,
            }, stage)
            local letters = {}
            for i = 1, #text do
                letters[i] = make("TextLabel", {
                    Size = UDim2.new(0, LETTER_W, 0, LETTER_H),
                    Position = UDim2.new(0, (i - 1) * LETTER_W, 0, 0),
                    BackgroundTransparency = 1, Text = text:sub(i, i),
                    Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = color,
                    TextTransparency = 1, Rotation = math.random(-25, 25), ZIndex = z,
                }, holder)
            end
            return holder, letters
        end
        local function popLetters(letters, finalTransparency)
            for i, l in ipairs(letters) do
                task.delay(0.07 * (i - 1), function()
                    tween(l, 0.45, {TextSize = LETTER_SIZE, TextTransparency = finalTransparency,
                        Rotation = 0}, Enum.EasingStyle.Back)
                end)
            end
        end

        local titleText = "AIZEN"
        local redHolder, redLetters = makeTitle(titleText, Color3.fromRGB(255, 60, 100), 25)
        local cyanHolder, cyanLetters = makeTitle(titleText, Color3.fromRGB(60, 230, 255), 25)
        local mainHolder, mainLetters = makeTitle(titleText, WHITE, 26)
        for _, l in ipairs(mainLetters) do
            l.TextStrokeColor3 = ACCENT
            l.TextStrokeTransparency = 0.45
        end

        local underline = make("Frame", {
            AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, TITLE_Y, LETTER_H / 2 + 6),
            Size = UDim2.new(0, 0, 0, 3), BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = 26,
        }, stage)
        local subtitle = make("TextLabel", {
            AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 50, TITLE_Y, LETTER_H / 2 + 14),
            Size = UDim2.new(0, 320, 0, 26), BackgroundTransparency = 1, Text = "P  A  N  E  L",
            Font = Enum.Font.GothamBold, TextSize = 22, TextColor3 = ACCENT_LIGHT,
            TextTransparency = 1, ZIndex = 26,
        }, stage)
        local tagline = make("TextLabel", {
            AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, TITLE_Y, LETTER_H / 2 + 46),
            Size = UDim2.new(0, 300, 0, 20), BackgroundTransparency = 1, Text = "by  ANSHUx",
            Font = Enum.Font.GothamMedium, TextSize = 15, TextColor3 = WHITE,
            TextTransparency = 1, ZIndex = 26,
        }, stage)

        -- Drifting sparks
        local function sparks()
            for i = 1, 26 do
                if skipped then return end
                local x = math.random()
                local sz = math.random(3, 6)
                local sp = make("Frame", {
                    Size = UDim2.new(0, sz, 0, sz), Position = UDim2.new(x, 0, 1.05, 0),
                    BackgroundColor3 = (i % 3 == 0) and WHITE or ACCENT_LIGHT, BorderSizePixel = 0,
                    Rotation = math.random(0, 90), ZIndex = 23,
                }, root)
                local dur = math.random(16, 26) / 10
                tween(sp, dur, {
                    Position = UDim2.new(math.clamp(x + (math.random() - 0.5) * 0.2, 0, 1), 0,
                        math.random(10, 55) / 100, 0),
                    BackgroundTransparency = 1, Rotation = sp.Rotation + 180,
                }, Enum.EasingStyle.Sine)
                task.delay(dur + 0.1, function() sp:Destroy() end)
                task.wait(0.1)
            end
        end

        -- ===== Timeline =====
        tween(root, 0.35, {BackgroundTransparency = 0.12})
        tween(barTop, 0.5, {Size = UDim2.new(1, 0, 0.12, 0)}, Enum.EasingStyle.Quart)
        tween(barBottom, 0.5, {Size = UDim2.new(1, 0, 0.12, 0)}, Enum.EasingStyle.Quart)
        pause(0.45)

        -- charge up: ring collapses into the center
        if not skipped then ring(900, 0, 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
        pause(0.5)

        -- impact: flash, shockwave, speed lines, slashes, title pops in
        if not skipped then
            doFlash(0.85, 0.4)
            ring(0, 800, 0.6, Enum.EasingStyle.Quint)
            burst(26, ACCENT, 420, 900, 0.55)
            slash(-24, WHITE)
            task.delay(0.08, function() slash(18, ACCENT_LIGHT) end)
            task.spawn(sparks)
            popLetters(redLetters, 0.45)
            popLetters(cyanLetters, 0.45)
            popLetters(mainLetters, 0)
        end

        -- glitch: the red/cyan copies jitter, then settle
        if not skipped then
            local start = os.clock()
            while os.clock() - start < 0.8 and not skipped do
                local k = math.max(0, 1 - (os.clock() - start) / 0.8) * 10
                local function jitter() return (math.random(-100, 100) / 100) * k end
                redHolder.Position = UDim2.new(0.5, -3 - jitter(), TITLE_Y, jitter() / 3)
                cyanHolder.Position = UDim2.new(0.5, 3 + jitter(), TITLE_Y, -jitter() / 3)
                mainHolder.Position = UDim2.new(0.5, jitter() / 4, TITLE_Y, 0)
                task.wait(0.035)
            end
            redHolder.Position = UDim2.new(0.5, -2, TITLE_Y, 0)
            cyanHolder.Position = UDim2.new(0.5, 2, TITLE_Y, 0)
            mainHolder.Position = UDim2.new(0.5, 0, TITLE_Y, 0)
        end

        -- underline sweeps out, subtitle slides in
        if not skipped then
            tween(underline, 0.5, {Size = UDim2.new(0, #titleText * LETTER_W, 0, 3)}, Enum.EasingStyle.Quint)
            tween(subtitle, 0.5, {Position = UDim2.new(0.5, 0, TITLE_Y, LETTER_H / 2 + 14),
                TextTransparency = 0}, Enum.EasingStyle.Quint)
        end
        pause(0.5)
        if not skipped then
            tween(tagline, 0.5, {TextTransparency = 0})
            for _, l in ipairs(redLetters) do tween(l, 0.5, {TextTransparency = 0.8}) end
            for _, l in ipairs(cyanLetters) do tween(l, 0.5, {TextTransparency = 0.8}) end
        end
        pause(1.5)

        -- outro: flash, then the whole title zooms and fades away
        if not skipped then
            doFlash(0.7, 0.35)
            burst(18, ACCENT_LIGHT, 300, 700, 0.4)
        end
        tween(stage, 0.55, {GroupTransparency = 1})
        tween(stageScale, 0.55, {Scale = 1.3}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        tween(barTop, 0.5, {Size = UDim2.new(1, 0, 0, 0)})
        tween(barBottom, 0.5, {Size = UDim2.new(1, 0, 0, 0)})
        tween(root, 0.6, {BackgroundTransparency = 1})
        task.wait(0.7)
        root:Destroy()
    end
end

task.spawn(playIntro)

-- Announce in chat (works with both the new and the legacy Roblox chat)
local function sendChat(msg)
    pcall(function()
        local TextChatService = game:GetService("TextChatService")
        if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
            local channels = TextChatService:WaitForChild("TextChannels", 5)
            local general = channels and channels:WaitForChild("RBXGeneral", 5)
            if general then general:SendAsync(msg) end
        else
            local events = ReplicatedStorage:WaitForChild("DefaultChatSystemChatEvents", 5)
            local say = events and events:WaitForChild("SayMessageRequest", 5)
            if say then say:FireServer(msg, "All") end
        end
    end)
end
task.spawn(function()
    task.wait(1.5)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "AIZEN PANEL",
            Text = "Launched successfully  •  by Anshux",
            Duration = 5,
        })
    end)
    sendChat("✦ AIZEN PANEL ✦ Launched successfully • Emotes & Avatar ready • by Anshux")
end)

-- ========== Window system ==========
local function styleInput(box)
    box.BackgroundColor3 = Color3.fromRGB(22, 18, 34)
    box.TextColor3 = Color3.fromRGB(245, 242, 255)
    box.PlaceholderColor3 = Color3.fromRGB(130, 122, 155)
    box.BorderSizePixel = 0
    corner(box, 8)
    local st = box:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", box)
    st.Color = Color3.fromRGB(78, 62, 118)
    st.Thickness = 1
    st.Transparency = 0.4
    if not box:FindFirstChildOfClass("UIPadding") then
        local pad = Instance.new("UIPadding", box)
        pad.PaddingLeft = UDim.new(0, 8)
        pad.PaddingRight = UDim.new(0, 8)
    end
    box.Focused:Connect(function()
        TweenService:Create(st, TweenInfo.new(0.15), {
            Color = Color3.fromRGB(175, 95, 255),
            Transparency = 0,
            Thickness = 1.4,
        }):Play()
    end)
    box.FocusLost:Connect(function()
        TweenService:Create(st, TweenInfo.new(0.2), {
            Color = Color3.fromRGB(78, 62, 118),
            Transparency = 0.4,
            Thickness = 1,
        }):Play()
    end)
    return box
end

local function styleScroll(sf)
    sf.BackgroundColor3 = Color3.fromRGB(12, 10, 20)
    sf.BackgroundTransparency = 0
    sf.BorderSizePixel = 0
    sf.ScrollBarThickness = 3
    sf.ScrollBarImageColor3 = Color3.fromRGB(170, 90, 255)
    sf.ScrollBarImageTransparency = 0.25
    corner(sf, 8)
    local st = sf:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", sf)
    st.Color = Color3.fromRGB(58, 46, 88)
    st.Thickness = 1
    st.Transparency = 0.45
    return sf
end

local function makeButton(parent, text, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 28)
    b.BackgroundColor3 = Color3.fromRGB(52, 42, 78)
    b.TextColor3 = Color3.fromRGB(245, 242, 255)
    b.Text = text
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 12
    b.AutoButtonColor = false
    b.BorderSizePixel = 0
    b.Parent = parent
    corner(b, 8)

    local st = Instance.new("UIStroke", b)
    st.Color = Color3.fromRGB(115, 88, 175)
    st.Thickness = 1
    st.Transparency = 0.55

    local hovering = false
    local baseCol
    b.MouseEnter:Connect(function()
        hovering = true
        baseCol = b.BackgroundColor3
        local h, s, v = baseCol:ToHSV()
        TweenService:Create(b, TweenInfo.new(0.14), {
            BackgroundColor3 = Color3.fromHSV(h, math.max(0, s - 0.05), math.min(1, v + 0.1))
        }):Play()
        TweenService:Create(st, TweenInfo.new(0.14), {Transparency = 0.15}):Play()
    end)
    b.MouseLeave:Connect(function()
        hovering = false
        if baseCol then
            TweenService:Create(b, TweenInfo.new(0.16), {BackgroundColor3 = baseCol}):Play()
            baseCol = nil
        end
        TweenService:Create(st, TweenInfo.new(0.16), {Transparency = 0.55}):Play()
    end)
    b.MouseButton1Down:Connect(function()
        local cur = baseCol or b.BackgroundColor3
        local h, s, v = cur:ToHSV()
        TweenService:Create(b, TweenInfo.new(0.08), {
            BackgroundColor3 = Color3.fromHSV(h, s, math.max(0.1, v - 0.08))
        }):Play()
    end)
    b.MouseButton1Up:Connect(function()
        if hovering and baseCol then
            local h, s, v = baseCol:ToHSV()
            TweenService:Create(b, TweenInfo.new(0.1), {
                BackgroundColor3 = Color3.fromHSV(h, math.max(0, s - 0.05), math.min(1, v + 0.1))
            }):Play()
        end
    end)
    b.MouseButton1Click:Connect(function()
        baseCol = nil
        cb()
    end)
    return b
end

-- cfg: title, minTitle, w, h, minW, pos (UDim2)
local allWindows = {}   -- every window frame (the Settings window changes their opacity)
local function makeWindow(cfg)
    local win = {minimized = false, onToggle = nil}
    local MIN_H = 36
    local UIS = game:GetService("UserInputService")

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, cfg.w, 0, cfg.h)
    frame.Position = cfg.pos
    frame.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
    frame.Active = true
    frame.Draggable = false
    frame.ClipsDescendants = true
    frame.Visible = false
    frame.Parent = gui
    table.insert(allWindows, frame)
    corner(frame, 12)

    local bgGrad = Instance.new("UIGradient", frame)
    bgGrad.Color = ColorSequence.new(Color3.fromRGB(25, 21, 38), Color3.fromRGB(13, 11, 20))
    bgGrad.Rotation = 90

    local uiScale = Instance.new("UIScale", frame)
    uiScale.Scale = 1

    local stroke = Instance.new("UIStroke", frame)
    stroke.Color = Color3.fromRGB(170, 90, 255)
    stroke.Thickness = 1.4
    stroke.Transparency = 0.15

    local strokeGrad = Instance.new("UIGradient", stroke)
    strokeGrad.Rotation = 45
    strokeGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.5, 0.45),
        NumberSequenceKeypoint.new(1, 0.1),
    })

    -- Header bar
    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 36)
    header.BackgroundColor3 = Color3.fromRGB(23, 19, 36)
    header.BackgroundTransparency = 0.25
    header.BorderSizePixel = 0
    header.Parent = frame
    corner(header, 12)

    local accentBar = Instance.new("Frame")
    accentBar.Size = UDim2.new(0, 3, 0, 14)
    accentBar.Position = UDim2.new(0, 10, 0.5, -7)
    accentBar.BackgroundColor3 = Color3.fromRGB(175, 95, 255)
    accentBar.BorderSizePixel = 0
    accentBar.Parent = header
    corner(accentBar, 2)

    local divider = Instance.new("Frame")
    divider.Size = UDim2.new(1, -16, 0, 1)
    divider.Position = UDim2.new(0, 8, 0, 35)
    divider.BackgroundColor3 = Color3.fromRGB(170, 90, 255)
    divider.BackgroundTransparency = 0.72
    divider.BorderSizePixel = 0
    divider.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -76, 1, 0)
    title.Position = UDim2.new(0, 18, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = cfg.title
    title.RichText = true
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = Color3.fromRGB(220, 185, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.Parent = header

    -- Smooth custom drag on entire window (header + non-interactive areas)
    do
        local dragging, dragStart, startPos
        frame.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = frame.Position
            end
        end)
        UIS.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch) then
                local delta = input.Position - dragStart
                frame.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end)
        UIS.InputEnded:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
            end
        end)
    end

    local body = Instance.new("Frame")
    body.Size = UDim2.new(1, 0, 1, -40)
    body.Position = UDim2.new(0, 0, 0, 38)
    body.BackgroundTransparency = 1
    body.Parent = frame

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 22, 0, 22)
    minBtn.Position = UDim2.new(1, -52, 0.5, -11)
    minBtn.BackgroundColor3 = Color3.fromRGB(45, 38, 68)
    minBtn.TextColor3 = Color3.fromRGB(220, 215, 240)
    minBtn.Text = "—"
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 12
    minBtn.AutoButtonColor = false
    minBtn.Parent = header
    corner(minBtn, 6)
    minBtn.MouseEnter:Connect(function()
        TweenService:Create(minBtn, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(70, 58, 105)}):Play()
    end)
    minBtn.MouseLeave:Connect(function()
        TweenService:Create(minBtn, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(45, 38, 68)}):Play()
    end)

    local closeBtn = Instance.new("TextButton")
    closeBtn:SetAttribute("NoTheme", true)
    closeBtn.Size = UDim2.new(0, 22, 0, 22)
    closeBtn.Position = UDim2.new(1, -26, 0.5, -11)
    closeBtn.BackgroundColor3 = Color3.fromRGB(65, 32, 48)
    closeBtn.TextColor3 = Color3.fromRGB(255, 165, 180)
    closeBtn.Text = "×"
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 15
    closeBtn.AutoButtonColor = false
    closeBtn.Parent = header
    corner(closeBtn, 6)
    closeBtn.MouseEnter:Connect(function()
        TweenService:Create(closeBtn, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(130, 45, 70)}):Play()
    end)
    closeBtn.MouseLeave:Connect(function()
        TweenService:Create(closeBtn, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(65, 32, 48)}):Play()
    end)

    -- change the full height later (used by the hub when the owner button appears)
    function win.setHeight(h)
        cfg.h = h
        if frame.Visible and not win.minimized then
            TweenService:Create(frame, TweenInfo.new(0.22, Enum.EasingStyle.Quint), {Size = UDim2.new(0, cfg.w, 0, h)}):Play()
        end
    end

    function win.setMinimized(state)
        win.minimized = state
        minBtn.Text = state and "+" or "—"
        divider.Visible = not state
        if state then
            body.Visible = false
            title.Text = cfg.minTitle
            TweenService:Create(frame, TweenInfo.new(0.24, Enum.EasingStyle.Quint), {
                Size = UDim2.new(0, math.max(cfg.minW, 115), 0, MIN_H)
            }):Play()
        else
            title.Text = cfg.title
            TweenService:Create(frame, TweenInfo.new(0.24, Enum.EasingStyle.Quint), {
                Size = UDim2.new(0, cfg.w, 0, cfg.h)
            }):Play()
            task.delay(0.18, function()
                if not win.minimized and frame.Visible then body.Visible = true end
            end)
        end
    end

    minBtn.MouseButton1Click:Connect(function()
        win.setMinimized(not win.minimized)
    end)

    -- show / hide (used by the hub buttons)
    local animToken = 0
    function win.toggle()
        animToken += 1
        local tok = animToken
        if frame.Visible then
            TweenService:Create(uiScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                {Scale = 0.92}):Play()
            task.delay(0.15, function()
                if animToken == tok then
                    frame.Visible = false
                    uiScale.Scale = 1
                    if win.onToggle then win.onToggle(false) end
                end
            end)
        else
            local targetH = win.minimized and MIN_H or cfg.h
            local targetW = win.minimized and math.max(cfg.minW, 115) or cfg.w
            frame.Size = UDim2.new(0, targetW, 0, targetH)
            body.Visible = not win.minimized
            uiScale.Scale = 0.9
            frame.Visible = true
            TweenService:Create(uiScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                {Scale = 1}):Play()
            if win.onToggle then win.onToggle(true) end
        end
    end

    closeBtn.MouseButton1Click:Connect(function()
        if frame.Visible then win.toggle() end
    end)

    win.frame = frame
    win.body = body
    win.header = header
    return win
end

-- ========== Emotes window ==========
local emoteWin = makeWindow({
    title = "EMOTES  <font size='10' color='rgb(165,160,185)'>by Anshux</font>",
    minTitle = "EMOTES",
    w = 220, h = 336, minW = 120,
    pos = UDim2.new(0, 224, 0, 20),
})
local body = emoteWin.body

-- Emote button with a preview thumbnail
-- Saved (favorite) emotes, stored on this device
local FAV_FILE = "AizenSavedEmotes.json"
local favList, favIndex = {}, {}
local savedView = false
do
    local ok, raw = pcall(function()
        if isfile and isfile(FAV_FILE) then return readfile(FAV_FILE) end
    end)
    if ok and raw then
        local ok2, data = pcall(function() return HttpService:JSONDecode(raw) end)
        if ok2 and type(data) == "table" then
            for _, e in ipairs(data) do
                if type(e) == "table" and tonumber(e.id) then
                    e.id = tonumber(e.id)
                    table.insert(favList, e)
                    favIndex[e.id] = e
                end
            end
        end
    end
end
local function saveFavs()
    pcall(function() writefile(FAV_FILE, HttpService:JSONEncode(favList)) end)
end
local function toggleFav(name, id, direct)
    if favIndex[id] then
        for i, e in ipairs(favList) do
            if e.id == id then table.remove(favList, i) break end
        end
        favIndex[id] = nil
    else
        local e = {name = name, id = id, direct = direct and true or false}
        table.insert(favList, e)
        favIndex[id] = e
    end
    saveFavs()
end

-- Emote button with a preview thumbnail (direct = play the id as an animation id)
local function makeEmoteButton(parent, name, assetId, cb, direct)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 48)
    b.BackgroundColor3 = Color3.fromRGB(34, 28, 52)
    b.Text = ""
    b.AutoButtonColor = false
    b.Parent = parent
    corner(b, 8)
    local bStroke = Instance.new("UIStroke", b)
    bStroke.Color = Color3.fromRGB(90, 72, 138)
    bStroke.Thickness = 1
    bStroke.Transparency = 0.55
    b.MouseEnter:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(48, 39, 74)}):Play()
        TweenService:Create(bStroke, TweenInfo.new(0.12), {Transparency = 0.15}):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.14), {BackgroundColor3 = Color3.fromRGB(34, 28, 52)}):Play()
        TweenService:Create(bStroke, TweenInfo.new(0.14), {Transparency = 0.55}):Play()
    end)

    local img = Instance.new("ImageLabel")
    img.Size = UDim2.new(0, 40, 0, 40)
    img.Position = UDim2.new(0, 4, 0.5, -20)
    img.BackgroundColor3 = Color3.fromRGB(20, 17, 32)
    img.BorderSizePixel = 0
    img.ScaleType = Enum.ScaleType.Fit
    img.Image = ("rbxthumb://type=Asset&id=%d&w=150&h=150"):format(assetId)
    img.Parent = b
    corner(img, 7)
    local imgSt = Instance.new("UIStroke", img)
    imgSt.Color = Color3.fromRGB(110, 82, 170)
    imgSt.Thickness = 1
    imgSt.Transparency = 0.5

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -76, 1, -4)
    lbl.Position = UDim2.new(0, 46, 0, 2)
    lbl.BackgroundTransparency = 1
    lbl.Text = name
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 11
    lbl.TextWrapped = true
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextYAlignment = Enum.TextYAlignment.Center
    lbl.Parent = b

    b.MouseButton1Click:Connect(cb)

    local star = Instance.new("TextButton")
    star.Size = UDim2.new(0, 24, 0, 24)
    star.Position = UDim2.new(1, -28, 0.5, -12)
    star.BackgroundTransparency = 1
    star.Font = Enum.Font.GothamBold
    star.TextSize = 18
    star.Parent = b
    local function paintStar()
        local on = favIndex[assetId] ~= nil
        star.Text = on and "★" or "☆"
        star.TextColor3 = on and Color3.fromRGB(255, 200, 61) or Color3.fromRGB(160, 150, 185)
    end
    paintStar()
    star.MouseButton1Click:Connect(function()
        toggleFav(name, assetId, direct)
        paintStar()
        if savedView and not favIndex[assetId] then b:Destroy() end
    end)
    return b
end

-- Search
local search = Instance.new("TextBox")
search.Size = UDim2.new(1, -52, 0, 26)
search.Position = UDim2.new(0, 6, 0, 0)
search.PlaceholderText = "Search emotes..."
search.Text = ""
search.Font = Enum.Font.Gotham
search.TextSize = 12
search.ClearTextOnFocus = false
search.Parent = body
styleInput(search)

-- List
local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -12, 1, -140)
list.Position = UDim2.new(0, 6, 0, 32)
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = body
styleScroll(list)
local listPad = Instance.new("UIPadding", list)
listPad.PaddingLeft = UDim.new(0, 4)
listPad.PaddingRight = UDim.new(0, 6)
listPad.PaddingTop = UDim.new(0, 4)
listPad.PaddingBottom = UDim.new(0, 4)
local layout = Instance.new("UIListLayout", list)
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.LayoutOrder

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, 0, 0, 20)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.fromRGB(200, 200, 200)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.Text = ""
status.LayoutOrder = -1
status.Parent = list

-- ========== Animation playing ==========
local currentTrack
local keepOn = false
local animCache = {}

local function stopAll()
    currentTrack = nil
    for _, t in ipairs(getHumanoid():GetPlayingAnimationTracks()) do
        t:Stop()
    end
end

local function playId(id)
    stopAll()
    local hum = getHumanoid()
    local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
    local anim = Instance.new("Animation")
    anim.AnimationId = "rbxassetid://" .. id
    local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
    if ok and track then
        track.Priority = Enum.AnimationPriority.Action4
        track.Looped = true
        track:Play()
        currentTrack = track
    end
end

local function playEmote(id)
    local animId = animCache[id]
    if not animId then
        local ok, objs = pcall(function()
            return game:GetObjects("rbxassetid://" .. id)
        end)
        if ok and objs and objs[1] then
            local anim = objs[1]:IsA("Animation") and objs[1]
                or objs[1]:FindFirstChildWhichIsA("Animation", true)
            animId = anim and tonumber(tostring(anim.AnimationId):match("%d+"))
            animCache[id] = animId
        end
    end
    if animId then
        playId(animId)
        return
    end
    -- fallback
    stopAll()
    local ok, track = pcall(function()
        return getHumanoid():PlayEmoteAndGetAnimTrackById(id)
    end)
    if ok and track then
        track.Priority = Enum.AnimationPriority.Action4
        track.Looped = true
        currentTrack = track
    else
        status.Text = "This emote can't be played"
    end
end

-- Keep emote playing while moving
RunService.Heartbeat:Connect(function()
    if keepOn and currentTrack and not currentTrack.IsPlaying then
        pcall(function() currentTrack:Play() end)
    end
end)

player.CharacterAdded:Connect(function(char)
    currentTrack = nil
    task.spawn(addHeadTag, char)
    task.delay(3, setRPInfo)
end)

-- ========== Catalog loader ==========
local classic = {
    {"Wave", 507770239}, {"Point", 507770453}, {"Cheer", 507770677},
    {"Laugh", 507770818}, {"Dance 1", 507771019}, {"Dance 2", 507776043},
    {"Dance 3", 507777268},
}

local domains = {"catalog.roblox.com", "catalog.roproxy.com"}
local variants = {"Category=12&Subcategory=39", "Category=AvatarAnimations&Subcategory=Emotes"}

local function httpGet(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and body and body ~= "" then return body end
    local req = (syn and syn.request) or (http and http.request) or http_request or request
    if req then
        local ok2, res = pcall(function() return req({Url = url, Method = "GET"}) end)
        if ok2 and res and res.Body and (res.StatusCode or 200) == 200 then
            return res.Body
        end
    end
end

local function getCatalog(extra)
    for _, domain in ipairs(domains) do
        for _, v in ipairs(variants) do
            local url = ("https://%s/v1/search/items/details?%s&Limit=30%s"):format(domain, v, extra)
            local raw = httpGet(url)
            if raw then
                local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
                if ok and data and data.data then return data end
            end
        end
    end
end

local nextCursor, loading = nil, false

local loadMore = makeButton(list, "Load more...", function() end)
loadMore.LayoutOrder = 99999
loadMore.BackgroundColor3 = Color3.fromRGB(90, 60, 140)
loadMore.Visible = false

local function clearList()
    for _, c in ipairs(list:GetChildren()) do
        if c:IsA("TextButton") and c ~= loadMore then c:Destroy() end
    end
end

local order = 0
local function fetchEmotes(reset)
    if loading then return end
    loading = true
    local q = search.Text
    status.Text = "Loading..."
    if reset then
        nextCursor = nil
        order = 0
        clearList()
        if q == "" then
            for _, e in ipairs(classic) do
                order += 1
                local b = makeEmoteButton(list, e[1], e[2], function() playId(e[2]) end, true)
                b.LayoutOrder = order
            end
        end
    end

    local extra = ""
    if q ~= "" then extra ..= "&Keyword=" .. HttpService:UrlEncode(q) end
    if nextCursor then extra ..= "&Cursor=" .. nextCursor end

    local res = getCatalog(extra)
    if res then
        for _, item in ipairs(res.data) do
            order += 1
            local b = makeEmoteButton(list, item.name or "Emote", item.id, function() playEmote(item.id) end)
            b.LayoutOrder = order
        end
        nextCursor = res.nextPageCursor
        status.Text = ""
    else
        status.Text = "Failed to load catalog (wait & retry)"
    end
    loadMore.Visible = nextCursor ~= nil
    loading = false
end

loadMore.MouseButton1Click:Connect(function() fetchEmotes(false) end)
-- "★" button: show only your saved emotes
local savedBtn
local function paintSaved()
    savedBtn.BackgroundColor3 = savedView and Color3.fromRGB(150, 110, 30) or Color3.fromRGB(60, 50, 85)
end
savedBtn = makeButton(body, "★", function() end)
savedBtn.Size = UDim2.new(0, 34, 0, 26)
savedBtn.Position = UDim2.new(1, -40, 0, 0)
savedBtn.TextSize = 16
savedBtn.TextColor3 = Color3.fromRGB(255, 200, 61)

local function showSaved()
    clearList()
    loadMore.Visible = false
    local n = 0
    for _, e in ipairs(favList) do
        n += 1
        local b = makeEmoteButton(list, e.name, e.id, function()
            if e.direct then playId(e.id) else playEmote(e.id) end
        end, e.direct)
        b.LayoutOrder = n
    end
    status.Text = n == 0 and "No saved emotes yet - tap ☆ on one" or ""
end

savedBtn.MouseButton1Click:Connect(function()
    savedView = not savedView
    paintSaved()
    if savedView then showSaved() else fetchEmotes(true) end
end)
search.FocusLost:Connect(function()
    savedView = false
    paintSaved()
    fetchEmotes(true)
end)
task.spawn(fetchEmotes, true)

-- ========== Bottom controls ==========
local keepBtn
keepBtn = makeButton(body, "Keep: OFF", function()
    keepOn = not keepOn
    keepBtn.Text = "Keep: " .. (keepOn and "ON" or "OFF")
    keepBtn.BackgroundColor3 = keepOn and Color3.fromRGB(50, 130, 80) or Color3.fromRGB(60, 50, 85)
end)
keepBtn.Position = UDim2.new(0, 6, 1, -102)
keepBtn.Size = UDim2.new(1, -12, 0, 26)

local box = Instance.new("TextBox")
box.Size = UDim2.new(1, -12, 0, 26)
box.Position = UDim2.new(0, 6, 1, -72)
box.PlaceholderText = "Animation ID"
box.Text = ""
box.Font = Enum.Font.Code
box.TextSize = 12
box.ClearTextOnFocus = false
box.Parent = body
styleInput(box)

local playBtn = makeButton(body, "Play ID", function()
    local id = tonumber(box.Text)
    if id then playId(id) end
end)
playBtn.Size = UDim2.new(0.5, -9, 0, 26)
playBtn.Position = UDim2.new(0, 6, 1, -42)

local stopBtn = makeButton(body, "Stop", stopAll)
stopBtn.Size = UDim2.new(0.5, -9, 0, 26)
stopBtn.Position = UDim2.new(0.5, 3, 1, -42)
stopBtn.BackgroundColor3 = Color3.fromRGB(110, 45, 70)

-- ========== Avatar copier window ==========
local avatarWin = makeWindow({
    title = "AVATAR  <font size='10' color='rgb(255,190,60)'>BETA</font>",
    minTitle = "AVATAR <font size='9' color='rgb(255,190,60)'>BETA</font>",
    w = 216, h = 352, minW = 135,
    pos = UDim2.new(0, 456, 0, 20),
})
local abody = avatarWin.body

local aNameBox = Instance.new("TextBox")
aNameBox.Size = UDim2.new(1, -12, 0, 26)
aNameBox.Position = UDim2.new(0, 6, 0, 0)
aNameBox.PlaceholderText = "Username / User ID"
aNameBox.Text = ""
aNameBox.Font = Enum.Font.Gotham
aNameBox.TextSize = 12
aNameBox.ClearTextOnFocus = false
aNameBox.Parent = abody
styleInput(aNameBox)

local aStatus = Instance.new("TextLabel")
aStatus.Size = UDim2.new(1, -12, 0, 16)
aStatus.Position = UDim2.new(0, 6, 0, 84)
aStatus.TextTruncate = Enum.TextTruncate.AtEnd
aStatus.BackgroundTransparency = 1
aStatus.TextColor3 = Color3.fromRGB(200, 200, 200)
aStatus.Font = Enum.Font.Gotham
aStatus.TextSize = 11
aStatus.TextXAlignment = Enum.TextXAlignment.Left
aStatus.Text = "Tap a player or type a name"
aStatus.Parent = abody

local lastDesc          -- last copied description (for keep-on-respawn)
local copyFace = false    -- clothing, body, hair and accessories are always copied; face only when this is true
local copyBody = true     -- body colors, scale and body parts (from their saved avatar)
local currentSource       -- the character being copied (used for their in-game animations)

-- ----- Animation helpers -----
local function relPath(d, root)
    local parts, cur = {}, d
    while cur and cur ~= root do
        table.insert(parts, 1, cur.Name)
        cur = cur.Parent
    end
    return table.concat(parts, ".")
end

local function collectAnims(animate)
    local map = {}
    for _, d in ipairs(animate:GetDescendants()) do
        if d:IsA("Animation") then map[relPath(d, animate)] = d.AnimationId end
    end
    return map
end

local function applyAnimMap(animate, map)
    for _, d in ipairs(animate:GetDescendants()) do
        if d:IsA("Animation") then
            local id = map[relPath(d, animate)]
            if id and id ~= "" then d.AnimationId = id end
        end
    end
    -- restart the Animate script so the new animations are picked up
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    animate.Disabled = true
    if hum then
        for _, tr in ipairs(hum:GetPlayingAnimationTracks()) do tr:Stop() end
    end
    task.wait(0.1)
    animate.Disabled = false
end

local animSnapshot -- your own animations, for Reset
task.spawn(function()
    local char = player.Character or player.CharacterAdded:Wait()
    local animate = char:WaitForChild("Animate", 10)
    if animate then animSnapshot = collectAnims(animate) end
end)
local originalDesc      -- your own avatar, for Reset
local keepRespawn = false

task.spawn(function()
    local ok, d = pcall(function() return getHumanoid():GetAppliedDescription() end)
    if ok and d then
        originalDesc = d
    else
        local ok2, d2 = pcall(function()
            return Players:GetHumanoidDescriptionFromUserId(player.UserId)
        end)
        if ok2 then originalDesc = d2 end
    end
end)

-- Loads an asset's instances (executor GetObjects first, InsertService as backup)
local function loadAsset(id)
    local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
    if ok and objs and objs[1] then return objs[1] end
    local InsertService = game:GetService("InsertService")
    local ok2, model = pcall(function() return InsertService:LoadAsset(id) end)
    if ok2 and model then return model end
end

-- Manual, client-side version of ApplyDescription (used when the game blocks it)
local function manualApply(desc, full)
    local all = full or copyFace
    local char = player.Character or player.CharacterAdded:Wait()
    local hum = char:WaitForChild("Humanoid")

    -- Body colors
    if copyBody then pcall(function()
        local bc = char:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors", char)
        bc.HeadColor3 = desc.HeadColor
        bc.TorsoColor3 = desc.TorsoColor
        bc.LeftArmColor3 = desc.LeftArmColor
        bc.RightArmColor3 = desc.RightArmColor
        bc.LeftLegColor3 = desc.LeftLegColor
        bc.RightLegColor3 = desc.RightLegColor
    end) end

    -- Remove current clothing + accessories
    for _, v in ipairs(char:GetChildren()) do
        if v:IsA("Shirt") or v:IsA("Pants") or v:IsA("ShirtGraphic") then
            v:Destroy()
        elseif v:IsA("Accessory") then
            v:Destroy()
        end
    end

    -- Shirt / Pants / T-Shirt
    local function wearClothing(id, className)
        if not id or id == 0 then return end
        local model = loadAsset(id)
        if not model then return end
        local item = model:IsA(className) and model or model:FindFirstChildWhichIsA(className, true)
        if item then item:Clone().Parent = char end
    end
    wearClothing(desc.Shirt, "Shirt")
    wearClothing(desc.Pants, "Pants")
    wearClothing(desc.GraphicTShirt, "ShirtGraphic")

    -- Face (everything mode only)
    if all then pcall(function()
        if desc.Face and desc.Face ~= 0 then
            local model = loadAsset(desc.Face)
            local decal = model and (model:IsA("Decal") and model or model:FindFirstChildWhichIsA("Decal", true))
            local head = char:FindFirstChild("Head")
            if decal and head then
                local old = head:FindFirstChild("face")
                if old then old:Destroy() end
                local d = decal:Clone()
                d.Name = "face"
                d.Parent = head
            end
        end
    end) end

    -- Accessories (hats, hair, layered clothing, etc.)
    local okAcc, accs = pcall(function() return desc:GetAccessories(true) end)
    if okAcc and accs then
        for _, a in ipairs(accs) do
          if true then
            local model = loadAsset(a.AssetId)
            local acc = model and (model:IsA("Accessory") and model or model:FindFirstChildWhichIsA("Accessory", true))
            if acc then
                local copy = acc:Clone()
                -- 3D / layered clothing: keep the original layering order + puffiness
                if a.IsLayered then
                    pcall(function()
                        local wrap = copy:FindFirstChildWhichIsA("WrapLayer", true)
                        if wrap then
                            if a.Order then wrap.Order = a.Order end
                            if a.Puffiness then wrap.Puffiness = a.Puffiness end
                        end
                    end)
                end
                pcall(function() hum:AddAccessory(copy) end)
            end
          end
        end
    end

    -- Body scale (R15)
    if copyBody then pcall(function()
        local scales = {
            BodyHeightScale = desc.HeightScale,
            BodyWidthScale = desc.WidthScale,
            BodyDepthScale = desc.DepthScale,
            HeadScale = desc.HeadScale,
        }
        for name, value in pairs(scales) do
            local v = hum:FindFirstChild(name)
            if v then v.Value = value end
        end
    end) end
end

local BODY_KEYS = {
    "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg",
    "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor",
    "HeightScale", "WidthScale", "DepthScale", "HeadScale", "BodyTypeScale", "ProportionScale",
}
local function copyBodyFields(dst, src)
    for _, k in ipairs(BODY_KEYS) do
        pcall(function() dst[k] = src[k] end)
    end
end

local ANIM_KEYS = {
    "IdleAnimation", "WalkAnimation", "RunAnimation", "JumpAnimation",
    "FallAnimation", "ClimbAnimation", "SwimAnimation",
}

local function applyDesc(desc, full)
    local hum = getHumanoid()
    local ok, err = pcall(function()
        if full then
            hum:ApplyDescription(desc)
        else
            -- start from your own look, then swap in what was chosen
            local mine = hum:GetAppliedDescription()
            mine.Shirt = desc.Shirt
            mine.Pants = desc.Pants
            mine.GraphicTShirt = desc.GraphicTShirt
            mine:SetAccessories(desc:GetAccessories(true), true)
            if copyBody then copyBodyFields(mine, desc) end
            if copyFace then pcall(function() mine.Face = desc.Face end) end
            for _, k in ipairs(ANIM_KEYS) do
                pcall(function() mine[k] = desc[k] end)
            end
            hum:ApplyDescription(mine)
        end
    end)
    if ok then return true, "full" end

    -- The game blocked ApplyDescription, so use the manual client-side method
    local ok2, err2 = pcall(manualApply, desc, full)
    if ok2 then return true, "local" end
    return false, tostring(err2 or err)
end

-- Makes sure 3D (layered) clothing really ended up on the character
local function ensureLayered(desc)
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local okAcc, accs = pcall(function() return desc:GetAccessories(true) end)
    if not okAcc or not accs then return end
    local wanted = 0
    for _, a in ipairs(accs) do if a.IsLayered then wanted += 1 end end
    if wanted == 0 then return end
    local have = 0
    for _, v in ipairs(char:GetChildren()) do
        if v:IsA("Accessory") and v:FindFirstChildWhichIsA("WrapLayer", true) then have += 1 end
    end
    if have >= wanted then return end
    for _, a in ipairs(accs) do
        if a.IsLayered then
            local model = loadAsset(a.AssetId)
            local acc = model and (model:IsA("Accessory") and model or model:FindFirstChildWhichIsA("Accessory", true))
            if acc then
                local copy = acc:Clone()
                pcall(function()
                    local wrap = copy:FindFirstChildWhichIsA("WrapLayer", true)
                    if wrap then
                        if a.Order then wrap.Order = a.Order end
                        if a.Puffiness then wrap.Puffiness = a.Puffiness end
                    end
                end)
                pcall(function() hum:AddAccessory(copy) end)
            end
        end
    end
end

-- Copies their walk / idle / run / jump / fall / climb / swim animations.
-- Animations played on your own character are seen by everyone.
local function copyAnimations(desc)
    local char = player.Character
    local animate = char and char:FindFirstChild("Animate")
    if not animate then return false end

    local map
    if currentSource and currentSource.Parent then
        local theirs = currentSource:FindFirstChild("Animate")
        if theirs then map = collectAnims(theirs) end
    end
    if not map then
        map = {}
        for _, k in ipairs(ANIM_KEYS) do
            local id = desc[k]
            if id and id ~= 0 then
                local model = loadAsset(id)
                if model then
                    for _, a in ipairs(model:GetDescendants()) do
                        if a:IsA("Animation") then
                            for _, mine in ipairs(animate:GetDescendants()) do
                                if mine:IsA("Animation") and mine.Name == a.Name then
                                    map[relPath(mine, animate)] = a.AnimationId
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if next(map) == nil then return false end
    applyAnimMap(animate, map)
    return true
end

-- ========== Share with other players (uses the game's own "wear" remote) ==========
local function findWearRemote()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local w = remotes and remotes:FindFirstChild("Wear")
    if w then return w end
    for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
        if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction")) and d.Name:lower():find("wear") then
            return d
        end
    end
end

local function printRemoteCandidates()
    local names = {}
    for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
            local n = d.Name:lower()
            if n:find("wear") or n:find("avatar") or n:find("cloth") or n:find("outfit")
                or n:find("shirt") or n:find("pant") or n:find("color") or n:find("accessor") then
                table.insert(names, d:GetFullName())
            end
        end
    end
    print("[Aizen] Possible avatar remotes:", #names > 0 and table.concat(names, ", ") or "none found")
end

-- ========== Sharing: learn how THIS game wears items, then replay it ==========
-- Local changes are only seen by you. To make other players see the copy, the script must
-- call the game's own "wear" remote. Every game names/uses it differently, so instead of
-- guessing, tap "Learn Shirt / Pants / Acc", then wear ONE such item through the game's
-- own menu. The script records that remote call and replays it with the copied item ids.
local LEARN_FILE = "AizenAvatarLearn.json"
local learned = {}      -- kind -> {remote, args (packed), idx, path}
local learning = nil    -- kind currently being learned
local spyInstalled = false
local stripOld = false  -- also "wear" your old accessories again to take them off (toggle remotes)
local server = nil      -- what we believe is worn on the server: {Shirt, Pants, Tee, Acc = {}}
local onLearned         -- set by the UI below

local function pathOf(inst)
    local p, cur = {}, inst
    while cur and cur ~= game do
        table.insert(p, 1, cur.Name)
        cur = cur.Parent
    end
    return p
end

local function resolvePath(p)
    local cur = game
    for i, name in ipairs(p) do
        if i == 1 then
            local ok, svc = pcall(game.GetService, game, name)
            cur = (ok and svc) or game:FindFirstChild(name)
        else
            cur = cur:FindFirstChild(name)
        end
        if not cur then return nil end
    end
    return cur
end

local function saveLearned()
    pcall(function()
        if not writefile then return end
        local out = {}
        for kind, t in pairs(learned) do
            local plain = true
            for i = 1, t.args.n do
                local ty = type(t.args[i])
                if ty ~= "string" and ty ~= "number" and ty ~= "boolean" then plain = false end
            end
            if plain then
                local a = {}
                for i = 1, t.args.n do a[i] = t.args[i] end
                out[kind] = {path = t.path, args = a, n = t.args.n, idx = t.idx}
            end
        end
        writefile(LEARN_FILE, HttpService:JSONEncode(out))
    end)
end

pcall(function()
    if not (isfile and readfile and isfile(LEARN_FILE)) then return end
    local data = HttpService:JSONDecode(readfile(LEARN_FILE))
    for kind, t in pairs(data) do
        local remote = resolvePath(t.path)
        if remote and (remote:IsA("RemoteEvent") or remote:IsA("RemoteFunction")) then
            local args = {n = t.n}
            for i = 1, t.n do args[i] = t.args[i] end
            learned[kind] = {remote = remote, args = args, idx = t.idx, path = t.path}
        end
    end
end)

-- Watches the game's own outgoing remote calls while a "Learn" is active
local function installSpy()
    if spyInstalled then return true end
    if not (hookmetamethod and getnamecallmethod) then return false end
    local ok = pcall(function()
        local old
        local function hook(self, ...)
            local method = getnamecallmethod()
            if learning and (method == "FireServer" or method == "InvokeServer")
                and typeof(self) == "Instance"
                and not (checkcaller and checkcaller()) then
                local args = table.pack(...)
                local idx
                for i = 1, args.n do
                    local v = args[i]
                    if type(v) == "number" and v >= 1000 and v % 1 == 0 then idx = i break end
                end
                if idx then
                    local kind, remote = learning, self
                    learning = nil
                    task.defer(function()
                        local t = {remote = remote, args = args, idx = idx, path = pathOf(remote)}
                        learned[kind] = t
                        if onLearned then onLearned(kind, t) end
                    end)
                end
            end
            return old(self, ...)
        end
        old = hookmetamethod(game, "__namecall", newcclosure and newcclosure(hook) or hook)
    end)
    spyInstalled = ok
    return ok
end

local function startLearn(kind)
    if not installSpy() then return false end
    learning = kind
    return true
end

local function replayLearned(kind, id)
    local t = learned[kind]
    if not t or not t.remote or not t.remote.Parent then return false end
    local args = table.clone(t.args)
    args[t.idx] = id
    local remote = t.remote
    if remote:IsA("RemoteFunction") then
        return (pcall(function() return remote:InvokeServer(table.unpack(args, 1, args.n)) end))
    end
    return (pcall(function() remote:FireServer(table.unpack(args, 1, args.n)) end))
end

local function callWear(remote, id)
    if remote:IsA("RemoteFunction") then
        return (pcall(function() return remote:InvokeServer(id) end))
    end
    return (pcall(function() remote:FireServer(id) end))
end

-- Flattens a description into {kind, id} items (Shirt / Pants / Tee / Acc)
local function collectItems(desc)
    local items, seen = {}, {}
    local function add(kind, id)
        id = tonumber(id)
        if id and id ~= 0 and not seen[kind .. id] then
            seen[kind .. id] = true
            table.insert(items, {kind = kind, id = id})
        end
    end
    add("Shirt", desc.Shirt)
    add("Pants", desc.Pants)
    add("Tee", desc.GraphicTShirt)
    local okAcc, accs = pcall(function() return desc:GetAccessories(true) end)
    if okAcc and accs then
        for _, a in ipairs(accs) do add("Acc", a.AssetId) end
    end
    return items
end

local function ensureServerState()
    if server then return end
    server = {Acc = {}}
    if originalDesc then
        for _, it in ipairs(collectItems(originalDesc)) do
            if it.kind == "Acc" then server.Acc[it.id] = true else server[it.kind] = it.id end
        end
    end
end

-- Returns: sent, total (nil if there is no way to share in this game yet)
local function shareWithOthers(desc, forceStrip)
    ensureServerState()
    local fallback = findWearRemote()
    if not fallback and next(learned) == nil then
        printRemoteCandidates()
        return nil
    end

    local items = collectItems(desc)
    local want = {Acc = {}}
    local todo = {}
    for _, it in ipairs(items) do
        if it.kind == "Acc" then want.Acc[it.id] = true else want[it.kind] = it.id end
        local have
        if it.kind == "Acc" then have = server.Acc[it.id] else have = (server[it.kind] == it.id) end
        if not have then table.insert(todo, {kind = it.kind, id = it.id}) end
    end
    if stripOld or forceStrip then
        for id in pairs(server.Acc) do
            if not want.Acc[id] then table.insert(todo, {kind = "Acc", id = id, remove = true}) end
        end
    end

    local sent = 0
    for _, it in ipairs(todo) do
        local ok = false
        if learned[it.kind] then
            ok = replayLearned(it.kind, it.id)
        elseif fallback then
            ok = callWear(fallback, it.id)
        end
        if ok then
            sent += 1
            if it.kind == "Acc" then
                server.Acc[it.id] = (not it.remove) or nil
            else
                server[it.kind] = it.id
            end
        end
        task.wait(0.25)
    end
    return sent, #todo
end

-- Finds a player in this server by username or display name (exact first, then prefix)
local function findServerPlayer(text)
    local lower = text:lower()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Name:lower() == lower or plr.DisplayName:lower() == lower then
            return plr
        end
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Name:lower():sub(1, #lower) == lower or plr.DisplayName:lower():sub(1, #lower) == lower then
            return plr
        end
    end
end

local copying = false
local function copyAvatar(input)
    if copying then return end
    input = tostring(input or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if input == "" then
        aStatus.Text = "Type a name first"
        return
    end
    copying = true
    aStatus.Text = "Copying..."

    local ok, err = pcall(function()
        local desc, label
        local target = findServerPlayer(input)

        -- Best precision: what the player is wearing right now
        if target and target.Character then
            local th = target.Character:FindFirstChildOfClass("Humanoid")
            if th then
                local okD, d = pcall(function() return th:GetAppliedDescription() end)
                if okD and d then desc, label = d, target.Name end
            end
        end

        -- Otherwise use their saved Roblox avatar (works for anyone, even offline)
        if not desc then
            local userId = tonumber(input)
            if not userId then
                local okI, id = pcall(function() return Players:GetUserIdFromNameAsync(input) end)
                if okI then userId = id end
            end
            if userId then
                local okD, d = pcall(function()
                    return Players:GetHumanoidDescriptionFromUserId(userId)
                end)
                if okD and d then desc, label = d, tostring(input) end
            end
        end

        if not desc then
            aStatus.Text = "User not found"
            return
        end

        currentSource = (target and target.Character) or nil
        local okA, mode = applyDesc(desc)
        if not okA then
            aStatus.Text = "Failed: " .. tostring(mode):sub(1, 40)
            return
        end
        lastDesc = desc
        aStatus.Text = "Applying 3D clothes + animations..."
        pcall(ensureLayered, desc)
        pcall(copyAnimations, desc)

        aStatus.Text = "Sharing with others..."
        local sent, total = shareWithOthers(desc)
        local msg
        if sent == nil then
            msg = "Copied (local only) - tap Learn"
        elseif total == 0 then
            msg = "Copied (already worn)"
        else
            msg = ("Copied: sent %d/%d"):format(sent, total)
        end
        aStatus.Text = msg
        print("[Aizen] " .. tostring(label) .. " -> " .. msg)
    end)
    copying = false
    if not ok then
        aStatus.Text = "Error: " .. tostring(err):sub(1, 40)
        warn("[Aizen] copy error:", err)
    end
end

local copyBtn = makeButton(abody, "Copy", function() copyAvatar(aNameBox.Text) end)
copyBtn.Size = UDim2.new(0, 56, 0, 26)
copyBtn.Position = UDim2.new(0, 6, 0, 28)
copyBtn.BackgroundColor3 = Color3.fromRGB(90, 60, 140)

local resetBtn = makeButton(abody, "Reset", function()
    if originalDesc then
        currentSource = nil
        local ok = applyDesc(originalDesc, true)
        pcall(function()
            local animate = player.Character and player.Character:FindFirstChild("Animate")
            if animate and animSnapshot then applyAnimMap(animate, animSnapshot) end
        end)
        lastDesc = nil
        aStatus.Text = ok and "Back to your avatar" or "Reset failed"
        task.spawn(function()
            local sent = shareWithOthers(originalDesc, true)
            if ok and sent and sent > 0 then aStatus.Text = "Back to your avatar (shared)" end
        end)
    else
        aStatus.Text = "No saved avatar"
    end
end)
resetBtn.Size = UDim2.new(0, 56, 0, 26)
resetBtn.Position = UDim2.new(0, 66, 0, 28)
resetBtn.BackgroundColor3 = Color3.fromRGB(110, 45, 70)

-- Players in the server (tap to copy)
local aList = Instance.new("ScrollingFrame")
aList.Size = UDim2.new(1, -12, 1, -168)
aList.Position = UDim2.new(0, 6, 0, 104)
aList.CanvasSize = UDim2.new(0, 0, 0, 0)
aList.AutomaticCanvasSize = Enum.AutomaticSize.Y
aList.Parent = abody
styleScroll(aList)
local aListPad = Instance.new("UIPadding", aList)
aListPad.PaddingLeft = UDim.new(0, 4)
aListPad.PaddingRight = UDim.new(0, 6)
aListPad.PaddingTop = UDim.new(0, 4)
aListPad.PaddingBottom = UDim.new(0, 4)
local aLayout = Instance.new("UIListLayout", aList)
aLayout.Padding = UDim.new(0, 4)
aLayout.SortOrder = Enum.SortOrder.LayoutOrder

-- Player list: built only when the window is first opened, and in small batches
-- (building everything at once is what made opening the window lag)
local playerButtons = {}
local listBuilt = false

local function makePlayerButton(plr)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 44)
    b.BackgroundColor3 = Color3.fromRGB(34, 28, 52)
    b.Text = ""
    b.AutoButtonColor = false
    b.Parent = aList
    corner(b, 8)
    local bSt = Instance.new("UIStroke", b)
    bSt.Color = Color3.fromRGB(90, 72, 138)
    bSt.Thickness = 1
    bSt.Transparency = 0.55
    b.MouseEnter:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(48, 39, 74)}):Play()
        TweenService:Create(bSt, TweenInfo.new(0.12), {Transparency = 0.15}):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.14), {BackgroundColor3 = Color3.fromRGB(34, 28, 52)}):Play()
        TweenService:Create(bSt, TweenInfo.new(0.14), {Transparency = 0.55}):Play()
    end)

    local img = Instance.new("ImageLabel")
    img.Size = UDim2.new(0, 34, 0, 34)
    img.Position = UDim2.new(0, 5, 0.5, -17)
    img.BackgroundColor3 = Color3.fromRGB(20, 17, 32)
    img.BorderSizePixel = 0
    img.Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48"):format(plr.UserId)
    img.Parent = b
    corner(img, 17)
    local imgSt = Instance.new("UIStroke", img)
    imgSt.Color = Color3.fromRGB(165, 95, 255)
    imgSt.Thickness = 1.2
    imgSt.Transparency = 0.35

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -44, 1, -4)
    lbl.Position = UDim2.new(0, 42, 0, 2)
    lbl.BackgroundTransparency = 1
    lbl.Text = plr.DisplayName .. "\n@" .. plr.Name
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.Parent = b

    b.MouseButton1Click:Connect(function()
        aNameBox.Text = plr.Name
        copyAvatar(plr.Name)
    end)
    return b
end

local function addPlayerButton(plr)
    if plr == player or playerButtons[plr] then return end
    playerButtons[plr] = makePlayerButton(plr)
end

local function clearList()
    for _, c in ipairs(aList:GetChildren()) do
        if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
    end
    playerButtons = {}
    listBuilt = false
end

local function buildList()
    if listBuilt then return end
    listBuilt = true
    task.spawn(function()
        local n = 0
        for _, plr in ipairs(Players:GetPlayers()) do
            if not listBuilt then return end
            addPlayerButton(plr)
            n += 1
            if n % 3 == 0 then task.wait() end -- let the frame breathe
        end
    end)
end

Players.PlayerAdded:Connect(function(plr)
    if listBuilt then task.wait(0.5) addPlayerButton(plr) end
end)
Players.PlayerRemoving:Connect(function(plr)
    local b = playerButtons[plr]
    if b then b:Destroy() playerButtons[plr] = nil end
end)

-- Scan: lists the game's avatar-related remotes so we can see what this game supports
local scanShown = false
local scanBtn
local function scanRemotes()
    if scanShown then
        -- go back to the player list
        scanShown = false
        scanBtn.Text = "Scan"
        clearList()
        aStatus.Text = "Tap a player or type a name"
        buildList()
        return
    end
    scanShown = true
    scanBtn.Text = "Back"
    clearList()
    listBuilt = true -- keep the player list from rebuilding over the scan results
    local keys = {"wear", "avatar", "cloth", "outfit", "shirt", "pant", "color", "accessor",
        "body", "skin", "face", "hair", "head", "hat", "bundle", "torso", "arm", "leg",
        "scale", "size", "morph", "charact", "appear", "rp"}
    local found, total = {}, 0
    for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
            total += 1
            local n = d.Name:lower()
            for _, k in ipairs(keys) do
                if n:find(k, 1, true) then
                    local path = d:GetFullName():gsub("^ReplicatedStorage%.", "")
                    table.insert(found, path .. (d:IsA("RemoteFunction") and "  [F]" or "  [E]"))
                    break
                end
            end
        end
    end
    aStatus.Text = ("Remotes: %d total, %d matched"):format(total, #found)
    print("[Aizen] Avatar remotes:", table.concat(found, " | "))
    for i, name in ipairs(found) do
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, 0, 0, 0)
        l.AutomaticSize = Enum.AutomaticSize.Y
        l.BackgroundColor3 = Color3.fromRGB(45, 40, 60)
        l.TextColor3 = Color3.new(1, 1, 1)
        l.Font = Enum.Font.Gotham
        l.TextSize = 10
        l.TextWrapped = true
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.Text = " " .. name
        l.LayoutOrder = i
        l.Parent = aList
        corner(l, 4)
    end
end

scanBtn = makeButton(abody, "Scan", scanRemotes)
scanBtn.Size = UDim2.new(0, 56, 0, 26)
scanBtn.Position = UDim2.new(0, 126, 0, 28)
scanBtn.BackgroundColor3 = Color3.fromRGB(45, 90, 120)

local GREEN, GREY = Color3.fromRGB(50, 130, 80), Color3.fromRGB(60, 50, 85)

local modeBtn
modeBtn = makeButton(abody, "Face: OFF", function()
    copyFace = not copyFace
    modeBtn.Text = "Face: " .. (copyFace and "ON" or "OFF")
    modeBtn.BackgroundColor3 = copyFace and GREEN or GREY
end)
modeBtn.Size = UDim2.new(0.5, -9, 0, 26)
modeBtn.Position = UDim2.new(0, 6, 1, -58)
modeBtn.TextSize = 11

local bodyBtn
bodyBtn = makeButton(abody, "Body: ON", function()
    copyBody = not copyBody
    bodyBtn.Text = "Body: " .. (copyBody and "ON" or "OFF")
    bodyBtn.BackgroundColor3 = copyBody and GREEN or GREY
end)
bodyBtn.Size = UDim2.new(0.5, -9, 0, 26)
bodyBtn.Position = UDim2.new(0.5, 3, 1, -58)
bodyBtn.TextSize = 11
bodyBtn.BackgroundColor3 = GREEN

local keepAvBtn
keepAvBtn = makeButton(abody, "Keep: OFF", function()
    keepRespawn = not keepRespawn
    keepAvBtn.Text = "Keep: " .. (keepRespawn and "ON" or "OFF")
    keepAvBtn.BackgroundColor3 = keepRespawn and GREEN or GREY
end)
keepAvBtn.Size = UDim2.new(0.5, -9, 0, 26)
keepAvBtn.Position = UDim2.new(0, 6, 1, -28)
keepAvBtn.TextSize = 11

local stripBtn
stripBtn = makeButton(abody, "Strip old: OFF", function()
    stripOld = not stripOld
    stripBtn.Text = "Strip old: " .. (stripOld and "ON" or "OFF")
    stripBtn.BackgroundColor3 = stripOld and GREEN or GREY
end)
stripBtn.Size = UDim2.new(0.5, -9, 0, 26)
stripBtn.Position = UDim2.new(0.5, 3, 1, -28)
stripBtn.TextSize = 11

-- Learn row: teaches the script how this game wears items so other players see the copy
local learnBtns = {}
local LEARN_HINT = {Shirt = "a SHIRT", Pants = "PANTS", Acc = "a HAT / HAIR"}
local function refreshLearnBtns()
    for kind, b in pairs(learnBtns) do
        local has = learned[kind] ~= nil
        b.Text = (has and "✓ " or "Learn ") .. kind
        b.BackgroundColor3 = has and GREEN or Color3.fromRGB(45, 90, 120)
    end
end
onLearned = function(kind, t)
    aStatus.Text = ("Learned %s: %s"):format(kind, t.remote.Name)
    print(("[Aizen] Learned %s -> %s (arg %d)"):format(kind, t.remote:GetFullName(), t.idx))
    refreshLearnBtns()
    saveLearned()
end
for i, kind in ipairs({"Shirt", "Pants", "Acc"}) do
    local b = makeButton(abody, "Learn " .. kind, function()
        if learning == kind then
            learning = nil
            aStatus.Text = "Learn cancelled"
            return
        end
        if not startLearn(kind) then
            aStatus.Text = "Executor can't hook remotes"
            return
        end
        aStatus.Text = "Now wear " .. LEARN_HINT[kind] .. " in the game's menu"
        task.delay(30, function()
            if learning == kind then
                learning = nil
                aStatus.Text = "Learn timed out"
            end
        end)
    end)
    b.Size = UDim2.new(0, 56, 0, 26)
    b.Position = UDim2.new(0, 6 + (i - 1) * 60, 0, 56)
    b.TextSize = 10
    learnBtns[kind] = b
end
refreshLearnBtns()

player.CharacterAdded:Connect(function()
    server = nil   -- a respawn resets what the server thinks you are wearing
    if keepRespawn and lastDesc then
        task.wait(1.5)
        applyDesc(lastDesc)
        pcall(ensureLayered, lastDesc)
        pcall(copyAnimations, lastDesc)
        pcall(shareWithOthers, lastDesc)
    end
end)

aNameBox.FocusLost:Connect(function(enter)
    if enter then copyAvatar(aNameBox.Text) end
end)

-- NOTE: everything from here on runs inside its own function. Roblox/Luau allows only 200 local
-- variables per function, and this script had grown past that (which stopped it from running at all).
;(function()

-- ========== Aizen Chat (private chat for script users only) ==========
-- Messages do NOT go through Roblox chat, so only people running this script can read them.
-- With Firebase set up (recommended) the [OWNER] tag is checked by Firebase's security rules,
-- so nobody can fake it. Without Firebase it falls back to the public ntfy.sh relay
-- (no verified owner tag).
local CHAT_TOPIC = "aizen-panel-chat-k7q2x9f4m1"
local CHAT_URL = "https://ntfy.sh/" .. CHAT_TOPIC   -- fallback relay
local POLL_EVERY = 5      -- seconds between checks for new messages
local SEND_EVERY = 2      -- seconds between your messages
local MAX_LEN = 150
local MAX_LOG = 60

-- ===== Firebase settings (see firebase-rules.json) =====
local FIREBASE_URL = "https://aizenrechat-default-rtdb.firebaseio.com"      -- e.g. "https://your-project-default-rtdb.firebaseio.com"
local FIREBASE_API_KEY = "AIzaSyC6MTnIx3Gb7n__fWMqs3yQpG0TECWfjHU"  -- Firebase console -> Project settings -> Web API key

-- Your owner login. Do NOT write these in this file if it is public. Run these in your
-- executor BEFORE loading the script:
--   getgenv().AIZEN_OWNER_EMAIL = "you@example.com"
--   getgenv().AIZEN_OWNER_PASSWORD = "your password"
local OWNER_EMAIL, OWNER_PASSWORD = "", ""
pcall(function()
    local g = getgenv()
    OWNER_EMAIL = tostring(g.AIZEN_OWNER_EMAIL or "")
    OWNER_PASSWORD = tostring(g.AIZEN_OWNER_PASSWORD or "")
end)

local httpRequest = (syn and syn.request) or (http and http.request) or http_request or request

local idToken, tokenExpires = nil, 0
local function getOwnerToken()
    if OWNER_EMAIL == "" or OWNER_PASSWORD == "" or FIREBASE_API_KEY == "" or not httpRequest then
        return nil
    end
    if idToken and os.time() < tokenExpires then return idToken end
    local ok, res = pcall(httpRequest, {
        Url = "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=" .. FIREBASE_API_KEY,
        Method = "POST",
        Headers = {["Content-Type"] = "application/json"},
        Body = HttpService:JSONEncode({
            email = OWNER_EMAIL,
            password = OWNER_PASSWORD,
            returnSecureToken = true,
        }),
    })
    if not ok or not res or not res.Body then return nil end
    local okJ, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
    if okJ and type(data) == "table" and data.idToken then
        idToken = data.idToken
        tokenExpires = os.time() + (tonumber(data.expiresIn) or 3600) - 120
        return idToken
    end
    return nil
end

local chatWin = makeWindow({
    title = "AIZEN CHAT  <font size='10' color='rgb(165,160,185)'>script users</font>",
    minTitle = "CHAT",
    w = 248, h = 365, minW = 115,
    pos = UDim2.new(0, 224, 0, 50),
})
local cbody = chatWin.body

-- Status row: colored dot + text + character counter
local cDot = Instance.new("Frame")
cDot.Size = UDim2.new(0, 8, 0, 8)
cDot.Position = UDim2.new(0, 8, 0, 6)
cDot.BackgroundColor3 = Color3.fromRGB(240, 190, 60)
cDot.Parent = cbody
corner(cDot, 4)

local cStatus = Instance.new("TextLabel")
cStatus.Size = UDim2.new(1, -112, 0, 16)
cStatus.Position = UDim2.new(0, 20, 0, 2)
cStatus.BackgroundTransparency = 1
cStatus.TextColor3 = Color3.fromRGB(180, 180, 180)
cStatus.Font = Enum.Font.Gotham
cStatus.TextSize = 10
cStatus.TextXAlignment = Enum.TextXAlignment.Left
cStatus.Text = "Opening chat..."
cStatus.Parent = cbody

local cCount = Instance.new("TextLabel")
cCount.Size = UDim2.new(0, 60, 0, 16)
cCount.Position = UDim2.new(1, -66, 0, 2)
cCount.BackgroundTransparency = 1
cCount.TextColor3 = Color3.fromRGB(130, 125, 150)
cCount.Font = Enum.Font.Gotham
cCount.TextSize = 10
cCount.TextXAlignment = Enum.TextXAlignment.Right
cCount.Text = "0/" .. MAX_LEN
cCount.Parent = cbody

-- the dot changes color with the status text
cStatus:GetPropertyChangedSignal("Text"):Connect(function()
    local t = cStatus.Text:lower()
    if t == "online" then
        cDot.BackgroundColor3 = Color3.fromRGB(80, 220, 130)
    elseif t:find("offline") or t:find("failed") or t:find("executor") then
        cDot.BackgroundColor3 = Color3.fromRGB(235, 80, 80)
    else
        cDot.BackgroundColor3 = Color3.fromRGB(240, 190, 60)
    end
end)

-- Message area
local cLog = Instance.new("ScrollingFrame")
cLog.Size = UDim2.new(1, -12, 1, -86)
cLog.Position = UDim2.new(0, 6, 0, 44)
cLog.CanvasSize = UDim2.new(0, 0, 0, 0)
cLog.AutomaticCanvasSize = Enum.AutomaticSize.Y
cLog.Parent = cbody
styleScroll(cLog)
local cLogLayout = Instance.new("UIListLayout", cLog)
cLogLayout.Padding = UDim.new(0, 6)
cLogLayout.SortOrder = Enum.SortOrder.LayoutOrder
local cLogPad = Instance.new("UIPadding", cLog)
cLogPad.PaddingLeft = UDim.new(0, 6)
cLogPad.PaddingRight = UDim.new(0, 8)
cLogPad.PaddingTop = UDim.new(0, 6)
cLogPad.PaddingBottom = UDim.new(0, 6)

local cEmpty = Instance.new("TextLabel")
cEmpty.Size = UDim2.new(1, -24, 0, 40)
cEmpty.Position = UDim2.new(0, 12, 0.4, 20)
cEmpty.BackgroundTransparency = 1
cEmpty.TextColor3 = Color3.fromRGB(130, 125, 150)
cEmpty.Font = Enum.Font.Gotham
cEmpty.TextSize = 12
cEmpty.TextWrapped = true
cEmpty.Text = "No messages yet.\nSay hi to other script users!"
cEmpty.Parent = cbody

-- Input
local cBox = Instance.new("TextBox")
cBox.Size = UDim2.new(1, -60, 0, 30)
cBox.Position = UDim2.new(0, 6, 1, -34)
cBox.PlaceholderText = "Message... (/clear to wipe)"
cBox.Text = ""
cBox.Font = Enum.Font.Gotham
cBox.TextSize = 12
cBox.ClearTextOnFocus = false
cBox.TextXAlignment = Enum.TextXAlignment.Left
cBox.Parent = cbody
styleInput(cBox)

cBox:GetPropertyChangedSignal("Text"):Connect(function()
    if #cBox.Text > MAX_LEN then cBox.Text = cBox.Text:sub(1, MAX_LEN) end
    cCount.Text = #cBox.Text .. "/" .. MAX_LEN
end)

local function escapeRich(t)
    return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local dm = {}   -- private-message state + functions (filled in further down)
local chatTab = "public"
local applyChatTab
local logCount = 0
local unread = 0
local MAX_BUBBLE = 176

-- Adds a message bubble. mine = your own message (right side), owner = gold [OWNER] tag,
-- ts = unix time in seconds, kind = "announce" for owner announcements
local function addChatLine(name, text, mine, owner, ts, kind, senderId)
    logCount += 1
    local isAnn = kind == "announce"
    local isDM = kind == "dm"

    local row = Instance.new("Frame")
    row.Name = "Row"
    row.Size = UDim2.new(1, 0, 0, 0)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.BackgroundTransparency = 1
    row.LayoutOrder = logCount
    row:SetAttribute("Kind", (kind == "dm") and "dm" or "pub")
    row.Visible = (chatTab == "private") == (kind == "dm")
    if row.Visible then cEmpty.Visible = false end
    row.Parent = cLog

    local bubble = Instance.new("Frame")
    bubble.AutomaticSize = Enum.AutomaticSize.XY
    bubble.Size = UDim2.new(0, 0, 0, 0)
    if isAnn then
        bubble.AnchorPoint = Vector2.new(0.5, 0)
        bubble.Position = UDim2.new(0.5, 0, 0, 0)
        bubble.BackgroundColor3 = Color3.fromRGB(62, 48, 18)
    elseif mine then
        bubble.AnchorPoint = Vector2.new(1, 0)
        bubble.Position = UDim2.new(1, 0, 0, 0)
        bubble.BackgroundColor3 = Color3.fromRGB(80, 62, 155)
    else
        bubble.AnchorPoint = Vector2.new(0, 0)
        bubble.Position = UDim2.new(0, 0, 0, 0)
        bubble.BackgroundColor3 = Color3.fromRGB(44, 39, 62)
    end
    if isDM then
        bubble.BackgroundColor3 = mine and Color3.fromRGB(105, 45, 110) or Color3.fromRGB(80, 38, 90)
    end
    bubble.Parent = row
    corner(bubble, 10)

    local pad = Instance.new("UIPadding", bubble)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)
    pad.PaddingTop = UDim.new(0, 5)
    pad.PaddingBottom = UDim.new(0, 5)
    local lay = Instance.new("UIListLayout", bubble)
    lay.Padding = UDim.new(0, 2)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    local limit = Instance.new("UISizeConstraint", bubble)
    limit.MaxSize = Vector2.new(isAnn and (MAX_BUBBLE + 20) or MAX_BUBBLE, math.huge)

    if owner or isAnn or isDM then
        local st = Instance.new("UIStroke", bubble)
        st:SetAttribute("NoTheme", true)
        st.Color = isDM and Color3.fromRGB(255, 143, 208) or Color3.fromRGB(255, 200, 61)
        st.Thickness = 1
    end

    local timeText = os.date("%H:%M", math.floor(ts or os.time()))
    local nameColor = mine and "#c9f5d9" or "#b98aff"
    local tag = owner and "<font color='#ffc83d'><b>OWNER</b></font>  " or ""
    if isDM then tag = tag .. "<font color='#ff8fd0'><b>PRIVATE</b></font>  " end
    local shownName = mine and "You" or name
    if isDM and mine then shownName = "You > " .. name end

    -- other people's names can be tapped to start a private chat with them
    local canTap = (not mine) and senderId ~= nil and not isAnn
    local nameText = escapeRich(shownName)
    if canTap then nameText = "<u>" .. nameText .. "</u>" end

    local head = Instance.new(canTap and "TextButton" or "TextLabel")
    head.AutomaticSize = Enum.AutomaticSize.XY
    head.Size = UDim2.new(0, 0, 0, 0)
    head.BackgroundTransparency = 1
    head.RichText = true
    head.Font = Enum.Font.Gotham
    head.TextSize = 10
    head.TextColor3 = Color3.new(1, 1, 1)
    head.TextXAlignment = Enum.TextXAlignment.Left
    head.LayoutOrder = 1
    head.Text = ("%s<font color='%s'><b>%s</b></font>  <font color='#8d88a8'>%s</font>"):format(
        tag, nameColor, nameText, timeText)
    if canTap then
        head.AutoButtonColor = false
        head.MouseButton1Click:Connect(function() dm.select(senderId, name) end)
    end
    head.Parent = bubble

    local msg = Instance.new("TextLabel")
    msg.AutomaticSize = Enum.AutomaticSize.XY
    msg.Size = UDim2.new(0, 0, 0, 0)
    msg.BackgroundTransparency = 1
    msg.Font = Enum.Font.Gotham
    msg.TextSize = 12
    msg.TextColor3 = Color3.new(1, 1, 1)
    msg.TextWrapped = true
    msg.TextXAlignment = Enum.TextXAlignment.Left
    msg.LayoutOrder = 2
    msg.Text = text
    msg.Parent = bubble
    local msgLimit = Instance.new("UISizeConstraint", msg)
    msgLimit.MaxSize = Vector2.new((isAnn and (MAX_BUBBLE + 20) or MAX_BUBBLE) - 16, math.huge)

    -- keep the log from growing forever
    local rows = {}
    for _, c in ipairs(cLog:GetChildren()) do
        if c.Name == "Row" then table.insert(rows, c) end
    end
    if #rows > MAX_LOG then
        table.sort(rows, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
        rows[1]:Destroy()
    end

    -- scroll to the newest message
    task.defer(function() cLog.CanvasPosition = Vector2.new(0, 1e6) end)
    task.delay(0.1, function() cLog.CanvasPosition = Vector2.new(0, 1e6) end)
end

local mySent = {}     -- nonces of messages we sent (so the poll doesn't show them twice)
local seenIds = {}    -- relay message ids already shown
local lastSent = 0
local polling = false
local lastTime = nil

-- Wipes the messages from YOUR chat window (does not delete them for anyone else)
local function clearChatLog()
    for _, c in ipairs(cLog:GetChildren()) do
        if c.Name == "Row" then c:Destroy() end
    end
    cEmpty.Text = "Chat cleared."
    cEmpty.Visible = true
end

local function chatSend(text)
    text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return end

    -- Commands
    if text:lower() == "/clear" then
        clearChatLog()
        return
    end

    -- Private tab: the message goes only to the person you picked
    if chatTab == "private" then
        if not dm.target then
            cStatus.Text = "Enter a username above first"
            return
        end
        if os.clock() - lastSent < SEND_EVERY then
            cStatus.Text = "Slow down a little..."
            return
        end
        lastSent = os.clock()
        dm.send(text:sub(1, MAX_LEN))
        return
    end
    if not httpRequest then
        cStatus.Text = "Executor has no HTTP support"
        return
    end
    if os.clock() - lastSent < SEND_EVERY then
        cStatus.Text = "Slow down a little..."
        return
    end
    lastSent = os.clock()
    text = text:sub(1, MAX_LEN)

    local nonce = HttpService:GenerateGUID(false)
    mySent[nonce] = true
    addChatLine(player.DisplayName, text, true, FIREBASE_URL ~= "" and OWNER_EMAIL ~= "", os.time())

    task.spawn(function()
        local payload = HttpService:JSONEncode({
            n = nonce,
            u = player.Name,
            d = player.DisplayName,
            i = player.UserId,
            t = text,
        })
        local req
        if FIREBASE_URL ~= "" then
            local token = getOwnerToken()
            local body = HttpService:JSONEncode({
                n = nonce,
                u = player.Name,
                d = player.DisplayName,
                i = player.UserId,
                t = text,
                o = token ~= nil,                 -- Firebase rules only accept o=true from the owner
                time = {[".sv"] = "timestamp"},   -- server-side timestamp
            })
            req = {
                Url = FIREBASE_URL .. "/chat.json" .. (token and ("?auth=" .. token) or ""),
                Method = "POST",
                Headers = {["Content-Type"] = "application/json"},
                Body = body,
            }
        else
            req = {Url = CHAT_URL, Method = "POST", Headers = {["Content-Type"] = "text/plain"}, Body = payload}
        end
        local ok, res = pcall(httpRequest, req)
        if ok and res and (res.StatusCode == 200 or res.Success) then
            cStatus.Text = "Online"
        else
            cStatus.Text = "Send failed"
        end
    end)
end

local sendBtn = makeButton(cbody, "Send", function()
    local t = cBox.Text
    cBox.Text = ""
    chatSend(t)
end)
sendBtn.Size = UDim2.new(0, 48, 0, 30)
sendBtn.Position = UDim2.new(1, -54, 1, -34)
sendBtn.BackgroundColor3 = Color3.fromRGB(90, 60, 140)

cBox.FocusLost:Connect(function(enter)
    if enter then
        local t = cBox.Text
        cBox.Text = ""
        chatSend(t)
    end
end)

local chatOpenBtn -- set when the hub button is created

-- ===== Private messages =====
-- Tap another script user's name to message only them. Messages are stored under that user's
-- id in Firebase, and Firebase's rules only let the person who claimed that id read them.
-- (Needs "Anonymous" sign-in enabled in Firebase Authentication.)
do
    local anon = {token = nil, refresh = nil, uid = nil, exp = 0}
    local claimedUid = nil
    local seen = {}
    local lastDM = nil

    local function decode(body)
        local ok, d = pcall(function() return HttpService:JSONDecode(body) end)
        if ok then return d end
    end
    local function okStatus(res)
        return res and (res.StatusCode == 200 or res.Success)
    end

    -- Anonymous Firebase login (gives this session a private id)
    function dm.getAuth()
        if FIREBASE_URL == "" or FIREBASE_API_KEY == "" or not httpRequest then return nil end
        if anon.token and os.time() < anon.exp then return anon.token, anon.uid end

        if anon.refresh then
            local ok, res = pcall(httpRequest, {
                Url = "https://securetoken.googleapis.com/v1/token?key=" .. FIREBASE_API_KEY,
                Method = "POST",
                Headers = {["Content-Type"] = "application/x-www-form-urlencoded"},
                Body = "grant_type=refresh_token&refresh_token=" .. anon.refresh,
            })
            local d = ok and res and res.Body and decode(res.Body)
            if type(d) == "table" and d.id_token then
                anon.token = d.id_token
                anon.refresh = d.refresh_token or anon.refresh
                anon.uid = d.user_id or anon.uid
                anon.exp = os.time() + (tonumber(d.expires_in) or 3600) - 120
                return anon.token, anon.uid
            end
            anon.refresh = nil
        end

        local ok, res = pcall(httpRequest, {
            Url = "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=" .. FIREBASE_API_KEY,
            Method = "POST",
            Headers = {["Content-Type"] = "application/json"},
            Body = HttpService:JSONEncode({returnSecureToken = true}),
        })
        local d = ok and res and res.Body and decode(res.Body)
        if type(d) == "table" and d.idToken then
            anon.token = d.idToken
            anon.refresh = d.refreshToken
            anon.uid = d.localId
            anon.exp = os.time() + (tonumber(d.expiresIn) or 3600) - 120
            return anon.token, anon.uid
        end
        return nil
    end

    -- Registers "this session owns my Roblox id" so Firebase lets it read messages sent to me
    function dm.claim()
        local token, uid = dm.getAuth()
        if not token then return false end
        if claimedUid == uid then return true end
        local ok, res = pcall(httpRequest, {
            Url = FIREBASE_URL .. "/users/" .. player.UserId .. ".json?auth=" .. token,
            Method = "PUT",
            Headers = {["Content-Type"] = "application/json"},
            Body = HttpService:JSONEncode({uid = uid, name = player.Name}),
        })
        if ok and okStatus(res) then
            claimedUid = uid
            return true
        end
        return false
    end

    function dm.send(text)
        local target = dm.target
        if not target then return end
        addChatLine(target.name, text, true, false, os.time(), "dm")
        task.spawn(function()
            if not dm.claim() then
                cStatus.Text = "Private chat unavailable"
                return
            end
            local token = dm.getAuth()
            local ok, res = pcall(httpRequest, {
                Url = FIREBASE_URL .. "/dm/" .. target.id .. ".json?auth=" .. token,
                Method = "POST",
                Headers = {["Content-Type"] = "application/json"},
                Body = HttpService:JSONEncode({
                    t = text,
                    f = tostring(player.UserId),
                    fn = player.DisplayName:sub(1, 30),
                    n = HttpService:GenerateGUID(false),
                    time = {[".sv"] = "timestamp"},
                }),
            })
            cStatus.Text = (ok and okStatus(res)) and "Online" or "Send failed"
        end)
    end

    -- ===== Separate Direct Messages Window (dmWin) =====
    local dmWin = makeWindow({
        title = "DIRECT MESSAGES  <font size='10' color='rgb(255,143,208)'>private</font>",
        minTitle = "DMs",
        w = 276, h = 390, minW = 135,
        pos = UDim2.new(0, 482, 0, 50),
    })
    local dbody = dmWin.body

    local dmThreads = {}   -- [userId] = {id, name, messages = {}, unread = 0}
    local dmOrder = {}     -- list of userIds, newest active first
    local activeDmId = nil
    local dmButtons = {}

    -- Top search / start new DM bar
    local dmUserBox = Instance.new("TextBox", dbody)
    dmUserBox.Size = UDim2.new(1, -64, 0, 26)
    dmUserBox.Position = UDim2.new(0, 6, 0, 0)
    dmUserBox.PlaceholderText = "Username / User ID..."
    dmUserBox.Text = ""
    dmUserBox.Font = Enum.Font.Gotham
    dmUserBox.TextSize = 11
    dmUserBox.ClearTextOnFocus = false
    styleInput(dmUserBox)

    local dmGoBtn = makeButton(dbody, "DM", function() end)
    dmGoBtn.Size = UDim2.new(0, 48, 0, 26)
    dmGoBtn.Position = UDim2.new(1, -54, 0, 0)
    dmGoBtn.BackgroundColor3 = Color3.fromRGB(130, 55, 145)
    dmGoBtn.TextSize = 11

    -- Horizontal recent conversations strip
    local dmConvScroll = Instance.new("ScrollingFrame", dbody)
    dmConvScroll.Size = UDim2.new(1, -12, 0, 30)
    dmConvScroll.Position = UDim2.new(0, 6, 0, 30)
    dmConvScroll.BackgroundColor3 = Color3.fromRGB(18, 15, 28)
    dmConvScroll.BorderSizePixel = 0
    dmConvScroll.ScrollBarThickness = 2
    dmConvScroll.ScrollingDirection = Enum.ScrollingDirection.X
    dmConvScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    dmConvScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
    corner(dmConvScroll, 7)
    local dmConvLay = Instance.new("UIListLayout", dmConvScroll)
    dmConvLay.FillDirection = Enum.FillDirection.Horizontal
    dmConvLay.Padding = UDim.new(0, 4)
    dmConvLay.VerticalAlignment = Enum.VerticalAlignment.Center
    local dmConvPad = Instance.new("UIPadding", dmConvScroll)
    dmConvPad.PaddingLeft = UDim.new(0, 4)
    dmConvPad.PaddingRight = UDim.new(0, 4)

    -- Active recipient header
    local dmHeader = Instance.new("Frame", dbody)
    dmHeader.Size = UDim2.new(1, -12, 0, 34)
    dmHeader.Position = UDim2.new(0, 6, 0, 64)
    dmHeader.BackgroundColor3 = Color3.fromRGB(28, 22, 42)
    dmHeader.BorderSizePixel = 0
    corner(dmHeader, 8)
    local dmHStroke = Instance.new("UIStroke", dmHeader)
    dmHStroke.Color = Color3.fromRGB(115, 65, 155)
    dmHStroke.Thickness = 1
    dmHStroke.Transparency = 0.45

    local dmAvatar = Instance.new("ImageLabel", dmHeader)
    dmAvatar.Size = UDim2.new(0, 26, 0, 26)
    dmAvatar.Position = UDim2.new(0, 4, 0.5, -13)
    dmAvatar.BackgroundColor3 = Color3.fromRGB(18, 15, 28)
    dmAvatar.BorderSizePixel = 0
    dmAvatar.Image = ""
    dmAvatar.Visible = false
    corner(dmAvatar, 13)

    local dmHeaderTitle = Instance.new("TextLabel", dmHeader)
    dmHeaderTitle.Size = UDim2.new(1, -86, 1, 0)
    dmHeaderTitle.Position = UDim2.new(0, 10, 0, 0)
    dmHeaderTitle.BackgroundTransparency = 1
    dmHeaderTitle.Text = "Select or enter a user to DM"
    dmHeaderTitle.TextColor3 = Color3.fromRGB(220, 200, 240)
    dmHeaderTitle.Font = Enum.Font.GothamBold
    dmHeaderTitle.TextSize = 11
    dmHeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
    dmHeaderTitle.TextTruncate = Enum.TextTruncate.AtEnd

    local dmClearBtn = makeButton(dmHeader, "Clear", function() end)
    dmClearBtn.Size = UDim2.new(0, 42, 0, 22)
    dmClearBtn.Position = UDim2.new(1, -46, 0.5, -11)
    dmClearBtn.BackgroundColor3 = Color3.fromRGB(60, 42, 78)
    dmClearBtn.TextSize = 10
    dmClearBtn.Visible = false

    -- Per-user DM message log
    local dmLog = Instance.new("ScrollingFrame", dbody)
    dmLog.Size = UDim2.new(1, -12, 1, -142)
    dmLog.Position = UDim2.new(0, 6, 0, 102)
    dmLog.CanvasSize = UDim2.new(0, 0, 0, 0)
    dmLog.AutomaticCanvasSize = Enum.AutomaticSize.Y
    styleScroll(dmLog)
    local dmLogLay = Instance.new("UIListLayout", dmLog)
    dmLogLay.Padding = UDim.new(0, 6)
    dmLogLay.SortOrder = Enum.SortOrder.LayoutOrder
    local dmLogPad = Instance.new("UIPadding", dmLog)
    dmLogPad.PaddingLeft = UDim.new(0, 6)
    dmLogPad.PaddingRight = UDim.new(0, 8)
    dmLogPad.PaddingTop = UDim.new(0, 6)
    dmLogPad.PaddingBottom = UDim.new(0, 6)

    local dmEmpty = Instance.new("TextLabel", dbody)
    dmEmpty.Size = UDim2.new(1, -28, 0, 50)
    dmEmpty.Position = UDim2.new(0, 14, 0.5, -10)
    dmEmpty.BackgroundTransparency = 1
    dmEmpty.TextColor3 = Color3.fromRGB(140, 132, 165)
    dmEmpty.Font = Enum.Font.Gotham
    dmEmpty.TextSize = 11
    dmEmpty.TextWrapped = true
    dmEmpty.Text = "No direct messages yet.\nType a username above or tap a name in Chat."

    -- DM Input + Send
    local dmBox = Instance.new("TextBox", dbody)
    dmBox.Size = UDim2.new(1, -64, 0, 30)
    dmBox.Position = UDim2.new(0, 6, 1, -34)
    dmBox.PlaceholderText = "Direct message + Enter"
    dmBox.Text = ""
    dmBox.Font = Enum.Font.Gotham
    dmBox.TextSize = 12
    dmBox.ClearTextOnFocus = false
    dmBox.TextXAlignment = Enum.TextXAlignment.Left
    styleInput(dmBox)

    local dmSendBtn = makeButton(dbody, "Send", function() end)
    dmSendBtn.Size = UDim2.new(0, 50, 0, 30)
    dmSendBtn.Position = UDim2.new(1, -56, 1, -34)
    dmSendBtn.BackgroundColor3 = Color3.fromRGB(130, 55, 145)

    -- Public / DMs button bar in Chat window
    local tabPub = makeButton(cbody, "Public", function() applyChatTab("public") end)
    tabPub.Size = UDim2.new(0.5, -9, 0, 20)
    tabPub.Position = UDim2.new(0, 6, 0, 20)
    tabPub.TextSize = 11
    tabPub.BackgroundColor3 = Color3.fromRGB(90, 60, 140)

    local tabPriv = makeButton(cbody, "DMs", function()
        dmWin.toggle()
        if dmWin.frame.Visible and dm.startChat then dm.startChat() end
    end)
    tabPriv.Size = UDim2.new(0.5, -9, 0, 20)
    tabPriv.Position = UDim2.new(0.5, 3, 0, 20)
    tabPriv.TextSize = 11
    tabPriv.BackgroundColor3 = Color3.fromRGB(105, 45, 110)

    local function totalDmUnread()
        local n = 0
        for _, t in pairs(dmThreads) do n += (t.unread or 0) end
        return n
    end

    local function updateDmBadges()
        local n = totalDmUnread()
        dm.unread = n
        tabPriv.Text = n > 0 and ("DMs (" .. n .. ")") or "DMs"
    end

    local dmMsgOrder = 0
    local function renderDmBubble(msgObj, targetName)
        dmMsgOrder += 1
        dmEmpty.Visible = false
        local mine = msgObj.mine
        local row = Instance.new("Frame", dmLog)
        row.Name = "DMRow"
        row.Size = UDim2.new(1, 0, 0, 0)
        row.AutomaticSize = Enum.AutomaticSize.Y
        row.BackgroundTransparency = 1
        row.LayoutOrder = dmMsgOrder

        local bubble = Instance.new("Frame", row)
        bubble.AutomaticSize = Enum.AutomaticSize.XY
        bubble.Size = UDim2.new(0, 0, 0, 0)
        bubble.AnchorPoint = Vector2.new(mine and 1 or 0, 0)
        bubble.Position = UDim2.new(mine and 1 or 0, 0, 0, 0)
        bubble.BackgroundColor3 = mine and Color3.fromRGB(110, 46, 120) or Color3.fromRGB(46, 33, 66)
        corner(bubble, 10)

        local st = Instance.new("UIStroke", bubble)
        st:SetAttribute("NoTheme", true)
        st.Color = mine and Color3.fromRGB(255, 143, 208) or Color3.fromRGB(150, 95, 195)
        st.Thickness = 1
        st.Transparency = 0.35

        local pad = Instance.new("UIPadding", bubble)
        pad.PaddingLeft = UDim.new(0, 9)
        pad.PaddingRight = UDim.new(0, 9)
        pad.PaddingTop = UDim.new(0, 5)
        pad.PaddingBottom = UDim.new(0, 5)
        local lay = Instance.new("UIListLayout", bubble)
        lay.Padding = UDim.new(0, 2)
        lay.SortOrder = Enum.SortOrder.LayoutOrder
        local lim = Instance.new("UISizeConstraint", bubble)
        lim.MaxSize = Vector2.new(205, math.huge)

        local head = Instance.new("TextLabel", bubble)
        head.AutomaticSize = Enum.AutomaticSize.XY
        head.Size = UDim2.new(0, 0, 0, 0)
        head.BackgroundTransparency = 1
        head.RichText = true
        head.Font = Enum.Font.Gotham
        head.TextSize = 10
        head.TextColor3 = Color3.new(1, 1, 1)
        head.TextXAlignment = Enum.TextXAlignment.Left
        head.LayoutOrder = 1
        local ts = os.date("%H:%M", math.floor(msgObj.ts or os.time()))
        local who = mine and "You" or escapeRich(targetName)
        local col = mine and "#ffb8e2" or "#d4a6ff"
        head.Text = ("<font color='%s'><b>%s</b></font>  <font color='#8d88a8'>%s</font>"):format(col, who, ts)

        local bodyLbl = Instance.new("TextLabel", bubble)
        bodyLbl.AutomaticSize = Enum.AutomaticSize.XY
        bodyLbl.Size = UDim2.new(0, 0, 0, 0)
        bodyLbl.BackgroundTransparency = 1
        bodyLbl.Font = Enum.Font.Gotham
        bodyLbl.TextSize = 12
        bodyLbl.TextColor3 = Color3.new(1, 1, 1)
        bodyLbl.TextWrapped = true
        bodyLbl.TextXAlignment = Enum.TextXAlignment.Left
        bodyLbl.LayoutOrder = 2
        bodyLbl.Text = msgObj.text
        local mlim = Instance.new("UISizeConstraint", bodyLbl)
        mlim.MaxSize = Vector2.new(187, math.huge)

        task.defer(function() dmLog.CanvasPosition = Vector2.new(0, 1e6) end)
    end

    local function ensureThread(id, name)
        id = tostring(id)
        if not dmThreads[id] then
            dmThreads[id] = {id = id, name = name or ("User " .. id), messages = {}, unread = 0}
            table.insert(dmOrder, 1, id)
        elseif name and name ~= "" then
            dmThreads[id].name = name
        end
        return dmThreads[id]
    end

    local refreshConvBar
    local function openThread(id, name)
        local thr = ensureThread(id, name)
        activeDmId = thr.id
        dm.target = {id = thr.id, name = thr.name}
        thr.unread = 0
        updateDmBadges()

        dmAvatar.Image = ("rbxthumb://type=AvatarHeadShot&id=%s&w=48&h=48"):format(thr.id)
        dmAvatar.Visible = true
        dmHeaderTitle.Position = UDim2.new(0, 36, 0, 0)
        dmHeaderTitle.Text = "@" .. thr.name
        dmClearBtn.Visible = true
        dmBox.PlaceholderText = "DM @" .. thr.name .. "..."

        for _, c in ipairs(dmLog:GetChildren()) do
            if c.Name == "DMRow" then c:Destroy() end
        end
        dmEmpty.Visible = (#thr.messages == 0)
        dmEmpty.Text = "Start of your private DM with @" .. thr.name
        for _, m in ipairs(thr.messages) do
            renderDmBubble(m, thr.name)
        end
        refreshConvBar()
    end

    refreshConvBar = function()
        for _, b in pairs(dmButtons) do b:Destroy() end
        dmButtons = {}
        for idx, uid in ipairs(dmOrder) do
            local thr = dmThreads[uid]
            if thr then
                local isAct = (uid == activeDmId)
                local txt = thr.name .. (thr.unread > 0 and (" (" .. thr.unread .. ")") or "")
                local pill = makeButton(dmConvScroll, txt, function()
                    openThread(thr.id, thr.name)
                end)
                pill.AutomaticSize = Enum.AutomaticSize.X
                pill.Size = UDim2.new(0, 0, 0, 22)
                pill.LayoutOrder = idx
                pill.TextSize = 10
                pill.BackgroundColor3 = isAct and Color3.fromRGB(130, 55, 145)
                    or (thr.unread > 0 and Color3.fromRGB(95, 42, 95) or Color3.fromRGB(40, 34, 58))
                local pPad = Instance.new("UIPadding", pill)
                pPad.PaddingLeft = UDim.new(0, 8)
                pPad.PaddingRight = UDim.new(0, 8)
                dmButtons[uid] = pill
            end
        end
    end

    dmClearBtn.MouseButton1Click:Connect(function()
        if activeDmId and dmThreads[activeDmId] then
            dmThreads[activeDmId].messages = {}
            for _, c in ipairs(dmLog:GetChildren()) do
                if c.Name == "DMRow" then c:Destroy() end
            end
            dmEmpty.Text = "DM history cleared locally."
            dmEmpty.Visible = true
        end
    end)

    local function doDmSend()
        local text = (dmBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if text == "" then return end
        dmBox.Text = ""
        if not activeDmId or not dm.target then
            dmHeaderTitle.Text = "Pick or enter a user first!"
            return
        end
        if os.clock() - lastSent < SEND_EVERY then
            dmHeaderTitle.Text = "Slow down a little..."
            task.delay(1.2, function()
                if dm.target then dmHeaderTitle.Text = "@" .. dm.target.name end
            end)
            return
        end
        lastSent = os.clock()
        text = text:sub(1, MAX_LEN)
        local thr = ensureThread(dm.target.id, dm.target.name)
        local msgObj = {text = text, mine = true, ts = os.time()}
        table.insert(thr.messages, msgObj)
        renderDmBubble(msgObj, thr.name)
        dm.send(text)
    end
    dmSendBtn.MouseButton1Click:Connect(doDmSend)
    dmBox.FocusLost:Connect(function(enter)
        if enter then doDmSend() end
    end)

    local function lookupAndOpenDm()
        local raw = (dmUserBox.Text or ""):gsub("%s", "")
        if raw == "" then return end
        dmUserBox.Text = ""
        dmHeaderTitle.Text = "Looking up " .. raw .. "..."
        task.spawn(function()
            local numId = tonumber(raw)
            if numId then
                local ok2, realName = pcall(function() return Players:GetNameFromUserIdAsync(numId) end)
                dm.select(numId, ok2 and realName or ("User" .. numId))
                return
            end
            local ok, id = pcall(function() return Players:GetUserIdFromNameAsync(raw) end)
            if ok and id then
                local ok2, realName = pcall(function() return Players:GetNameFromUserIdAsync(id) end)
                dm.select(id, ok2 and realName or raw)
            else
                dmHeaderTitle.Text = "User not found: " .. raw
            end
        end)
    end
    dmGoBtn.MouseButton1Click:Connect(lookupAndOpenDm)
    dmUserBox.FocusLost:Connect(function(enter)
        if enter then lookupAndOpenDm() end
    end)

    function dm.send(text)
        local target = dm.target
        if not target then return end
        task.spawn(function()
            if not dm.claim() then
                cStatus.Text = "Private chat unavailable"
                return
            end
            local token = dm.getAuth()
            local ok, res = pcall(httpRequest, {
                Url = FIREBASE_URL .. "/dm/" .. target.id .. ".json?auth=" .. token,
                Method = "POST",
                Headers = {["Content-Type"] = "application/json"},
                Body = HttpService:JSONEncode({
                    t = text,
                    f = tostring(player.UserId),
                    fn = player.DisplayName:sub(1, 30),
                    n = HttpService:GenerateGUID(false),
                    time = {[".sv"] = "timestamp"},
                }),
            })
            cStatus.Text = (ok and okStatus(res)) and "Online" or "Send failed"
        end)
    end

    function dm.poll()
        if not dm.claim() then return end
        local token = dm.getAuth()
        local range = lastDM and ("startAt=" .. tostring(lastDM + 1)) or "limitToLast=20"
        local ok, res = pcall(httpRequest, {
            Url = FIREBASE_URL .. "/dm/" .. player.UserId .. ".json?auth=" .. token
                .. "&orderBy=%22time%22&" .. range,
            Method = "GET",
        })
        if not ok or not res or not res.Body then return end
        local data = decode(res.Body)
        if type(data) ~= "table" then return end

        local list = {}
        for id, m in pairs(data) do
            if type(m) == "table" then
                m._id = id
                table.insert(list, m)
            end
        end
        table.sort(list, function(a, b) return (a.time or 0) < (b.time or 0) end)
        for _, m in ipairs(list) do
            if not seen[m._id] and type(m.t) == "string" then
                seen[m._id] = true
                if type(m.time) == "number" then lastDM = math.max(lastDM or 0, m.time) end
                local sid = tostring(m.f or "")
                local sname = tostring(m.fn or "?"):sub(1, 20)
                local ts = type(m.time) == "number" and m.time / 1000 or os.time()
                local thr = ensureThread(sid, sname)
                local msgObj = {text = m.t:sub(1, MAX_LEN), mine = false, ts = ts}
                table.insert(thr.messages, msgObj)

                if dmWin.frame.Visible and not dmWin.minimized and activeDmId == sid then
                    renderDmBubble(msgObj, thr.name)
                else
                    thr.unread = (thr.unread or 0) + 1
                    updateDmBadges()
                    refreshConvBar()
                    if not chatWin.frame.Visible or chatWin.minimized then
                        unread += 1
                        if chatOpenBtn then chatOpenBtn.Text = "Chat (" .. unread .. ")" end
                    end
                end
            end
        end
    end

    dm.unread = 0
    function applyChatTab(tab)
        chatTab = "public"
        tabPub.BackgroundColor3 = Color3.fromRGB(90, 60, 140)
        cLog.Size = UDim2.new(1, -12, 1, -86)
        cBox.PlaceholderText = "Message... (/clear to wipe)"
        local any = false
        for _, r in ipairs(cLog:GetChildren()) do
            if r.Name == "Row" then
                r.Visible = (r:GetAttribute("Kind") ~= "dm")
                if r.Visible then any = true end
            end
        end
        cEmpty.Text = "No messages yet.\nSay hi to other script users!"
        cEmpty.Visible = not any
        task.defer(function() cLog.CanvasPosition = Vector2.new(0, 1e6) end)
    end
    applyChatTab("public")

    function dm.select(id, name)
        if FIREBASE_URL == "" then
            cStatus.Text = "Private chat needs Firebase"
            return
        end
        if tostring(id) == tostring(player.UserId) then
            cStatus.Text = "You can't message yourself"
            return
        end
        if not dmWin.frame.Visible then
            dmWin.toggle()
        elseif dmWin.minimized then
            dmWin.setMinimized(false)
        end
        openThread(id, name)
        if dm.startChat then dm.startChat() end
        dmBox:CaptureFocus()
    end
end

-- ===== Announcements (sent by the owner, shown to every script user) =====
local bannerFrame
local function showAnnouncement(text)
    text = tostring(text):sub(1, 200)
    addChatLine("ANNOUNCEMENT", text, false, true, os.time(), "announce")

    if bannerFrame then bannerFrame:Destroy() end
    local f = Instance.new("Frame")
    f.Size = UDim2.new(0, 320, 0, 64)
    f.AnchorPoint = Vector2.new(0.5, 0)
    f.Position = UDim2.new(0.5, 0, 0, -80)
    f.BackgroundColor3 = Color3.fromRGB(25, 22, 35)
    f.Active = true
    f.Parent = gui
    do
        local UIS = game:GetService("UserInputService")
        local bDrag, bStart, bPos
        f.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                bDrag = true
                bStart = input.Position
                bPos = f.Position
            end
        end)
        UIS.InputChanged:Connect(function(input)
            if bDrag and (input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch) then
                local d = input.Position - bStart
                f.Position = UDim2.new(bPos.X.Scale, bPos.X.Offset + d.X, bPos.Y.Scale, bPos.Y.Offset + d.Y)
            end
        end)
        UIS.InputEnded:Connect(function(input)
            if bDrag and (input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch) then
                bDrag = false
            end
        end)
    end
    corner(f, 10)
    local st = Instance.new("UIStroke", f)
    st.Color = Color3.fromRGB(255, 200, 61)
    st.Thickness = 1.5

    local head = Instance.new("TextLabel")
    head.Size = UDim2.new(1, -16, 0, 16)
    head.Position = UDim2.new(0, 8, 0, 4)
    head.BackgroundTransparency = 1
    head.Text = "📢  AIZEN ANNOUNCEMENT"
    head.TextColor3 = Color3.fromRGB(255, 200, 61)
    head.Font = Enum.Font.GothamBold
    head.TextSize = 11
    head.TextXAlignment = Enum.TextXAlignment.Left
    head.Parent = f

    local body = Instance.new("TextLabel")
    body.Size = UDim2.new(1, -16, 1, -24)
    body.Position = UDim2.new(0, 8, 0, 22)
    body.BackgroundTransparency = 1
    body.Text = text
    body.TextColor3 = Color3.new(1, 1, 1)
    body.Font = Enum.Font.GothamMedium
    body.TextSize = 12
    body.TextWrapped = true
    body.TextXAlignment = Enum.TextXAlignment.Left
    body.TextYAlignment = Enum.TextYAlignment.Top
    body.Parent = f

    bannerFrame = f
    TweenService:Create(f, TweenInfo.new(0.35, Enum.EasingStyle.Back),
        {Position = UDim2.new(0.5, 0, 0, 56)}):Play()
    task.delay(9, function()
        if f.Parent then
            local t = TweenService:Create(f, TweenInfo.new(0.3),
                {Position = UDim2.new(0.5, 0, 0, -80)})
            t:Play()
            t.Completed:Wait()
            f:Destroy()
        end
    end)
end

local lastAnnounce
local function checkAnnouncement()
    local ok, res = pcall(httpRequest, {Url = FIREBASE_URL .. "/announce.json", Method = "GET"})
    if not ok or not res or not res.Body then return end
    local okJ, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
    if not okJ or type(data) ~= "table" or type(data.text) ~= "string" or type(data.time) ~= "number" then
        if lastAnnounce == nil then lastAnnounce = 0 end -- nothing announced yet
        return
    end
    if lastAnnounce == nil then
        lastAnnounce = data.time -- first check: remember it, don't replay old announcements
        return
    end
    if data.time > lastAnnounce then
        lastAnnounce = data.time
        showAnnouncement(data.text)
    end
end

local function showIncoming(data, owner, ts)
    if not (type(data) == "table" and type(data.t) == "string") then return end
    if data.n and mySent[data.n] then return end
    -- hidden music message from another script user: hand it to the music player, don't show it in chat
    if data.t:sub(1, 5) == "\1AZM|" then
        if dm.musicHook and tonumber(data.i) ~= player.UserId then
            pcall(dm.musicHook, data, ts)
        end
        return
    end
    local name = tostring(data.d or data.u or "?"):sub(1, 20)
    addChatLine(name, data.t:sub(1, MAX_LEN), false, owner == true, ts, nil, tonumber(data.i))
    if not chatWin.frame.Visible or chatWin.minimized then
        unread += 1
        if chatOpenBtn then chatOpenBtn.Text = "Chat (" .. unread .. ")" end
    end
end

local function pollChat()
    if not httpRequest then
        cStatus.Text = "Executor has no HTTP support"
        return
    end

    -- Firebase: owner messages carry o = true, which Firebase's rules only allow for the owner
    if FIREBASE_URL ~= "" then
        local url
        if lastTime then
            -- Include the last timestamp again; seenIds removes duplicates while preserving
            -- distinct users' events that happen to share the same millisecond timestamp.
            url = FIREBASE_URL .. "/chat.json?orderBy=%22time%22&startAt=" .. tostring(lastTime)
        else
            url = FIREBASE_URL .. "/chat.json?orderBy=%22time%22&limitToLast=30"
        end
        local ok, res = pcall(httpRequest, {Url = url, Method = "GET"})
        if not ok or not res or not res.Body then cStatus.Text = "Offline" return end
        local okJ, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
        if not okJ then cStatus.Text = "Offline" return end
        cStatus.Text = "Online"
        pcall(checkAnnouncement)
        pcall(dm.poll)
        if type(data) ~= "table" then return end

        local list = {}
        for id, m in pairs(data) do
            if type(m) == "table" then
                m._id = id
                table.insert(list, m)
            end
        end
        table.sort(list, function(a, b) return (a.time or 0) < (b.time or 0) end)
        for _, m in ipairs(list) do
            if not seenIds[m._id] then
                seenIds[m._id] = true
                if type(m.time) == "number" then lastTime = math.max(lastTime or 0, m.time) end
                showIncoming(m, m.o == true, type(m.time) == "number" and m.time / 1000 or nil)
            end
        end
        return
    end

    -- Public ntfy.sh relay (no verified owner tag)
    local since = lastTime and tostring(lastTime) or "10m"
    local ok, res = pcall(httpRequest, {
        Url = CHAT_URL .. "/json?poll=1&since=" .. since,
        Method = "GET",
    })
    if not ok or not res or not res.Body then
        cStatus.Text = "Offline"
        return
    end
    cStatus.Text = "Online"

    for line in tostring(res.Body):gmatch("[^\r\n]+") do
        local okJ, m = pcall(function() return HttpService:JSONDecode(line) end)
        if okJ and type(m) == "table" and m.event == "message" and m.id and not seenIds[m.id] then
            seenIds[m.id] = true
            if type(m.time) == "number" then
                lastTime = math.max(lastTime or 0, m.time)
            end
            local okD, data = pcall(function() return HttpService:JSONDecode(m.message) end)
            if okD then showIncoming(data, false, type(m.time) == "number" and m.time or nil) end
        end
    end
    if not lastTime then lastTime = os.time() end
end

local function startChat()
    if polling then return end
    polling = true
    task.spawn(function()
        while polling do
            pcall(pollChat)
            task.wait(POLL_EVERY)
        end
    end)
end
dm.startChat = startChat

-- ========== OFFICIAL RECHAT (resend your recent messages + owner-only announcements) ==========
local rechatUnlockOwner   -- filled in below; showOwnerUI calls it after a verified owner login
local rechatWin = makeWindow({
    title = "RECHAT  <font size='10' color='rgb(120,230,150)'>✔ OFFICIAL</font>",
    minTitle = "RECHAT",
    w = 248, h = 345, minW = 115,
    pos = UDim2.new(0, 224, 0, 50),
})
;(function()
    local ACCENT = Color3.fromRGB(170, 90, 255)
    local GOLD = Color3.fromRGB(255, 200, 61)
    local GREEN = Color3.fromRGB(120, 230, 150)
    local rbody = rechatWin.body

    local history = {}          -- your recent messages, newest first
    local lastSend = 0
    local SEND_COOLDOWN = 3     -- seconds between sends
    local MAX_HISTORY = 10
    local BASE_H, COMPOSER_H = 330, 110
    local isOwner, composerOpen = false, false
    local lastStatusAt = 0

    local function make(class, props, parent)
        local o = Instance.new(class)
        for k, v in pairs(props) do o[k] = v end
        o.Parent = parent
        return o
    end

    -- ----- owner-only announcement banner (top of the window, gold + pulsing) -----
    local annBanner = make("TextButton", {
        Size = UDim2.new(1, -12, 0, 30), Position = UDim2.new(0, 6, 0, 2),
        BackgroundColor3 = Color3.fromRGB(110, 80, 12), AutoButtonColor = true,
        Text = "📢  ANNOUNCEMENT  ·  OWNER ONLY", TextColor3 = GOLD,
        Font = Enum.Font.GothamBlack, TextSize = 11, Visible = false,
    }, rbody)
    corner(annBanner, 8)
    local annStroke = make("UIStroke", {Color = GOLD, Thickness = 1.6}, annBanner)
    make("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(150, 110, 20), Color3.fromRGB(70, 50, 8)),
        Rotation = 90,
    }, annBanner)
    TweenService:Create(annStroke, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
        {Transparency = 0.65}):Play()

    local composer = make("Frame", {
        Size = UDim2.new(1, -12, 0, COMPOSER_H - 4), Position = UDim2.new(0, 6, 0, 36),
        BackgroundColor3 = Color3.fromRGB(46, 36, 14), Visible = false,
    }, rbody)
    corner(composer, 8)
    make("UIStroke", {Color = Color3.fromRGB(150, 110, 30), Thickness = 1}, composer)

    local annBox = make("TextBox", {
        Size = UDim2.new(1, -12, 0, 52), Position = UDim2.new(0, 6, 0, 6),
        BackgroundColor3 = Color3.fromRGB(30, 24, 12), TextColor3 = Color3.new(1, 1, 1),
        PlaceholderText = "Announcement for all script users...",
        PlaceholderColor3 = Color3.fromRGB(170, 150, 110), Text = "",
        Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true, ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    }, composer)
    corner(annBox, 6)

    local annCount = make("TextLabel", {
        Size = UDim2.new(1, -12, 0, 14), Position = UDim2.new(0, 8, 0, 60),
        BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(190, 170, 120),
        Font = Enum.Font.Gotham, TextSize = 10, Text = "0 / 200",
        TextXAlignment = Enum.TextXAlignment.Right,
    }, composer)
    annBox:GetPropertyChangedSignal("Text"):Connect(function()
        if #annBox.Text > 200 then annBox.Text = annBox.Text:sub(1, 200) end
        annCount.Text = #annBox.Text .. " / 200"
    end)

    -- ----- status strip -----
    local strip = make("Frame", {
        Size = UDim2.new(1, -12, 0, 20), Position = UDim2.new(0, 6, 0, 2),
        BackgroundColor3 = Color3.fromRGB(40, 34, 58),
    }, rbody)
    corner(strip, 6)
    make("TextLabel", {
        Size = UDim2.new(0.6, 0, 1, 0), Position = UDim2.new(0, 8, 0, 0),
        BackgroundTransparency = 1, Text = "✔ OFFICIAL RECHAT", TextColor3 = GREEN,
        Font = Enum.Font.GothamBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
    }, strip)
    local rStatus = make("TextLabel", {
        Size = UDim2.new(0.4, -8, 1, 0), Position = UDim2.new(0.6, 0, 0, 0),
        BackgroundTransparency = 1, Text = "0/" .. MAX_HISTORY .. " saved",
        TextColor3 = Color3.fromRGB(150, 140, 170), Font = Enum.Font.Gotham, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, strip)

    local function idleStatus()
        rStatus.Text = #history .. "/" .. MAX_HISTORY .. " saved"
        rStatus.TextColor3 = Color3.fromRGB(150, 140, 170)
    end
    local statusTok = 0
    local function setStatus(text, color)
        statusTok += 1
        local mine = statusTok
        lastStatusAt = os.clock()
        rStatus.Text = text
        rStatus.TextColor3 = color or Color3.fromRGB(200, 200, 200)
        task.delay(2.5, function()
            if statusTok == mine then idleStatus() end
        end)
    end

    -- ----- message list -----
    local rList = make("ScrollingFrame", {
        BackgroundTransparency = 1, ScrollBarThickness = 3, BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarImageColor3 = ACCENT,
    }, rbody)
    local rLayout = make("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, rList)

    local empty = make("TextLabel", {
        Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1, LayoutOrder = 0,
        Text = "No messages yet.\nChat in game and they show up here.\nTap one to send it again.",
        TextColor3 = Color3.fromRGB(150, 140, 170), Font = Enum.Font.Gotham, TextSize = 11,
        TextWrapped = true,
    }, rList)

    -- ----- layout (banner on top for the owner, then the strip, then the list) -----
    local function layout()
        local y = 2
        annBanner.Visible = isOwner
        composer.Visible = isOwner and composerOpen
        if isOwner then
            annBanner.Position = UDim2.new(0, 6, 0, y)
            y += 34
            if composerOpen then
                composer.Position = UDim2.new(0, 6, 0, y)
                y += COMPOSER_H
            end
        end
        strip.Position = UDim2.new(0, 6, 0, y)
        y += 24
        rList.Position = UDim2.new(0, 6, 0, y)
        rList.Size = UDim2.new(1, -12, 1, -(y + 36))
        rechatWin.setHeight(BASE_H + (isOwner and 34 or 0) + (composerOpen and COMPOSER_H or 0))
    end
    layout()

    local function resend(msg)
        if os.clock() - lastSend < SEND_COOLDOWN then
            setStatus("Wait a moment...", Color3.fromRGB(255, 190, 90))
            return
        end
        lastSend = os.clock()
        sendChat(msg)
        setStatus("Sent ✓", GREEN)
    end

    local function refreshHistory()
        for _, c in ipairs(rList:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        empty.Visible = #history == 0
        for i, msg in ipairs(history) do
            local card = make("TextButton", {
                Size = UDim2.new(1, -4, 0, 40), BackgroundColor3 = Color3.fromRGB(38, 32, 56),
                Text = "", AutoButtonColor = true, LayoutOrder = i,
            }, rList)
            corner(card, 8)
            make("UIStroke", {Color = Color3.fromRGB(80, 60, 120), Thickness = 1}, card)
            local bar = make("Frame", {
                Size = UDim2.new(0, 3, 1, -12), Position = UDim2.new(0, 5, 0, 6),
                BackgroundColor3 = i == 1 and GREEN or ACCENT, BorderSizePixel = 0,
            }, card)
            corner(bar, 2)
            make("TextLabel", {
                Size = UDim2.new(1, -78, 1, -4), Position = UDim2.new(0, 14, 0, 2),
                BackgroundTransparency = 1, Text = msg, TextColor3 = Color3.new(1, 1, 1),
                Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
            }, card)
            local pill = make("TextLabel", {
                Size = UDim2.new(0, 52, 0, 20), Position = UDim2.new(1, -58, 0.5, -10),
                BackgroundColor3 = ACCENT, Text = "↻ SEND", TextColor3 = Color3.new(1, 1, 1),
                Font = Enum.Font.GothamBold, TextSize = 9,
            }, card)
            corner(pill, 10)
            card.MouseButton1Click:Connect(function()
                resend(msg)
                pill.BackgroundColor3 = GREEN
                task.delay(0.4, function() if pill.Parent then pill.BackgroundColor3 = ACCENT end end)
            end)
        end
        if os.clock() - lastStatusAt > 2.5 then idleStatus() end
    end

    local function recordMessage(msg)
        if type(msg) ~= "string" or msg == "" or msg:sub(1, 1) == "/" then return end
        for i = #history, 1, -1 do
            if history[i] == msg then table.remove(history, i) end
        end
        table.insert(history, 1, msg)
        if #history > MAX_HISTORY then table.remove(history) end
        refreshHistory()
    end

    player.Chatted:Connect(recordMessage)
    pcall(function()
        local TCS = game:GetService("TextChatService")
        TCS.MessageReceived:Connect(function(m)
            if m.TextSource and m.TextSource.UserId == player.UserId then
                recordMessage(m.Text)
            end
        end)
    end)

    -- ----- footer buttons -----
    local resendLast = makeButton(rbody, "↻  Resend last", function()
        if history[1] then resend(history[1]) else setStatus("Nothing to resend yet", Color3.fromRGB(255, 190, 90)) end
    end)
    resendLast.Size = UDim2.new(0.62, -9, 0, 26)
    resendLast.Position = UDim2.new(0, 6, 1, -30)
    resendLast.BackgroundColor3 = Color3.fromRGB(100, 60, 160)

    local clearHist = makeButton(rbody, "Clear", function()
        history = {}
        refreshHistory()
        setStatus("Cleared", Color3.fromRGB(255, 150, 160))
    end)
    clearHist.Size = UDim2.new(0.38, -9, 0, 26)
    clearHist.Position = UDim2.new(0.62, 3, 1, -30)
    clearHist.BackgroundColor3 = Color3.fromRGB(110, 45, 70)

    refreshHistory()

    -- ----- owner announcement (the banner only exists for a verified owner) -----
    local sendingAnn = false
    local annSend = makeButton(composer, "Send announcement", function()
        if sendingAnn then return end
        local text = (annBox.Text:gsub("^%s+", ""):gsub("%s+$", ""))
        if text == "" then setStatus("Type something first", Color3.fromRGB(255, 190, 90)) return end
        sendingAnn = true
        setStatus("Sending...", GOLD)
        task.spawn(function()
            local token = getOwnerToken()
            if not token then
                setStatus("Owner login failed", Color3.fromRGB(255, 120, 120))
                sendingAnn = false
                return
            end
            local ok, res = pcall(httpRequest, {
                Url = FIREBASE_URL .. "/announce.json?auth=" .. token,
                Method = "PUT",
                Headers = {["Content-Type"] = "application/json"},
                Body = HttpService:JSONEncode({
                    text = text:sub(1, 200),
                    time = {[".sv"] = "timestamp"},
                }),
            })
            if ok and res and (res.StatusCode == 200 or res.Success) then
                setStatus("Announcement sent ✓", GREEN)
                annBox.Text = ""
            else
                setStatus("Failed (check the rules)", Color3.fromRGB(255, 120, 120))
            end
            sendingAnn = false
        end)
    end)
    annSend.Size = UDim2.new(1, -12, 0, 26)
    annSend.Position = UDim2.new(0, 6, 0, 78)
    annSend.BackgroundColor3 = Color3.fromRGB(170, 120, 25)

    annBanner.MouseButton1Click:Connect(function()
        composerOpen = not composerOpen
        layout()
    end)

    rechatUnlockOwner = function()
        if isOwner then return end
        isOwner = true
        layout()
    end
end)()

-- ========== Settings window (theme, opacity, keybind) ==========
local settingsWin, initSettings = (function()
    local UserInputService = game:GetService("UserInputService")
    local SETTINGS_FILE = "AizenPanel_settings.json"
    local settings = {theme = "Purple", opacity = 1, key = "RightShift", floating = false}

    local function loadSettings()
        pcall(function()
            if isfile and isfile(SETTINGS_FILE) then
                local d = HttpService:JSONDecode(readfile(SETTINGS_FILE))
                for k, v in pairs(d) do
                    if settings[k] ~= nil and type(v) == type(settings[k]) then settings[k] = v end
                end
            end
        end)
    end
    local function saveSettings()
        pcall(function()
            if writefile then writefile(SETTINGS_FILE, HttpService:JSONEncode(settings)) end
        end)
    end

    local THEMES = {
        {name = "Purple", hue = nil,  swatch = Color3.fromRGB(170, 90, 255)},
        {name = "Blue",   hue = 0.60, swatch = Color3.fromHSV(0.60, 0.70, 1)},
        {name = "Cyan",   hue = 0.50, swatch = Color3.fromHSV(0.50, 0.65, 1)},
        {name = "Green",  hue = 0.38, swatch = Color3.fromHSV(0.38, 0.65, 0.95)},
        {name = "Pink",   hue = 0.90, swatch = Color3.fromHSV(0.90, 0.55, 1)},
        {name = "Red",    hue = 0.00, swatch = Color3.fromHSV(0.00, 0.70, 1)},
    }
    local themeHue = nil

    -- ----- recolor every purple "accent" element in the script's UI -----
    local accentProps = setmetatable({}, {__mode = "k"})
    local function isAccent(c)
        local h, s, v = c:ToHSV()
        return h >= 0.70 and h <= 0.82 and s >= 0.25 and v >= 0.35
    end
    local function paint(o)
        local props = accentProps[o]
        if not props then return end
        for prop, orig in pairs(props) do
            if themeHue then
                local _, s, v = orig:ToHSV()
                o[prop] = Color3.fromHSV(themeHue, s, v)
            else
                o[prop] = orig
            end
        end
    end
    local function consider(o)
        if accentProps[o] or o:GetAttribute("NoTheme") then return end
        local props = {}
        if o:IsA("UIStroke") then
            if isAccent(o.Color) then props.Color = o.Color end
        elseif o:IsA("GuiObject") then
            if o.BackgroundTransparency < 1 and isAccent(o.BackgroundColor3) then
                props.BackgroundColor3 = o.BackgroundColor3
            end
            if (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) and isAccent(o.TextColor3) then
                props.TextColor3 = o.TextColor3
            end
            if o:IsA("ScrollingFrame") and isAccent(o.ScrollBarImageColor3) then
                props.ScrollBarImageColor3 = o.ScrollBarImageColor3
            end
        end
        if next(props) then
            accentProps[o] = props
            paint(o)
        end
    end

    -- ----- the window -----
    local win = makeWindow({
        title = "SETTINGS  <font size='10' color='rgb(165,160,185)'>look & feel</font>",
        minTitle = "SETTINGS",
        w = 196, h = 200, minW = 120,
        pos = UDim2.new(0, 224, 0, 40),
    })
    local body = Instance.new("ScrollingFrame")
    body.Size = UDim2.new(1, -8, 1, -4)
    body.Position = UDim2.new(0, 4, 0, 0)
    body.BackgroundTransparency = 1
    body.BorderSizePixel = 0
    body.ScrollBarThickness = 3
    body.ScrollBarImageColor3 = Color3.fromRGB(170, 90, 255)
    body.ScrollBarImageTransparency = 0.25
    body.CanvasSize = UDim2.new(0, 0, 0, 266)
    body.ScrollingDirection = Enum.ScrollingDirection.Y
    body.Parent = win.body

    local function label(text, y)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, -12, 0, 16)
        l.Position = UDim2.new(0, 8, 0, y)
        l.BackgroundTransparency = 1
        l.Text = text
        l.TextColor3 = Color3.fromRGB(200, 200, 215)
        l.Font = Enum.Font.GothamMedium
        l.TextSize = 11
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.Parent = body
        return l
    end

    -- Theme swatches
    label("Theme", 0)
    local swatchStrokes = {}
    for i, t in ipairs(THEMES) do
        local b = Instance.new("TextButton")
        b:SetAttribute("NoTheme", true)
        b.Size = UDim2.new(0, 24, 0, 24)
        b.Position = UDim2.new(0, 6 + (i - 1) * 29, 0, 20)
        b.BackgroundColor3 = t.swatch
        b.Text = ""
        b.AutoButtonColor = true
        b.Parent = body
        corner(b, 12)
        local st = Instance.new("UIStroke", b)
        st:SetAttribute("NoTheme", true)
        st.Color = Color3.new(1, 1, 1)
        st.Thickness = 0
        swatchStrokes[t.name] = st
        b.MouseButton1Click:Connect(function()
            settings.theme = t.name
            themeHue = t.hue
            for o in pairs(accentProps) do
                if o.Parent then paint(o) end
            end
            for name, stroke in pairs(swatchStrokes) do
                stroke.Thickness = (name == t.name) and 2 or 0
            end
            saveSettings()
        end)
    end

    -- Opacity slider
    local opacityLabel = label("Window opacity  100%", 58)
    local track = Instance.new("TextButton")
    track.Size = UDim2.new(1, -24, 0, 24)
    track.Position = UDim2.new(0, 12, 0, 78)
    track.BackgroundTransparency = 1
    track.Text = ""
    track.AutoButtonColor = false
    track.Parent = body
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, 0, 0, 6)
    bar.AnchorPoint = Vector2.new(0, 0.5)
    bar.Position = UDim2.new(0, 0, 0.5, 0)
    bar.BackgroundColor3 = Color3.fromRGB(45, 40, 60)
    bar.Parent = track
    corner(bar, 3)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(1, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(170, 90, 255)
    fill.Parent = bar
    corner(fill, 3)
    local knob = Instance.new("Frame")
    knob:SetAttribute("NoTheme", true)
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new(1, 0, 0.5, 0)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.Parent = track
    corner(knob, 8)

    local MIN_OPACITY = 0.4
    local function applyOpacity()
        for _, f in ipairs(allWindows) do
            f.BackgroundTransparency = 1 - settings.opacity
        end
        local rel = (settings.opacity - MIN_OPACITY) / (1 - MIN_OPACITY)
        fill.Size = UDim2.new(rel, 0, 1, 0)
        knob.Position = UDim2.new(rel, 0, 0.5, 0)
        opacityLabel.Text = "Window opacity  " .. math.floor(settings.opacity * 100 + 0.5) .. "%"
    end
    local dragging = false
    local function setFromX(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        settings.opacity = MIN_OPACITY + (1 - MIN_OPACITY) * rel
        applyOpacity()
    end
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromX(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            saveSettings()
        end
    end)

    -- Hide/show keybind (keyboard)
    label("Hide / show key (keyboard)", 112)
    local capturing = false
    local keyBtn
    keyBtn = makeButton(body, "Key: RightShift", function()
        capturing = true
        keyBtn.Text = "Press a key..."
    end)
    keyBtn.Size = UDim2.new(1, -16, 0, 26)
    keyBtn.Position = UDim2.new(0, 8, 0, 130)
    keyBtn.TextSize = 11
    keyBtn.BackgroundColor3 = Color3.fromRGB(60, 50, 85)

    UserInputService.InputBegan:Connect(function(input, processed)
        if capturing then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                settings.key = input.KeyCode.Name
                keyBtn.Text = "Key: " .. settings.key
                capturing = false
                saveSettings()
            end
            return
        end
        if processed or UserInputService:GetFocusedTextBox() then return end
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == settings.key then
            gui.Enabled = not gui.Enabled
        end
    end)

    -- Floating show/hide button (for phones, which have no keyboard)
    label("Floating hide/show button", 164)
    local fgui = Instance.new("ScreenGui")
    fgui.Name = "AizenToggle"
    fgui.ResetOnSpawn = false
    fgui.DisplayOrder = 50
    fgui.Parent = player:WaitForChild("PlayerGui")
    local fbtn = Instance.new("TextButton")
    fbtn:SetAttribute("NoTheme", true)
    fbtn.Size = UDim2.new(0, 46, 0, 46)
    fbtn.Position = UDim2.new(0, 14, 0.5, -23)
    fbtn.BackgroundColor3 = Color3.fromRGB(105, 55, 185)
    fbtn.TextColor3 = Color3.new(1, 1, 1)
    fbtn.Text = "✦"
    fbtn.Font = Enum.Font.GothamBlack
    fbtn.TextSize = 20
    fbtn.Draggable = false
    fbtn.Active = true
    fbtn.Visible = false
    fbtn.Parent = fgui
    corner(fbtn, 23)
    local fg = Instance.new("UIGradient", fbtn)
    fg.Color = ColorSequence.new(Color3.fromRGB(150, 80, 240), Color3.fromRGB(65, 35, 120))
    fg.Rotation = 135
    local fst = Instance.new("UIStroke", fbtn)
    fst:SetAttribute("NoTheme", true)
    fst.Color = Color3.fromRGB(220, 180, 255)
    fst.Thickness = 1.6
    fst.Transparency = 0.2
    do
        local fDragging, fMoved, fDragStart, fStartPos
        fbtn.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                fDragging = true
                fMoved = false
                fDragStart = input.Position
                fStartPos = fbtn.Position
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if fDragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch) then
                local delta = input.Position - fDragStart
                if delta.Magnitude > 6 then fMoved = true end
                fbtn.Position = UDim2.new(
                    fStartPos.X.Scale, fStartPos.X.Offset + delta.X,
                    fStartPos.Y.Scale, fStartPos.Y.Offset + delta.Y
                )
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if fDragging and (input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch) then
                fDragging = false
            end
        end)
        fbtn.MouseButton1Click:Connect(function()
            if not fMoved then gui.Enabled = not gui.Enabled end
        end)
    end

    local floatBtn
    local function applyFloating()
        fbtn.Visible = settings.floating
        floatBtn.Text = "Floating button: " .. (settings.floating and "ON" or "OFF")
        floatBtn.BackgroundColor3 = settings.floating and Color3.fromRGB(50, 130, 80) or Color3.fromRGB(60, 50, 85)
    end
    floatBtn = makeButton(body, "Floating button: OFF", function()
        settings.floating = not settings.floating
        applyFloating()
        saveSettings()
    end)
    floatBtn.Size = UDim2.new(1, -16, 0, 26)
    floatBtn.Position = UDim2.new(0, 8, 0, 182)
    floatBtn.TextSize = 11

    local resetBtn = makeButton(body, "Reset settings", function()
        settings.theme, settings.opacity, settings.key, settings.floating = "Purple", 1, "RightShift", false
        themeHue = nil
        for o in pairs(accentProps) do if o.Parent then paint(o) end end
        for name, stroke in pairs(swatchStrokes) do stroke.Thickness = (name == "Purple") and 2 or 0 end
        keyBtn.Text = "Key: RightShift"
        applyOpacity()
        applyFloating()
        saveSettings()
    end)
    resetBtn.Size = UDim2.new(1, -16, 0, 26)
    resetBtn.Position = UDim2.new(0, 8, 0, 216)
    resetBtn.TextSize = 11
    resetBtn.BackgroundColor3 = Color3.fromRGB(110, 45, 70)

    local note = label("Saved on this device", 246)
    note.TextSize = 10
    note.TextColor3 = Color3.fromRGB(130, 125, 150)

    -- Called once, after every window has been built
    local function init()
        loadSettings()
        for _, o in ipairs(gui:GetDescendants()) do consider(o) end
        gui.DescendantAdded:Connect(function(o)
            task.defer(function() consider(o) end) -- wait until its properties are set
        end)
        for _, t in ipairs(THEMES) do
            if t.name == settings.theme then themeHue = t.hue end
        end
        for o in pairs(accentProps) do if o.Parent then paint(o) end end
        for name, stroke in pairs(swatchStrokes) do
            stroke.Thickness = (name == settings.theme) and 2 or 0
        end
        keyBtn.Text = "Key: " .. settings.key
        applyOpacity()
        applyFloating()
    end

    return win, init
end)()

local ownerLogin   -- assigned further down (owner-only unlock)

-- ========== Commands window (Infinite Yield style) ==========
-- Type a command + Enter (a leading ; is optional). Tap a command in the list to fill it in.
local cmdWin = makeWindow({
    title = "COMMANDS  <font size='10' color='rgb(165,160,185)'>by Anshux</font>",
    minTitle = "CMDS",
    w = 250, h = 355, minW = 115,
    pos = UDim2.new(0, 224, 0, 60),
})
local function buildCommands()   -- own function = own local-variable budget (Luau limit is 200)
    local UIS = game:GetService("UserInputService")
    local Lighting = game:GetService("Lighting")
    local Workspace = game:GetService("Workspace")
    local TeleportService = game:GetService("TeleportService")
    local kbody = cmdWin.body

    -- Command prefix (saved on this device). Works in the box AND in Roblox chat.
    local PREFIX_FILE = "AizenPrefix.txt"
    local prefix = ";"
    pcall(function()
        if isfile and isfile(PREFIX_FILE) then
            local p = readfile(PREFIX_FILE):gsub("%s", "")
            if p ~= "" and #p <= 3 and p:match("^%p+$") and not p:find("[<>&]") then prefix = p end
        end
    end)

    -- ----- UI -----
    local input = Instance.new("TextBox")
    input.Size = UDim2.new(1, -12, 0, 28)
    input.Position = UDim2.new(0, 6, 0, 0)
    input.PlaceholderText = "Command + Enter  (e.g. fly 80)"
    input.Text = ""
    input.Font = Enum.Font.Gotham
    input.TextSize = 12
    input.ClearTextOnFocus = false
    input.TextXAlignment = Enum.TextXAlignment.Left
    input.Parent = kbody
    styleInput(input)

    local kstatus = Instance.new("TextLabel")
    kstatus.Size = UDim2.new(1, -62, 0, 16)
    kstatus.Position = UDim2.new(0, 6, 0, 28)
    kstatus.BackgroundTransparency = 1
    kstatus.TextColor3 = Color3.fromRGB(180, 180, 180)
    kstatus.Font = Enum.Font.Gotham
    kstatus.TextSize = 10
    kstatus.TextXAlignment = Enum.TextXAlignment.Left
    kstatus.Text = "Tap a command below to use it"
    kstatus.Parent = kbody
    local function say(t) kstatus.Text = t end

    local prefixBox = Instance.new("TextBox")
    prefixBox.Size = UDim2.new(0, 46, 0, 16)
    prefixBox.Position = UDim2.new(1, -52, 0, 28)
    prefixBox.BackgroundColor3 = Color3.fromRGB(45, 40, 60)
    prefixBox.TextColor3 = Color3.fromRGB(185, 138, 255)
    prefixBox.Font = Enum.Font.GothamBold
    prefixBox.TextSize = 11
    prefixBox.Text = prefix
    prefixBox.PlaceholderText = "prefix"
    prefixBox.ClearTextOnFocus = true
    prefixBox.Parent = kbody
    corner(prefixBox, 4)

    local klist = Instance.new("ScrollingFrame")
    klist.Size = UDim2.new(1, -12, 1, -52)
    klist.Position = UDim2.new(0, 6, 0, 48)
    klist.CanvasSize = UDim2.new(0, 0, 0, 0)
    klist.AutomaticCanvasSize = Enum.AutomaticSize.Y
    klist.Parent = kbody
    styleScroll(klist)
    local kLayout = Instance.new("UIListLayout", klist)
    kLayout.Padding = UDim.new(0, 3)
    kLayout.SortOrder = Enum.SortOrder.LayoutOrder
    local kPad = Instance.new("UIPadding", klist)
    kPad.PaddingLeft = UDim.new(0, 4)
    kPad.PaddingRight = UDim.new(0, 6)
    kPad.PaddingTop = UDim.new(0, 4)
    kPad.PaddingBottom = UDim.new(0, 4)

    -- ----- helpers -----
    local cmdList, byName = {}, {}
    local function add(names, usage, desc, fn)
        local c = {names = names, usage = usage, desc = desc, fn = fn}
        table.insert(cmdList, c)
        for _, n in ipairs(names) do byName[n] = c end
    end
    local function getChar() return player.Character end
    local function getRoot()
        local c = player.Character
        return c and c:FindFirstChild("HumanoidRootPart")
    end
    local function getHum()
        local c = player.Character
        return c and c:FindFirstChildOfClass("Humanoid")
    end
    local function num(v, default) return tonumber(v) or default end
    local setPrefix   -- defined after the list is built

    local function findPlayer(q)
        if not q or q == "" then return nil end
        q = q:lower()
        if q == "me" then return player end
        local partial
        for _, p in ipairs(Players:GetPlayers()) do
            local n, d = p.Name:lower(), p.DisplayName:lower()
            if n == q or d == q then return p end
            if not partial and (n:sub(1, #q) == q or d:sub(1, #q) == q) then partial = p end
        end
        if partial then return partial end
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true) then return p end
        end
    end

    local conns = {}
    local function disconnect(name)
        if conns[name] then conns[name]:Disconnect() conns[name] = nil end
    end

    -- locked walk speed / jump power (games often reset them)
    local lockWS, lockJP
    RunService.Heartbeat:Connect(function()
        local h = getHum()
        if not h then return end
        if lockWS then h.WalkSpeed = lockWS end
        if lockJP then h.UseJumpPower = true h.JumpPower = lockJP end
    end)

    -- ----- fly -----
    local flyObjs
    local function stopFly()
        disconnect("fly")
        if flyObjs then
            for _, o in ipairs(flyObjs) do o:Destroy() end
            flyObjs = nil
        end
        local h = getHum()
        if h then h.PlatformStand = false end
    end
    local function startFly(speed)
        stopFly()
        local r, h = getRoot(), getHum()
        if not r or not h then return end
        local bv = Instance.new("BodyVelocity")
        bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        bv.Velocity = Vector3.zero
        bv.Parent = r
        local bg = Instance.new("BodyGyro")
        bg.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
        bg.P = 9e4
        bg.CFrame = r.CFrame
        bg.Parent = r
        flyObjs = {bv, bg}
        h.PlatformStand = true
        conns.fly = RunService.Heartbeat:Connect(function()
            local cam = Workspace.CurrentCamera
            if not cam or not r.Parent then stopFly() return end
            local d = cam.CFrame:VectorToObjectSpace(h.MoveDirection)
            local v = cam.CFrame.LookVector * -d.Z + cam.CFrame.RightVector * d.X
            if UIS:IsKeyDown(Enum.KeyCode.Space) then v += Vector3.yAxis end
            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then v -= Vector3.yAxis end
            bv.Velocity = v * speed
            bg.CFrame = cam.CFrame
        end)
    end

    -- ----- spin / freeze / esp / lighting -----
    local function stopSpin()
        local r = getRoot()
        local s = r and r:FindFirstChild("AizenSpin")
        if s then s:Destroy() end
    end
    local function setFrozen(state)
        local r = getRoot()
        if r then r.Anchored = state end
    end

    local espOn = false
    local function clearEsp()
        espOn = false
        for _, p in ipairs(Players:GetPlayers()) do
            local hl = p.Character and p.Character:FindFirstChild("AizenESP")
            if hl then hl:Destroy() end
        end
    end
    local function startEsp()
        if espOn then return end
        espOn = true
        task.spawn(function()
            while espOn do
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= player and p.Character and not p.Character:FindFirstChild("AizenESP") then
                        local hl = Instance.new("Highlight")
                        hl.Name = "AizenESP"
                        hl.FillColor = Color3.fromRGB(170, 90, 255)
                        hl.FillTransparency = 0.6
                        hl.OutlineColor = Color3.new(1, 1, 1)
                        hl.Parent = p.Character
                    end
                end
                task.wait(1.5)
            end
        end)
    end

    local fbOrig
    local function fullbrightOff()
        if fbOrig then
            for k, v in pairs(fbOrig) do Lighting[k] = v end
            fbOrig = nil
        end
    end

    local function viewReset()
        local cam = Workspace.CurrentCamera
        local h = getHum()
        if cam and h then cam.CameraSubject = h end
    end

    player.CharacterAdded:Connect(function()
        stopFly()
    end)

    -- ----- commands -----
    add({"mute"}, "username", "Mute that user's shared music for you", function(username)
        if dm.musicMuteCommand then dm.musicMuteCommand("mute", username) else say("Music controls are still loading.") end
    end)
    add({"unmute"}, "username", "Unmute that user's shared music for you", function(username)
        if dm.musicMuteCommand then dm.musicMuteCommand("unmute", username) else say("Music controls are still loading.") end
    end)
    add({"walkspeed", "ws", "speed"}, "[n]", "Set walk speed (no number = reset to 16)", function(n)
        local v = num(n, 16)
        lockWS = (v ~= 16) and v or nil
        local h = getHum()
        if h then h.WalkSpeed = v end
        say("Walk speed: " .. v)
    end)
    add({"jumppower", "jp", "jump"}, "[n]", "Set jump power (no number = reset to 50)", function(n)
        local v = num(n, 50)
        lockJP = (v ~= 50) and v or nil
        local h = getHum()
        if h then h.UseJumpPower = true h.JumpPower = v end
        say("Jump power: " .. v)
    end)
    add({"hipheight", "hh"}, "[n]", "Set hip height", function(n)
        local h = getHum()
        if h then h.HipHeight = num(n, 2) end
    end)
    add({"gravity", "grav"}, "[n]", "Set gravity (default 196.2)", function(n)
        Workspace.Gravity = num(n, 196.2)
    end)
    add({"fov"}, "[n]", "Set field of view (default 70)", function(n)
        local cam = Workspace.CurrentCamera
        if cam then cam.FieldOfView = num(n, 70) end
    end)
    add({"zoom"}, "[n]", "Set max camera zoom distance", function(n)
        player.CameraMaxZoomDistance = num(n, 128)
    end)
    add({"fly"}, "[speed]", "Fly (move with your joystick/WASD, look to steer; Space/Ctrl = up/down)", function(n)
        startFly(num(n, 60))
        say("Fly ON  (unfly to stop)")
    end)
    add({"unfly"}, "", "Stop flying", function() stopFly() say("Fly OFF") end)
    add({"noclip"}, "", "Walk through walls", function()
        disconnect("noclip")
        conns.noclip = RunService.Stepped:Connect(function()
            local c = getChar()
            if not c then return end
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end)
        say("Noclip ON  (clip to stop)")
    end)
    add({"clip", "unnoclip"}, "", "Turn noclip off", function() disconnect("noclip") say("Noclip OFF") end)
    add({"infjump", "infinitejump"}, "", "Jump again in mid-air", function()
        disconnect("infjump")
        conns.infjump = UIS.JumpRequest:Connect(function()
            local h = getHum()
            if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
        end)
        say("Infinite jump ON")
    end)
    add({"uninfjump", "noinfjump"}, "", "Turn infinite jump off", function() disconnect("infjump") say("Infinite jump OFF") end)
    add({"sit"}, "", "Sit down", function()
        local h = getHum()
        if h then h.Sit = true end
    end)
    add({"reset", "die"}, "", "Reset your character", function()
        local h = getHum()
        if h then h.Health = 0 end
    end)
    add({"freeze", "anchor"}, "", "Freeze yourself in place", function() setFrozen(true) say("Frozen") end)
    add({"unfreeze", "thaw", "unanchor"}, "", "Unfreeze", function() setFrozen(false) say("Unfrozen") end)
    add({"spin"}, "[speed]", "Spin your character", function(n)
        stopSpin()
        local r = getRoot()
        if not r then return end
        local s = Instance.new("BodyAngularVelocity")
        s.Name = "AizenSpin"
        s.MaxTorque = Vector3.new(0, 1e9, 0)
        s.AngularVelocity = Vector3.new(0, num(n, 20), 0)
        s.Parent = r
    end)
    add({"unspin"}, "", "Stop spinning", function() stopSpin() end)
    add({"goto", "to", "tp"}, "<player>", "Teleport to a player", function(q)
        local t = findPlayer(q)
        local r, tr = getRoot(), t and t.Character and t.Character:FindFirstChild("HumanoidRootPart")
        if r and tr then
            r.CFrame = tr.CFrame * CFrame.new(0, 0, 3)
            say("Teleported to " .. t.DisplayName)
        else
            say("Player not found")
        end
    end)
    add({"view", "spectate"}, "<player>", "Watch a player through your camera", function(q)
        local t = findPlayer(q)
        local th = t and t.Character and t.Character:FindFirstChildOfClass("Humanoid")
        local cam = Workspace.CurrentCamera
        if th and cam then
            cam.CameraSubject = th
            say("Viewing " .. t.DisplayName .. "  (unview to stop)")
        else
            say("Player not found")
        end
    end)
    add({"unview", "unspectate"}, "", "Go back to your own camera", function() viewReset() say("Camera reset") end)
    add({"esp"}, "", "Highlight all players (see through walls)", function() startEsp() say("ESP ON") end)
    add({"unesp", "noesp"}, "", "Remove player highlights", function() clearEsp() say("ESP OFF") end)
    add({"fullbright", "fb"}, "", "Remove darkness and shadows", function()
        if not fbOrig then
            fbOrig = {
                Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
                FogEnd = Lighting.FogEnd, GlobalShadows = Lighting.GlobalShadows,
                Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
            }
        end
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.FogEnd = 1e5
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.new(1, 1, 1)
        Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
        say("Fullbright ON")
    end)
    add({"unfullbright", "nofb"}, "", "Restore normal lighting", function() fullbrightOff() say("Fullbright OFF") end)
    add({"day"}, "", "Set the time to day", function() Lighting.ClockTime = 14 end)
    add({"night"}, "", "Set the time to night", function() Lighting.ClockTime = 0 end)
    add({"antiafk", "noafk"}, "", "Don't get kicked for being idle", function()
        disconnect("afk")
        conns.afk = player.Idled:Connect(function()
            pcall(function()
                local vu = game:GetService("VirtualUser")
                vu:CaptureController()
                vu:ClickButton2(Vector2.new())
            end)
        end)
        say("Anti-AFK ON")
    end)
    add({"rejoin", "rj"}, "", "Rejoin this server", function()
        say("Rejoining...")
        pcall(function()
            if #Players:GetPlayers() <= 1 then
                player:Kick("\nRejoining...")
                task.wait()
                TeleportService:Teleport(game.PlaceId, player)
            else
                TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
            end
        end)
    end)
    -- ----- bang protection (personal safety) -----
    -- Detects a player who stays pressed right behind you, "bans" them on YOUR screen
    -- (hidden, no collision, blocked-prompt) and moves you to your house whenever they come near.
    -- It cannot kick anyone from the server; use Roblox's Report button for that.
    local StarterGui = game:GetService("StarterGui")
    local BAN_FILE, HOUSE_FILE = "AizenBannedPlayers.json", "AizenHouse.json"
    local HIT_DISTANCE, HIT_TIME, BAN_RADIUS = 3.2, 1.2, 9
    local antiOn = false
    local banned, trusted, closeSince = {}, {}, {}   -- banned[userId] = name
    local house            -- CFrame of your safe spot
    local lastEscape = 0

    pcall(function()
        if isfile and isfile(BAN_FILE) then
            for _, e in ipairs(HttpService:JSONDecode(readfile(BAN_FILE))) do
                if tonumber(e.id) then banned[tonumber(e.id)] = tostring(e.name) end
            end
        end
        if isfile and isfile(HOUSE_FILE) then
            local d = HttpService:JSONDecode(readfile(HOUSE_FILE))
            if d.place == game.PlaceId and type(d.c) == "table" and #d.c == 12 then
                house = CFrame.new(table.unpack(d.c))
            end
        end
    end)
    local function saveBans()
        local arr = {}
        for id, n in pairs(banned) do table.insert(arr, {id = id, name = n}) end
        pcall(function() writefile(BAN_FILE, HttpService:JSONEncode(arr)) end)
    end
    local function saveHouse()
        if not house then return end
        pcall(function()
            writefile(HOUSE_FILE, HttpService:JSONEncode({place = game.PlaceId, c = {house:GetComponents()}}))
        end)
    end
    local function setHouseHere()
        local r = getRoot()
        if not r then say("No character yet") return false end
        house = r.CFrame
        saveHouse()
        return true
    end
    local function goHouse()
        local r = getRoot()
        if r and house then
            r.AssemblyLinearVelocity = Vector3.zero
            r.CFrame = house + Vector3.new(0, 3, 0)
            return true
        end
        return false
    end

    -- hide a banned player's character on this client only
    local function hideBanned(p)
        local c = p.Character
        if not c then return end
        for _, d in ipairs(c:GetDescendants()) do
            if d:IsA("BasePart") then
                d.CanCollide = false
                d.LocalTransparencyModifier = 1
            elseif d:IsA("Decal") or d:IsA("Texture") then
                d.Transparency = 1
            elseif d:IsA("BillboardGui") then
                d.Enabled = false
            end
        end
        local h = c:FindFirstChildOfClass("Humanoid")
        if h then h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
    end

    local function escape()
        if os.clock() - lastEscape < 1.5 then return end
        lastEscape = os.clock()
        if goHouse() then
            say("Moved you to your house")
        else
            say("No house set - run sethouse")
        end
    end

    local function banPlayer(p, why)
        if banned[p.UserId] then return end
        banned[p.UserId] = p.Name
        saveBans()
        hideBanned(p)
        escape()
        say("Banned " .. p.DisplayName .. " (" .. why .. ")")
        pcall(function()
            StarterGui:SetCore("SendNotification", {
                Title = "Bang protection", Text = p.DisplayName .. " was banned", Duration = 5})
        end)
        pcall(function() StarterGui:SetCore("PromptBlockPlayer", p) end)
    end

    local acc = 0
    RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc < 0.1 then return end
        acc = 0
        local r = getRoot()
        local now = os.clock()
        -- banned players stay hidden; if one gets near you, you are moved away again
        for id in pairs(banned) do
            local p = Players:GetPlayerByUserId(id)
            if p and p ~= player then
                hideBanned(p)
                local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                if antiOn and r and tr and (tr.Position - r.Position).Magnitude <= BAN_RADIUS then
                    escape()
                end
            end
        end
        -- detect someone staying pressed right behind you
        if not antiOn or not r then return end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player and not banned[p.UserId] and not trusted[p.UserId] then
                local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                if tr then
                    local off = tr.Position - r.Position
                    local flat = Vector3.new(off.X, 0, off.Z)
                    local behind = flat.Magnitude > 0.01
                        and r.CFrame.LookVector:Dot(flat.Unit) < -0.2
                    if off.Magnitude <= HIT_DISTANCE and math.abs(off.Y) < 3 and behind then
                        closeSince[p.UserId] = closeSince[p.UserId] or now
                        if now - closeSince[p.UserId] >= HIT_TIME then
                            closeSince[p.UserId] = nil
                            banPlayer(p, "stuck behind you")
                        end
                    else
                        closeSince[p.UserId] = nil
                    end
                end
            end
        end
    end)

    -- "get a house" prompt shown when you turn bang protection on
    local pop = Instance.new("Frame")
    pop.Size = UDim2.new(1, -24, 0, 128)
    pop.Position = UDim2.new(0, 12, 0, 60)
    pop.BackgroundColor3 = Color3.fromRGB(30, 26, 46)
    pop.BorderSizePixel = 0
    pop.Visible = false
    pop.ZIndex = 20
    pop.Parent = kbody
    corner(pop, 10)
    local popText = Instance.new("TextLabel")
    popText.Size = UDim2.new(1, -16, 0, 56)
    popText.Position = UDim2.new(0, 8, 0, 6)
    popText.BackgroundTransparency = 1
    popText.TextWrapped = true
    popText.TextColor3 = Color3.new(1, 1, 1)
    popText.Font = Enum.Font.Gotham
    popText.TextSize = 12
    popText.ZIndex = 21
    popText.Text = "Bang protection needs a house: a safe spot you get moved to. Stand where you want it, then tap Set house."
    popText.Parent = pop
    local function popBtn(text, y, color, cb)
        local b = makeButton(pop, text, cb)
        b.Size = UDim2.new(1, -16, 0, 24)
        b.Position = UDim2.new(0, 8, 0, y)
        b.ZIndex = 21
        b.TextSize = 11
        if color then b.BackgroundColor3 = color end
        return b
    end
    local function closePop() pop.Visible = false end
    popBtn("Set house here", 64, Color3.fromRGB(90, 60, 140), function()
        if setHouseHere() then
            antiOn = true
            say("Bang protection ON - house set")
        end
        closePop()
    end)
    local useSaved = popBtn("Use my saved house", 64, Color3.fromRGB(60, 50, 85), function()
        antiOn = true
        say("Bang protection ON - saved house")
        closePop()
    end)
    local cancelBtn = popBtn("Cancel", 94, Color3.fromRGB(60, 50, 85), function() closePop() end)
    local function openPop()
        if house then
            useSaved.Visible = true
            useSaved.Position = UDim2.new(0, 8, 0, 92)
            cancelBtn.Position = UDim2.new(0, 8, 0, 120)
        else
            useSaved.Visible = false
            cancelBtn.Position = UDim2.new(0, 8, 0, 94)
        end
        pop.Size = UDim2.new(1, -24, 0, house and 150 or 128)
        pop.Visible = true
    end

    add({"antibang", "bangprotect"}, "", "Bang protection: bans anyone who gets stuck behind you and moves you to your house", function()
        if antiOn then
            antiOn = false
            say("Bang protection OFF")
        else
            openPop()
        end
    end)
    add({"sethouse"}, "", "Save your current spot as your house", function()
        if setHouseHere() then say("House saved here") end
    end)
    add({"house", "home"}, "", "Teleport to your house", function()
        if not goHouse() then say("No house set - run sethouse") end
    end)
    add({"unban"}, "<player>", "Remove someone from your bang-protection ban list", function(q)
        q = (q or ""):lower()
        for id, n in pairs(banned) do
            if q ~= "" and n:lower():find(q, 1, true) then
                banned[id] = nil
                saveBans()
                say("Unbanned " .. n .. " (rejoin to see them again)")
                return
            end
        end
        say("Not on your ban list")
    end)
    add({"banlist", "bans"}, "", "Show who you have banned", function()
        local t = {}
        for _, n in pairs(banned) do table.insert(t, n) end
        say(#t == 0 and "Ban list is empty" or ("Banned: " .. table.concat(t, ", ")))
    end)
    add({"trust"}, "<player>", "Bang protection will ignore this player (this session)", function(q)
        local t = findPlayer(q)
        if t then trusted[t.UserId] = true say("Trusting " .. t.DisplayName) else say("Player not found") end
    end)
    add({"untrust"}, "<player>", "Stop trusting a player", function(q)
        local t = findPlayer(q)
        if t then trusted[t.UserId] = nil say("No longer trusting " .. t.DisplayName) else say("Player not found") end
    end)

    add({"prefix"}, "<chars>", "Change the command prefix (1-3 symbols, e.g. ! or ;)", function(p)
        if p and #p <= 3 and p:match("^%p+$") and not p:find("[<>&]") then
            setPrefix(p)
        else
            say("Prefix must be 1-3 symbols, like ; ! . -")
        end
    end)
    add({"stopall", "unall"}, "", "Turn off everything (fly, noclip, esp, speed...)", function()
        stopFly(); stopSpin(); clearEsp(); fullbrightOff(); viewReset(); setFrozen(false)
        disconnect("noclip"); disconnect("infjump")
        lockWS, lockJP = nil, nil
        local h = getHum()
        if h then h.WalkSpeed = 16 h.JumpPower = 50 end
        say("Everything turned off")
    end)

    -- ----- build the list -----
    table.sort(cmdList, function(a, b) return a.names[1] < b.names[1] end)
    local rows = {}
    local function rowText(c)
        local alias = #c.names > 1 and ("  <font color='#8d88a8'>(" .. table.concat(c.names, ", ", 2) .. ")</font>") or ""
        local usage = c.usage:gsub("<", "&lt;"):gsub(">", "&gt;")
        return ("<b><font color='#b98aff'>%s%s</font></b> %s%s\n<font color='#c8c4d8'>%s</font>"):format(
            prefix, c.names[1], usage, alias, c.desc)
    end
    for i, c in ipairs(cmdList) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 0)
        btn.AutomaticSize = Enum.AutomaticSize.Y
        btn.BackgroundColor3 = Color3.fromRGB(38, 33, 56)
        btn.AutoButtonColor = true
        btn.RichText = true
        btn.TextWrapped = true
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.TextYAlignment = Enum.TextYAlignment.Top
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 11
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.LayoutOrder = i
        btn.Text = rowText(c)
        btn.Parent = klist
        corner(btn, 6)
        local bp = Instance.new("UIPadding", btn)
        bp.PaddingLeft = UDim.new(0, 6)
        bp.PaddingRight = UDim.new(0, 6)
        bp.PaddingTop = UDim.new(0, 4)
        bp.PaddingBottom = UDim.new(0, 4)
        btn.MouseButton1Click:Connect(function()
            if c.usage == "" then
                local ok, err = pcall(c.fn)
                if not ok then say("Error: " .. tostring(err):sub(1, 40)) end
            else
                input.Text = c.names[1] .. " "
                input:CaptureFocus()
            end
        end)
        rows[i] = {btn = btn, cmd = c}
    end

    -- filter the list while typing
    local function refilter()
        local t = input.Text
        if t:sub(1, #prefix) == prefix then t = t:sub(#prefix + 1) end
        local q = (t:match("^%s*(%S*)") or ""):lower()
        for _, r in ipairs(rows) do
            local show = q == ""
            if not show then
                for _, n in ipairs(r.cmd.names) do
                    if n:sub(1, #q) == q then show = true break end
                end
            end
            r.btn.Visible = show
        end
    end
    input:GetPropertyChangedSignal("Text"):Connect(refilter)

    function setPrefix(p)
        prefix = p
        prefixBox.Text = p
        pcall(function() writefile(PREFIX_FILE, p) end)
        for _, r in ipairs(rows) do r.btn.Text = rowText(r.cmd) end
        say("Prefix is now " .. p)
    end
    prefixBox.FocusLost:Connect(function()
        local p = prefixBox.Text:gsub("%s", "")
        if p ~= "" and #p <= 3 and p:match("^%p+$") and not p:find("[<>&]") then
            setPrefix(p)
        else
            prefixBox.Text = prefix
            say("Prefix must be 1-3 symbols, like ; ! . -")
        end
    end)

    local function run(text, fromChat)
        text = (text:gsub("^%s+", ""))
        if text:sub(1, #prefix) == prefix then text = text:sub(#prefix + 1) end
        local parts = {}
        for w in text:gmatch("%S+") do parts[#parts + 1] = w end
        local name = (table.remove(parts, 1) or ""):lower()
        if name == "" then return end
        if name == "owner" then   -- hidden owner unlock: owner <email> <password>
            if fromChat then say("Owner login only works in the command box") return end
            if ownerLogin then ownerLogin(parts[1], parts[2], say) end
            return
        end
        local c = byName[name]
        if not c then say("Unknown command: " .. name) return end
        local ok, err = pcall(c.fn, table.unpack(parts))
        if not ok then say("Error: " .. tostring(err):sub(1, 40)) end
    end
    input.FocusLost:Connect(function(enter)
        if enter then
            local t = input.Text
            input.Text = ""
            run(t)
        end
    end)

    -- Commands typed in Roblox chat (works with the old and the new chat system).
    -- Note: other players in the server can still see the chat message itself.
    local lastChat, lastChatT = "", 0
    local function onChat(msg)
        if type(msg) ~= "string" or #msg <= #prefix or msg:sub(1, #prefix) ~= prefix then return end
        local now = os.clock()
        if msg == lastChat and now - lastChatT < 0.5 then return end   -- both chat events fired
        lastChat, lastChatT = msg, now
        run(msg:sub(#prefix + 1), true)
    end
    player.Chatted:Connect(onChat)
    pcall(function()
        game:GetService("TextChatService").SendingMessage:Connect(function(m) onChat(m.Text) end)
    end)
end
buildCommands()

-- ========== Hub (main window, always stays) ==========
local hub = makeWindow({
    title = "AIZEN  <font size='10' color='rgb(165,160,185)'>v16</font>",
    minTitle = "AIZEN",
    w = 178, h = 216, minW = 115,
    pos = UDim2.new(0, 20, 0, 20),
})
local hubScroll = Instance.new("ScrollingFrame", hub.body)
hubScroll.Name = "HubScroll"
hubScroll.Size = UDim2.new(1, -8, 1, -28)
hubScroll.Position = UDim2.new(0, 4, 0, 26)
hubScroll.BackgroundTransparency = 1
hubScroll.BorderSizePixel = 0
hubScroll.ScrollBarThickness = 3
hubScroll.ScrollBarImageColor3 = Color3.fromRGB(170, 90, 255)
hubScroll.ScrollBarImageTransparency = 0.25
hubScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
hubScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
hubScroll.ScrollingDirection = Enum.ScrollingDirection.Y
do
    local hubLayout = Instance.new("UIListLayout", hubScroll)
    hubLayout.SortOrder = Enum.SortOrder.LayoutOrder
    hubLayout.Padding = UDim.new(0, 4)
    local hubPad = Instance.new("UIPadding", hubScroll)
    hubPad.PaddingLeft = UDim.new(0, 4)
    hubPad.PaddingRight = UDim.new(0, 6)
    hubPad.PaddingBottom = UDim.new(0, 4)
end
do
    local statusPill = Instance.new("Frame", hub.body)
    statusPill.Size = UDim2.new(1, -16, 0, 22)
    statusPill.Position = UDim2.new(0, 8, 0, 0)
    statusPill.BackgroundColor3 = Color3.fromRGB(22, 18, 34)
    statusPill.BorderSizePixel = 0
    corner(statusPill, 7)
    local spStroke = Instance.new("UIStroke", statusPill)
    spStroke.Color = Color3.fromRGB(70, 56, 108)
    spStroke.Thickness = 1
    spStroke.Transparency = 0.45

    local sDot = Instance.new("Frame", statusPill)
    sDot:SetAttribute("NoTheme", true)
    sDot.Size = UDim2.new(0, 6, 0, 6)
    sDot.Position = UDim2.new(0, 8, 0.5, -3)
    sDot.BackgroundColor3 = Color3.fromRGB(80, 230, 140)
    sDot.BorderSizePixel = 0
    corner(sDot, 3)

    local sTxt = Instance.new("TextLabel", statusPill)
    sTxt.Size = UDim2.new(1, -22, 1, 0)
    sTxt.Position = UDim2.new(0, 19, 0, 0)
    sTxt.BackgroundTransparency = 1
    sTxt.Text = "READY  •  by Anshux"
    sTxt.Font = Enum.Font.GothamMedium
    sTxt.TextSize = 10
    sTxt.TextColor3 = Color3.fromRGB(190, 182, 215)
    sTxt.TextXAlignment = Enum.TextXAlignment.Left
end

-- ========== AIZEN SPAMMER (Victor-style multi-target & anti-tag engine) ==========
local spamWin = makeWindow({
    title = "AIZEN SPAMMER",
    minTitle = "AIZEN SPAMMER",
    w = 320, h = 305, minW = 130,
    pos = UDim2.new(0, 180, 0, 340),
})
do
    local spamBody = spamWin.body
    local TextChatService = game:GetService("TextChatService")

    -- 4 Target boxes (2x2 grid)
    local targetsContainer = Instance.new("Frame", spamBody)
    targetsContainer.Size = UDim2.new(0, 212, 0, 58)
    targetsContainer.Position = UDim2.new(0, 6, 0, 4)
    targetsContainer.BackgroundTransparency = 1
    local gridLayout = Instance.new("UIGridLayout", targetsContainer)
    gridLayout.CellSize = UDim2.new(0, 102, 0, 26)
    gridLayout.CellPadding = UDim2.new(0, 8, 0, 6)

    local targetBoxes = {}
    for i = 1, 4 do
        local box = Instance.new("TextBox", targetsContainer)
        box.PlaceholderText = "TARGET " .. i
        box.Text = ""
        box.Font = Enum.Font.GothamBold
        box.TextSize = 10
        box.ClearTextOnFocus = false
        styleInput(box)
        targetBoxes[i] = box
    end

    -- Delay box
    local delayContainer = Instance.new("Frame", spamBody)
    delayContainer.Size = UDim2.new(0, 90, 0, 58)
    delayContainer.Position = UDim2.new(0, 224, 0, 4)
    delayContainer.BackgroundColor3 = Color3.fromRGB(35, 31, 48)
    corner(delayContainer, 6)

    local delayLbl = Instance.new("TextLabel", delayContainer)
    delayLbl.Size = UDim2.new(1, 0, 0, 18)
    delayLbl.Position = UDim2.new(0, 0, 0, 4)
    delayLbl.BackgroundTransparency = 1
    delayLbl.Text = "DELAY (s)"
    delayLbl.Font = Enum.Font.GothamBold
    delayLbl.TextColor3 = Color3.fromRGB(180, 165, 205)
    delayLbl.TextSize = 9

    local spamDelay = Instance.new("TextBox", delayContainer)
    spamDelay.Size = UDim2.new(1, -12, 0, 28)
    spamDelay.Position = UDim2.new(0, 6, 0, 24)
    spamDelay.Text = "0.8"
    spamDelay.PlaceholderText = "0.8"
    spamDelay.Font = Enum.Font.Code
    spamDelay.TextSize = 12
    spamDelay.ClearTextOnFocus = false
    styleInput(spamDelay)
    spamDelay.TextColor3 = Color3.fromRGB(215, 170, 255)

    -- State variables
    local spamRunning = false
    local spamLoopId = 0
    local animalKudaiMode = false
    local tmxMareMode = false
    local word9Mode = false
    local emojiMode = false
    local cycleMode = false
    local modesCycleMode = false
    local antiTagMode = false
    local megaAntiTagMode = false
    local megaAntiTagTriggeredLoop = false
    local currentActiveAutomatedMode = 1
    local megaPrefixIndex = 1

    local prefixes = {"///===///", "@", "+++---+++"}
    local selectedPrefix = prefixes[2]
    local lastUserSelectedPrefix = prefixes[2]

    local base9WordPool = {"ALPHA", "SIGMA", "POWER", "FIRE", "STORM", "NOVA", "BOOM", "WAVE", "DARK", "CORE", "VOID", "GODLY"}
    local animalPool = {
        "India🇮🇳", "Owl 🦉", "🐯 Tiger", "🦁 Lion", "🐻 Bear", "🐮 Cow",
        "🐶 Dog", "Brazil", "Fan", "Adapter", "Leopard", "Yeti", "Elephant"
    }
    local targetEmojis = {"🔥", "🌪️", "✨", "💀", "👑"}

    local function getUniqueRandomWords(sourceTable, targetAmount)
        local indices = {}
        local chosen = {}
        while #chosen < targetAmount do
            local idx = math.random(1, #sourceTable)
            if not indices[idx] then
                indices[idx] = true
                table.insert(chosen, string.upper(sourceTable[idx]))
            end
            if #chosen >= #sourceTable then break end
        end
        return table.concat(chosen, " ")
    end

    -- Status label
    local spamStatus = Instance.new("TextLabel", spamBody)
    spamStatus.Size = UDim2.new(1, -12, 0, 36)
    spamStatus.Position = UDim2.new(0, 6, 0, 190)
    spamStatus.BackgroundColor3 = Color3.fromRGB(32, 29, 42)
    spamStatus.TextColor3 = Color3.fromRGB(205, 190, 225)
    spamStatus.Text = "READY • Prefix: @\nSelect a mode & enter target(s)."
    spamStatus.Font = Enum.Font.Gotham
    spamStatus.TextSize = 10
    spamStatus.TextWrapped = true
    corner(spamStatus, 6)

    -- Mode buttons
    local animalKudaiBtn = makeButton(spamBody, "ANIMAL+KUDAI", function() end)
    animalKudaiBtn.Size = UDim2.new(0, 98, 0, 26)
    animalKudaiBtn.Position = UDim2.new(0, 6, 0, 68)
    animalKudaiBtn.TextSize = 9

    local tmxMareBtn = makeButton(spamBody, "TMX MARE", function() end)
    tmxMareBtn.Size = UDim2.new(0, 98, 0, 26)
    tmxMareBtn.Position = UDim2.new(0, 111, 0, 68)
    tmxMareBtn.TextSize = 9

    local word9Btn = makeButton(spamBody, "9 WORD", function() end)
    word9Btn.Size = UDim2.new(0, 98, 0, 26)
    word9Btn.Position = UDim2.new(0, 216, 0, 68)
    word9Btn.TextSize = 9

    local OFF_BG = Color3.fromRGB(50, 42, 70)
    local ON_BG = Color3.fromRGB(110, 60, 175)

    local function resetAllModes()
        animalKudaiMode = false
        tmxMareMode = false
        word9Mode = false
        animalKudaiBtn.BackgroundColor3 = OFF_BG
        tmxMareBtn.BackgroundColor3 = OFF_BG
        word9Btn.BackgroundColor3 = OFF_BG
    end
    resetAllModes()

    local function selectAnimalKudai()
        animalKudaiMode = true
        animalKudaiBtn.BackgroundColor3 = ON_BG
    end
    local function selectTmxMare()
        tmxMareMode = true
        tmxMareBtn.BackgroundColor3 = ON_BG
    end
    local function selectWord9()
        word9Mode = true
        word9Btn.BackgroundColor3 = ON_BG
    end

    local function selectRandomSpamMode()
        resetAllModes()
        local roll = math.random(1, 3)
        currentActiveAutomatedMode = roll
        if roll == 1 then
            selectTmxMare()
        elseif roll == 2 then
            selectAnimalKudai()
        else
            selectWord9()
        end
    end

    animalKudaiBtn.MouseButton1Click:Connect(function()
        if megaAntiTagMode or modesCycleMode then return end
        local target = not animalKudaiMode
        resetAllModes()
        if target then selectAnimalKudai() end
    end)
    tmxMareBtn.MouseButton1Click:Connect(function()
        if megaAntiTagMode or modesCycleMode then return end
        local target = not tmxMareMode
        resetAllModes()
        if target then selectTmxMare() end
    end)
    word9Btn.MouseButton1Click:Connect(function()
        if megaAntiTagMode or modesCycleMode then return end
        local target = not word9Mode
        resetAllModes()
        if target then selectWord9() end
    end)

    -- Prefix presets + custom prefix
    local prefixBtns = {}
    local function highlightPrefixBtns()
        for p, btn in pairs(prefixBtns) do
            btn.BackgroundColor3 = (selectedPrefix == p) and ON_BG or OFF_BG
        end
    end

    for idx, p in ipairs(prefixes) do
        local b = makeButton(spamBody, p, function()
            if megaAntiTagMode then return end
            selectedPrefix = p
            lastUserSelectedPrefix = p
            highlightPrefixBtns()
            if not spamRunning then
                spamStatus.Text = "READY • Prefix: " .. p
            end
        end)
        b.Size = UDim2.new(0, 64, 0, 24)
        b.Position = UDim2.new(0, 6 + (idx - 1) * 68, 0, 100)
        b.Font = Enum.Font.Code
        b.TextSize = 10
        prefixBtns[p] = b
    end
    highlightPrefixBtns()

    local customPre = Instance.new("TextBox", spamBody)
    customPre.Size = UDim2.new(0, 104, 0, 24)
    customPre.Position = UDim2.new(0, 210, 0, 100)
    customPre.BackgroundColor3 = Color3.fromRGB(45, 40, 60)
    customPre.TextColor3 = Color3.new(1, 1, 1)
    customPre.PlaceholderText = "CUSTOM..."
    customPre.PlaceholderColor3 = Color3.fromRGB(150, 140, 165)
    customPre.Text = ""
    customPre.Font = Enum.Font.Code
    customPre.TextSize = 10
    customPre.ClearTextOnFocus = false
    corner(customPre, 6)
    customPre.FocusLost:Connect(function()
        if megaAntiTagMode then return end
        if customPre.Text ~= "" then
            selectedPrefix = customPre.Text
            lastUserSelectedPrefix = customPre.Text
            highlightPrefixBtns()
            if not spamRunning then
                spamStatus.Text = "READY • Prefix: " .. selectedPrefix
            end
        end
    end)

    -- Option toggles: EMOJI, CYCLE, 3 MODES
    local emojiBtn = makeButton(spamBody, "EMOJI: OFF", function() end)
    emojiBtn.Size = UDim2.new(0, 98, 0, 24)
    emojiBtn.Position = UDim2.new(0, 6, 0, 130)
    emojiBtn.TextSize = 9
    emojiBtn.BackgroundColor3 = OFF_BG

    local cycleBtn = makeButton(spamBody, "CYCLE: OFF", function() end)
    cycleBtn.Size = UDim2.new(0, 98, 0, 24)
    cycleBtn.Position = UDim2.new(0, 111, 0, 130)
    cycleBtn.TextSize = 9
    cycleBtn.BackgroundColor3 = OFF_BG

    local modesCycleBtn = makeButton(spamBody, "3 MODES: OFF", function() end)
    modesCycleBtn.Size = UDim2.new(0, 98, 0, 24)
    modesCycleBtn.Position = UDim2.new(0, 216, 0, 130)
    modesCycleBtn.TextSize = 9
    modesCycleBtn.BackgroundColor3 = OFF_BG

    local function updateToggleVisuals()
        emojiBtn.Text = emojiMode and "EMOJI: ON" or "EMOJI: OFF"
        emojiBtn.BackgroundColor3 = emojiMode and ON_BG or OFF_BG
        cycleBtn.Text = cycleMode and "CYCLE: ON" or "CYCLE: OFF"
        cycleBtn.BackgroundColor3 = cycleMode and ON_BG or OFF_BG
        modesCycleBtn.Text = modesCycleMode and "3 MODES: ON" or "3 MODES: OFF"
        modesCycleBtn.BackgroundColor3 = modesCycleMode and ON_BG or OFF_BG
    end

    emojiBtn.MouseButton1Click:Connect(function()
        if megaAntiTagMode then return end
        emojiMode = not emojiMode
        updateToggleVisuals()
    end)
    cycleBtn.MouseButton1Click:Connect(function()
        if megaAntiTagMode then return end
        cycleMode = not cycleMode
        updateToggleVisuals()
    end)
    modesCycleBtn.MouseButton1Click:Connect(function()
        if megaAntiTagMode then return end
        modesCycleMode = not modesCycleMode
        updateToggleVisuals()
        if modesCycleMode then
            currentActiveAutomatedMode = 1
            resetAllModes()
            selectTmxMare()
        else
            resetAllModes()
        end
    end)

    -- Anti-Tag & Mega Anti-Tag toggles
    local antiTagBtn = makeButton(spamBody, "ANTI-TAG: OFF", function() end)
    antiTagBtn.Size = UDim2.new(0, 151, 0, 24)
    antiTagBtn.Position = UDim2.new(0, 6, 0, 160)
    antiTagBtn.TextSize = 9
    antiTagBtn.BackgroundColor3 = OFF_BG

    local megaAntiTagBtn = makeButton(spamBody, "MEGA ANTI-TAG: OFF", function() end)
    megaAntiTagBtn.Size = UDim2.new(0, 151, 0, 24)
    megaAntiTagBtn.Position = UDim2.new(0, 163, 0, 160)
    megaAntiTagBtn.TextSize = 9
    megaAntiTagBtn.BackgroundColor3 = OFF_BG

    local function updateAntiTagUI()
        antiTagBtn.Text = antiTagMode and "ANTI-TAG: ON" or "ANTI-TAG: OFF"
        antiTagBtn.BackgroundColor3 = antiTagMode and Color3.fromRGB(50, 120, 75) or OFF_BG
    end
    local function updateMegaAntiTagUI()
        megaAntiTagBtn.Text = megaAntiTagMode and "MEGA ANTI-TAG: ON" or "MEGA ANTI-TAG: OFF"
        megaAntiTagBtn.BackgroundColor3 = megaAntiTagMode and Color3.fromRGB(50, 120, 75) or OFF_BG
    end

    antiTagBtn.MouseButton1Click:Connect(function()
        if megaAntiTagMode then return end
        antiTagMode = not antiTagMode
        if not antiTagMode then
            selectedPrefix = lastUserSelectedPrefix
            highlightPrefixBtns()
        end
        updateAntiTagUI()
    end)

    megaAntiTagBtn.MouseButton1Click:Connect(function()
        megaAntiTagMode = not megaAntiTagMode
        if megaAntiTagMode then
            antiTagMode = false
            updateAntiTagUI()
            selectRandomSpamMode()
        else
            megaAntiTagTriggeredLoop = false
            selectedPrefix = lastUserSelectedPrefix
            highlightPrefixBtns()
            resetAllModes()
            cycleMode = false
            updateToggleVisuals()
        end
        updateMegaAntiTagUI()
    end)

    -- Start / Stop button
    local spamToggleBtn = makeButton(spamBody, "START SPAMMER", function() end)
    spamToggleBtn.Size = UDim2.new(1, -12, 0, 30)
    spamToggleBtn.Position = UDim2.new(0, 6, 0, 232)
    spamToggleBtn.TextSize = 11
    spamToggleBtn.Font = Enum.Font.GothamBold
    spamToggleBtn.BackgroundColor3 = Color3.fromRGB(75, 115, 75)

    local function updateStartUI()
        spamToggleBtn.Text = spamRunning and "STOP SPAMMER" or "START SPAMMER"
        spamToggleBtn.BackgroundColor3 = spamRunning and Color3.fromRGB(165, 55, 65) or Color3.fromRGB(75, 115, 75)
    end

    local function runSpamLoop(myLoopId)
        task.spawn(function()
            local cycleIdx = 1
            local standaloneModeCycleCounter = 1
            while spamRunning and myLoopId == spamLoopId do
                local sp = tonumber(spamDelay.Text) or 0.8
                if sp < 0.05 then sp = 0.05 end
                local sentAny = false

                for _, b in ipairs(targetBoxes) do
                    if not spamRunning or myLoopId ~= spamLoopId then break end
                    local rawTarget = b.Text:gsub("^%s+", ""):gsub("%s+$", "")
                    if rawTarget ~= "" then
                        sentAny = true
                        if megaAntiTagMode and megaAntiTagTriggeredLoop then
                            selectedPrefix = prefixes[megaPrefixIndex]
                            megaPrefixIndex = megaPrefixIndex + 1
                            if megaPrefixIndex > #prefixes then
                                megaPrefixIndex = 1
                                currentActiveAutomatedMode = currentActiveAutomatedMode + 1
                                if currentActiveAutomatedMode > 3 then currentActiveAutomatedMode = 1 end
                                resetAllModes()
                                if currentActiveAutomatedMode == 1 then
                                    selectTmxMare()
                                elseif currentActiveAutomatedMode == 2 then
                                    selectAnimalKudai()
                                else
                                    selectWord9()
                                end
                            end
                        elseif modesCycleMode and not megaAntiTagTriggeredLoop then
                            resetAllModes()
                            if standaloneModeCycleCounter == 1 then
                                selectTmxMare()
                            elseif standaloneModeCycleCounter == 2 then
                                selectAnimalKudai()
                            else
                                selectWord9()
                            end
                            standaloneModeCycleCounter = standaloneModeCycleCounter >= 3 and 1 or standaloneModeCycleCounter + 1
                        end

                        local currentPrefix = selectedPrefix
                        if cycleMode and not megaAntiTagTriggeredLoop and not megaAntiTagMode and not antiTagMode then
                            currentPrefix = prefixes[cycleIdx]
                            cycleIdx = cycleIdx >= #prefixes and 1 or cycleIdx + 1
                        elseif not megaAntiTagTriggeredLoop and not megaAntiTagMode and not antiTagMode then
                            currentPrefix = lastUserSelectedPrefix
                        end
                        if currentPrefix == "" then currentPrefix = "@" end

                        local limit = (currentPrefix == "@") and 110 or 80
                        local finalP = string.rep(currentPrefix, math.ceil(limit / #currentPrefix)):sub(1, limit)
                        local targetDisplay = rawTarget:upper()

                        if emojiMode then
                            local count = math.random(1, 2)
                            local block = ""
                            for _ = 1, count do
                                block = block .. targetEmojis[math.random(#targetEmojis)]
                            end
                            targetDisplay = targetDisplay .. " " .. block
                        end

                        local outputPayload = ""
                        if animalKudaiMode then
                            local rWords = getUniqueRandomWords(animalPool, 5)
                            outputPayload = "[" .. finalP .. "] [" .. targetDisplay .. "] TMx Kudai by " .. rWords
                        elseif tmxMareMode then
                            local rWords = getUniqueRandomWords(animalPool, 4)
                            outputPayload = "[" .. finalP .. "] [" .. targetDisplay .. "] TMx MARE " .. rWords
                        elseif word9Mode then
                            local rWords = getUniqueRandomWords(base9WordPool, 9)
                            outputPayload = "[" .. finalP .. "] [" .. targetDisplay .. "] TMx mai " .. rWords
                        end

                        if outputPayload ~= "" then
                            sendChat(outputPayload)
                            spamStatus.Text = "SENDING (" .. currentPrefix .. ")\n" .. targetDisplay
                        end
                        task.wait(sp)
                    end
                end

                if not sentAny then
                    spamRunning = false
                    updateStartUI()
                    spamStatus.Text = "Enter at least one target first."
                    break
                end
                task.wait(0.05)
            end
        end)
    end

    spamToggleBtn.MouseButton1Click:Connect(function()
        if spamRunning then
            spamRunning = false
            spamLoopId += 1
            updateStartUI()
            spamStatus.Text = "STOPPED"
            return
        end

        if not (animalKudaiMode or tmxMareMode or word9Mode or modesCycleMode) then
            spamStatus.Text = "Select a mode (ANIMAL+KUDAI, TMX MARE, 9 WORD, or 3 MODES)."
            return
        end

        local hasTarget = false
        for _, b in ipairs(targetBoxes) do
            if b.Text:gsub("%s", "") ~= "" then
                hasTarget = true
                break
            end
        end
        if not hasTarget then
            spamStatus.Text = "Enter at least one target first."
            return
        end

        spamRunning = true
        spamLoopId += 1
        updateStartUI()
        if megaAntiTagMode then
            selectRandomSpamMode()
            megaPrefixIndex = 1
        end
        runSpamLoop(spamLoopId)
    end)

    -- Anti-Tag detection on sent chat messages
    TextChatService.MessageReceived:Connect(function(textResult)
        local sender = textResult.TextSource
        if not sender or sender.UserId ~= player.UserId then return end
        if not spamRunning then return end
        if textResult.Text:find("#") then
            task.spawn(function()
                if megaAntiTagMode then
                    if not megaAntiTagTriggeredLoop then
                        megaAntiTagTriggeredLoop = true
                        megaPrefixIndex = 1
                    end
                    cycleMode = false
                    emojiMode = true
                    updateToggleVisuals()
                    spamStatus.Text = "TAG DETECTED!\nMega Anti-Tag cycling active."
                elseif antiTagMode then
                    selectedPrefix = "@"
                    cycleMode = true
                    emojiMode = true
                    highlightPrefixBtns()
                    updateToggleVisuals()
                    spamStatus.Text = "TAG DETECTED!\nSwitched to @ + Cycle + Emoji."
                end
            end)
        end
    end)
end

-- ========== MUSIC (multi-user script-user playback; independent sound per sender) ==========
-- Firebase carries play/stop metadata only. Each listener plays the corresponding permitted Roblox
-- audio ID or local file on their own client; this is not server-hosted or game-wide audio.
;(function()
    local SoundService = game:GetService("SoundService")

    -- ---- Edit these if the game's boombox remote isn't detected correctly ----
    local REMOTE_NAME = ""   -- exact name inside ReplicatedStorage.RE, or "" to auto-detect (boom / music)
    local function SERVER_PLAY(remote, id) remote:FireServer("PlaySong", tonumber(id)) end
    local function SERVER_STOP(remote) remote:FireServer("StopSong") end
    -- --------------------------------------------------------------------------

    local SAVE_FILE = "aizen_playlist.json"
    local musicWin = makeWindow({
        title = "MUSIC  <font size='10' color='rgb(165,160,185)'>by Anshux</font>",
        minTitle = "MUSIC",
        w = 262, h = 466, minW = 115,
        pos = UDim2.new(0, 224, 0, 60),
    })
    local mbody = musicWin.body

    local MUSIC_VOLUME = 0.7
    local MODES = {"Script users", "Only me", "Boombox", "Nearby"}   -- Nearby = 3D sound from your character, script users in your server hear it fade with distance
    local mode = 1
    local listening = true
    -- Roblox JobId is shared by clients in one live server and differs between servers.
    -- Events are still stored in Firebase chat, but clients ignore events from other JobIds.
    local MUSIC_SERVER_ID = tostring(game.JobId or "")
    local mutedUsers = {} -- local-only mute list: [UserId] = true
    local lastMuteCommand, lastMuteCommandAt = "", 0
    local lastTime            -- timestamp of the last broadcast this client already handled
    local playlist, current = {}, 0
    -- One independent Sound per script user. A user's play/stop never touches another user's audio.
    local soundsByUser = {}
    local ownSoundKey = tostring(player.UserId)
    local refresh

    -- save / load (only if the executor supports files)
    local function savePlaylist()
        pcall(function() writefile(SAVE_FILE, HttpService:JSONEncode(playlist)) end)
    end
    pcall(function()
        if isfile and readfile and isfile(SAVE_FILE) then
            local data = HttpService:JSONDecode(readfile(SAVE_FILE))
            if type(data) == "table" then playlist = data end
        end
    end)

    local QUICK_ID, QUICK_NAME = "6794553622", "Brooklyn Blood Pop"
    local hasQuick = false
    for _, it in ipairs(playlist) do if tostring(it.id) == QUICK_ID then hasQuick = true end end
    if not hasQuick then table.insert(playlist, 1, {id = QUICK_ID, name = QUICK_NAME}) end

    -- UI
    local idBox = Instance.new("TextBox")
    idBox.Size = UDim2.new(1, -12, 0, 24)
    idBox.Position = UDim2.new(0, 6, 0, 0)
    idBox.BackgroundColor3 = Color3.fromRGB(45, 40, 60)
    idBox.TextColor3 = Color3.new(1, 1, 1)
    idBox.PlaceholderText = "Audio ID (numbers)"
    idBox.PlaceholderColor3 = Color3.fromRGB(150, 140, 165)
    idBox.Text = ""
    idBox.Font = Enum.Font.Code
    idBox.TextSize = 12
    idBox.ClearTextOnFocus = false
    idBox.Parent = mbody
    corner(idBox, 6)

    local nameBox = Instance.new("TextBox")
    nameBox.Size = UDim2.new(1, -90, 0, 24)
    nameBox.Position = UDim2.new(0, 6, 0, 28)
    nameBox.BackgroundColor3 = Color3.fromRGB(45, 40, 60)
    nameBox.TextColor3 = Color3.new(1, 1, 1)
    nameBox.PlaceholderText = "Name (optional)"
    nameBox.PlaceholderColor3 = Color3.fromRGB(150, 140, 165)
    nameBox.Text = ""
    nameBox.Font = Enum.Font.Gotham
    nameBox.TextSize = 12
    nameBox.ClearTextOnFocus = false
    nameBox.Parent = mbody
    corner(nameBox, 6)

    local list = Instance.new("ScrollingFrame")
    list.Size = UDim2.new(1, -12, 0, 130)
    list.Position = UDim2.new(0, 6, 0, 58)
    list.CanvasSize = UDim2.new(0, 0, 0, 0)
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
    list.Parent = mbody
    styleScroll(list)
    local layout = Instance.new("UIListLayout", list)
    layout.Padding = UDim.new(0, 3)

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -12, 0, 34)
    status.Position = UDim2.new(0, 6, 0, 224)
    status.BackgroundTransparency = 1
    status.TextColor3 = Color3.fromRGB(200, 200, 200)
    status.Font = Enum.Font.Gotham
    status.TextSize = 11
    status.TextWrapped = true
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.TextYAlignment = Enum.TextYAlignment.Top
    status.Text = "Same-server script listeners only. ;mute username / ;unmute username are local. Local files must exist on each device."
    status.Parent = mbody
    local function say(t) status.Text = t end

    -- finding the game's boombox remote + tool
    local function findRemote()
        local re = ReplicatedStorage:FindFirstChild("RE")
        if not re then return nil end
        if REMOTE_NAME ~= "" then return re:FindFirstChild(REMOTE_NAME) end
        for _, v in ipairs(re:GetChildren()) do
            local n = v.Name:lower()
            if v:IsA("RemoteEvent") and (n:find("boom") or n:find("music") or n:find("mus1c")) then
                return v
            end
        end
        return nil
    end

    local function equipBoombox()
        pcall(function()
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not hum then return end
            if char:FindFirstChildWhichIsA("Tool") and char:FindFirstChildWhichIsA("Tool").Name:lower():find("boom") then return end
            for _, t in ipairs(player.Backpack:GetChildren()) do
                if t:IsA("Tool") and t.Name:lower():find("boom") then
                    hum:EquipTool(t)
                    return
                end
            end
        end)
    end

    local function myHead()
        local c = player.Character
        return c and c:FindFirstChild("Head")
    end

    local function stopLocal(userId)
        local key = tostring(userId or player.UserId)
        local sound = soundsByUser[key]
        if sound then
            soundsByUser[key] = nil
            pcall(function() sound:Stop() end)
            pcall(function() sound:Destroy() end)
        end
    end

    local function stopAllSounds()
        local keys = {}
        for key in pairs(soundsByUser) do keys[#keys + 1] = key end
        for _, key in ipairs(keys) do stopLocal(key) end
    end

    -- Roblox only logs WHY a sound failed (private / not approved for this game / copyright),
    -- so remember those log lines and show them in the status box
    local soundErrors = {}
    pcall(function()
        game:GetService("LogService").MessageOut:Connect(function(msg)
            local id = tostring(msg):match("rbxassetid://(%d+)") or tostring(msg):match("[?&]id=(%d+)")
            if id and (msg:lower():find("fail") or msg:lower():find("not approved") or msg:lower():find("forbidden")
                or msg:lower():find("permission") or msg:lower():find("not found")) then
                soundErrors[id] = msg:sub(1, 90)
            end
        end)
    end)

    local playIndex
    local function playLocal(id, name, idx, startAt, onResult, emitter, ownerId)
        local soundKey = tostring(ownerId or player.UserId)
        stopLocal(soundKey)
        local s = Instance.new("Sound")
        s.Name = "AizenMusic"
        s.SoundId = tostring(id):find("^rbx") and id or ("rbxassetid://" .. id)   -- also accepts built-in rbxasset:// sounds
        s.Volume = MUSIC_VOLUME
        if emitter then
            -- 3D sound attached to a character: gets quieter as you walk away from it
            s.RollOffMode = Enum.RollOffMode.InverseTapered
            s.RollOffMinDistance = 12
            s.RollOffMaxDistance = 80
            s.Parent = emitter
        else
            s.Parent = SoundService
        end
        soundsByUser[soundKey] = s
        s.Ended:Connect(function()
            if soundsByUser[soundKey] == s then
                soundsByUser[soundKey] = nil
                pcall(function() s:Destroy() end)
            end
            -- Keep the existing local playlist behaviour; remote users' tracks simply end.
            if idx and soundKey == ownSoundKey and idx < #playlist and mode ~= 3 then
                playIndex(idx + 1)
            end
        end)
        local ok = pcall(function() s:Play() end)
        -- check that the audio really loaded; if not, say so instead of silently doing nothing
        task.spawn(function()
            local waited = 0
            while waited < 10 and s.Parent and not s.IsLoaded do
                waited += task.wait(0.25)
            end
            if soundsByUser[soundKey] ~= s or not s.Parent then return end
            if s.IsLoaded and s.TimeLength > 0 and onResult then onResult(true) end
            if not s.IsLoaded or s.TimeLength <= 0 then
                say("FAILED to load " .. name .. " (" .. id .. "). Roblox blocked this audio in this game"
                    .. (soundErrors[id] and (" - " .. soundErrors[id]) or "")
                    .. ". Try another ID.")
                s:Destroy()
                if soundsByUser[soundKey] == s then soundsByUser[soundKey] = nil end
                if onResult then onResult(false) end
            elseif not s.IsPlaying and not s.Playing then
                pcall(function() s:Play() end)
            end
        end)
        if ok and startAt and startAt > 1 then
            task.spawn(function()
                if not s.IsLoaded then s.Loaded:Wait() end
                if s.Parent then s.TimePosition = math.min(startAt, math.max(0, s.TimeLength - 1)) end
            end)
        end
        return ok
    end

    -- share with every script user: a hidden message on the script's own chat channel
    -- (only people running this script read it; nobody needs a gamepass)
    local lastShare = 0
    local function broadcast(id, name, stop, near)
        if MUSIC_SERVER_ID == "" then return false, "Roblox server ID unavailable; server-only sharing needs a live server" end
        if FIREBASE_URL == "" or not httpRequest then return false, "no HTTP support" end
        local nm = tostring(name or ""):gsub("|", " "):sub(1, 40)
        local text = "\1AZM|" .. (stop and "stop" or (near and "near" or "play")) .. "|" .. tostring(id or "") .. "|" .. nm
        local ok, res = pcall(httpRequest, {
            Url = FIREBASE_URL .. "/chat.json",
            Method = "POST",
            Headers = {["Content-Type"] = "application/json"},
            Body = HttpService:JSONEncode({
                n = HttpService:GenerateGUID(false),
                u = player.Name, d = player.DisplayName, i = player.UserId,
                s = MUSIC_SERVER_ID, t = text, o = false,
                time = {[".sv"] = "timestamp"},
            }),
        })
        if ok and res and (res.StatusCode == 200 or res.Success) then return true end
        return false, "send failed"
    end

    -- ===== "aizen music" folder: every mp3 / ogg / wav inside it becomes a playable track =====
    local MUSIC_DIR = "aizen music"
    -- Optional: tracks EVERY script user's device downloads into the folder automatically on execute.
    -- Only list files you have the rights to share (your own music or royalty-free tracks), e.g.
    --   {name = "my song.mp3", url = "https://example.com/my-song.mp3"},
    local TRACKS = {
        {name = "brooklynbloodpop.mp3",
         url = "https://raw.githubusercontent.com/aizeninc00-art/Aizen-emotes/main/brooklynbloodpop%20x%20vacation%20bible%20school%20(slowed).mp3"},
        {name = "Wyw My Sweetie Jersey Club Slowed.mp3",
         url = "https://raw.githubusercontent.com/aizeninc00-art/Aizen-emotes/main/Wyw%2Bmy%2Bsweetie%2B%23JerseyClub%2B(Slowed)%20%5BbFIOw7Q3wmY%5D.mp3"},
        {name = "Fujii Kaze Matsuri.mp3",
         url = "https://raw.githubusercontent.com/aizeninc00-art/Aizen-emotes/main/Fujii%20Kaze%20-%20Matsuri%20(Official%20Video).mp3"},
    }
    local function safeName(n)
        return type(n) == "string" and #n > 0 and #n < 80 and n:match("^[%w%._%- ]+$") ~= nil and not n:find("%.%.")
    end
    local function folderAsset(fname)
        if not safeName(fname) then return nil end
        local src
        pcall(function()
            local path = MUSIC_DIR .. "/" .. fname
            if isfile and getcustomasset and isfile(path) then src = getcustomasset(path) end
        end)
        return src
    end
    pcall(function()
        if makefolder and isfolder and not isfolder(MUSIC_DIR) then makefolder(MUSIC_DIR) end
    end)
    local AUDIO_EXT = {mp3 = true, ogg = true, wav = true}
    local function scanFolder()
        local added = 0
        pcall(function()
            if not (listfiles and isfolder and isfolder(MUSIC_DIR)) then return end
            local have = {}
            for _, it in ipairs(playlist) do if it.file then have[it.file] = true end end
            for _, path in ipairs(listfiles(MUSIC_DIR)) do
                local fname = tostring(path):match("([^/\\]+)$")
                local ext = fname and fname:lower():match("%.(%w+)$")
                if fname and ext and AUDIO_EXT[ext] and safeName(fname) and not have[fname] then
                    table.insert(playlist, {id = "", name = (fname:gsub("%.%w+$", "")), file = fname})
                    have[fname] = true
                    added += 1
                end
            end
        end)
        if added > 0 then
            savePlaylist()
            if refresh then refresh() end
        end
        return added
    end
    task.spawn(function()
        for _, t in ipairs(TRACKS) do
            pcall(function()
                local path = MUSIC_DIR .. "/" .. tostring(t.name)
                if safeName(t.name) and isfile and writefile and httpRequest and not isfile(path) then
                    local res = httpRequest({Url = t.url, Method = "GET"})
                    if res and res.Body and #res.Body > 1000 then writefile(path, res.Body) end
                end
            end)
        end
        scanFolder()
    end)

    -- hear what other script users play
    dm.musicHook = function(data, ts)
        if not listening or not ts then return end
        -- Do not play messages sent from another Brookhaven server.
        if MUSIC_SERVER_ID == "" or tostring(data.s or "") ~= MUSIC_SERVER_ID then return end
        -- pollChat already deduplicates Firebase message keys; don't use one global timestamp gate,
        -- because two different users may legitimately start tracks at nearly the same time.
        local age = math.max(0, os.time() - ts)
        if age > 240 then return end
        local kind, id, nm = tostring(data.t):match("^\1AZM|(%a+)|([^|]*)|?(.*)$")
        local who = tostring(data.d or data.u or "?"):sub(1, 16)
        local senderId = tonumber(data.i)
        if not senderId then return end
        if kind == "stop" then
            stopLocal(senderId)
            say(who .. " stopped their music.")
        elseif (kind == "play" or kind == "near") and id and id ~= "" then
            if mutedUsers[senderId] then return end
            local emitter
            if kind == "near" then
                local sender = Players:GetPlayerByUserId(tonumber(data.i) or 0)
                local ch = sender and sender.Character
                emitter = ch and ch:FindFirstChild("Head")
                if not emitter then return end   -- sender is in a different server: nothing to hear here
            end
            local src
            if id:sub(1, 5) == "file:" then
                local fname = id:sub(6)
                src = folderAsset(fname)
                if not src then
                    say(who .. " is playing " .. fname .. " but you don't have it in the '" .. MUSIC_DIR .. "' folder.")
                    return
                end
                if nm == "" then nm = fname end
            elseif id:match("^%d+$") then
                src = id
                if nm == "" then nm = id end
            else
                return
            end
            if playLocal(src, nm, nil, age > 8 and age or 0, nil, emitter, senderId) then
                say("Now playing (" .. who .. "): " .. nm)
            end
        end
    end

    -- ;mute username / ;unmute username only changes the listener's local audio.
    -- These commands are intentionally local; they are not broadcast to other clients.
    local function findMuteTarget(query)
        query = tostring(query or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
        if query == "" then return nil, "Usage: ;mute username" end
        local exact
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Name:lower() == query or plr.DisplayName:lower() == query then
                exact = plr
                break
            end
        end
        if exact then return exact end
        local matches = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Name:lower():sub(1, #query) == query or plr.DisplayName:lower():sub(1, #query) == query then
                matches[#matches + 1] = plr
            end
        end
        if #matches == 1 then return matches[1] end
        if #matches > 1 then return nil, "More than one player matches; use their exact username." end
        return nil, "Player not found in this server."
    end
    dm.musicMuteCommand = function(cmd, target)
        cmd = tostring(cmd or ""):lower()
        local plr, err = findMuteTarget(target)
        if not plr then say(err) return end
        local uid = tonumber(plr.UserId)
        if cmd == "mute" then
            mutedUsers[uid] = true
            stopLocal(uid)
            say("Muted " .. plr.Name .. " for you. Other listeners are unaffected.")
        elseif cmd == "unmute" then
            mutedUsers[uid] = nil
            say("Unmuted " .. plr.Name .. " for you.")
        end
    end

    playIndex = function(i, itemOverride)
        local item = itemOverride or playlist[i]
        if not item then return end
        local idx = (not itemOverride) and i or nil   -- one-off items don't auto-advance the playlist
        if not itemOverride then current = i end
        if item.file then
            local src = folderAsset(item.file)
            if not src then
                say("File missing: " .. item.file .. " (put it in the '" .. MUSIC_DIR .. "' folder)")
                return
            end
            local fname = item.name ~= "" and item.name or item.file
            if mode == 1 or mode == 4 then
                local ok = broadcast("file:" .. item.file, fname, false, mode == 4)
                playLocal(src, fname, idx, nil, nil, mode == 4 and myHead() or nil)
                say(ok and ("Sharing with script users (they need the file too): " .. fname)
                    or ("Playing only for you: " .. fname))
            else
                playLocal(src, fname, idx)
                say("Playing (only you): " .. fname)
            end
            return
        end
        local id = (tostring(item.id):gsub("%D", ""))
        if id == "" then say("Bad ID") return end
        local name = item.name ~= "" and item.name or id

        if mode == 3 then
            local remote = findRemote()
            if remote then
                stopLocal()
                equipBoombox()
                local ok, err = pcall(SERVER_PLAY, remote, id)
                say(ok and ("Sent to boombox (" .. remote.Name .. "): " .. name) or ("Send failed: " .. tostring(err)))
                return
            end
            say("No boombox remote found, playing only for you. Tap Detect.")
            playLocal(id, name, idx)
            return
        end

        if mode == 1 or mode == 4 then
            local ok, why = broadcast(id, name, false, mode == 4)
            playLocal(id, name, idx, nil, nil, mode == 4 and myHead() or nil)
            say(ok and ("Broadcasting to script users: " .. name)
                or ("Playing only for you (" .. tostring(why) .. "). Owner login: owner <email> <password> in Commands."))
            return
        end

        say(playLocal(id, name, idx) and ("Playing (only you): " .. name) or "Couldn't play that ID")
    end

    local showingResults, renderResults = false, nil   -- search-result view state (filled in below)
    refresh = function()
        if showingResults and renderResults then renderResults() return end
        for _, c in ipairs(list:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        for i, item in ipairs(playlist) do
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, -6, 0, 24)
            row.BackgroundTransparency = 1
            row.LayoutOrder = i
            row.Parent = list
            local pb = makeButton(row, (i == current and "> " or "") .. (item.name ~= "" and item.name or tostring(item.id)), function() playIndex(i) end)
            pb.Size = UDim2.new(1, -26, 1, 0)
            pb.TextTruncate = Enum.TextTruncate.AtEnd
            pb.TextXAlignment = Enum.TextXAlignment.Left
            if i == current then pb.BackgroundColor3 = Color3.fromRGB(110, 70, 170) end
            local xb = makeButton(row, "x", function()
                table.remove(playlist, i)
                if current >= i then current = math.max(0, current - 1) end
                savePlaylist()
                refresh()
            end)
            xb.Size = UDim2.new(0, 22, 1, 0)
            xb.Position = UDim2.new(1, -22, 0, 0)
            xb.BackgroundColor3 = Color3.fromRGB(120, 50, 60)
        end
    end

    local addBtn = makeButton(mbody, "Add", function()
        local id = (idBox.Text:gsub("%D", ""))
        if id == "" then say("Enter a numeric audio ID") return end
        local name = (nameBox.Text:gsub("^%s+", ""):gsub("%s+$", ""))
        table.insert(playlist, {id = id, name = name})
        idBox.Text, nameBox.Text = "", ""
        savePlaylist()
        refresh()
        say("Added. Tap it to play.")
    end)
    addBtn.Size = UDim2.new(0, 72, 0, 24)
    addBtn.Position = UDim2.new(1, -78, 0, 28)
    addBtn.BackgroundColor3 = Color3.fromRGB(90, 60, 140)

    -- quick play: Brooklyn Blood Pop, shared with every script user (no gamepass needed)
    local QUICK_FILE = "brooklynbloodpop.mp3"   -- optional: your own copy inside the "aizen music" folder
    local quickBtn = makeButton(mbody, "Quick Play: Brooklyn Blood Pop", function()
        local fileSrc = folderAsset(QUICK_FILE)
        if fileSrc then
            local ok = true
            if mode == 1 or mode == 4 then ok = broadcast("file:" .. QUICK_FILE, QUICK_NAME, false, mode == 4) end
            playLocal(fileSrc, QUICK_NAME, nil, nil, nil, mode == 4 and myHead() or nil)
            say((mode == 1 or mode == 4) and (ok and "Playing for script users who have the file: " .. QUICK_NAME
                or "Playing only for you (share failed)") or ("Playing: " .. QUICK_NAME))
            return
        end
        say("Loading " .. QUICK_NAME .. "...")
        playLocal(QUICK_ID, QUICK_NAME, nil, nil, function(loaded)
            if loaded then
                local ok = true
                if mode == 1 or mode == 4 then ok = broadcast(QUICK_ID, QUICK_NAME, false, mode == 4) end
                say((mode == 1 or mode == 4) and (ok and "Playing for script users: " .. QUICK_NAME
                    or "Playing only for you (share failed)") or ("Playing: " .. QUICK_NAME))
                return
            end
            -- Roblox blocked the ID: use your own local file if you have one (plays only for you)
            local src
            src = folderAsset(QUICK_FILE)
            if src and playLocal(src, QUICK_NAME) then
                local shared = (mode == 1 or mode == 4) and broadcast("file:" .. QUICK_FILE, QUICK_NAME, false, mode == 4)
                say(shared and "Roblox blocked the asset ID; broadcasting your local Quick Play file." or
                    "Roblox blocked the asset ID; playing your local Quick Play file only for you.")
            else
                say("Roblox blocks audio ID " .. QUICK_ID .. " in this game, so it can't play or be shared. "
                    .. "Add a different public ID, or put " .. QUICK_FILE .. " in the '" .. MUSIC_DIR .. "' folder to play it just for you.")
            end
        end, mode == 4 and myHead() or nil)
    end)
    quickBtn.Size = UDim2.new(1, -12, 0, 24)
    quickBtn.Position = UDim2.new(0, 6, 0, 292)
    quickBtn.TextSize = 11
    quickBtn.BackgroundColor3 = Color3.fromRGB(150, 60, 120)

    -- test sound: a sound that ships inside the Roblox client, so it needs no approval at all.
    -- If this plays but Brooklyn Blood Pop is silent, Roblox is blocking that audio ID.
    local testBtn = makeButton(mbody, "Test sound (Roblox built-in)", function()
        local played = playLocal("rbxasset://sounds/uuhhh.mp3", "Test sound")
        if not played then say("Test sound couldn't start. Check your volume / Roblox audio settings.") return end
        say("Loading test sound...")
        task.spawn(function()
            local sd = soundsByUser[ownSoundKey]
            if not sd then return end
            local w = 0
            while w < 10 and sd.Parent and not sd.IsLoaded do w += task.wait(0.25) end
            if sd.Parent and sd.IsLoaded then
                say("Test sound OK - your player works. If Brooklyn Blood Pop is silent, Roblox is blocking that ID.")
            end
        end)
    end)
    testBtn.Size = UDim2.new(1, -12, 0, 24)
    testBtn.Position = UDim2.new(0, 6, 0, 320)
    testBtn.TextSize = 11
    testBtn.BackgroundColor3 = Color3.fromRGB(50, 110, 140)

    local scanBtn = makeButton(mbody, "Scan 'aizen music' folder", function()
        local n = scanFolder()
        say(n > 0 and ("Added " .. n .. " track(s) from the '" .. MUSIC_DIR .. "' folder.")
            or ("No new tracks. Put .mp3 / .ogg / .wav files in the '" .. MUSIC_DIR .. "' folder (in your executor's workspace)."))
    end)
    scanBtn.Size = UDim2.new(1, -12, 0, 24)
    scanBtn.Position = UDim2.new(0, 6, 0, 348)
    scanBtn.TextSize = 11
    scanBtn.BackgroundColor3 = Color3.fromRGB(60, 90, 70)

    -- ===== Song search (Roblox's own audio search: results are audio that can play in experiences) =====
    local AssetService = game:GetService("AssetService")
    local searchResults = {}
    local searching = false

    renderResults = function()
        for _, c in ipairs(list:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        for i, item in ipairs(searchResults) do
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, -6, 0, 24)
            row.BackgroundTransparency = 1
            row.LayoutOrder = i
            row.Parent = list
            local pb = makeButton(row, item.name, function()
                playIndex(0, {id = item.id, name = item.name})
            end)
            pb.Size = UDim2.new(1, -26, 1, 0)
            pb.TextTruncate = Enum.TextTruncate.AtEnd
            pb.TextXAlignment = Enum.TextXAlignment.Left
            local ab = makeButton(row, "+", function()
                table.insert(playlist, {id = item.id, name = item.name})
                savePlaylist()
                say("Added to playlist: " .. item.name)
            end)
            ab.Size = UDim2.new(0, 22, 1, 0)
            ab.Position = UDim2.new(1, -22, 0, 0)
            ab.BackgroundColor3 = Color3.fromRGB(60, 120, 80)
        end
    end

    local function addFound(found, id, title, artist)
        id = tostring(id or ""):gsub("%D", "")
        if id == "" then return end
        local nm = tostring(title or id)
        if artist and tostring(artist) ~= "" then nm = nm .. " - " .. tostring(artist) end
        table.insert(found, {id = id, name = nm:sub(1, 60)})
    end

    local function runSearch(q)
        q = q:gsub("^%s+", ""):gsub("%s+$", "")
        if q == "" then say("Type a song name to search") return end
        if searching then return end
        searching = true
        say("Searching for \"" .. q .. "\"...")
        task.spawn(function()
            local found, searchErrors = {}, {}
            -- 1) Current Roblox engine method. SearchAudio is deprecated; Async is the supported method.
            local okEngine, engineErr = pcall(function()
                local params = Instance.new("AudioSearchParams")
                params.SearchKeyword = q
                pcall(function() params.MaxPageSize = 30 end)
                local pages = AssetService:SearchAudioAsync(params)
                for _, it in ipairs(pages:GetCurrentPage()) do
                    addFound(found, it.Id or it.AssetId or it.Id, it.Title or it.Name, it.Artist)
                end
            end)
            if not okEngine and engineErr then searchErrors[#searchErrors + 1] = "Engine: " .. tostring(engineErr):sub(1, 100) end

            -- 2) Current Creator Store v2 audio search fallback. Some executor HTTP bridges may block this endpoint.
            if #found == 0 and httpRequest then
                local okHttp, httpErr = pcall(function()
                    local url = "https://apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Audio&query="
                        .. HttpService:UrlEncode(q) .. "&sortCategory=Relevance&maxPageSize=30&searchView=Full"
                    local res = httpRequest({Url = url, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = "{}"})
                    if not res or not res.Body then error("Empty HTTP response") end
                    local d = HttpService:JSONDecode(res.Body)
                    local rows = d.data or d.items or d.results or {}
                    for _, it in ipairs(rows) do
                        local a = it.asset or it
                        addFound(found, a.id or a.assetId or a.Id, a.name or a.title or a.Title, a.artist or (it.creator and it.creator.name))
                    end
                end)
                if not okHttp and httpErr then searchErrors[#searchErrors + 1] = "Creator Store: " .. tostring(httpErr):sub(1, 100) end
            end
            searching = false
            searchResults = found
            if #found == 0 then
                local detail = (#searchErrors > 0) and (" Search error: " .. table.concat(searchErrors, " | ")) or ""
                say("No audio results found." .. detail .. " Try a shorter keyword or add an audio ID manually.")
                return
            end
            showingResults = true
            renderResults()
            say(#found .. " results. Tap one to play, + to save it.")
        end)
    end

    local searchBox = Instance.new("TextBox")
    searchBox.Size = UDim2.new(1, -146, 0, 24)
    searchBox.Position = UDim2.new(0, 6, 0, 376)
    searchBox.BackgroundColor3 = Color3.fromRGB(45, 40, 60)
    searchBox.TextColor3 = Color3.new(1, 1, 1)
    searchBox.PlaceholderText = "Search songs..."
    searchBox.PlaceholderColor3 = Color3.fromRGB(150, 140, 165)
    searchBox.Text = ""
    searchBox.Font = Enum.Font.Gotham
    searchBox.TextSize = 12
    searchBox.ClearTextOnFocus = false
    searchBox.Parent = mbody
    corner(searchBox, 6)
    searchBox.FocusLost:Connect(function(enter) if enter then runSearch(searchBox.Text) end end)

    local searchBtn = makeButton(mbody, "Search", function() runSearch(searchBox.Text) end)
    searchBtn.Size = UDim2.new(0, 66, 0, 24)
    searchBtn.Position = UDim2.new(1, -136, 0, 376)
    searchBtn.BackgroundColor3 = Color3.fromRGB(50, 110, 140)

    local listBtn = makeButton(mbody, "Playlist", function()
        showingResults = false
        refresh()
        say("Showing your playlist.")
    end)
    listBtn.Size = UDim2.new(0, 66, 0, 24)
    listBtn.Position = UDim2.new(1, -68, 0, 376)
    listBtn.BackgroundColor3 = Color3.fromRGB(90, 60, 140)

    -- control row
    local stopBtn = makeButton(mbody, "Stop", function()
        stopLocal()
        if mode == 1 or mode == 4 then broadcast("", "", true)
        elseif mode == 3 then
            local remote = findRemote()
            if remote then pcall(SERVER_STOP, remote) end
        end
        say("Stopped.")
    end)
    stopBtn.Size = UDim2.new(0, 76, 0, 26)
    stopBtn.Position = UDim2.new(0, 6, 0, 194)

    local nextBtn = makeButton(mbody, "Next", function()
        if #playlist == 0 then return end
        playIndex(current % #playlist + 1)
        refresh()
    end)
    nextBtn.Size = UDim2.new(0, 76, 0, 26)
    nextBtn.Position = UDim2.new(0, 86, 0, 194)

    local modeBtn
    modeBtn = makeButton(mbody, MODES[mode], function()
        mode = mode % #MODES + 1
        modeBtn.Text = MODES[mode]
        modeBtn.BackgroundColor3 = (mode == 1 or mode == 4) and Color3.fromRGB(70, 120, 80) or Color3.fromRGB(60, 50, 85)
    end)
    modeBtn.Size = UDim2.new(0, 76, 0, 26)
    modeBtn.Position = UDim2.new(0, 166, 0, 194)
    modeBtn.TextSize = 10
    modeBtn.BackgroundColor3 = Color3.fromRGB(70, 120, 80)

    local listenBtn
    listenBtn = makeButton(mbody, "Listen: ON", function()
        listening = not listening
        listenBtn.Text = listening and "Listen: ON" or "Listen: OFF"
        listenBtn.BackgroundColor3 = listening and Color3.fromRGB(70, 120, 80) or Color3.fromRGB(60, 50, 85)
        if not listening then stopAllSounds() end
    end)
    listenBtn.Size = UDim2.new(0, 112, 0, 24)
    listenBtn.Position = UDim2.new(0, 6, 0, 264)
    listenBtn.BackgroundColor3 = Color3.fromRGB(70, 120, 80)

    local detectBtn = makeButton(mbody, "Detect remote", function()
        local re = ReplicatedStorage:FindFirstChild("RE")
        if not re then say("No RE folder here, so this isn't Brookhaven or it hasn't loaded.") return end
        local found, all = {}, {}
        for _, v in ipairs(re:GetChildren()) do
            table.insert(all, v.Name)
            local n = v.Name:lower()
            if n:find("boom") or n:find("music") or n:find("mus1c") or n:find("song") or n:find("sound") then
                table.insert(found, v.Name)
            end
        end
        print("[Aizen Music] RE remotes:\n" .. table.concat(all, "\n"))
        say(#found > 0 and ("Possible: " .. table.concat(found, ", ")) or "No match. Full list printed in the console (F9).")
    end)
    detectBtn.Size = UDim2.new(0, 112, 0, 24)
    detectBtn.Position = UDim2.new(0, 126, 0, 264)

    -- Multi-user playback is synchronized through the existing Firebase-backed script-user chat relay.
    -- The legacy single-owner /music poller is intentionally removed so it cannot stop or replace other users' tracks.

    refresh()
    scanFolder()

    local musicOpen = makeButton(hubScroll, "Music", function() musicWin.toggle() end)
    musicOpen.Name = "Hub_Music"
end)()

local function styleHubCard(btn, slot, icon, labelText, subText, targetWin, badgeBg)
    btn.LayoutOrder = slot
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = Color3.fromRGB(32, 27, 48)
    btn.TextTransparency = 1

    local badge = Instance.new("Frame", btn)
    badge.Size = UDim2.new(0, 24, 0, 24)
    badge.Position = UDim2.new(0, 6, 0.5, -12)
    badge.BackgroundColor3 = badgeBg or Color3.fromRGB(100, 60, 165)
    badge.BorderSizePixel = 0
    corner(badge, 6)

    local iconLbl = Instance.new("TextLabel", badge)
    iconLbl.Size = UDim2.new(1, 0, 1, 0)
    iconLbl.BackgroundTransparency = 1
    iconLbl.Text = icon
    iconLbl.Font = Enum.Font.GothamBold
    iconLbl.TextSize = 13
    iconLbl.TextColor3 = Color3.new(1, 1, 1)

    local titleLbl = Instance.new("TextLabel", btn)
    titleLbl.Size = UDim2.new(1, -54, 0, 15)
    titleLbl.Position = UDim2.new(0, 36, 0, 4)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = labelText
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextSize = 11
    titleLbl.TextColor3 = Color3.fromRGB(245, 242, 255)
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left

    local subLbl = Instance.new("TextLabel", btn)
    subLbl.Size = UDim2.new(1, -54, 0, 12)
    subLbl.Position = UDim2.new(0, 36, 0, 19)
    subLbl.BackgroundTransparency = 1
    subLbl.Text = subText
    subLbl.Font = Enum.Font.Gotham
    subLbl.TextSize = 9
    subLbl.TextColor3 = Color3.fromRGB(150, 142, 178)
    subLbl.TextXAlignment = Enum.TextXAlignment.Left

    local ind = Instance.new("Frame", btn)
    ind:SetAttribute("NoTheme", true)
    ind.Size = UDim2.new(0, 6, 0, 6)
    ind.Position = UDim2.new(1, -13, 0.5, -3)
    ind.BackgroundColor3 = Color3.fromRGB(70, 62, 95)
    ind.BorderSizePixel = 0
    corner(ind, 3)

    if targetWin then
        local prevToggle = targetWin.onToggle
        targetWin.onToggle = function(isOpen)
            if prevToggle then prevToggle(isOpen) end
            TweenService:Create(ind, TweenInfo.new(0.18), {
                BackgroundColor3 = isOpen and Color3.fromRGB(80, 235, 145) or Color3.fromRGB(70, 62, 95)
            }):Play()
        end
    end

    return titleLbl
end

local emoteOpen = makeButton(hubScroll, "Emotes", function() emoteWin.toggle() end)
styleHubCard(emoteOpen, 1, "✦", "Emotes", "Catalog & saved", emoteWin)

local avatarOpen = makeButton(hubScroll, "Avatar (Beta)", function()
    avatarWin.toggle()
    if avatarWin.frame.Visible then buildList() end
end)
styleHubCard(avatarOpen, 2, "◈", "Avatar", "Copy & share (Beta)", avatarWin)

local rechatOpen = makeButton(hubScroll, "Rechat", function() rechatWin.toggle() end)
styleHubCard(rechatOpen, 3, "↺", "Rechat", "Recent & official", rechatWin)

chatOpenBtn = makeButton(hubScroll, "Chat", function()
    chatWin.toggle()
    if chatWin.frame.Visible then
        unread = 0
        chatOpenBtn.Text = "Chat"
        startChat()
    end
end)
local chatTitleLbl = styleHubCard(chatOpenBtn, 4, "💬", "Chat", "Script users", chatWin)
chatOpenBtn:GetPropertyChangedSignal("Text"):Connect(function()
    chatTitleLbl.Text = chatOpenBtn.Text
end)

-- ========== Owner panel (only appears after your owner login is verified) ==========
local ownerWin = makeWindow({
    title = "OWNER  <font size='10' color='rgb(255,200,61)'>announce</font>",
    minTitle = "OWNER",
    w = 216, h = 166, minW = 115,
    pos = UDim2.new(0, 224, 0, 100),
})
local obody = ownerWin.body

local oBox = Instance.new("TextBox")
oBox.Size = UDim2.new(1, -12, 0, 64)
oBox.Position = UDim2.new(0, 6, 0, 0)
oBox.PlaceholderText = "Announcement for all script users..."
oBox.Text = ""
oBox.Font = Enum.Font.Gotham
oBox.TextSize = 12
oBox.TextWrapped = true
oBox.ClearTextOnFocus = false
oBox.TextXAlignment = Enum.TextXAlignment.Left
oBox.TextYAlignment = Enum.TextYAlignment.Top
oBox.Parent = obody
styleInput(oBox)

local oStatus = Instance.new("TextLabel")
oStatus.Size = UDim2.new(1, -12, 0, 16)
oStatus.Position = UDim2.new(0, 6, 0, 68)
oStatus.BackgroundTransparency = 1
oStatus.TextColor3 = Color3.fromRGB(200, 200, 200)
oStatus.Font = Enum.Font.Gotham
oStatus.TextSize = 11
oStatus.TextXAlignment = Enum.TextXAlignment.Left
oStatus.Text = "Max 200 characters"
oStatus.Parent = obody

local oSend = makeButton(obody, "Send announcement", function()
    local text = oBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then oStatus.Text = "Type something first" return end
    oStatus.Text = "Sending..."
    task.spawn(function()
        local token = getOwnerToken()
        if not token then oStatus.Text = "Owner login failed" return end
        local ok, res = pcall(httpRequest, {
            Url = FIREBASE_URL .. "/announce.json?auth=" .. token,
            Method = "PUT",
            Headers = {["Content-Type"] = "application/json"},
            Body = HttpService:JSONEncode({
                text = text:sub(1, 200),
                time = {[".sv"] = "timestamp"},
            }),
        })
        if ok and res and (res.StatusCode == 200 or res.Success) then
            oStatus.Text = "Announcement sent!"
            oBox.Text = ""
        else
            oStatus.Text = "Failed (check the rules)"
        end
    end)
end)
oSend.Size = UDim2.new(1, -12, 0, 28)
oSend.Position = UDim2.new(0, 6, 0, 90)
oSend.BackgroundColor3 = Color3.fromRGB(150, 110, 30)

local commandsOpen = makeButton(hubScroll, "Commands", function() cmdWin.toggle() end)
styleHubCard(commandsOpen, 5, "⌘", "Commands", "Admin & utility", cmdWin)

local settingsOpen = makeButton(hubScroll, "Settings", function() settingsWin.toggle() end)
styleHubCard(settingsOpen, 6, "⚙", "Settings", "Theme & keybind", settingsWin)

local spammerOpen = makeButton(hubScroll, "Aizen Spammer", function()
    spamWin.toggle()
end)
styleHubCard(spammerOpen, 7, "⚡", "Spammer", "Multi-target engine", spamWin)

local musicOpenBtn = hubScroll:FindFirstChild("Hub_Music")
if musicOpenBtn then
    styleHubCard(musicOpenBtn, 8, "♫", "Music", "Synced & local", musicWin)
end

local ownerBtn = makeButton(hubScroll, "Owner", function() ownerWin.toggle() end)
styleHubCard(ownerBtn, 9, "★", "Owner", "Global announce", ownerWin, Color3.fromRGB(165, 118, 28))
ownerBtn.Visible = false

-- The Owner + ANN buttons only appear after Firebase accepts your owner login
local ownerShown = false
local function showOwnerUI()
    if ownerShown then return end
    ownerShown = true
    ownerBtn.Visible = true
    if rechatUnlockOwner then rechatUnlockOwner() end   -- adds the gold ANNOUNCEMENT banner to Rechat

    -- Owner-only "announce" button inside the chat window
    local annBtn = makeButton(cbody, "ANN", function()
        if not ownerWin.frame.Visible then ownerWin.toggle() end
    end)
    annBtn.Size = UDim2.new(0, 34, 0, 16)
    annBtn.Position = UDim2.new(1, -100, 0, 2)
    annBtn.TextSize = 10
    annBtn.BackgroundColor3 = Color3.fromRGB(150, 110, 30)
end

-- Unlock from the Commands box:  owner <email> <password>
ownerLogin = function(email, pw, report)
    if not email or not pw then report("Usage: owner <email> <password>") return end
    if FIREBASE_URL == "" then report("Firebase is not set up") return end
    local oldE, oldP = OWNER_EMAIL, OWNER_PASSWORD
    OWNER_EMAIL, OWNER_PASSWORD = email, pw
    idToken = nil
    report("Logging in...")
    task.spawn(function()
        if getOwnerToken() then
            showOwnerUI()
            report("Owner unlocked")
        else
            OWNER_EMAIL, OWNER_PASSWORD = oldE, oldP
            report("Owner login failed")
        end
    end)
end

if FIREBASE_URL ~= "" then
    task.spawn(function()
        if getOwnerToken() then showOwnerUI() end
    end)
    startChat() -- start checking for announcements + chat right away
end

initSettings()
hub.toggle()

end)()
