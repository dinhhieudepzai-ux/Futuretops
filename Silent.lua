-- ==========================================
-- CONFIGURATION & GLOBALS
-- ==========================================
local _G = {
    SilentAimEnabled = true,
    TeamCheck = true,
    WallCheck = true,
    RandomizedParts = true, 
    TargetPart = "Head",    
    FOVRadius = 150,     
    FOVVisible = true,
    
    -- ESP Settings
    ESP_Enabled = true,
    ESP_Boxes = true,
    ESP_Names = true,
    ESP_Lines = false
}

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local Camera = workspace.CurrentCamera
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")

local BodyParts = {
    "Head", "UpperTorso", "Torso", "LowerTorso",
    "LeftUpperArm", "LeftArm", "RightUpperArm", "RightArm",
    "LeftUpperLeg", "LeftLeg", "RightUpperLeg", "RightLeg"
}
local CurrentRandomPart = "Head"
local ClosestTargetPart = nil
local LastScanTime = 0

-- ==========================================
-- UTILITY FUNCTIONS (RAINBOW & LIGHTWEIGHT WALLCHECK)
-- ==========================================
local function GetRainbowColor(speed)
    local frequency = speed or 2
    local r = math.sin(frequency * tick() + 0) * 127 + 128
    local g = math.sin(frequency * tick() + 2) * 127 + 128
    local b = math.sin(frequency * tick() + 4) * 127 + 128
    return Color3.fromRGB(r, g, b)
end

local function IsVisible(TargetPart)
    if not _G.WallCheck or not TargetPart then return true end
    local Character = TargetPart.Parent
    if not Character then return false end

    local Origin = Camera.CFrame.Position
    local Direction = (TargetPart.Position - Origin).Unit * 1000
    
    local RaycastParamsBypass = RaycastParams.new()
    RaycastParamsBypass.FilterType = Enum.RaycastFilterType.Exclude
    RaycastParamsBypass.FilterDescendantsInstances = {LocalPlayer.Character, Camera}
    
    local Result = workspace.Raycast(workspace, Origin, Direction, RaycastParamsBypass)
    
    if Result and Result.Instance then
        if Result.Instance:IsDescendantOf(Character) then
            return true
        end
    end
    return false
end

