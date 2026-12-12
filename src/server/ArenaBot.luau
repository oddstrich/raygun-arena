local Mind = require(script.Parent.BotMind)
local Pathfinding = game:GetService "PathfindingService"
local Storage = game:GetService "ReplicatedStorage"
local Raygun = require(Storage.Shared.Raygun)
local Bot = { loss = Mind.loss }
local V = Vector3.new
local random = Random.new()

-- Stable differences in how players take fights, retained across respawns.
local profiles = {
	{
		range = 32,
		hold = 2.3,
		step = 0.38,
		notice = 0.31,
		settle = 0.68,
		tracking = 0.35,
		spread = 1.35,
		rhythm = 0.48,
		plant = true,
		turnSpeed = 3.6,
	},
	{
		range = 25,
		hold = 0.52,
		step = 0.75,
		notice = 0.14,
		settle = 0.31,
		tracking = 0.18,
		spread = 0.9,
		rhythm = 0.09,
	},
	{
		range = 49,
		hold = 1.55,
		step = 0.42,
		notice = 0.24,
		settle = 0.54,
		tracking = 0.23,
		spread = 1.06,
		rhythm = 0.22,
	},
}

-- Players with similar aim skill still take different amounts of time to commit.
local paceByActor = { 1.20, 0.88, 1.07, 0.76, 1.13, 0.87, 1.02 }

