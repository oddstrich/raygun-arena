local fs = require "@lune/fs"
local luau = require "@lune/luau"
local roblox = require "@lune/roblox"
local V = roblox.Vector3.new
local Arena = luau.load(
	fs.readFile "src/server/Arena.luau",
	{
		environment = { Vector3 = roblox.Vector3, CFrame = {
			lookAlong = function(p, d)
				return roblox.CFrame.lookAt(p, p + d)
			end,
		} },
		injectGlobals = true,
	}
)()
luau.compile(fs.readFile "src/server/Services/DeathmatchService.luau")
math.randomseed(42)
for _, side in { -1, 1 } do
	for _ = 1, 100 do
		local actor = { side = side }
		local m = { center = V(350, 40, 700), roster = { actor } }
		local function add(team, x, z)
			local a = { side = team, alive = true, root = { Position = m.center + V(x * side, 3, z) } }
			table.insert(m.roster, a)
			return a
		end
		local function pick()
			local cf = Arena.spawnPoint(m, actor)
			local p = cf.Position - m.center
			assert(cf.LookVector.X * p.X < 0)
			return p.X * side, p.Z
		end
		add(-side, 78, 0).alive = false
		assert(pick() == 78)
		add(-side, 70, 45)
		add(-side, 65, 30)
		add(-side, -78, 0)
		local x, z = pick()
		assert(x == 78 and z < 0)
		add(-side, 70, -40)
		assert(pick() == -78)
		m.roster = { actor }
		for i = 1, 4 do
			local a, b = pick()
			for _, ally in m.roster do
				if ally ~= actor then
					assert(math.abs(ally.root.Position.Z - m.center.Z - b) >= 16)
				end
			end
			add(side, a, b)
		end
	end
end
print "Spawn checks passed"
