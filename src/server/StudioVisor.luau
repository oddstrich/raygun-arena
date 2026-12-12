-- Studio-only snapshot. The client never receives the mutable brain or court graph.
return function(matches)
	local remote = Instance.new "RemoteFunction"
	remote.Name = "StudioBotVisor"
	remote.OnServerInvoke = function(player, name)
		local match = matches[player]
		if not match then
			return
		end
		for _, a in match.roster do
			if a == match.hero or a.name ~= name or not a.alive then
				continue
			end
			local b = a.brain
			local plan = b.plan
			local data = {
				mode = if b.target then "CONTACT" elseif b.cover then "COVER" elseif b.goal then "SEARCH" else "WATCH",
				goal = b.goal,
				cells = {},
				route = {},
			}
			if plan and plan.best then
				data.state = plan.state
				data.points = plan.best.breakdown
				for node, f in plan.field do
					table.insert(data.cells, { node.pos, f.unseen, f.contact })
				end
			end
			if b.goal then
				for i = b.index, #b.route do
					table.insert(data.route, b.route[i].Position)
				end
			end
			return data
		end
	end
	remote.Parent = game:GetService "ReplicatedStorage"
end
