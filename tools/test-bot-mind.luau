-- Run in Studio Edit mode against the authored court.
local server = game.ServerScriptService.Server
local folder = Instance.new "Folder"
for _, name in { "BotCourt", "BotMind", "BotFactors" } do
	server[name]:Clone().Parent = folder
end
local mind = require(folder.BotMind)
local factors = require(folder.BotFactors)
local world = workspace.TeamDeathmatch
local center = world.PrimaryPart.Position + Vector3.yAxis
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { world }
local function bot(x, z)
	return {
		model = {},
		root = {
			Position = center + Vector3.new(x, 3, z),
			CFrame = CFrame.Angles(0, math.pi, 0),
			AssemblyLinearVelocity = Vector3.zero,
		},
		alive = true,
		side = -1,
		streak = 0,
		brain = { geometry = params, pace = 1, depart = 0, profile = { range = 32 }, velocity = Vector3.zero, failed = {}, visits = {} },
	}
end
local a = bot(60, 48)
local friend = bot(40, 48)
local enemy = bot(60, 24)
enemy.side = 1
local match = { center = center, roster = { a, friend, enemy } }
mind.observe(match, a, nil, 10)
local board = match.intel[-1]
local decks = 0
for _, node in match.court do
	for _, other in match.court do
		assert(node.travel[other], "Disconnected court")
	end
	if node.height > 6 then
		decks += 1
	end
	if node.pos.Z >= center.Z then
		board.clear[node] = 10
	end
end
assert(decks >= 2)
local quiet = mind.choose(match, a, 10)
assert(quiet.node.pos.Z < center.Z, "Stayed on empty side")
a.brain.goal = quiet.node.pos
a.brain.started = 10
friend.root.Position = a.root.Position + Vector3.new(1, 0, 0)
assert(mind.choose(match, a, 10.1).current, "Abandoned goal for passing ally")
a.brain.started = 7
mind.observe(match, friend, enemy, 11)
mind.choose(match, a, 11.1)
assert(a.brain.plan.state.suspicion == 0)
local pursuit = mind.choose(match, a, 11.5)
assert(a.brain.plan.state.suspicion > 0.5 and pursuit.contact > 0 and not pursuit.current, "Missed report")
local report = board.reports[enemy][1].node
board.clear[report] = 11.6
mind.choose(match, a, 11.6)
assert(a.brain.plan.field[report].contact == 0)
mind.choose(match, a, 20)
assert(a.brain.plan.state.suspicion == 0)
factors.discovery.weight = 0
assert(not mind.choose(match, a, 21).breakdown.discovery)
mind.loss(match, enemy, 22)
assert(board.reports[enemy] == nil)
folder:Destroy()
return {
	samples = #match.court,
	decks = decks,
	quietGoal = tostring(quiet.node.pos - center),
	contactGoal = tostring(pursuit.node.pos - center),
}
