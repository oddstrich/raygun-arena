-- Run in Studio Server during solo play. Run again to remove.
local selected = "kiwiDash"
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsRunning())
local server = game.ServerScriptService
local old = server:FindFirstChild "BotInspector"
if old then
	old:Destroy()
	local overlay = workspace:FindFirstChild "BotOverlay"
	if overlay then
		overlay:Destroy()
	end
	return "Inspector off"
end
local runner = Instance.new "Script"
runner.Name = "BotInspector"
runner:SetAttribute("Selected", selected)
runner.Source = [==[
local mind=require(game.ServerScriptService.Server.BotMind)
local overlay=Instance.new("Folder")
overlay.Name="BotOverlay"
overlay.Parent=workspace
local function dot(pos,color,size)
 local part=Instance.new("Part")
 part.Anchored=true
 part.CanCollide=false
 part.CanTouch=false
 part.CanQuery=false
 part.Material=Enum.Material.Neon
 part.Shape=Enum.PartType.Ball
 part.Size=Vector3.one*size
 part.Position=pos
 part.Color=color
 part.Parent=overlay
 return part
end
while task.wait(0.4) do
 overlay:ClearAllChildren()
 for model,b in mind.inspect do
  if not model.Parent or model.Name~=script:GetAttribute("Selected") or not model:HasTag("ArenaFighter") then continue end
  local plan=b.plan
  if not plan or not plan.best or not b.goal then continue end
  for node,f in plan.field do
   local color=Color3.fromRGB(59,109,143):Lerp(Color3.fromRGB(245,206,81),f.unseen):Lerp(Color3.fromRGB(255,46,75),math.min(1,f.contact*1.6))
   dot(node.pos-Vector3.yAxis*2,color,1.4)
  end
  local green=Color3.fromRGB(69,255,148)
  for i=b.index,#b.route do dot(b.route[i].Position+Vector3.yAxis,green,0.65) end
  local goal=dot(b.goal,green,2)
  local ui=Instance.new("BillboardGui")
  ui.Size=UDim2.fromOffset(300,130)
  ui.StudsOffset=Vector3.yAxis*5
  ui.AlwaysOnTop=true
  ui.Adornee=goal
  ui.Parent=goal
  local label=Instance.new("TextLabel")
  label.Size=UDim2.fromScale(1,1)
  label.BackgroundColor3=Color3.fromRGB(14,23,38)
  label.BackgroundTransparency=0.15
  label.TextColor3=Color3.new(1,1,1)
  label.TextWrapped=true
  label.TextSize=14
  local state=plan.state
  local lines={string.format("%s   •   %.1f points",model.Name,plan.best.score),string.format("Urgency %.2f    Suspicion %.2f",state.urgency,state.suspicion)}
  local scores={}
  for name,value in plan.best.breakdown do table.insert(scores,string.format("%s %+.1f",name,value)) end
  table.sort(scores)
  label.Text=table.concat(lines,"\n").."\n"..table.concat(scores,"   ")
  label.Parent=ui
  break
 end
end
]==]
runner.Parent = server
return "Inspecting " .. selected
