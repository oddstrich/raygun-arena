local RunService = game:GetService "RunService"

local Flags = {
	Development = RunService:IsStudio(),
	LogSignalSync = false,
}

return Flags
