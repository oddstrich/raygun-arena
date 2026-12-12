local Court = require(script.Parent.BotCourt)
local Factors = require(script.Parent.BotFactors)
local Mind = {}
local studio = game:GetService("RunService"):IsStudio()
Mind.inspect = setmetatable({}, { __mode = "k" })
local up = Vector3.yAxis
local function fade(age, duration)
	return math.clamp(1 - age / duration, 0, 1)
end

local function team(match, side)
	if not match.intel then
		match.intel = {}
	end
	local board = match.intel[side]
	if not board then
		board = { reports = {}, clear = {}, losses = {} }
		match.intel[side] = board
	end
	return board
end

function Mind.loss(match, victim, now)
	team(match, victim.side).losses[victim] = { pos = victim.root.Position, time = now }
	-- A confirmed elimination invalidates reports about this life.
	team(match, -victim.side).reports[victim] = nil
end

function Mind.observe(match, actor, target, now)
	local b = actor.brain
	local board = team(match, actor.side)
	local pos = actor.root.Position
	if not match.court then
		match.court = Court.build(match.center, b.geometry)
	end
	local nodes = match.court
	if studio then
		Mind.inspect[actor.model] = b
	end
	if target then
		local point = target.root.Position
		local history = board.reports[target] or {}
		board.reports[target] = history
		table.insert(history, 1, {
			node = Court.nearest(nodes, point),
			time = now,
			observer = actor,
			velocity = target.root.AssemblyLinearVelocity,
		})
		while #history > 1 and history[#history].time < now - 0.65 do
			table.remove(history)
		end
	end
	if now < (b.observeAt or 0) then
		return
	end
	b.observeAt = now + 0.28
	local eye = pos + up * 1.4
	local look = actor.root.CFrame.LookVector
	for _, node in nodes do
		local delta = node.pos - eye
		local d = delta.Magnitude
		if d < 17 then
			b.visits[node] = now
		end
		if d < 76 and look:Dot(delta) > 0.45 * d and not workspace:Raycast(eye, delta, b.geometry) then
			-- Coverage discounts exploration. Never erase a positive sighting
			-- just because another observer can see part of its cell.
			board.clear[node] = now
		end
	end
end

local function beliefs(nodes, board, actor, now, horizon)
	local field = {}
	local suspicion = 0
	for _, node in nodes do
		local clear = board.clear[node] or -math.huge
		local unseen = 1 - fade(now - clear, 7)
		local contact, danger = 0, 0
		for _, history in board.reports do
			local report
			for _, sample in history do
				if sample.observer == actor or now - sample.time >= 0.32 then
					report = sample
					break
				end
			end
			if not report then
				continue
			end
			local age = now - report.time
			local distance = report.node.travel[node]
			if distance and age < 8 then
				local confidence = if report.observer == actor then 1 else 0.78
				local predicted = report.node.pos + report.velocity * math.min(age + horizon, 1.25)
				local alignment = fade((predicted - node.pos).Magnitude, 40)
				local evidence = (0.65 + 0.35 * alignment)
					* confidence
					* fade(age, 8)
					* fade(distance, 19 + (age + horizon) * 18)
				if clear > report.time + 0.25 then
					evidence *= unseen
				end
				contact = math.max(contact, evidence)
			end
		end
		for _, loss in board.losses do
			danger = math.max(danger, fade(now - loss.time, 6) * fade((loss.pos - node.pos).Magnitude, 44))
		end
		suspicion = math.max(suspicion, contact)
		field[node] = { unseen = unseen, contact = contact + danger * 0.45, danger = danger }
	end
	return field, suspicion
end

local function evaluate(node, field, m, actor, match, origin, now)
	local b = actor.brain
	local offset = node.pos - actor.root.Position
	local distance = offset.Magnitude
	local current = b.goal == node.pos
	if distance < 10 and not current or now < (b.failed[node] or 0) then
		return
	end
	local here = field[node]
	local contact, focus = here.contact, nil
	local discovery = 0
	-- Score the view from the destination at estimated arrival time.
	local travel = math.max(distance, (origin.travel[node] or distance) - (origin.pos - actor.root.Position).Magnitude)
	local eta = travel / 18
	local blend = math.min(eta / 2, 1)
	contact += (here.future - contact) * blend
	local bestView = 0
	for other, d in node.views do
		local info = field[other]
		local fit = 1 / (1 + math.abs(d - m.range) / 32)
		local opportunity = (info.contact + (info.future - info.contact) * blend) * fit
		discovery += info.unseen * fit
		contact = math.max(contact, opportunity)
		local attention = opportunity + 0.16 * info.unseen * fit
		if attention > bestView then
			bestView, focus = attention, other.pos
		end
	end
	local crowding = 0
	for _, ally in match.roster do
		if ally.side == actor.side and ally ~= actor and ally.alive then
			local destination = ally.brain and ally.brain.goal or ally.root.Position
			crowding += fade((destination - node.pos).Magnitude, 32)
		end
	end
	local localPos = node.pos - match.center
	local central = fade(math.abs(localPos.X), 84) * fade(math.abs(localPos.Z), 100)
	local advance = math.clamp(0.5 - localPos.X * actor.side / 112, 0, 1)
	local c = {
		node = node,
		focus = focus,
		current = current,
		distance = travel,
		contact = contact / (1 + eta * 0.15),
		danger = here.danger,
		discovery = math.min(discovery / 12, 1) * 0.55 + here.unseen * 0.45,
		homeDepth = math.clamp((localPos.X * actor.side - 24) / 56, 0, 1),
		traffic = (central * 0.6 + advance * 0.4) * (0.35 + here.unseen * 0.65),
		height = node.height / 8,
		crowding = math.min(crowding, 1.5),
		recent = fade(now - (b.visits[node] or -math.huge), 10),
		forward = b.velocity:Dot(offset.Unit),
		score = 0,
		breakdown = {},
	}
	for name, factor in Factors do
		if factor.weight ~= 0 then
			local points = factor.weight * factor.evaluate(c, m)
			c.breakdown[name] = points
			c.score += points
		end
	end
	return c
end

function Mind.choose(match, actor, now)
	local b = actor.brain
	local nodes = match.court
	local origin = Court.nearest(nodes, actor.root.Position)
	local board = team(match, actor.side)
	local field, suspicion = beliefs(nodes, board, actor, now, 0)
	local future = beliefs(nodes, board, actor, now, 2)
	for node, info in field do
		info.future = future[node].contact
	end
	local urgency = math.clamp((now - (b.seenAt or b.depart)) / 10, 0, 1)
	local confidence = math.clamp(0.55 + actor.streak * 0.1 - field[origin].danger * 0.4, 0, 1)
	local aggression = math.clamp(1 + confidence * 0.35 - b.profile.range / 60 + urgency * 0.25, 0, 1)
	local m = {
		confidence = confidence,
		range = b.profile.range,
		urgency = urgency,
		aggression = aggression,
		curiosity = 1 - suspicion * 0.55,
		caution = 1 - aggression * 0.7,
		suspicion = suspicion,
		commitment = 0.6 + fade(now - (b.started or now), 3) * 0.65,
	}
	local best
	local options = {}
	for _, node in nodes do
		local c = evaluate(node, field, m, actor, match, origin, now)
		if c then
			table.insert(options, c)
			if not best or c.score > best.score then
				best = c
			end
		end
	end
	b.plan = { state = m, field = field, options = options, best = best }
	b.review = now + 0.68 * b.pace
	return best
end

function Mind.blocked(b, now)
	if b.intent then
		b.failed[b.intent] = now + 8
	end
	b.goal, b.intent = nil, nil
end

return Mind
