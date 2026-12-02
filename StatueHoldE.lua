-- StatueHoldE.lua  -  standalone "hold E on the dungeon statues"
-- Taken from ForgeTools (holdNearestPrompt). Nothing else from ForgeTools is in here.
--
-- What it does: inside a dungeon run, on the statue steps (PillarCharge / PillarCore / Activate),
-- it holds E on the nearest statue prompt that is in reach. Lion-puzzle prompts are left alone.
-- By default it does not move you; walk near a statue and it does the hold.
--
-- F7 = on/off.  Run the script again = the old copy stops and a fresh one starts.

local WALK_TO_STATUE = false -- true = also walk to the nearest statue (normal walking, no teleport)
local TOGGLE_KEY = Enum.KeyCode.F7

local Players = game:GetService('Players')
local UIS = game:GetService('UserInputService')
local RS = game:GetService('ReplicatedStorage')
local LocalPlayer = Players.LocalPlayer

-- stop an older copy
if _G.StatueHoldE and _G.StatueHoldE.stop then
	pcall(_G.StatueHoldE.stop)
end
local me = { on = true, alive = true }
_G.StatueHoldE = me

local STEP_KINDS = { PillarCharge = true, PillarCore = true, Activate = true }

local DUN
pcall(function()
	DUN = require(RS.Shared.Data.Dungeon)
end)

local function stepKind()
	local name = workspace:GetAttribute('DungeonRun')
	if not name then
		return nil
	end
	local n = tonumber(workspace:GetAttribute('DungeonStep')) or 0
	local cfg = DUN and DUN.Dungeons and DUN.Dungeons[name]
	local st = cfg and cfg.Steps and cfg.Steps[n]
	return st and st.Type or '?'
end

local function posOf(x)
	if not x then
		return nil
	end
	if x:IsA('BasePart') then
		return x.Position
	elseif x:IsA('Attachment') then
		return x.WorldPosition
	elseif x:IsA('Model') then
		local ok, cf = pcall(x.GetPivot, x)
		return ok and cf.Position or nil
	end
	return nil
end

local function root()
	local c = LocalPlayer.Character
	local hrp = c and c:FindFirstChild('HumanoidRootPart')
	local hum = c and c:FindFirstChildOfClass('Humanoid')
	if hrp and hum and hum.Health > 0 then
		return hrp, hum
	end
end

local tries = setmetatable({}, { __mode = 'k' }) -- prompts already pressed: try others first

local function nearestStatue(hrp)
	local lv = workspace:FindFirstChild('RaidLevels')
	if not lv then
		return nil
	end
	local target = workspace:GetAttribute('DungeonTarget')
	local from = typeof(target) == 'Vector3' and target or hrp.Position
	local best, bestD
	for _, d in ipairs(lv:GetDescendants()) do
		if d:IsA('ProximityPrompt') and d.Enabled and d.Name ~= 'DungeonLion' then
			local pp = posOf(d.Parent)
			if pp then
				local dd = (pp - from).Magnitude + (tries[d] or 0) * 15
				if not bestD or dd < bestD then
					best, bestD = d, dd
				end
			end
		end
	end
	return best
end

local function holdE(p)
	tries[p] = (tries[p] or 0) + 1
	local ok = false
	if fireproximityprompt then
		ok = pcall(fireproximityprompt, p)
	end
	if not ok then
		pcall(function()
			p:InputHoldBegin()
			task.wait((tonumber(p.HoldDuration) or 0) + 0.2)
			p:InputHoldEnd()
		end)
	end
end

local conn = UIS.InputBegan:Connect(function(input, gp)
	if gp or input.KeyCode ~= TOGGLE_KEY then
		return
	end
	me.on = not me.on
	print('[StatueHoldE] ' .. (me.on and 'ON' or 'OFF'))
end)

function me.stop()
	me.alive = false
	pcall(function()
		conn:Disconnect()
	end)
end

task.spawn(function()
	print('[StatueHoldE] running - F7 toggles')
	while me.alive do
		task.wait(0.3)
		if me.on and STEP_KINDS[stepKind() or ''] then
			local hrp, hum = root()
			local p = hrp and nearestStatue(hrp)
			if p then
				local pp = posOf(p.Parent)
				local reach = math.max(4, (tonumber(p.MaxActivationDistance) or 10) - 2)
				local dist = (pp - hrp.Position).Magnitude
				if dist <= reach then
					local label = (p.ObjectText ~= '' and p.ObjectText) or p.Parent.Name
					print(('[StatueHoldE] holding E at %s'):format(label))
					holdE(p)
					task.wait(0.3)
				elseif WALK_TO_STATUE then
					hum:MoveTo(pp)
				end
			end
		end
	end
end)
