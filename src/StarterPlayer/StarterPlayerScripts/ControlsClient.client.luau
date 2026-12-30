--!strict
-- ControlsClient.client.luau
-- Revisado:
-- - ContextActionService de alta prioridade nas Setinhas (↑ ← → ↓) sem conflito com andar/câmera nem troca no meio do diálogo!
-- - Dash/Esquiva suave via LinearVelocity horizontal (sem ser travado pelo atrito do Humanoid!) + cooldown por personagem!
-- - Proteção dupla (DialogueOpen + DialogueClosedAt) impedindo ataque acidental no clique que fecha o diálogo!
-- - Tecla [M] para abrir/fechar o Mapa dos Reinos dos Sonhos!

local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local sharedFolder = ReplicatedStorage:WaitForChild("Shared")
sharedFolder:WaitForChild("GameConfig")
sharedFolder:WaitForChild("Remotes")
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer

local reqSwitch = Remotes.Get("RequestSwitchCharacter")
local reqAttack = Remotes.Get("RequestAttack")

local lastDashByChar: { [string]: number } = {}

-- Desativa "Reiniciar Personagem" e Backpack (nenhum Tool usado -> libera atalhos 1/2 e evita soft-lock!)
task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		if ok then break end
		task.wait(0.5)
	end
end)

-- Protege o Humanoid controlado localmente contra Dead/Ragdoll/FallingDown ao assumir qualquer personagem do time!
local function hardenClientCharacter(char: Model)
	local hum = char:WaitForChild("Humanoid", 5)
	if hum and hum:IsA("Humanoid") then
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	end
end

player.CharacterAdded:Connect(hardenClientCharacter)
if player.Character then
	task.spawn(hardenClientCharacter, player.Character)
end

-- Mapeamento das 4 setas do teclado (e atalhos 1/2) para os slots do time
local SWITCH_KEY_TO_CHAR: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Up] = "Hadassa",
	[Enum.KeyCode.Left] = "Ozzy",
	[Enum.KeyCode.One] = "Hadassa",
	[Enum.KeyCode.Two] = "Ozzy",
	-- [Enum.KeyCode.Right] = Slot 3 (desbloqueado no Capítulo 2!)
	-- [Enum.KeyCode.Down] = Slot 4 (desbloqueado no Capítulo 2!)
}

-- Alta prioridade garante que as setas SEMPRE troquem o personagem e nunca façam andar/girar câmera!
ContextActionService:BindActionAtPriority(
	"HadassaRPG_ArrowSwitch",
	function(_actionName: string, inputState: Enum.UserInputState, inputObject: InputObject)
		local blocked = player:GetAttribute("DialogueOpen") == true or player:GetAttribute("MapOpen") == true
		if inputState == Enum.UserInputState.Begin and not blocked then
			local targetChar = SWITCH_KEY_TO_CHAR[inputObject.KeyCode]
			if targetChar then
				reqSwitch:FireServer(targetChar)
			end
		end
		return Enum.ContextActionResult.Sink
	end,
	false,
	Enum.ContextActionPriority.High.Value + 50,
	Enum.KeyCode.Up,
	Enum.KeyCode.Left,
	Enum.KeyCode.Right,
	Enum.KeyCode.Down,
	Enum.KeyCode.One,
	Enum.KeyCode.Two
)

-- Mira via Raycast moderno ignorando PartyFolder e Farol de Objetivo (nunca trava em barreiras invisíveis!)
local function getAimPosition(): Vector3
	local camera = workspace.CurrentCamera
	if camera then
		local mouseLoc = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(mouseLoc.X, mouseLoc.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ignoreList: { Instance } = {}
		local partyFolder = workspace:FindFirstChild("PartyFolder")
		if partyFolder then table.insert(ignoreList, partyFolder) end
		local beacon = workspace:FindFirstChild("ObjectiveBeacon")
		if beacon then table.insert(ignoreList, beacon) end
		params.FilterDescendantsInstances = ignoreList
		local result = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
		if result then
			return result.Position
		end
	end
	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if root then
		return root.Position + root.CFrame.LookVector * 12
	end
	return Vector3.zero
end

local function performLocalDash()
	local char = player.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end

	local charId = (char:GetAttribute("CharId") :: string?) or "Active"
	local now = os.clock()
	local lastDash = lastDashByChar[charId] or 0
	if now - lastDash < GameConfig.Combat.DashCooldown then return end
	lastDashByChar[charId] = now

	local moveDir = hum.MoveDirection
	local flatMove = Vector3.new(moveDir.X, 0, moveDir.Z)
	local flatLook = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	local dashDir = if flatMove.Magnitude > 0.1 then flatMove.Unit elseif flatLook.Magnitude > 0.1 then flatLook.Unit else Vector3.new(0, 0, 1)

	-- Impulso horizontal suave via LinearVelocity (mantém gravidade Y natural e vence atrito do Humanoid!)
	local oldDash = root:FindFirstChild("DashVelocity")
	if oldDash then oldDash:Destroy() end
	local att = root:FindFirstChild("DashAttachment") :: Attachment?
	if not att then
		att = Instance.new("Attachment")
		att.Name = "DashAttachment"
		att.Parent = root
	end

	local lv = Instance.new("LinearVelocity")
	lv.Name = "DashVelocity"
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxAxesForce = Vector3.new(50000, 0, 50000)
	lv.VectorVelocity = Vector3.new(dashDir.X * 52, 0, dashDir.Z * 52)
	lv.Parent = root
	Debris:AddItem(lv, 0.16)

	-- Brilho visual de esquiva na cor do personagem ativo (Verde-menta na Hadassa, Vermelho-neve no Ozzy!)
	local burst = Instance.new("ParticleEmitter")
	if charId == "Ozzy" then
		burst.Color = ColorSequence.new(Color3.fromRGB(245, 70, 85), Color3.fromRGB(255, 255, 255))
	else
		burst.Color = ColorSequence.new(Color3.fromRGB(115, 250, 185), Color3.fromRGB(255, 255, 255))
	end
	burst.Rate = 0
	burst.Size = NumberSequence.new(0.6, 0.1)
	burst.Speed = NumberRange.new(4, 9)
	burst.Lifetime = NumberRange.new(0.25, 0.45)
	burst.Parent = root
	burst:Emit(18)
	Debris:AddItem(burst, 0.6)

	-- Avisa o servidor para conceder i-frames reais (0.5s de invulnerabilidade!)
	reqAttack:FireServer("Dash", root.Position)
end

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.M and player:GetAttribute("DialogueOpen") ~= true then
		player:SetAttribute("ToggleMapRequest", os.clock())
		return
	end
	-- Não dispara ataques enquanto diálogo ou mapa estiverem abertos nem no mesmo clique que fechou o diálogo!
	if player:GetAttribute("DialogueOpen") == true or player:GetAttribute("MapOpen") == true then return end
	local closedAt = (player:GetAttribute("DialogueClosedAt") :: number?) or 0
	if os.clock() - closedAt < 0.18 then return end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		reqAttack:FireServer("Basic", getAimPosition())
	elseif input.KeyCode == Enum.KeyCode.Q then
		reqAttack:FireServer("SkillQ", getAimPosition())
	elseif input.KeyCode == Enum.KeyCode.E then
		reqAttack:FireServer("SkillE", getAimPosition())
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		performLocalDash()
	end
end)
