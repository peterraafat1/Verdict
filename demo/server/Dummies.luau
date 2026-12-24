--!strict
-- Training dummies, one for each way a hit can end.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Verdict = require(game:GetService("ReplicatedStorage").Verdict)

type Behavior = {
	name: string,
	color: Color3,
	act: (combat: Verdict.Combat, dummy: Model) -> (),
}

local SPACING = 12
local ROW_POSITION = Vector3.new(0, 4, -20)
local RESPAWN_TIME = 3

local Dummies = {}

local behaviors: { Behavior } = {
	{ name = "Idle", color = Color3.fromRGB(190, 190, 200), act = function() end },
	{
		name = "Blocks",
		color = Color3.fromRGB(90, 150, 240),
		act = function(combat, dummy)
			combat:setBlocking(dummy, true)
		end,
	},
	{
		name = "Parries",
		color = Color3.fromRGB(240, 200, 70),
		-- Raising the guard again keeps reopening the parry window.
		act = function(combat, dummy)
			combat:setBlocking(dummy, false)
			combat:setBlocking(dummy, true)
		end,
	},
	{
		name = "Dodges",
		color = Color3.fromRGB(110, 200, 130),
		act = function(combat, dummy)
			combat:grantInvincibility(dummy, 0.5)
		end,
	},
	-- The arena puts a wall in front of this one.
	{ name = "Behind a wall", color = Color3.fromRGB(190, 110, 220), act = function() end },
}

local function createModel(color: Color3): Model
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = color
	description.TorsoColor = color
	description.LeftArmColor = color
	description.RightArmColor = color
	description.LeftLegColor = color
	description.RightLegColor = color

	return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
end

-- Sits above the health bar and stays readable from the spawn.
local function addNameTag(dummy: Model, name: string)
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(160, 24)
	billboard.StudsOffset = Vector3.new(0, 4.5, 0)
	billboard.AlwaysOnTop = true

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Size = UDim2.fromScale(1, 1)
	label.Text = name
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextSize = 18
	label.TextStrokeTransparency = 0.4
	label.Parent = billboard

	billboard.Parent = dummy:FindFirstChild("HumanoidRootPart")
end

local function spawnDummy(combat: Verdict.Combat, index: number)
	local behavior = behaviors[index]
	local dummy = createModel(behavior.color)
	local offset = (index - (#behaviors + 1) / 2) * SPACING

	dummy.Name = behavior.name
	-- Turned around to face the players' spawn, so the guard covers their side.
	dummy:PivotTo(CFrame.new(ROW_POSITION + Vector3.xAxis * offset) * CFrame.Angles(0, math.pi, 0))
	addNameTag(dummy, behavior.name)
	dummy.Parent = Workspace
	combat:addFighter(dummy)

	local humanoid = dummy:FindFirstChildOfClass("Humanoid") :: Humanoid

	task.spawn(function()
		while humanoid.Health > 0 and dummy.Parent do
			behavior.act(combat, dummy)
			task.wait(0.1)
		end
	end)

	humanoid.Died:Once(function()
		task.wait(RESPAWN_TIME)
		dummy:Destroy()
		spawnDummy(combat, index)
	end)
end

function Dummies.spawnAll(combat: Verdict.Combat)
	for index in behaviors do
		spawnDummy(combat, index)
	end
end

return Dummies
