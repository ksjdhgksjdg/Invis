-- Основной скрипт телепортации с R6 клоном и анимациями
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

-- Переменные для режима телепортации
local teleportMode = false
local originalCharacter = nil
local cloneCharacter = nil
local savedCFrame = nil
local teleportPosition = Vector3.new(120000, 500, 0)
local antiVoidConnection = nil
local floatConnection = nil
local controlConnection = nil
local originalHumanoidState = nil
local safeCFrame = nil
local isJumping = false
local jumpVelocity = Vector3.new(0, 0, 0)

-- Анимации для клона
local cloneAnimations = {}
local animationController = nil

-- Функция защиты от падения в войд
local function setupAntiVoid()
    if antiVoidConnection then
        antiVoidConnection:Disconnect()
    end
    
    antiVoidConnection = game:GetService("RunService").Heartbeat:Connect(function()
        if not teleportMode or not originalCharacter then return end
        
        local rootPart = originalCharacter:FindFirstChild("HumanoidRootPart")
        if not rootPart then return end
        
        if rootPart.Position.Y < -100 then
            rootPart.CFrame = CFrame.new(teleportPosition.X, 500, teleportPosition.Z)
        end
    end)
end

-- Функция для застывания игрока в воздухе
local function setupFloatInAir()
    if floatConnection then
        floatConnection:Disconnect()
    end
    
    floatConnection = game:GetService("RunService").Heartbeat:Connect(function()
        if not teleportMode or not originalCharacter then return end
        
        local rootPart = originalCharacter:FindFirstChild("HumanoidRootPart")
        local humanoid = originalCharacter:FindFirstChildOfClass("Humanoid")
        
        if rootPart and humanoid then
            if not safeCFrame then
                safeCFrame = CFrame.new(teleportPosition)
            end
            
            -- Фиксируем позицию игрока
            rootPart.CFrame = safeCFrame
            rootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            rootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
            rootPart.CanCollide = false
            
            -- Предотвращаем смерть
            humanoid.Health = 100
            humanoid.MaxHealth = 100
            
            -- Отключаем урон от падения
            humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
            
            -- Сохраняем состояние
            if not originalHumanoidState then
                originalHumanoidState = {
                    AutoRotate = humanoid.AutoRotate,
                    PlatformStand = humanoid.PlatformStand,
                    JumpPower = humanoid.JumpPower
                }
            end
            
            humanoid.AutoRotate = false
            humanoid.PlatformStand = true
        end
    end)
end

