local Players = game:GetService "Players"
local Storage = game:GetService "ReplicatedStorage"
local Debris = game:GetService "Debris"
local Data = require(Storage.Packages.DataService).server
local Packets = require(Storage.Shared.Packets)
local Raygun = require(Storage.Shared.Raygun)
local Arena = require(script.Parent.Parent.Arena)
local Bot = require(script.Parent.Parent.ArenaBot)
local Body = require(script.Parent.Parent.ArenaBody)
local Service = {}
local matches, slots = {}, {}
local template
local ROUND = 300
local RESPAWN = 3
local timing = require(Storage.Shared.DeathTiming)
local REWARD = 50
local names = { "miso_17", "kiwiDash", "volt92", "LimeFizz", "orbitMax", "bomi656", "Juno_x" }
local colors = { 0x445592, 0x439587, 0xbd5546, 0xe69b41, 0x794baf, 0x454455, 0x65a4be }

local function update(m, attacker, victim)
	local message = {
		blue = m.blue,
		red = m.red,
		seconds = math.max(0, math.ceil(m.ends - os.clock())),
		streak = m.hero.streak,
		coins = m.coins,
		result = m.result,
	}
	if attacker then
		message.attacker = attacker.name
		message.target = victim.name
		message.mine = attacker == m.hero
		if message.mine then
			message.reward = REWARD
		end
	end
	Packets.ArenaUpdate:FireClient(m.player, message)
end

local function die(m, a)
	if not a.alive then
		return
	end
	Bot.loss(m, a, os.clock())
	a.alive = false
	if a == m.hero then
		a.model:SetAttribute("SpectateName", a.killer)
		a.model:SetAttribute("DeathTime", workspace:GetServerTimeNow())
		a.readyAt = os.clock() + timing.follow + timing.lock
	end
	Body.drop(a)
	a.streak = 0
	if a ~= m.hero then
		a.respawn = os.clock() + RESPAWN
		a.model:RemoveTag "ArenaFighter"
		Debris:AddItem(a.model, 1.3)
	end
end

local function spawnActor(m, a, model)
	local root = model:WaitForChild("HumanoidRootPart", 5)
	local hum = model:FindFirstChildOfClass "Humanoid"
	if not root or not hum or matches[m.player] ~= m then
		return
	end
	if a == m.hero and model ~= m.player.Character then
		return
	end
	a.model = model
	a.killer, a.readyAt = nil, nil
	a.root = root
	a.hum = hum
	a.impact, a.momentum = nil, nil
	Body.attach(a)
	a.shield = os.clock() + 1.25
	a.nextShot = 0
	model:PivotTo(Arena.spawnPoint(m, a))
	a.alive = true
	hum.Died:Once(function()
		if a.model == model then
			die(m, a)
		end
	end)
	if a ~= m.hero then
		model:SetAttribute("ArenaOwner", m.player.UserId)
		model.Parent = m.world
		Bot.prepare(a)
	end
end

local function fire(m, a, eye, direction, muzzle)
	local now = os.clock()
	if now >= m.ends or not a.alive or now < a.nextShot or a.hum.Health <= 0 then
		return
	end
	a.nextShot = now + Raygun.Interval - (if a == m.hero then 0.05 else 0)
	a.shield = 0
	local point, hit = Raygun.trace(eye, direction, muzzle, { a.model })
	if a ~= m.hero then
		Packets.ArenaPulse:FireClient(m.player, muzzle, point)
	end
	if not hit then
		return
	end
	for _, v in m.roster do
		if v.side == a.side or not v.alive or now < v.shield or hit.Instance ~= v.box then
			continue
		end
		if v.hum.Health <= 0 then
			return
		end
		v.impact = direction.Unit
		v.momentum = v.root.AssemblyLinearVelocity
		v.killer = a.name
		v.hum:TakeDamage(100)
		if v.hum.Health > 0 then
			v.impact, v.momentum, v.killer = nil, nil, nil
			return
		end
		die(m, v)
		if a.side == -1 then
			m.blue += 1
		else
			m.red += 1
		end
		a.streak += 1
		if a == m.hero then
			m.coins += REWARD
			if m.loaded then
				m.coins = Data:update(m.player, { "coins" }, function(balance)
					return balance + REWARD
				end)
			else
				m.pending += REWARD
			end
		end
		update(m, a, v)
		return
	end
end