local function GetActualRandomPart(Character)
    if not _G.RandomizedParts then return _G.TargetPart end
    
    local ValidParts = {}
    for _, partName in pairs(BodyParts) do
        if Character:FindFirstChild(partName) then
            table.insert(ValidParts, partName)
        end
    end
    
    if #ValidParts > 0 then
        return ValidParts[math.random(1, #ValidParts)]
    end
    return "HumanoidRootPart"
end

-- ==========================================
-- BRUHWARE STYLE UI DESIGN
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "Deluxware_Premium"
pcall(function() ScreenGui.Parent = CoreGui end)
if not ScreenGui.Parent then ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 450, 0, 350)
MainFrame.Position = UDim2.new(0.3, 0, 0.25, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local AccentLine = Instance.new("Frame")
AccentLine.Size = UDim2.new(1, 0, 0, 3)
AccentLine.BackgroundColor3 = Color3.fromRGB(255, 30, 30)
AccentLine.BorderSizePixel = 0
AccentLine.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -20, 0, 35)
Title.Position = UDim2.new(0, 15, 0, 5)
Title.BackgroundTransparency = 1
Title.Text = "deluxware | universal"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 15
Title.Font = Enum.Font.Code
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = MainFrame

local SilentAimFrame = Instance.new("Frame")
SilentAimFrame.Size = UDim2.new(0, 205, 1, -60)
SilentAimFrame.Position = UDim2.new(0, 15, 0, 45)
SilentAimFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
SilentAimFrame.BorderColor3 = Color3.fromRGB(35, 35, 35)
SilentAimFrame.Parent = MainFrame

local SA_Title = Instance.new("TextLabel")
SA_Title.Size = UDim2.new(1, 0, 0, 20)
SA_Title.Text = "  [ combat ]"
SA_Title.TextColor3 = Color3.fromRGB(255, 30, 30)
SA_Title.TextSize = 12
SA_Title.Font = Enum.Font.Code
SA_Title.TextXAlignment = Enum.TextXAlignment.Left
SA_Title.BackgroundTransparency = 1
SA_Title.Parent = SilentAimFrame

local EspFrame = Instance.new("Frame")
EspFrame.Size = UDim2.new(0, 205, 1, -60)
EspFrame.Position = UDim2.new(0, 230, 0, 45)
EspFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
EspFrame.BorderColor3 = Color3.fromRGB(35, 35, 35)
EspFrame.Parent = MainFrame

local ESP_Title = Instance.new("TextLabel")
ESP_Title.Size = UDim2.new(1, 0, 0, 20)
ESP_Title.Text = "  [ visuals ]"
ESP_Title.TextColor3 = Color3.fromRGB(255, 30, 30)
ESP_Title.TextSize = 12
ESP_Title.Font = Enum.Font.Code
ESP_Title.TextXAlignment = Enum.TextXAlignment.Left
ESP_Title.BackgroundTransparency = 1
ESP_Title.Parent = EspFrame

local function CreateBruhToggle(parent, text, default, posY, callback)
    local ToggleFrame = Instance.new("Frame")
    ToggleFrame.Size = UDim2.new(1, -10, 0, 25)
    ToggleFrame.Position = UDim2.new(0, 5, 0, posY)
    ToggleFrame.BackgroundTransparency = 1
    ToggleFrame.Parent = parent

    local CheckBox = Instance.new("TextButton")
    CheckBox.Size = UDim2.new(0, 14, 0, 14)
    CheckBox.Position = UDim2.new(0, 5, 0, 5)
    CheckBox.BorderSizePixel = 1
    CheckBox.BorderColor3 = Color3.fromRGB(45, 45, 45)
    CheckBox.Text = ""
    CheckBox.Parent = ToggleFrame

    local Label = Instance.new("TextButton")
    Label.Size = UDim2.new(1, -25, 1, 0)
    Label.Position = UDim2.new(0, 25, 0, 0)
    Label.BackgroundTransparency = 1
    Label.Text = text
    Label.TextColor3 = Color3.fromRGB(150, 150, 150)
    Label.TextSize = 13
    Label.Font = Enum.Font.SourceSans
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Parent = ToggleFrame

    local state = default
    local function updateVisual()
        if state then
            CheckBox.BackgroundColor3 = Color3.fromRGB(255, 30, 30)
            Label.TextColor3 = Color3.fromRGB(255, 255, 255)
        else
            CheckBox.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
            Label.TextColor3 = Color3.fromRGB(140, 140, 140)
        end
    end
    updateVisual()

    local function click()
        state = not state
        updateVisual()
        callback(state)
    end
    CheckBox.MouseButton1Click:Connect(click)
    Label.MouseButton1Click:Connect(click)
end

local function CreateBruhSlider(parent, text, min, max, default, posY, callback)
    local SliderFrame = Instance.new("Frame")
    SliderFrame.Size = UDim2.new(1, -14, 0, 35)
    SliderFrame.Position = UDim2.new(0, 7, 0, posY)
    SliderFrame.BackgroundTransparency = 1
    SliderFrame.Parent = parent

    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(1, 0, 0, 15)
    Label.BackgroundTransparency = 1
    Label.Text = text .. ": " .. tostring(default)
    Label.TextColor3 = Color3.fromRGB(180, 180, 180)
    Label.TextSize = 12
    Label.Font = Enum.Font.SourceSans
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Parent = SliderFrame

    local SliderBackground = Instance.new("TextButton")
    SliderBackground.Size = UDim2.new(1, 0, 0, 6)
    SliderBackground.Position = UDim2.new(0, 0, 0, 20)
    SliderBackground.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    SliderBackground.BorderSizePixel = 1
    SliderBackground.BorderColor3 = Color3.fromRGB(45, 45, 45)
    SliderBackground.Text = ""
    SliderBackground.AutoButtonColor = false
    SliderBackground.Parent = SliderFrame

    local SliderBar = Instance.new("Frame")
    SliderBar.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    SliderBar.BackgroundColor3 = Color3.fromRGB(255, 30, 30)
    SliderBar.BorderSizePixel = 0
    SliderBar.Parent = SliderBackground

    local dragging = false

    local function update(input)
        local relativeX = math.clamp((input.Position.X - SliderBackground.AbsolutePosition.X) / SliderBackground.AbsoluteSize.X, 0, 1)
        local value = math.floor(min + (relativeX * (max - min)))
        SliderBar.Size = UDim2.new(relativeX, 0, 1, 0)
        Label.Text = text .. ": " .. tostring(value)
        callback(value)
    end

    SliderBackground.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            update(input)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            update(input)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
end

CreateBruhToggle(SilentAimFrame, "Enable Silent Aim", _G.SilentAimEnabled, 25, function(v) _G.SilentAimEnabled = v end)
CreateBruhToggle(SilentAimFrame, "Team Check", _G.TeamCheck, 50, function(v) _G.TeamCheck = v end)
CreateBruhToggle(SilentAimFrame, "Wall Check (Chống tường)", _G.WallCheck, 75, function(v) _G.WallCheck = v end)
CreateBruhToggle(SilentAimFrame, "Random Parts (Bắn đại)", _G.RandomizedParts, 100, function(v) _G.RandomizedParts = v end)
CreateBruhToggle(SilentAimFrame, "Show FOV Circle", _G.FOVVisible, 125, function(v) _G.FOVVisible = v end)

CreateBruhSlider(SilentAimFrame, "FOV Radius", 0, 500, _G.FOVRadius, 155, function(v) 
    _G.FOVRadius = v 
end)

CreateBruhToggle(EspFrame, "Master ESP Switch", _G.ESP_Enabled, 25, function(v) _G.ESP_Enabled = v end)
CreateBruhToggle(EspFrame, "Draw Boxes (Khung)", _G.ESP_Boxes, 55, function(v) _G.ESP_Boxes = v end)
CreateBruhToggle(EspFrame, "Draw Names (Tên)", _G.ESP_Names, 85, function(v) _G.ESP_Names = v end)
CreateBruhToggle(EspFrame, "Draw Lines (Kẻ dây)", _G.ESP_Lines, 115, function(v) _G.ESP_Lines = v end)

local Footer = Instance.new("TextLabel")
Footer.Size = UDim2.new(1, 0, 0, 20)
Footer.Position = UDim2.new(0, 0, 1, -20)
Footer.BackgroundTransparency = 1
Footer.Text = "Press [RightShift] to Toggle Menu"
Footer.TextColor3 = Color3.fromRGB(90, 90, 90)
Footer.TextSize = 11
Footer.Font = Enum.Font.SourceSansItalic
Footer.Parent = MainFrame

UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightShift then
        MainFrame.Visible = not MainFrame.Visible
    end
end)

