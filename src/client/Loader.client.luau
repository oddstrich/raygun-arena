if game:IsLoaded() == false then
	game.Loaded:Wait()
end

for _, instance in ipairs(game.ReplicatedFirst:GetDescendants()) do
	if instance.ClassName ~= "ModuleScript" then
		continue
	end
	_G[instance.Name] = require(instance)
end

for _, value in pairs(_G) do
	if typeof(value) ~= "table" then
		continue
	end
	if value.Init == nil then
		continue
	end

	value.Init()
end

for _, value in pairs(_G) do
	if typeof(value) ~= "table" then
		continue
	end
	if value.Start == nil then
		continue
	end

	value.Start()
end
