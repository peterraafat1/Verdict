--!strict
-- Brings the dummies in Workspace.Arena.Dummies to life. Each one's Behavior attribute says what it does.
local Workspace = game:GetService("Workspace")

local Verdict = require(game:GetService("ReplicatedStorage").Verdict)

type Behavior = (combat: Verdict.Combat, dummy: Model) -> ()

local ACT_INTERVAL = 0.1
local RESPAWN_TIME = 3

local dummiesFolder = Workspace:WaitForChild("Arena"):WaitForChild("Dummies")

local Dummies = {}

local behaviors: { [string]: Behavior } = {
	Idle = function() end,

	Block = function(combat, dummy)
		combat:setBlocking(dummy, true)
	end,

	-- Raising the guard again keeps reopening the parry window.
	Parry = function(combat, dummy)
		combat:setBlocking(dummy, false)
		combat:setBlocking(dummy, true)
	end,

	Dodge = function(combat, dummy)
		combat:grantInvincibility(dummy, 0.5)
	end,
}

local function runDummy(combat: Verdict.Combat, dummy: Model)
	local behaviorName = dummy:GetAttribute("Behavior")
	local behavior = behaviors[behaviorName :: string]
	local humanoid = dummy:FindFirstChildOfClass("Humanoid")

	if not behavior or not humanoid or not combat:addFighter(dummy) then
		warn(`{dummy:GetFullName()} needs a character rig and a known Behavior, got "{behaviorName}"`)
		return
	end

	-- Copied before the fight, so a fallen dummy comes back exactly as it was placed.
	local replacement = dummy:Clone()

	task.spawn(function()
		while humanoid.Health > 0 and dummy.Parent do
			behavior(combat, dummy)
			task.wait(ACT_INTERVAL)
		end
	end)

	humanoid.Died:Once(function()
		task.wait(RESPAWN_TIME)
		dummy:Destroy()
		replacement.Parent = dummiesFolder
		runDummy(combat, replacement)
	end)
end

function Dummies.runAll(combat: Verdict.Combat)
	for _, dummy in dummiesFolder:GetChildren() do
		if dummy:IsA("Model") then
			runDummy(combat, dummy)
		end
	end
end

return Dummies