local function step(m, now)
	if now >= m.ends then
		if not m.result then
			m.result = if m.blue > m.red then "VICTORY" elseif m.red > m.blue then "DEFEAT" else "DRAW"
			for _, a in m.roster do
				if a.alive and a ~= m.hero then
					a.hum:Move(Vector3.zero)
				end
			end
		elseif now >= m.ends + 5 then
			m.ends = now + ROUND
			m.intel = nil
			m.blue, m.red, m.result = 0, 0, nil
			for _, a in m.roster do
				a.streak = 0
				if a ~= m.hero then
					if a.model then
						a.model:Destroy()
					end
					a.alive = false
					a.respawn = now
				end
			end
			local hero = m.hero
			if hero.alive then
				hero.model:PivotTo(Arena.spawnPoint(m, hero))
				hero.hum.Health = hero.hum.MaxHealth
				hero.shield = now + 1.25
			end
		end
	else
		for _, a in m.roster do
			if a == m.hero then
				continue
			end
			if a.alive then
				Bot.tick(m, a, now, fire)
			elseif template and now >= a.respawn then
				local model = template:Clone()
				model.Name = a.name
				model.Torso.Color = Color3.fromHex(string.format("%06x", colors[a.id]))
				spawnActor(m, a, model)
			end
		end
	end
	if now >= m.nextUpdate then
		m.nextUpdate = now + 1
		if m.player:GetAttribute "DataLoaded" and (not m.loaded or m.pending > 0) then
			local amount = m.pending
			m.pending = 0
			m.coins = Data:update(m.player, { "coins" }, function(balance)
				return balance + amount
			end)
			m.loaded = true
		end
		update(m)
	end
end

local function join(player)
	if matches[player] then
		return
	end
	local slot = 0
	while slots[slot] do
		slot += 1
	end
	slots[slot] = true
	local world, center = Arena.build(slot)
	local hero = { name = player.Name, side = -1, streak = 0 }
	local m = {
		player = player,
		hero = hero,
		world = world,
		center = center,
		slot = slot,
		roster = { hero },
		blue = 0,
		red = 0,
		ends = os.clock() + ROUND,
		nextUpdate = 0,
		coins = 0,
		pending = 0,
	}
	matches[player] = m
	for i, name in names do
		table.insert(
			m.roster,
			{ id = i, name = name, side = if i <= 3 then -1 else 1, streak = 0, respawn = os.clock() + i * 0.12 }
		)
	end
	local function onCharacter(model)
		-- CharacterAdded can precede placement at the default SpawnLocation.
		repeat
			task.wait()
		until model:IsDescendantOf(workspace) or player.Character ~= model or matches[player] ~= m
		if player.Character ~= model or matches[player] ~= m then
			return
		end
		local shield = model:FindFirstChildOfClass "ForceField"
		if shield then
			shield:Destroy()
		end
		spawnActor(m, hero, model)
	end
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(function(model)
		if hero.model == model then
			die(m, hero)
		end
	end)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	task.spawn(function()
		while matches[player] == m do
			step(m, os.clock())
			task.wait(0.12)
		end
	end)
end

function Service.Start()
	if game:GetService("RunService"):IsStudio() then
		require(script.Parent.Parent.StudioVisor)(matches)
	end
	Body.init()
	game:GetService("RunService").PreSimulation:Connect(function(dt)
		for _, m in matches do
			if not m.result then
				for _, a in m.roster do
					if a ~= m.hero and a.alive and a.brain then
						Bot.steer(a, dt)
					end
				end
			end
		end
	end)
	Players.RespawnTime = timing.follow + timing.auto
	Packets.ArenaRespawn.OnServerEvent:Connect(function(player)
		local m = matches[player]
		local hero = m and m.hero
		if
			not hero
			or hero.alive
			or hero.model ~= player.Character
			or not hero.readyAt
			or os.clock() < hero.readyAt
		then
			return
		end
		hero.readyAt = nil
		local ok, err = pcall(player.LoadCharacterAsync, player)
		if not ok then
			warn(err)
		end
	end)

	Packets.ArenaShot.OnServerEvent:Connect(function(player, eye, direction, muzzle)
		local m = matches[player]
		if not m or not m.hero.alive then
			return
		end
		local a = m.hero
		local head = a.model:FindFirstChild "Head"
		if
			not head
			or not (
				(eye - head.Position).Magnitude < 4
				and (muzzle - eye).Magnitude < 7
				and math.abs(direction.Magnitude - 1) < 0.01
			)
		then
			return
		end
		local params = RaycastParams.new()
		params.CollisionGroup = "ArenaBody"
		params.FilterDescendantsInstances = { a.model }
		if
			workspace:Raycast(head.Position, eye - head.Position, params)
			or workspace:Raycast(eye, muzzle - eye, params)
		then
			return
		end
		fire(m, a, eye, direction, muzzle)
	end)
	Players.PlayerRemoving:Connect(function(player)
		local m = matches[player]
		if m then
			matches[player] = nil
			slots[m.slot] = nil
			m.world:Destroy()
		end
	end)
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do
		join(player)
	end
	task.spawn(function()
		local description = Instance.new "HumanoidDescription"
		while not template do
			local ok, result =
				pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, description, Enum.HumanoidRigType.R6)
			if ok then
				template = result
			else
				warn(result)
				task.wait(3)
			end
		end
		description:Destroy()
	end)
end
return Service
