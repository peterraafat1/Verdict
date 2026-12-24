--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Attacks = require(ReplicatedStorage.Demo.Attacks)
local Dummies = require(script.Dummies)
local Hitbox = require(script.Hitbox)
local Verdict = require(ReplicatedStorage.Verdict)

local combat = Verdict.new({
	attacks = Attacks,
	-- Lets the parrying dummy parry every time. A real game should keep the cooldown.
	guard = { parryCooldown = 0 },
})

local function createRemote(name: string): RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = ReplicatedStorage

	return remote
end

local combatRequest = createRemote("CombatRequest")
local combatFeedback = createRemote("CombatFeedback")

local function createWall()
	local wall = Instance.new("Part")
	wall.Name = "Wall"
	wall.Size = Vector3.new(8, 8, 0.5)
	wall.Position = Vector3.new(24, 4, -17)
	wall.Anchored = true
	wall.Parent = Workspace
end

local function buildArena()
	local floor = Instance.new("Part")
	floor.Size = Vector3.new(120, 1, 120)
	floor.Position = Vector3.new(0, -0.5, 0)
	floor.Color = Color3.fromRGB(70, 74, 84)
	floor.Anchored = true
	floor.Parent = Workspace

	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Size = Vector3.new(8, 1, 8)
	spawnLocation.Position = Vector3.new(0, 0.5, 10)
	spawnLocation.Anchored = true
	spawnLocation.Duration = 0
	spawnLocation.Parent = Workspace
end

-- Everything a client may ask for. Values are checked here because a client can send anything.
local requests: { [string]: (character: Model, value: unknown) -> () } = {
	Attack = function(character, attackName)
		local attack = if type(attackName) == "string" then combat:getAttack(attackName) else nil

		if not attack or not combat:startAttack(character, attackName :: string) then
			return
		end

		task.wait(attack.windupTime)

		Hitbox.sweep(character, attack.activeTime, function(target)
			combat:resolveHit(character, target, attackName :: string)
		end)
	end,

	Block = function(character, isBlocking)
		combat:setBlocking(character, isBlocking == true)
	end,

	Dodge = function(character)
		combat:startDodge(character)
	end,
}

local function onCharacterAdded(character: Model)
	character:WaitForChild("Humanoid")
	character:WaitForChild("HumanoidRootPart")
	combat:addFighter(character)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(onCharacterAdded)

	if player.Character then
		onCharacterAdded(player.Character)
	end
end

combatRequest.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
	local request = if type(action) == "string" then requests[action] else nil
	local character = player.Character

	if request and character then
		request(character, value)
	end
end)

combat:onVerdict(function(verdict)
	combatFeedback:FireAllClients(verdict.target, verdict.reason or verdict.outcome, verdict.damage)
end)

combat:onEffectTick(function(tick)
	combatFeedback:FireAllClients(tick.target, tick.effectName, tick.damage)
end)

Players.PlayerAdded:Connect(onPlayerAdded)

buildArena()
createWall()
combat:start()
Dummies.spawnAll(combat)

for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
