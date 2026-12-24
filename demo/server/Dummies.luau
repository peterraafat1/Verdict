--!strict
-- Training dummies, one for each way a hit can end.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Verdict = require(game:GetService("ReplicatedStorage").Verdict)

type Behavior = (combat: Verdict.Combat, dummy: Model) -> ()

local SPACING = 12
local ROW_POSITION = Vector3.new(0, 4, -20)
local RESPAWN_TIME = 3

local Dummies = {}

local behaviors: { { name: string, act: Behavior } } = {
	{ name = "Idle", act = function() end },
	{
		name = "Blocks",
		act = function(combat, dummy)
			combat:setBlocking(dummy, true)
		end,
	},
	{
		name = "Parries",
		-- Raising the guard again keeps reopening the parry window.
		act = function(combat, dummy)
			combat:setBlocking(dummy, false)
			combat:setBlocking(dummy, true)
		end,
	},
	{
		name = "Dodges",
		act = function(combat, dummy)
			combat:grantInvincibility(dummy, 0.5)
		end,
	},
	-- The arena puts a wall in front of this one.
	{ name = "Behind a wall", act = function() end },
}

local function spawnDummy(combat: Verdict.Combat, index: number)
	local behavior = behaviors[index]
	local dummy =
		Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	local offset = (index - (#behaviors + 1) / 2) * SPACING

	dummy.Name = behavior.name
	-- Turned around to face the players' spawn, so the guard covers their side.
	dummy:PivotTo(CFrame.new(ROW_POSITION + Vector3.xAxis * offset) * CFrame.Angles(0, math.pi, 0))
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