-- Функция создания стандартного R6 клона
local function createR6Clone()
    local clone = Instance.new("Model")
    clone.Name = "Clone_" .. LocalPlayer.Name
    
    -- Создаем части R6 аватара
    local parts = {
        {
            Name = "Head",
            Size = Vector3.new(2, 1, 1),
            Position = Vector3.new(0, 1.5, 0),
            Color = Color3.fromRGB(150, 150, 150)
        },
        {
            Name = "Torso",
            Size = Vector3.new(2, 2, 1),
            Position = Vector3.new(0, 0, 0),
            Color = Color3.fromRGB(120, 120, 120)
        },
        {
            Name = "Left Arm",
            Size = Vector3.new(1, 2, 1),
            Position = Vector3.new(-1.5, 0, 0),
            Color = Color3.fromRGB(140, 140, 140)
        },
        {
            Name = "Right Arm",
            Size = Vector3.new(1, 2, 1),
            Position = Vector3.new(1.5, 0, 0),
            Color = Color3.fromRGB(140, 140, 140)
        },
        {
            Name = "Left Leg",
            Size = Vector3.new(1, 2, 1),
            Position = Vector3.new(-0.5, -2, 0),
            Color = Color3.fromRGB(130, 130, 130)
        },
        {
            Name = "Right Leg",
            Size = Vector3.new(1, 2, 1),
            Position = Vector3.new(0.5, -2, 0),
            Color = Color3.fromRGB(130, 130, 130)
        },
        {
            Name = "HumanoidRootPart",
            Size = Vector3.new(2, 2, 1),
            Position = Vector3.new(0, 0, 0),
            Color = Color3.fromRGB(100, 100, 100)
        }
    }
    
    -- Создаем все части
    for _, partData in ipairs(parts) do
        local part = Instance.new("Part")
        part.Name = partData.Name
        part.Size = partData.Size
        part.Position = partData.Position
        part.Color = partData.Color
        part.Material = Enum.Material.SmoothPlastic
        part.Transparency = 0.7 -- 30% видимость
        part.Reflectance = 0.1
        part.Anchored = false
        part.CanCollide = true
        part.TopSurface = Enum.SurfaceType.Smooth
        part.BottomSurface = Enum.SurfaceType.Smooth
        part.Parent = clone
        
        -- Специальные настройки для головы
        if partData.Name == "Head" then
            local face = Instance.new("Decal")
            face.Name = "face"
            face.Face = Enum.NormalId.Front
            face.Texture = "rbxasset://textures/face.png"
            face.Parent = part
        end
        
        -- HumanoidRootPart должен быть основным
        if partData.Name == "HumanoidRootPart" then
            part.Transparency = 1 -- Невидимый
        end
    end
    
    -- Создаем Humanoid
    local humanoid = Instance.new("Humanoid")
    humanoid.WalkSpeed = 16
    humanoid.JumpPower = 50
    humanoid.MaxHealth = 100
    humanoid.Health = 100
    humanoid.Parent = clone
    
    -- Настраиваем Joints для R6
    local torso = clone:FindFirstChild("Torso")
    local head = clone:FindFirstChild("Head")
    local leftArm = clone:FindFirstChild("Left Arm")
    local rightArm = clone:FindFirstChild("Right Arm")
    local leftLeg = clone:FindFirstChild("Left Leg")
    local rightLeg = clone:FindFirstChild("Right Leg")
    local humanoidRootPart = clone:FindFirstChild("HumanoidRootPart")
    
    if torso then
        -- Neck Joint
        local neck = Instance.new("Motor6D")
        neck.Name = "Neck"
        neck.Part0 = torso
        neck.Part1 = head
        neck.C0 = CFrame.new(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
        neck.C1 = CFrame.new(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
        neck.Parent = torso
        
        -- Left Shoulder
        local leftShoulder = Instance.new("Motor6D")
        leftShoulder.Name = "Left Shoulder"
        leftShoulder.Part0 = torso
        leftShoulder.Part1 = leftArm
        leftShoulder.C0 = CFrame.new(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
        leftShoulder.C1 = CFrame.new(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
        leftShoulder.Parent = torso
        
        -- Right Shoulder
        local rightShoulder = Instance.new("Motor6D")
        rightShoulder.Name = "Right Shoulder"
        rightShoulder.Part0 = torso
        rightShoulder.Part1 = rightArm
        rightShoulder.C0 = CFrame.new(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)
        rightShoulder.C1 = CFrame.new(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)
        rightShoulder.Parent = torso
        
        -- Left Hip
        local leftHip = Instance.new("Motor6D")
        leftHip.Name = "Left Hip"
        leftHip.Part0 = torso
        leftHip.Part1 = leftLeg
        leftHip.C0 = CFrame.new(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
        leftHip.C1 = CFrame.new(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
        leftHip.Parent = torso
        
        -- Right Hip
        local rightHip = Instance.new("Motor6D")
        rightHip.Name = "Right Hip"
        rightHip.Part0 = torso
        rightHip.Part1 = rightLeg
        rightHip.C0 = CFrame.new(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)
        rightHip.C1 = CFrame.new(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)
        rightHip.Parent = torso
        
        -- Root Joint
        local rootJoint = Instance.new("Motor6D")
        rootJoint.Name = "RootJoint"
        rootJoint.Part0 = humanoidRootPart
        rootJoint.Part1 = torso
        rootJoint.C0 = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
        rootJoint.C1 = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
        rootJoint.Parent = humanoidRootPart
    end
    
    -- Устанавливаем HumanoidRootPart как PrimaryPart
    if humanoidRootPart then
        clone.PrimaryPart = humanoidRootPart
    end
    
    return clone
end

-- Функция загрузки анимаций для клона
local function loadCloneAnimations(cloneHumanoid)
    if not cloneHumanoid then return end
    
    -- Создаем AnimationController
    animationController = Instance.new("AnimationController")
    animationController.Parent = cloneHumanoid.Parent
    
    -- ID стандартных анимаций Roblox
    local animationIds = {
        idle = "http://www.roblox.com/asset/?id=507766666", -- Idle
        walk = "http://www.roblox.com/asset/?id=507767714", -- Walk
        run = "http://www.roblox.com/asset/?id=507767714",  -- Run (такая же как walk)
        jump = "http://www.roblox.com/asset/?id=507765000", -- Jump
        fall = "http://www.roblox.com/asset/?id=507767968", -- Fall
        climb = "http://www.roblox.com/asset/?id=507765644" -- Climb
    }
    
    -- Создаем треки анимаций
    for animName, animId in pairs(animationIds) do
        local animation = Instance.new("Animation")
        animation.AnimationId = animId
        
        local animTrack = cloneHumanoid:LoadAnimation(animation)
        cloneAnimations[animName] = animTrack
        
        -- Настройка анимаций
        if animName == "walk" or animName == "run" then
            animTrack.Looped = true
            animTrack.Priority = Enum.AnimationPriority.Core
        elseif animName == "idle" then
            animTrack.Looped = true
            animTrack.Priority = Enum.AnimationPriority.Idle
        else
            animTrack.Looped = false
            animTrack.Priority = Enum.AnimationPriority.Action
        end
    end
end

-- Функция воспроизведения анимации клона
local function playCloneAnimation(animationName, fadeTime)
    if not cloneAnimations[animationName] then return end
    
    local animTrack = cloneAnimations[animationName]
    
    if not animTrack.IsPlaying then
        animTrack:Play(fadeTime or 0.1)
    end
end

-- Функция остановки анимации клона
local function stopCloneAnimation(animationName, fadeTime)
    if not cloneAnimations[animationName] then return end
    
    local animTrack = cloneAnimations[animationName]
    
    if animTrack.IsPlaying then
        animTrack:Stop(fadeTime or 0.1)
    end
end

-- Функция обновления анимаций клона на основе состояния
local function updateCloneAnimations(isMoving, isOnGround, moveSpeed, isJumping)
    if not cloneCharacter then return end
    
    local cloneHumanoid = cloneCharacter:FindFirstChildOfClass("Humanoid")
    if not cloneHumanoid then return end
    
    -- Останавливаем все анимации сначала
    for _, animTrack in pairs(cloneAnimations) do
        if animTrack.IsPlaying then
            animTrack:Stop(0.1)
        end
    end
    
    -- Воспроизводим соответствующую анимацию
    if isJumping then
        playCloneAnimation("jump", 0.1)
    elseif not isOnGround then
        playCloneAnimation("fall", 0.1)
    elseif isMoving then
        if moveSpeed > 10 then
            playCloneAnimation("run", 0.1)
        else
            playCloneAnimation("walk", 0.1)
        end
    else
        playCloneAnimation("idle", 0.1)
    end
end

-- Функция создания двойника на текущем месте
local function createCloneAtCurrentPosition(cframe)
    local character = LocalPlayer.Character
    if not character then return nil end
    
    originalCharacter = character
    
    -- Создаем стандартного R6 клона
    cloneCharacter = createR6Clone()
    
    if not cloneCharacter then return nil end
    
    -- Помещаем клона в workspace
    cloneCharacter.Parent = workspace
    
    -- Позиционируем клона с сохранением CFrame
    local cloneRoot = cloneCharacter:FindFirstChild("HumanoidRootPart")
    if cloneRoot and cframe then
        cloneRoot.CFrame = cframe
        savedCFrame = cframe
    end
    
    -- Загружаем анимации
    local cloneHumanoid = cloneCharacter:FindFirstChildOfClass("Humanoid")
    if cloneHumanoid then
        loadCloneAnimations(cloneHumanoid)
        playCloneAnimation("idle", 0.5)
    end
    
    return cloneCharacter
end

-- Функция телепортации игрока с защитой
local function teleportPlayerSafely()
    local character = LocalPlayer.Character
    if not character then return nil end
    
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not rootPart or not humanoid then return nil end
    
    local currentCFrame = rootPart.CFrame
    
    -- Сохраняем состояние
    originalHumanoidState = {
        AutoRotate = humanoid.AutoRotate,
        PlatformStand = humanoid.PlatformStand,
        JumpPower = humanoid.JumpPower
    }
    
    -- Телепортируем на безопасную высоту
    local safeYPosition = 500
    safeCFrame = CFrame.new(teleportPosition.X, safeYPosition, teleportPosition.Z)
    rootPart.CFrame = safeCFrame
    
    -- Включаем защиту
    setupAntiVoid()
    setupFloatInAir()
    
    return currentCFrame
end

-- Функция восстановления нормального состояния
local function restorePlayerState()
    if not originalCharacter then return end
    
    local humanoid = originalCharacter:FindFirstChildOfClass("Humanoid")
    local rootPart = originalCharacter:FindFirstChild("HumanoidRootPart")
    
    if humanoid and originalHumanoidState then
        humanoid.AutoRotate = originalHumanoidState.AutoRotate
        humanoid.PlatformStand = originalHumanoidState.PlatformStand
        
        humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
        humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
        humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
    end
    
    if rootPart then
        rootPart.CanCollide = true
    end
    
    if antiVoidConnection then
        antiVoidConnection:Disconnect()
        antiVoidConnection = nil
    end
    
    if floatConnection then
        floatConnection:Disconnect()
        floatConnection = nil
    end
    
    if controlConnection then
        controlConnection:Disconnect()
        controlConnection = nil
    end
    
    -- Очищаем анимации
    for _, animTrack in pairs(cloneAnimations) do
        if animTrack then
            animTrack:Stop()
        end
    end
    cloneAnimations = {}
    
    if animationController then
        animationController:Destroy()
        animationController = nil
    end
    
    safeCFrame = nil
    originalHumanoidState = nil
    isJumping = false
    jumpVelocity = Vector3.new(0, 0, 0)
end

-- Функция переключения контроля камеры
local function switchCameraToClone()
    local Camera = workspace.CurrentCamera
    
    if teleportMode and cloneCharacter then
        local cloneHumanoid = cloneCharacter:FindFirstChildOfClass("Humanoid")
        if cloneHumanoid then
            Camera.CameraSubject = cloneHumanoid
        else
            Camera.CameraSubject = cloneCharacter
        end
        
    elseif originalCharacter then
        local originalHumanoid = originalCharacter:FindFirstChildOfClass("Humanoid")
        if originalHumanoid then
            Camera.CameraSubject = originalHumanoid
        else
            Camera.CameraSubject = originalCharacter
        end
    end
end

-- Функция для проверки земли под двойником
local function isCloneOnGround(cloneRoot)
    if not cloneRoot then return false end
    
    local rayOrigin = cloneRoot.Position
    local rayDirection = Vector3.new(0, -5, 0)
    local raycastParams = RaycastParams.new()
    raycastParams.FilterDescendantsInstances = {cloneCharacter, workspace.Terrain}
    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
    
    local raycastResult = workspace:Raycast(rayOrigin, rayDirection, raycastParams)
    
    return raycastResult ~= nil
end

-- Функция для управления двойником с анимациями
local function setupCloneControl()
    local runService = game:GetService("RunService")
    local Camera = workspace.CurrentCamera
    
    local cloneRoot = cloneCharacter and cloneCharacter:FindFirstChild("HumanoidRootPart")
    local cloneHumanoid = cloneCharacter and cloneCharacter:FindFirstChildOfClass("Humanoid")
    if not cloneRoot or not cloneHumanoid then return end
    
    -- Настройки движения
    local moveSpeed = 16
    local jumpPower = 50
    local gravity = Vector3.new(0, -196.2, 0)
    
    -- Переменные для движения
    local currentVelocity = Vector3.new(0, 0, 0)
    local verticalVelocity = 0
    local isOnGround = false
    local lastMoveDirection = Vector3.new(0, 0, 0)
    
    -- Обработчик прыжка
    UserInputService.InputBegan:Connect(function(input, processed)
        if processed or not teleportMode or not cloneCharacter then return end
        
        if input.KeyCode == Enum.KeyCode.Space then
            if isOnGround then
                verticalVelocity = jumpPower
                isJumping = true
                playCloneAnimation("jump", 0.1)
            end
        end
    end)
    
    controlConnection = runService.Heartbeat:Connect(function(delta)
        if not teleportMode or not cloneCharacter or not cloneCharacter.Parent then
            return
        end
        
        -- Проверяем, на земле ли двойник
        isOnGround = isCloneOnGround(cloneRoot)
        
        -- Получаем направление камеры
        local cameraCFrame = Camera.CFrame
        local cameraLookVector = cameraCFrame.LookVector
        local cameraRightVector = cameraCFrame.RightVector
        
        -- Убираем вертикальную составляющую
        cameraLookVector = Vector3.new(cameraLookVector.X, 0, cameraLookVector.Z).Unit
        cameraRightVector = Vector3.new(cameraRightVector.X, 0, cameraRightVector.Z).Unit
        
        -- Собираем вектор движения
        local moveDirection = Vector3.new(0, 0, 0)
        local isMoving = false
        
        -- Управление WASD
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then
            moveDirection = moveDirection + cameraLookVector
            isMoving = true
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then
            moveDirection = moveDirection - cameraLookVector
            isMoving = true
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then
            moveDirection = moveDirection - cameraRightVector
            isMoving = true
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then
            moveDirection = moveDirection + cameraRightVector
            isMoving = true
        end
        
        -- Нормализуем вектор направления
        if moveDirection.Magnitude > 0 then
            moveDirection = moveDirection.Unit
            lastMoveDirection = moveDirection
        end
        
        -- Горизонтальное движение
        local targetHorizontalVelocity = moveDirection * moveSpeed
        local horizontalVelocityDiff = targetHorizontalVelocity - Vector3.new(currentVelocity.X, 0, currentVelocity.Z)
        
        if isMoving then
            local newHorizontal = Vector3.new(currentVelocity.X, 0, currentVelocity.Z) + 
                                 (horizontalVelocityDiff * 50 * delta)
            currentVelocity = Vector3.new(newHorizontal.X, currentVelocity.Y, newHorizontal.Z)
        else
            local horizontalDecay = Vector3.new(currentVelocity.X, 0, currentVelocity.Z) * 
                                   (1 - 30 * delta)
            currentVelocity = Vector3.new(horizontalDecay.X, currentVelocity.Y, horizontalDecay.Z)
        end
        
        -- Вертикальное движение (гравитация и прыжок)
        if not isOnGround then
            verticalVelocity = verticalVelocity + (gravity.Y * delta)
            if isJumping and verticalVelocity < 0 then
                isJumping = false
            end
        else
            if verticalVelocity < 0 then
                verticalVelocity = 0
                isJumping = false
            end
        end
        
        -- Применяем вертикальную скорость
        currentVelocity = Vector3.new(currentVelocity.X, verticalVelocity, currentVelocity.Z)
        
        -- Ограничиваем скорость
        local horizontalSpeed = Vector3.new(currentVelocity.X, 0, currentVelocity.Z).Magnitude
        if horizontalSpeed > moveSpeed then
            local normalized = Vector3.new(currentVelocity.X, 0, currentVelocity.Z).Unit * moveSpeed
            currentVelocity = Vector3.new(normalized.X, currentVelocity.Y, normalized.Z)
        end
        
        -- Обновляем анимации
        updateCloneAnimations(isMoving, isOnGround, horizontalSpeed, isJumping)
        
        -- Применяем движение
        if currentVelocity.Magnitude > 0 then
            local currentOrientation = cloneRoot.CFrame - cloneRoot.Position
            local newPosition = cloneRoot.Position + (currentVelocity * delta)
            
            cloneRoot.CFrame = CFrame.new(newPosition) * currentOrientation
            
            -- Поворачиваем в направлении движения
            if moveDirection.Magnitude > 0.1 then
                local lookAt = cloneRoot.Position + Vector3.new(moveDirection.X, 0, moveDirection.Z)
                cloneRoot.CFrame = CFrame.new(cloneRoot.Position, lookAt)
            end
            
            savedCFrame = cloneRoot.CFrame
        else
            savedCFrame = cloneRoot.CFrame
        end
    end)
end

-- Функция очистки
local function cleanup()
    if cloneCharacter then
        cloneCharacter:Destroy()
        cloneCharacter = nil
    end
    
    restorePlayerState()
    savedCFrame = nil
end

-- Функция переключения режима телепортации
local function toggleTeleportMode()
    if teleportMode then
        -- ВЫКЛЮЧЕНИЕ режима
        teleportMode = false
        
        -- Возвращаем игрока на позицию и позу двойника
        if originalCharacter and savedCFrame then
            local rootPart = originalCharacter:FindFirstChild("HumanoidRootPart")
            if rootPart then
                rootPart.CFrame = savedCFrame
            end
        end
        
        cleanup()
        switchCameraToClone()
        
        return false
        
    else
        -- ВКЛЮЧЕНИЕ режима
        teleportMode = true
        
        local oldCFrame = teleportPlayerSafely()
        
        if oldCFrame then
            cloneCharacter = createCloneAtCurrentPosition(oldCFrame)
            
            if cloneCharacter then
                switchCameraToClone()
                setupCloneControl()
                return true
            else
                teleportMode = false
                restorePlayerState()
                return false
            end
        else
            teleportMode = false
            return false
        end
    end
end

-- Создаем кнопку с интерфейсом
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TeleportButtonGUI"
screenGui.Parent = game.CoreGui

-- Фрейм для контура
local outlineFrame = Instance.new("Frame")
outlineFrame.Size = UDim2.new(0, 184, 0, 64)
outlineFrame.Position = UDim2.new(0, 18, 0, 18)
outlineFrame.BackgroundTransparency = 1
outlineFrame.BorderSizePixel = 0
outlineFrame.Parent = screenGui

-- Контур фрейма
local outlineStroke = Instance.new("UIStroke")
outlineStroke.Thickness = 3
outlineStroke.Parent = outlineFrame

-- Кнопка
local button = Instance.new("TextButton")
button.Size = UDim2.new(1, -4, 1, -4)
button.Position = UDim2.new(0, 2, 0, 2)
button.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
button.Text = ""
button.Font = Enum.Font.GothamBold
button.TextSize = 16
button.TextColor3 = Color3.fromRGB(255, 255, 255)
button.BorderSizePixel = 0
button.AutoButtonColor = false
button.Parent = outlineFrame

-- TextLabel для текста с переливающимся контуром
local textLabel = Instance.new("TextLabel")
textLabel.Size = UDim2.new(1, 0, 1, 0)
textLabel.Position = UDim2.new(0, 0, 0, 0)
textLabel.BackgroundTransparency = 1
textLabel.Text = "Govno Invis"
textLabel.Font = Enum.Font.GothamBold
textLabel.TextSize = 16
textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
textLabel.Parent = button

-- Контур текста
local textStroke = Instance.new("UIStroke")
textStroke.Thickness = 2
textStroke.Parent = textLabel

-- Анимация контура текста
task.spawn(function()
    while textLabel.Parent do
        for hue = 180, 540, 1 do
            textStroke.Color = Color3.fromHSV((hue % 360)/360, 1, 1)
            task.wait(0.02)
        end
    end
end)

-- Анимация основного контура кнопки
task.spawn(function()
    while outlineFrame.Parent do
        for hue = 0, 360, 1 do
            outlineStroke.Color = Color3.fromHSV(hue/360, 1, 1)
            task.wait(0.03)
        end
    end
end)

-- Закругления
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = button

local outlineCorner = Instance.new("UICorner")
outlineCorner.CornerRadius = UDim.new(0, 12)
outlineCorner.Parent = outlineFrame

-- Функция для перемещения
local dragging = false
local dragStart, startPos

local function startDrag(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = outlineFrame.Position
        button.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    end
end

local function endDrag(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
        button.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    end
end

-- Вешаем обработчики на кнопку и фрейм
button.InputBegan:Connect(startDrag)
button.InputEnded:Connect(endDrag)
outlineFrame.InputBegan:Connect(startDrag)
outlineFrame.InputEnded:Connect(endDrag)

-- Перемещение
game:GetService("UserInputService").InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        outlineFrame.Position = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta.X,
            startPos.Y.Scale,
            startPos.Y.Offset + delta.Y
        )
    end
end)

-- Клик - ВЫЗОВ ФУНКЦИИ ТЕЛЕПОРТАЦИИ
button.MouseButton1Click:Connect(function()
    -- Переключаем режим телепортации
    local isNowEnabled = toggleTeleportMode()
    
    -- Меняем текст кнопки в зависимости от состояния
    if isNowEnabled then
        textLabel.Text = "Govno Invis"
        textLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
        button.BackgroundColor3 = Color3.fromRGB(60, 80, 40)
    else
        textLabel.Text = "Govno Invis"
        textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        button.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    end
end)

-- Эффекты наведения
button.MouseEnter:Connect(function()
    if not dragging then
        button.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    end
end)

button.MouseLeave:Connect(function()
    if not dragging then
        button.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    end
end)

-- Обработка событий персонажа
LocalPlayer.CharacterAdded:Connect(function(character)
    originalCharacter = character
    
    if teleportMode then
        task.wait(1)
        if teleportMode then
            teleportPlayerSafely()
            switchCameraToClone()
        end
    end
end)

LocalPlayer.CharacterRemoving:Connect(function()
    if teleportMode then
        teleportMode = false
        cleanup()
    end
end)

-- Инициализация
if LocalPlayer.Character then
    originalCharacter = LocalPlayer.Character
end

print("[Teleport System] Система телепортации с R6 клоном и анимациями загружена!")
print("[Teleport System] Нажмите на кнопку 'TELEPORT MODE' для активации")