-- ==========================================
-- HIGH-PERFORMANCE ESP ENGINE WITH RGB
-- ==========================================
local Cache = {}

local function CreateESP(Player)
    if Cache[Player] then return end
    
    local Box = Drawing.new("Square")
    Box.Thickness = 1
    Box.Filled = false
    Box.Visible = false

    local Name = Drawing.new("Text")
    Name.Color = Color3.fromRGB(255, 255, 255)
    Name.Size = 13
    Name.Center = true
    Name.Outline = true
    Name.Font = 2
    Name.Visible = false

    local Line = Drawing.new("Line")
    Line.Thickness = 1
    Line.Visible = false

    Cache[Player] = {Box = Box, Name = Name, Line = Line}
end

local function RemoveESP(Player)
    if Cache[Player] then
        Cache[Player].Box:Remove()
        Cache[Player].Name:Remove()
        Cache[Player].Line:Remove()
        Cache[Player] = nil
    end
end

Players.PlayerAdded:Connect(CreateESP)
Players.PlayerRemoving:Connect(RemoveESP)
for _, p in pairs(Players:GetPlayers()) do if p ~= LocalPlayer then CreateESP(p) end end

RunService.RenderStepped:Connect(function()
    local CurrentRainbow = GetRainbowColor(2)

    for Player, Drawings in pairs(Cache) do
        if _G.ESP_Enabled and Player.Character and Player.Character:FindFirstChild("HumanoidRootPart") and Player.Character:FindFirstChildOfClass("Humanoid") and Player.Character:FindFirstChildOfClass("Humanoid").Health > 0 then
            
            if _G.TeamCheck and Player.Team == LocalPlayer.Team then
                Drawings.Box.Visible = false
                Drawings.Name.Visible = false
                Drawings.Line.Visible = false
                continue
            end

            local Character = Player.Character
            local RootPart = Character.HumanoidRootPart
            local Pos, OnScreen = Camera:WorldToViewportPoint(RootPart.Position)

            if OnScreen then
                local Scale = 1 / (Pos.Z * math.tan(math.rad(Camera.FieldOfView / 2))) * 1000
                local BoxWidth = 4.5 * Scale
                local BoxHeight = 6 * Scale

                if _G.ESP_Boxes then
                    Drawings.Box.Size = Vector2.new(BoxWidth, BoxHeight)
                    Drawings.Box.Position = Vector2.new(Pos.X - BoxWidth / 2, Pos.Y - BoxHeight / 2)
                    Drawings.Box.Color = CurrentRainbow 
                    Drawings.Box.Visible = true
                else
                    Drawings.Box.Visible = false
                end

                if _G.ESP_Names then
                    Drawings.Name.Text = Player.Name .. " [" .. math.floor(Pos.Z) .. "m]"
                    Drawings.Name.Position = Vector2.new(Pos.X, (Pos.Y - BoxHeight / 2) - 15)
                    Drawings.Name.Visible = true
                else
                    Drawings.Name.Visible = false
                end

                if _G.ESP_Lines then
                    Drawings.Line.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
                    Drawings.Line.To = Vector2.new(Pos.X, Pos.Y + BoxHeight / 2)
                    Drawings.Line.Color = CurrentRainbow 
                    Drawings.Line.Visible = true
                else
                    Drawings.Line.Visible = false
                end
            else
                Drawings.Box.Visible = false
                Drawings.Name.Visible = false
                Drawings.Line.Visible = false
            end
        else
            Drawings.Box.Visible = false
            Drawings.Name.Visible = false
            Drawings.Line.Visible = false
        end
    end
end)

