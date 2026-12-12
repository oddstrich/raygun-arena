local physics = game:GetService "PhysicsService"
local Body = {}
local size = Vector3.new(5.3, 6.2, 4.6)

function Body.init()
	for _, name in { "ArenaBody", "ArenaCorpse", "ArenaShot", "ArenaTarget" } do
		if not physics:IsCollisionGroupRegistered(name) then
			physics:RegisterCollisionGroup(name)
		end
	end
	for _, group in { "Default", "ArenaBody", "ArenaCorpse", "ArenaTarget" } do
		physics:CollisionGroupSetCollidable(group, "ArenaTarget", false)
	end
	for _, group in { "ArenaBody", "ArenaCorpse" } do
		physics:CollisionGroupSetCollidable(group, "ArenaShot", false)
		physics:CollisionGroupSetCollidable(group, "ArenaCorpse", false)
	end
end

function Body.attach(a)
	a.hum.BreakJointsOnDeath = false
	local box = Instance.new "Part"
	box.Name = "ArenaHitbox"
	box.Size = size
	box.CFrame = a.root.CFrame
	box.Transparency = 1
	box.Massless = true
	box.CanCollide = false
	box.CanTouch = false
	box.CanQuery = true
	box.CollisionGroup = "ArenaTarget"
	local weld = Instance.new("WeldConstraint", box)
	weld.Part0 = a.root
	weld.Part1 = box
	box.Parent = a.model
	a.box = box
	local function assign(part)
		if part:IsA "BasePart" and part ~= box then
			part.CollisionGroup = "ArenaBody"
		end
	end
	for _, part in a.model:GetDescendants() do
		assign(part)
	end
	a.listener = a.model.DescendantAdded:Connect(assign)
end

function Body.drop(a)
	a.listener:Disconnect()
	a.box:Destroy()
	if a.turn then
		a.turn:Destroy()
	end
	if a.track then
		a.track:Stop(0)
	end
	local root = a.root
	if not root:IsDescendantOf(workspace) then
		return
	end
	if root:CanSetNetworkOwnership() then
		root:SetNetworkOwner(nil)
	end
	local velocity = a.momentum or root.AssemblyLinearVelocity
	local kick = (a.impact or Vector3.zero) * 12 + Vector3.yAxis * 6
	for _, part in a.model:GetDescendants() do
		if part:IsA "AnimationConstraint" then
			-- Upgraded avatars already have limb sockets, but no socket at the root.
			if part.Name == "Root" then
				local weld = Instance.new "WeldConstraint"
				weld.Part0 = root
				weld.Part1 = a.model:FindFirstChild "LowerTorso" or a.model:FindFirstChild "Torso"
				weld.Parent = root
			end
			part.Enabled = false
		elseif part:IsA "Motor6D" and part.Part0 and part.Part1 and part.Part0 ~= root and part.Part1 ~= root then
			local left = Instance.new("Attachment", part.Part0)
			local right = Instance.new("Attachment", part.Part1)
			left.CFrame = part.C0
			right.CFrame = part.C1
			local socket = Instance.new "BallSocketConstraint"
			socket.Attachment0 = left
			socket.Attachment1 = right
			socket.LimitsEnabled = true
			socket.UpperAngle = if part.Name == "Neck" then 35 else 80
			socket.TwistLimitsEnabled = true
			socket.TwistLowerAngle = -45
			socket.TwistUpperAngle = 45
			socket.Parent = part.Part0
			part.Enabled = false
		elseif part:IsA "BasePart" then
			part.CollisionGroup = "ArenaCorpse"
			part.CanTouch = false
			part.CanCollide = part.Parent == a.model and part ~= root
			if part.CanCollide then
				local pass = Instance.new "PathfindingModifier"
				pass.PassThrough = true
				pass.Parent = part
			else
				part.CanQuery = false
			end
		end
	end
	for _, part in a.model:GetChildren() do
		if part:IsA "BasePart" then
			part.AssemblyLinearVelocity = velocity
		end
	end
	root:ApplyImpulseAtPosition(kick * root.AssemblyMass, root.Position + Vector3.yAxis * 0.75)
end
return Body
