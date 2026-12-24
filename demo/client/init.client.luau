--!strict
-- Sends input to the server and shows its verdicts. Nothing here decides a hit.
local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Demo = ReplicatedStorage:WaitForChild("Demo")
local combatRequest = Demo:WaitForChild("CombatRequest") :: RemoteEvent
local combatFeedback = Demo:WaitForChild("CombatFeedback") :: RemoteEvent
local hitLabel = Demo:WaitForChild("HitLabel") :: BillboardGui
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local LABEL_LIFETIME = 0.9

local LABEL_COLORS: { [string]: Color3 } = {
	Hit = Color3.fromRGB(255, 255, 255),
	Blocked = Color3.fromRGB(120, 180, 255),
	GuardBroken = Color3.fromRGB(255, 150, 60),
	Parried = Color3.fromRGB(255, 225, 90),
	Invincible = Color3.fromRGB(170, 170, 180),
	Bleed = Color3.fromRGB(230, 70, 70),
}

-- Floats a short label above whoever was hit.
local function showFeedback(target: Model?, text: string, damage: number)
	local head = target and target:FindFirstChild("Head")

	if not head or not head:IsA("BasePart") then
		return
	end

	local billboard = hitLabel:Clone()
	billboard.Adornee = head
	billboard.StudsOffset += Vector3.xAxis * math.random(-10, 10) / 10

	local label = billboard:FindFirstChild("Text") :: TextLabel
	label.Text = if damage > 0 then `{text}  -{math.round(damage)}` else text
	label.TextColor3 = LABEL_COLORS[text] or Color3.new(1, 1, 1)

	billboard.Parent = playerGui
	Debris:AddItem(billboard, LABEL_LIFETIME)

	local fade = TweenInfo.new(LABEL_LIFETIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(billboard, fade, { StudsOffset = billboard.StudsOffset + Vector3.yAxis * 2 }):Play()
	TweenService:Create(label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

local function bindPress(name: string, action: string, value: any, ...: Enum.KeyCode | Enum.UserInputType)
	ContextActionService:BindAction(name, function(_, inputState: Enum.UserInputState): Enum.ContextActionResult?
		if inputState == Enum.UserInputState.Begin then
			combatRequest:FireServer(action, value)
		end

		return Enum.ContextActionResult.Pass
	end, true, ...)
end

bindPress("Light", "Attack", "LightSlash", Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
bindPress("Heavy", "Attack", "HeavySlash", Enum.KeyCode.R, Enum.KeyCode.ButtonY)
bindPress("Dodge", "Dodge", nil, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)

ContextActionService:BindAction("Block", function(_, inputState: Enum.UserInputState): Enum.ContextActionResult?
	combatRequest:FireServer("Block", inputState == Enum.UserInputState.Begin)

	return Enum.ContextActionResult.Pass
end, true, Enum.KeyCode.F, Enum.KeyCode.ButtonL2)

combatFeedback.OnClientEvent:Connect(showFeedback)
