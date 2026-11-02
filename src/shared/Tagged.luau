--- Tag observers built on GetTagged and the instance added/removed signals.
---
--- `CollectionService:CreateCollection` is still a Studio beta and can't ship,
--- so these cover the selectors we relied on it for:
---   `.Tag`                  -> Tagged.observe(tag, ...)
---   `.Tag > BasePart#Name`  -> Tagged.observeChildPart(tag, name, ...)
---   `.Tag >> BasePart#Name` -> Tagged.observeDescendantPart(tag, name, ...)
---
--- Each callback fires at most once per add/remove, existing instances
--- included. Every observer returns a function that stops observing.

local CollectionService = game:GetService("CollectionService")

type Callback<T> = (T) -> ()

local Tagged = {}

--- Only instances under Workspace count: GetTagged also returns templates
--- parked in ServerStorage/ReplicatedStorage (e.g. the master TycoonKit), and
--- those must not get live zones or workers.
function Tagged.observe(tag: string, onAdded: Callback<Instance>, onRemoved: Callback<Instance>?): () -> ()
	local tracked: { [Instance]: true } = {}
	local ancestryConnections: { [Instance]: RBXScriptConnection } = {}

	local function sync(instance: Instance)
		local inWorkspace = instance:IsDescendantOf(workspace)
		if inWorkspace and not tracked[instance] then
			tracked[instance] = true
			onAdded(instance)
		elseif not inWorkspace and tracked[instance] then
			tracked[instance] = nil
			if onRemoved then onRemoved(instance) end
		end
	end

	local function watch(instance: Instance)
		if ancestryConnections[instance] then return end
		ancestryConnections[instance] = instance.AncestryChanged:Connect(function()
			sync(instance)
		end)
		sync(instance)
	end

	local addedConnection = CollectionService:GetInstanceAddedSignal(tag):Connect(watch)
	local removedConnection = CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
		local connection = ancestryConnections[instance]
		if connection then connection:Disconnect() end
		ancestryConnections[instance] = nil
		if not tracked[instance] then return end
		tracked[instance] = nil
		if onRemoved then onRemoved(instance) end
	end)
	for _, instance in CollectionService:GetTagged(tag) do
		watch(instance)
	end

	return function()
		addedConnection:Disconnect()
		removedConnection:Disconnect()
		for _, connection in ancestryConnections do connection:Disconnect() end
		table.clear(ancestryConnections)
		table.clear(tracked)
	end
end

local function observeNamedParts(
	tag: string,
	name: string,
	recursive: boolean,
	onAdded: Callback<BasePart>,
	onRemoved: Callback<BasePart>?
): () -> ()
	-- Part -> the tagged ancestor it was found under, so removing the ancestor
	-- can clean up its parts even after Destroy has unparented them.
	local parts: { [BasePart]: Instance } = {}
	local ancestorConnections: { [Instance]: { RBXScriptConnection } } = {}

	local function removePart(part: Instance)
		if not parts[part :: BasePart] then return end
		parts[part :: BasePart] = nil
		if onRemoved then onRemoved(part :: BasePart) end
	end

	return Tagged.observe(tag, function(ancestor)
		local function addPart(instance: Instance)
			if instance.Name ~= name or not instance:IsA("BasePart") or parts[instance] then return end
			parts[instance] = ancestor
			onAdded(instance)
		end

		if recursive then
			ancestorConnections[ancestor] = {
				ancestor.DescendantAdded:Connect(addPart),
				ancestor.DescendantRemoving:Connect(removePart),
			}
			for _, descendant in ancestor:GetDescendants() do addPart(descendant) end
		else
			ancestorConnections[ancestor] = {
				ancestor.ChildAdded:Connect(addPart),
				ancestor.ChildRemoved:Connect(removePart),
			}
			for _, child in ancestor:GetChildren() do addPart(child) end
		end
	end, function(ancestor)
		for _, connection in ancestorConnections[ancestor] or {} do connection:Disconnect() end
		ancestorConnections[ancestor] = nil
		for part, owner in parts do
			if owner == ancestor then removePart(part) end
		end
	end)
end

--- BaseParts named `name` that are direct children of a `tag`-tagged instance.
function Tagged.observeChildPart(tag: string, name: string, onAdded: Callback<BasePart>, onRemoved: Callback<BasePart>?): () -> ()
	return observeNamedParts(tag, name, false, onAdded, onRemoved)
end

--- BaseParts named `name` anywhere under a `tag`-tagged instance.
function Tagged.observeDescendantPart(tag: string, name: string, onAdded: Callback<BasePart>, onRemoved: Callback<BasePart>?): () -> ()
	return observeNamedParts(tag, name, true, onAdded, onRemoved)
end

return Tagged
