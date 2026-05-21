local Loader = {}

function Loader.Start(modules: { ModuleScript }, context: any?)
	local loadedModules = {}

	for _, module in modules do
		local loadedModule = require(module)
		table.insert(loadedModules, {
			instance = module,
			module = loadedModule,
		})
	end

	for _, loadedModule in loadedModules do
		local init = loadedModule.module.Init
		if type(init) == "function" then
			init(context)
		end
	end

	for _, loadedModule in loadedModules do
		local start = loadedModule.module.Start
		if type(start) == "function" then
			start(context)
		end
	end

	return loadedModules
end

return Loader