-- ==========================================
-- SILENT AIM THREAD (FIX TREO MÁY)
-- ==========================================
local FOVCircle = Drawing.new("Circle")
FOVCircle.Thickness = 1
FOVCircle.NumSides = 60
FOVCircle.Filled = false
FOVCircle.Visible = false 

local function UpdateClosestPlayer()
    if not _G.SilentAimEnabled then 
        ClosestTargetPart = nil 
        return 
    end
    
    -- Giới hạn tần suất quét xuống 40ms/lần để bảo vệ CPU hoàn toàn
    if tick() - LastScanTime < 0.04 then return end
    LastScanTime = tick()

    local ClosestPart = nil
    local ShortestDistance = math.huge
    local MousePosition = UserInputService:GetMouseLocation()

    for _, v in pairs(Players:GetPlayers()) do
        if v ~= LocalPlayer and v.Character and v.Character:FindFirstChild("HumanoidRootPart") and v.Character:FindFirstChildOfClass("Humanoid") then
            if v.Character:FindFirstChildOfClass("Humanoid").Health > 0 then
                if _G.TeamCheck and v.Team == LocalPlayer.Team then continue end
                
                local Position, OnScreen = Camera:WorldToViewportPoint(v.Character.HumanoidRootPart.Position)

                if OnScreen then
                    local TargetScreenPos = Vector2.new(Position.X, Position.Y)
                    local Distance = (TargetScreenPos - MousePosition).Magnitude

                    if Distance < ShortestDistance and Distance <= _G.FOVRadius then
                        local TestPartName = _G.RandomizedParts and CurrentRandomPart or _G.TargetPart
                        local TargetPartInstance = v.Character:FindFirstChild(TestPartName) or v.Character.HumanoidRootPart
                        
                        ClosestPart = TargetPartInstance
                        ShortestDistance = Distance
                    end
                end
            end
        end
    end
    
    -- Chạy Wall Check đơn lẻ bên ngoài vòng lặp
    if ClosestPart and _G.WallCheck then
        if not IsVisible(ClosestPart) then
            ClosestPart = nil
        end
    end

    ClosestTargetPart = ClosestPart