function Bot.prepare(actor)
	local model, root, hum = actor.model, actor.root, actor.hum
	local profile = profiles[(actor.id - 1) % #profiles + 1]
	root:SetNetworkOwner(nil)
	hum.WalkSpeed = 18
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local animator = hum:FindFirstChildOfClass "Animator" or Instance.new("Animator", hum)
	local walk = Instance.new "Animation"
	walk.AnimationId = "rbxassetid://180426354"
	local track = animator:LoadAnimation(walk)
	track.Looped = true
	track.Priority = Enum.AnimationPriority.Movement
	track:Play(0.15, 0.001)
	hum.AutoRotate = false
	local pivot = Instance.new("Attachment", root)
	local turn = Instance.new "AlignOrientation"
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = pivot
	turn.CFrame = root.CFrame.Rotation
	turn.MaxTorque = 65000
	turn.MaxAngularVelocity = profile.turnSpeed or 7
	turn.Responsiveness = 16
	turn.Parent = root
	actor.turn = turn
	actor.track = track
	local gun = Storage.RayGun_Weapon:Clone()
	local anchor = gun:FindFirstChild("GunAnchor", true)
	gun:PivotTo(root.CFrame * CFrame.new(1.25, 0.55, -2) * anchor.CFrame:ToObjectSpace(gun:GetPivot()))
	for _, part in gun:GetDescendants() do
		if part:IsA "BasePart" then
			part.Anchored = false
			part.Massless = true
			part.CanQuery = false
			part.CanTouch = false
			part.CanCollide = false
			if part == anchor then
				part.Transparency = 1
			end
			local weld = Instance.new "WeldConstraint"
			weld.Part0 = root
			weld.Part1 = part
			weld.Parent = part
		end
	end
	gun.Parent = model
	actor.anchor = anchor
	local shoulder = model.Torso:FindFirstChild "Right Shoulder"
	if shoulder and shoulder:IsA "Motor6D" then
		shoulder.C0 *= CFrame.Angles(0, 0, math.rad(85))
	end
	model:SetAttribute("Friendly", actor.side == -1)
	model:AddTag "ArenaFighter"
	actor.brain = {
		profile = profile,
		pace = paceByActor[actor.id],
		nextDecision = os.clock() + (actor.id - 1) * 0.023,
		visits = {},
		failed = {},
		depart = os.clock() + random:NextNumber(0.12, 0.72),
		velocity = Vector3.zero,
		desired = Vector3.zero,
		speed = 0,
		hand = if actor.id % 2 == 0 then 1 else -1,
		route = {},
	}
end

local function flat(delta)
	return delta * V(1, 0, 1)
end

local function unit(delta)
	return if delta.Magnitude > 0.01 then delta.Unit else Vector3.zero
end

local function groundParams(world)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { world }
	params.CollisionGroup = "ArenaBody"
	params.RespectCanCollide = true
	return params
end

local function acquire(match, actor, eye, now, params)
	local best, cost = nil, math.huge
	for _, other in match.roster do
		if other.side == actor.side or not other.alive or other.shield > now then
			continue
		end
		local delta = other.root.Position - eye
		local distance = delta.Magnitude
		local facing = actor.root.CFrame.LookVector:Dot(unit(flat(delta)))
		local locked = actor.brain.target == other and actor.brain.targetModel == other.model
		local attention = if locked or distance < 15 then -0.10 else 0.38
		if distance > 135 or facing < attention then
			continue
		end
		local weight = distance - facing * 24 - (if locked then 42 else 0)
		if weight < cost then
			local hit = workspace:Raycast(eye, delta, params)
			if not hit or hit.Instance:IsDescendantOf(other.model) then
				best, cost = other, weight
			end
		end
	end
	return best
end

local function setGoal(b, goal, now, pos)
	b.goal = goal
	b.goalUntil = now + 9
	b.route = {}
	b.index = 1
	b.nextPath = now
	b.check = now + 0.85
	b.stalls = 0
	b.last = pos
end

local function navigate(match, actor, now, params)
	local b, root, hum = actor.brain, actor.root, actor.hum
	local pos = root.Position
	b.desired = Vector3.zero
	b.facing = nil
	if now < b.depart then
		return
	end
	if b.goal and (b.goal - pos).Magnitude < 4.5 then
		b.visits[b.intent] = now
		b.goal, b.intent = nil, nil
	elseif b.goal and now >= b.goalUntil then
		Mind.blocked(b, now)
	end
	if not b.goal or (now >= b.review and (b.goal - pos).Magnitude > 17) then
		local choice = Mind.choose(match, actor, now)
		if not choice then
			return
		end
		if not choice.current then
			b.intent = choice.node
			b.started = now
			setGoal(b, choice.node.pos, now, pos)
		end
	end
	if now >= b.check then
		if flat(pos - b.last).Magnitude < 2 then
			b.stalls += 1
			b.nextPath = now
			if b.stalls >= 2 then
				Mind.blocked(b, os.clock())
				return
			end
		else
			b.stalls = 0
		end
		b.last = pos
		b.check = now + 0.85
	end
	if now >= b.nextPath and not b.busy and hum.FloorMaterial ~= Enum.Material.Air then
		b.nextPath = math.huge
		b.busy = true
		local goal = b.goal
		task.spawn(function()
			local path = Pathfinding:CreatePath { AgentRadius = 2, WaypointSpacing = 6 }
			local ok = pcall(path.ComputeAsync, path, pos, goal)
			if actor.brain == b and actor.alive and goal == b.goal then
				if ok and path.Status == Enum.PathStatus.Success then
					b.route = path:GetWaypoints()
					b.index = 2
					b.jumpedNode = nil
				else
					Mind.blocked(b, os.clock())
				end
			end
			path:Destroy()
			b.busy = false
		end)
	end
	if not b.goal then
		return
	end
	local node = b.route[b.index]
	while node and math.abs(node.Position.Y - pos.Y) < 5 do
		local offset = flat(pos - node.Position)
		local previous = b.route[b.index - 1]
		local passed = previous and offset.Magnitude < 5 and offset:Dot(flat(node.Position - previous.Position)) >= 0
		if offset.Magnitude >= 2.6 and not passed then
			break
		end
		if node.Action == Enum.PathWaypointAction.Jump and b.jumpedNode ~= node then
			break
		end
		b.index += 1
		node = b.route[b.index]
	end
	if
		node
		and node.Action == Enum.PathWaypointAction.Jump
		and b.jumpedNode ~= node
		and hum.FloorMaterial ~= Enum.Material.Air
	then
		hum.Jump = true
		b.jumpedNode = node
	end
	-- While a route computes, continue only if there is room in the current direction.
	local direction = unit(flat((if node then node.Position else b.goal) - pos))
	if not node and workspace:Raycast(pos, direction * 7, params) then
		direction = Vector3.zero
	end
	b.desired = direction
	local nextNode = b.route[b.index + 1]
	local focus = b.plan.best.focus
	if
		focus
		and (b.goal - pos).Magnitude < 14
		and (focus - pos).Magnitude > 3
		and not workspace:Raycast(pos, focus - pos, params)
	then
		b.facing = unit(flat(focus - pos))
	elseif node and nextNode and flat(node.Position - pos).Magnitude < 7 then
		b.facing = unit(direction + unit(flat(nextNode.Position - node.Position)) * 0.65)
	end
end

-- Keep physics and locomotion continuous between slower perception updates.
function Bot.steer(actor, dt)
	local b = actor.brain
	b.velocity = b.velocity:Lerp(b.desired, 1 - math.exp(-10 * dt))
	actor.hum:Move(b.velocity)
	local facing = b.facing or b.velocity
	if facing.Magnitude > 0.12 then
		actor.turn.CFrame = CFrame.lookAlong(Vector3.zero, facing.Unit)
	end
	local speed = (actor.root.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude
	b.speed += (speed - b.speed) * (1 - math.exp(-12 * dt))
	local weight = math.clamp(b.speed / 7, 0.001, 1)
	if not b.weight or math.abs(weight - b.weight) > 0.04 then
		actor.track:AdjustWeight(weight, 0.1)
		b.weight = weight
	end
	actor.track:AdjustSpeed(math.clamp(b.speed / 15, 0.4, 1.55))
end

local function combatMove(actor, now, forward, distance, params)
	local b, p = actor.brain, actor.brain.profile
	local side = forward:Cross(Vector3.yAxis)
	local pos = actor.root.Position
	if now >= b.moveUntil then
		if p.plant and b.combatMove.Magnitude > 0 then
			b.combatMove = Vector3.zero
			b.moveUntil = now + p.hold * b.pace
		elseif distance > p.range + 11 then
			b.combatMove = forward
			b.moveUntil = now + (if p.plant then 0.9 else 0.55) * b.pace
		elseif b.combatMove.Magnitude > 0 then
			b.combatMove = Vector3.zero
			b.moveUntil = now + p.hold * b.pace
		elseif distance < p.range - 13 then
			b.combatMove = -forward
			b.moveUntil = now + 0.55 * b.pace
		else
			local preferred = side * b.hand
			if workspace:Raycast(pos, preferred * 9, params) then
				preferred = -preferred
			end
			b.hand = if preferred:Dot(side) > 0 then -1 else 1
			b.combatMove = preferred
			b.moveUntil = now + p.step * b.pace
		end
	end
	local move = b.combatMove
	local wall = workspace:Raycast(pos, move * 5, params)
	if wall then
		local normal = unit(flat(wall.Normal))
		move -= normal * math.min(0, move:Dot(normal))
		if move.Magnitude < 0.35 then
			local tangent = normal:Cross(Vector3.yAxis)
			if tangent:Dot(forward) < 0 then
				tangent = -tangent
			end
			-- Take the clear side around the obstruction, or stop and aim.
			move = if tangent.Magnitude > 0 and not workspace:Raycast(pos, tangent * 7, params)
				then tangent
				else Vector3.zero
			b.combatMove = move
			b.moveUntil = now + 0.4
		end
	end
	b.desired = move
end

local function yieldToAlly(match, actor)
	local b = actor.brain
	if b.desired.Magnitude < 0.1 then
		return
	end
	for _, ally in match.roster do
		if ally == actor or not ally.alive or ally.side ~= actor.side then
			continue
		end
		local offset = flat(ally.root.Position - actor.root.Position)
		if offset.Magnitude < 8 and offset.Magnitude > 0.1 and b.desired:Dot(offset.Unit) > 0.75 then
			local sidestep = b.desired:Cross(Vector3.yAxis)
			if not workspace:Raycast(actor.root.Position, sidestep * 5, b.geometry) then
				b.desired = unit(b.desired * 0.55 + sidestep)
			else
				b.desired *= 0.35
			end
			return
		end
	end
end

local function nearbyCover(actor, threat, params)
	local pos = actor.root.Position
	local across = unit(flat(threat - pos)):Cross(Vector3.yAxis)
	for _, width in { 5, 9, 13 } do
		for _, side in { actor.brain.hand, -actor.brain.hand } do
			local step = across * width * side
			if workspace:Raycast(pos, step, params) then
				continue
			end
			local home = pos + step
			local floor = workspace:Raycast(home, V(0, -5.5, 0), params)
			-- Check from slightly outside the destination to leave room for braking.
			local eye = home - step.Unit * 2 + V(0, 1.4, 0)
			local obstruction = workspace:Raycast(eye, threat - eye, params)
			if floor and floor.Normal.Y > 0.75 and obstruction and obstruction.Distance < 9 then
				return home
			end
		end
	end
	return nil
end

local function tuckBehindCover(b, cover, now)
	cover.phase = "withdraw"
	cover.untilTime = now + 1.35
	b.cover = cover
	b.target, b.candidate, b.goal, b.intent = nil, nil, nil, nil
	b.steadySince = nil
	b.desired = Vector3.zero
end

local function handleCover(actor, now)
	local b, pos = actor.brain, actor.root.Position
	local cover = b.cover
	if not cover then
		return false
	end
	if cover.phase == "exposed" then
		if now < cover.untilTime then
			return false
		end
		tuckBehindCover(b, cover, now)
	end

	b.desired = Vector3.zero
	b.facing = unit(flat(cover.threat - pos))
	if cover.phase == "hidden" then
		if now < cover.untilTime then
			return true
		end
		if cover.repeated or not cover.repeek then
			b.cover = nil
			b.nextCombatCover = now + 5
			return false
		end
		cover.repeated = true
		cover.phase = "peek"
		cover.untilTime = now + 1.35
	end

	local withdrawing = cover.phase == "withdraw"
	local offset = flat((if withdrawing then cover.home else cover.edge) - pos)
	if offset.Magnitude < 1.8 then
		local eye = pos + V(0, 1.4, 0)
		if withdrawing and not workspace:Raycast(eye, cover.threat - eye, b.geometry) then
			b.cover = nil
			b.nextCombatCover = now + 5
			return false
		end
		cover.phase = if withdrawing then "hidden" else "exposed"
		cover.untilTime = now + (if withdrawing then (0.55 + b.profile.rhythm) * b.pace else 2.05)
	elseif now >= cover.untilTime then
		b.cover = nil
		b.nextCombatCover = now + 5
		return false
	else
		b.desired = unit(offset) * math.clamp(offset.Magnitude / 4, 0.4, 1)
	end
	return true
end

local function canMoveAlong(pos, direction, params)
	return not workspace:Raycast(pos, direction * 10, params)
		and workspace:Raycast(pos + direction * 8, V(0, -6, 0), params) ~= nil
end

local function followThrough(actor, now, distance)
	local b, root = actor.brain, actor.root
	local facing = if b.facing and b.facing.Magnitude > 0.1 then b.facing else unit(flat(root.CFrame.LookVector))
	local intent = b.desired:Dot(facing)
	local forward = if canMoveAlong(root.Position, facing, b.geometry) then (if intent > 0.5 then 5 else 1.5) else 0
	local backward = if distance < 23 and canMoveAlong(root.Position, -facing, b.geometry)
		then (if intent < -0.4 then 5 else 2)
		else 0
	local hold = if b.profile.plant or distance > 44 then 5 else 2.8
	local choice = random:NextNumber(0, hold + forward + backward)
	local move = if choice < hold then 0 elseif choice < hold + forward then 1 else -1
	local continuing = move ~= 0 and intent * move > 0.45
	local settle = if continuing then 0 else (if b.profile.plant then 0.45 else 0.3) * b.pace
	b.followThrough = {
		facing = facing,
		direction = facing * move,
		moveAt = now + settle,
		untilTime = now + settle + (if move == 0 then 0.7 else 0.55) * b.pace,
	}
	b.target, b.candidate, b.goal, b.intent = nil, nil, nil, nil
	b.lastSeen = nil
	b.facing = facing
	b.desired = if continuing then b.followThrough.direction else Vector3.zero
end

local function keepWatchingLane(actor, now)
	local b = actor.brain
	local follow = b.followThrough
	if not follow then
		return false
	end
	if now >= follow.untilTime then
		b.followThrough = nil
		return false
	end
	b.facing = follow.facing
	b.desired = Vector3.zero
	if
		now >= follow.moveAt
		and follow.direction.Magnitude > 0
		and canMoveAlong(actor.root.Position, follow.direction, b.geometry)
	then
		b.desired = follow.direction
	end
	return true
end

local function decide(match, actor, now, fire)
	local b, root = actor.brain, actor.root
	local eye = root.Position + Vector3.yAxis * 1.4
	local target = acquire(match, actor, eye, now, b.sight)
	Mind.observe(match, actor, if target == b.target then target else nil, now)
	local locked = b.target
	if locked and (not locked.alive or locked.model ~= b.targetModel) then
		if b.lastSeen and now - b.seenAt < 0.45 then
			followThrough(actor, now, flat(b.lastSeen - root.Position).Magnitude)
		else
			b.target, b.lastSeen = nil, nil
		end
	end
	if target and target ~= b.target then
		if target ~= b.candidate or target.model ~= b.candidateModel then
			b.candidate = target
			b.candidateModel = target.model
			b.noticeAt = now + b.profile.notice * b.pace
		end
		if now < b.noticeAt then
			if keepWatchingLane(actor, now) then
				return
			end
			if b.cover then
				b.desired = Vector3.zero
				return
			end
			navigate(match, actor, now, b.geometry)
			return
		end
		b.target, b.targetModel = target, target.model
		Mind.observe(match, actor, target, now)
		b.followThrough = nil
		b.tracked = target.root.Position
		b.sample = now
		b.ready = now + b.profile.settle * b.pace
		b.moveUntil = now + (if b.profile.plant then b.profile.hold * b.pace else 0)
		b.combatMove = if b.profile.plant then Vector3.zero else unit(b.velocity)
		b.steadySince = nil
		b.aimBias = random:NextNumber(-1, 1)
		b.goal = nil
		b.intent = nil
	elseif not target then
		b.candidate = nil
		b.steadySince = nil
		if keepWatchingLane(actor, now) then
			return
		end
		if b.cover then
			b.desired = Vector3.zero
			return
		end
		b.target = nil
		navigate(match, actor, now, b.geometry)
		return
	end

	local point = target.root.Position
	if b.seenAt and now - b.seenAt > 0.25 then
		b.ready = math.max(b.ready, now + b.profile.settle * b.pace * 0.6)
		b.moveUntil = now + (if b.profile.plant then b.profile.hold * b.pace else 0)
		if b.profile.plant then
			b.combatMove = Vector3.zero
		end
	end
	b.seenAt, b.lastSeen = now, point

	b.intent = nil

	b.goal = nil
	b.tracked = b.tracked:Lerp(point, 1 - math.exp(-(now - b.sample) / b.profile.tracking))
	b.sample = now
	local delta = flat(point - root.Position)
	local forward = unit(delta)
	b.facing = unit(flat(b.tracked - root.Position))
	if b.cover then
		b.desired = Vector3.zero
	else
		combatMove(actor, now, forward, delta.Magnitude, b.geometry)
	end
	local aligned = root.CFrame.LookVector:Dot(b.facing) >= 0.96
	-- Novices finish moving, turn, then spend a moment lining up the shot.
	if b.profile.plant then
		if not aligned or b.desired.Magnitude > 0.1 or b.speed > 2.5 then
			b.steadySince = nil
			return
		end
		b.steadySince = b.steadySince or now
		if now - b.steadySince < b.profile.settle * b.pace then
			return
		end
	end
	if now < b.ready or now < actor.nextShot or not aligned then
		return
	end
	local muzzle = actor.anchor.CFrame * Raygun.Offset
	if workspace:Raycast(eye, muzzle - eye, b.sight) then
		b.moveUntil = now
		b.ready = now + 0.23
		return
	end
	-- Misses carry across shots while the shooter corrects toward the observed target.
	local spread = (4.1 + delta.Magnitude * 0.09) * b.profile.spread
	b.aimBias = b.aimBias * 0.64 + random:NextNumber(-0.75, 0.75)
	local aim = b.tracked
		+ forward:Cross(Vector3.yAxis) * (spread * b.aimBias)
		+ Vector3.yAxis * (spread * random:NextNumber(-0.47, 0.47))
	if (aim - eye).Magnitude > 0.01 then
		fire(match, actor, eye, aim - eye, muzzle)
		if not target.alive then
			b.cover = nil
			followThrough(actor, now, delta.Magnitude)
		elseif b.cover then
			tuckBehindCover(b, b.cover, now)
		elseif now >= (b.nextCombatCover or 0) then
			local home = nearbyCover(actor, point, b.geometry)
			if home then
				tuckBehindCover(b, {
					home = home,
					edge = root.Position,
					threat = point,
					repeek = b.desired.Magnitude < 0.4
						and random:NextNumber() < (if b.profile.plant then 0.75 else 0.45),
				}, now)
			end
		end
		-- A planted shooter watches the result of their own shot before stepping out.
		if b.profile.plant then
			b.moveUntil = math.max(b.moveUntil, now + 0.48 * b.pace)
		end
	end
	b.ready = now + Raygun.Interval + b.profile.rhythm * b.pace + (if b.desired.Magnitude > 0.5 then 0.18 else 0)
end

function Bot.tick(match, actor, now, fire)
	local b = actor.brain
	if now < b.nextDecision then
		return
	end
	b.nextDecision = now + 0.14 * b.pace
	if not b.geometry then
		b.geometry = groundParams(match.world)
		b.sight = RaycastParams.new()
		b.sight.CollisionGroup = "ArenaBody"
		b.sight.FilterDescendantsInstances = { actor.model }
	end
	if handleCover(actor, now) then
		return
	end
	decide(match, actor, now, fire)
	if not b.followThrough then
		yieldToAlly(match, actor)
	end
end

return Bot
