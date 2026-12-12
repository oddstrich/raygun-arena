-- Each consideration returns points. Remove a row or set its weight to zero
-- to disable it. Keep scorers pure so their order has no effect.
return {
	home = {
		weight = -21,
		evaluate = function(c)
			return c.homeDepth * (1 - math.min(1, c.contact * 2))
		end,
	},
	contact = {
		weight = 45,
		evaluate = function(c, m)
			return c.contact * (0.65 + m.urgency * 0.6 + m.aggression * 0.3)
		end,
	},
	discovery = {
		weight = 26,
		evaluate = function(c, m)
			return c.discovery * m.curiosity
		end,
	},
	traffic = {
		weight = 16,
		evaluate = function(c, m)
			return c.traffic * (1 + m.urgency)
		end,
	},
	elevation = {
		weight = 12,
		evaluate = function(c, m)
			return c.height * m.range / 40
		end,
	},
	danger = {
		weight = -16,
		evaluate = function(c, m)
			return c.danger * m.caution
		end,
	},
	crowding = {
		weight = -22,
		evaluate = function(c, m)
			return c.crowding * (1 - m.urgency * 0.4)
		end,
	},
	repetition = {
		weight = -32,
		evaluate = function(c)
			return c.recent
		end,
	},
	travel = {
		weight = -0.24,
		evaluate = function(c, m)
			return c.distance * (1 - m.urgency * 0.35)
		end,
	},
	momentum = {
		weight = 6,
		evaluate = function(c)
			return c.forward
		end,
	},
	commitment = {
		weight = 13,
		evaluate = function(c, m)
			return if c.current then m.commitment else 0
		end,
	},
}