end

RunService.RenderStepped:Connect(function()
    UpdateClosestPlayer()

    if _G.FOVVisible and _G.SilentAimEnabled then
        FOVCircle.Position = UserInputService:GetMouseLocation()
        FOVCircle.Radius = _G.FOVRadius
        FOVCircle.Color = GetRainbowColor(2) 
        FOVCircle.Visible = true
    else
        FOVCircle.Visible = false
    end
    
    if ClosestTargetPart and ClosestTargetPart.Parent then
        CurrentRandomPart = GetActualRandomPart(ClosestTargetPart.Parent)
    end
end)

-- ==========================================
-- SIÊU TỐI ƯU HOÀN TOÀN KHÔNG DUYỆT MẢNG (ANTI-LAG)
-- ==========================================
local mt = getrawmetatable(game)
local oldIndex = mt.__index
local oldNamecall = mt.__namecall
setreadonly(mt, false)

mt.__index = newcclosure(function(self, index)
    if _G.SilentAimEnabled and ClosestTargetPart and checkcaller() == false then
        if self == Mouse then
            if index == "Hit" then 
                return ClosestTargetPart.CFrame 
            elseif index == "Target" then
                return ClosestTargetPart
            end
        end
    end
    return oldIndex(self, index)
end)

mt.__namecall = newcclosure(function(self, ...)
    local method = getnamecallmethod()

    if _G.SilentAimEnabled and ClosestTargetPart and checkcaller() == false then
        -- Ép luồng Raycast vật lý đổi hướng tức thời mà không xử lý chuỗi phức tạp
        if self == workspace and method == "Raycast" then
            local args = {...}
            if args[1] and args[2] then
                args[2] = (ClosestTargetPart.Position - args[1]).Unit * 1000
                return oldNamecall(self, unpack(args))
            end
        end

        -- THAY THẾ TOÀN BỘ: Ép đổi hướng trực tiếp gói tin Remote bắn súng
        if method == "FireServer" or method == "InvokeServer" then
            local args = {...}
            
            -- Quy tắc thay thế trực tiếp theo vị trí tham số cố định của engine súng Futuretops
            -- Giúp bỏ hẳn việc chạy vòng lặp for/pairs gây đứng máy
            if typeof(args[1]) == "Vector3" then
                args[1] = ClosestTargetPart.Position
            end
            if typeof(args[2]) == "Vector3" then
                args[2] = (ClosestTargetPart.Position - Camera.CFrame.Position).Unit * 1000
            end
            if typeof(args[1]) == "CFrame" then
                args[1] = ClosestTargetPart.CFrame
            end
            
            return oldNamecall(self, unpack(args))
        end
    end
    return oldNamecall(self, ...)
end)

setreadonly(mt, true)
