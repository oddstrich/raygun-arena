local RunService = game:GetService "RunService"

local Flags = {
	Development = RunService:IsStudio(),
	LogAtomSync = false,
}

return Flags
