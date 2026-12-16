local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local input = game:GetService("UserInputService")
local gui = game:GetService("GuiService")

local screen = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("ShiftLock")
require(game.ReplicatedStorage.Shared:WaitForChild("AmberStyles")).link(screen)
local dot = screen:WaitForChild("Dot")
local outline = dot.UIStroke

local lock = {}
local humanoid
local enabled, active, focused = false, false, true
local options = require(script.Parent:WaitForChild("PlayerOptions"))
local previousRotate, previousIcon, previousOffset
local offset = Vector3.zero
local opacity = 0

local function release()
    if active then
        humanoid.AutoRotate = previousRotate
        input.MouseBehavior = Enum.MouseBehavior.Default
        input.MouseIconEnabled = previousIcon
        active = false
    end
end

function lock.bind(nextHumanoid)
    release()
    if humanoid and previousOffset then
        humanoid.CameraOffset = previousOffset
    end
    humanoid = nextHumanoid
    enabled, opacity = false, 0
    previousOffset, offset = nil, Vector3.zero
    dot.BackgroundTransparency, outline.Transparency = 1, 1
end

local suspended = false
function lock.suspend(value)
    suspended = value
    if value then release() end
end

local function available()
    local camera = workspace.CurrentCamera
    return not suspended and humanoid and humanoid.Health > 0 and not humanoid.Sit and humanoid.RootPart
        and focused and not gui.MenuIsOpen and not input:GetFocusedTextBox()
        and camera and camera.CameraSubject == humanoid and camera.CameraType ~= Enum.CameraType.Scriptable
end

input.WindowFocusReleased:Connect(function()
    focused = false
    release()
end)
input.WindowFocused:Connect(function()
    focused = true
end)
input.TextBoxFocused:Connect(release)
gui.MenuOpened:Connect(release)
input.InputBegan:Connect(function(key, processed)
    if processed or not available() then
        return
    end
    if key.KeyCode == Enum.KeyCode.LeftShift or key.KeyCode == Enum.KeyCode.RightShift then
        enabled = not enabled
    elseif enabled and key.KeyCode == Enum.KeyCode.LeftAlt then
        options.cycle("Shoulder")
    end
end)

-- Give the stock camera its offset before it calculates zoom and occlusion.
RunService:BindToRenderStep("ShiftLockOffset", Enum.RenderPriority.Camera.Value - 1, function(dt)
    if enabled and available() then
        if not active then
            previousRotate = humanoid.AutoRotate
            previousIcon = input.MouseIconEnabled
            previousOffset = previousOffset or humanoid.CameraOffset
            humanoid.AutoRotate = false
            active = true
        end
    else
        release()
    end
    if not previousOffset then
        return
    end
    local shoulder = options.Shoulder == "Right" and 1 or -1
    local target = active and Vector3.new(1.75 * shoulder, 0.35, 0) or Vector3.zero
    local alpha = 1 - math.exp(-20 * dt)
    offset = offset:Lerp(target, alpha)
    opacity += ((active and 1 or 0) - opacity) * alpha
    if not active and offset.Magnitude < 0.001 then
        offset, opacity = Vector3.zero, 0
    end
    humanoid.CameraOffset = previousOffset + offset
    dot.Visible = options.Reticle
    dot.BackgroundTransparency = 1 - opacity
    outline.Transparency = 1 - 0.8 * opacity
    if not active and opacity == 0 then
        previousOffset = nil
    end
end)

-- Called after Roblox's camera update. Only yaw follows the camera.
function lock.update(dt, root, rotationTime)
    if not active or not root then
        return
    end
    input.MouseBehavior = Enum.MouseBehavior.LockCenter
    input.MouseIconEnabled = false
    local look = workspace.CurrentCamera.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.001 then
        return
    end
    local forward = flat.Unit
    if not humanoid.PlatformStand and humanoid:GetState() ~= Enum.HumanoidStateType.Climbing then
        local facing = CFrame.lookAt(root.Position, root.Position + forward)
        if rotationTime > 0 then
            root.CFrame = root.CFrame:Lerp(facing, 1 - math.exp(-dt / rotationTime))
        else
            root.CFrame = facing
        end
    end
end

function lock.isActive()
    return active
end

return lock
