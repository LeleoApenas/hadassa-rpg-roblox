--!strict
-- MapBuilder.luau
-- Constrói o Quarto Verde Aconchegante da Hadassa (iluminação quente interna, janela noturna nevada)
-- e a Vila Natalina Alpina do Rock à Noite (materiais PBR 2022: Snow, WoodPlanks, Cobblestone, RoofShingles,
-- LeafyGrass e Rock; chalés alpinos de 2 andares com varanda, vigas e luzes âmbar douradas pintando a neve;
-- postes de lampião, montanhas nevadas gigantes e chalés iluminados nas encostas ao fundo!).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local MapBuilder = {}

local function makePart(props: {
	Name: string?,
	Size: Vector3,
	CFrame: CFrame?,
	Position: Vector3?,
	Color: Color3,
	Material: Enum.Material?,
	Anchored: boolean?,
	CanCollide: boolean?,
	CanQuery: boolean?,
	CastShadow: boolean?,
	Transparency: number?,
	Shape: Enum.PartType?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name or "Part"
	p.Size = props.Size
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Anchored = if props.Anchored ~= nil then props.Anchored else true
	p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
	p.Transparency = props.Transparency or 0
	p.CastShadow = if props.CastShadow ~= nil then props.CastShadow else true
	-- Peças 100% invisíveis (paredes de limite, emissor de neve) nunca bloqueiam raycast de mira!
	p.CanQuery = if props.CanQuery ~= nil then props.CanQuery else (p.Transparency < 1)
	if props.Shape then
		p.Shape = props.Shape
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

local function makeWedge(
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	parent: Instance,
	material: Enum.Material?,
	canCollide: boolean?,
	castShadow: boolean?
): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = material or Enum.Material.SmoothPlastic
	w.Anchored = true
	w.CanCollide = if canCollide ~= nil then canCollide else false
	w.CanQuery = false
	w.CanTouch = false
	w.CastShadow = if castShadow ~= nil then castShadow else true
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Parent = parent
	return w
end

local function addWarmLight(parent: Instance, color: Color3, brightness: number, range: number, shadows: boolean?): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = if shadows ~= nil then shadows else false
	light.Parent = parent
	return light
end

local function addPrompt(parent: Instance, actionText: string, objectText: string, key: Enum.KeyCode?): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.KeyboardKeyCode = key or Enum.KeyCode.F
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	return prompt
end

function MapBuilder.SetVillageMood(isPurified: boolean)
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmo.Parent = Lighting
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
	cc.Parent = Lighting

	local tweenInfo = TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	if isPurified then
		-- Noite alpina estrelada e cristalina — luzes douradas dos chalés brilhando na neve azulada!
		TweenService:Create(Lighting, tweenInfo, {
			Brightness = 1.7,
			ClockTime = 19.6,
			Ambient = Color3.fromRGB(60, 68, 92),
			OutdoorAmbient = Color3.fromRGB(94, 114, 152),
		}):Play()
		TweenService:Create(atmo, tweenInfo, {
			Density = 0.17,
			Offset = 0.35,
			Haze = 0.85,
			Glare = 0.22,
			Color = Color3.fromRGB(136, 172, 222),
			Decay = Color3.fromRGB(54, 76, 122),
		}):Play()
		TweenService:Create(cc, tweenInfo, {
			Saturation = 0.22,
			Contrast = 0.07,
			Brightness = 0.05,
			TintColor = Color3.fromRGB(255, 249, 240),
		}):Play()
	else
		-- Noite alpina com névoa mística roxo-azulada dos esporos (contraste forte com as janelas âmbar!)
		TweenService:Create(Lighting, tweenInfo, {
			Brightness = 1.32,
			ClockTime = 20.3,
			Ambient = Color3.fromRGB(48, 48, 70),
			OutdoorAmbient = Color3.fromRGB(70, 76, 114),
		}):Play()
		TweenService:Create(atmo, tweenInfo, {
			Density = 0.27,
			Offset = 0.22,
			Haze = 1.45,
			Glare = 0.1,
			Color = Color3.fromRGB(108, 104, 154),
			Decay = Color3.fromRGB(48, 52, 88),
		}):Play()
		TweenService:Create(cc, tweenInfo, {
			Saturation = 0.16,
			Contrast = 0.08,
			Brightness = 0.02,
			TintColor = Color3.fromRGB(246, 242, 255),
		}):Play()
	end
end

function MapBuilder.SetupLighting()
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.3
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 0.55
	Lighting.ColorShift_Top = Color3.fromRGB(135, 155, 205)

	local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	sky.StarCount = 3500
	sky.CelestialBodiesShown = true
	sky.MoonAngularSize = 14
	sky.Parent = Lighting

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	bloom.Intensity = 0.56
	bloom.Size = 24
	bloom.Threshold = 1.02
	bloom.Parent = Lighting

	MapBuilder.SetVillageMood(false)
end

-- Pinheiro alpino escuro (LeafyGrass + camadas grossas de Snow PBR!)
local function buildPineTree(parent: Instance, pos: Vector3, scale: number?, withGuitars: boolean?, isBackdrop: boolean?)
	local s = scale or 1
	local collide = not (isBackdrop == true)
	local tree = Instance.new("Model")
	tree.Name = if withGuitars then "CentralGuitarChristmasTree" else "AlpineChristmasPine"
	tree.Parent = parent

	makePart({
		Name = "Trunk",
		Size = Vector3.new(2.2 * s, 6 * s, 2.2 * s),
		Position = pos + Vector3.new(0, 3 * s, 0),
		Color = Color3.fromRGB(72, 46, 30),
		Material = Enum.Material.Wood,
		CanCollide = collide,
		CanQuery = collide,
		Parent = tree,
	})

	local leafColors = {
		Color3.fromRGB(22, 62, 46),
		Color3.fromRGB(28, 76, 56),
		Color3.fromRGB(36, 92, 66),
		Color3.fromRGB(44, 108, 76),
	}
	local widths = { 10.4 * s, 8.2 * s, 6.0 * s, 3.8 * s }
	local heights = { 6.6 * s, 10.4 * s, 13.8 * s, 16.6 * s }
	local bulbColors = {
		Color3.fromRGB(255, 205, 95),
		Color3.fromRGB(255, 88, 92),
		Color3.fromRGB(100, 225, 255),
		Color3.fromRGB(255, 232, 130),
	}

	for i = 1, 4 do
		makePart({
			Name = "Leaves" .. i,
			Size = Vector3.new(widths[i], 3.8 * s, widths[i]),
			Position = pos + Vector3.new(0, heights[i], 0),
			Color = leafColors[i],
			Material = Enum.Material.LeafyGrass,
			CanCollide = collide,
			CanQuery = collide,
			Parent = tree,
		})
		makePart({
			Name = "SnowCap" .. i,
			Size = Vector3.new(widths[i] * 0.94, 0.72 * s, widths[i] * 0.94),
			Position = pos + Vector3.new(0, heights[i] + 2.0 * s, 0),
			Color = Color3.fromRGB(232, 242, 255),
			Material = Enum.Material.Snow,
			CanCollide = false,
			CanQuery = false,
			Parent = tree,
		})

		if not isBackdrop then
			for angle = 0, 270, 90 do
				local rad = math.rad(angle + i * 35)
				local r = widths[i] * 0.52
				makePart({
					Name = "LightBulb",
					Size = Vector3.new(0.72 * s, 0.72 * s, 0.72 * s),
					Position = pos + Vector3.new(math.cos(rad) * r, heights[i] - 0.35 * s, math.sin(rad) * r),
					Color = bulbColors[((i + angle) % #bulbColors) + 1],
					Material = Enum.Material.Neon,
					Shape = Enum.PartType.Ball,
					CanCollide = false,
					CanQuery = false,
					Parent = tree,
				})
				-- Mini guitarras douradas na Árvore Central da Praça!
				if withGuitars and angle % 180 == 0 and i <= 3 then
					makePart({
						Name = "GoldMiniGuitar",
						Size = Vector3.new(0.65 * s, 1.75 * s, 0.28 * s),
						Position = pos + Vector3.new(math.cos(rad + 0.5) * r, heights[i], math.sin(rad + 0.5) * r),
						Color = Color3.fromRGB(255, 212, 72),
						Material = Enum.Material.Neon,
						CanCollide = false,
						CanQuery = false,
						Parent = tree,
					})
				end
			end
		end
	end

	if not isBackdrop then
		local star = makePart({
			Name = "Star",
			Size = Vector3.new(1.85 * s, 1.85 * s, 1.85 * s),
			Position = pos + Vector3.new(0, 19.6 * s, 0),
			Color = Color3.fromRGB(255, 224, 98),
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			CanCollide = false,
			CanQuery = false,
			Parent = tree,
		})
		if withGuitars then
			addWarmLight(star, Color3.fromRGB(255, 200, 95), 2.2, 38, false)
			local baseGlow = makePart({
				Name = "TreeWarmGlow",
				Size = Vector3.new(0.5, 0.5, 0.5),
				Position = pos + Vector3.new(0, 8 * s, 0),
				Color = Color3.new(1, 1, 1),
				Transparency = 1,
				CanCollide = false,
				CanQuery = false,
				Parent = tree,
			})
			addWarmLight(baseGlow, Color3.fromRGB(255, 182, 82), 1.8, 34, false)
		end
	end
end

-- Janela alpina iluminada com grade de madeira em cruz + parapeito nevado!
local function buildAlpineWindow(parent: Instance, winCF: CFrame, width: number, height: number)
	local timberColor = Color3.fromRGB(58, 36, 24)
	-- Vidro âmbar quentinho brilhando na noite
	makePart({
		Name = "WindowGlow",
		Size = Vector3.new(width, height, 0.22),
		CFrame = winCF,
		Color = Color3.fromRGB(255, 198, 92),
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Parent = parent,
	})
	-- Grade em cruz (mullions) + moldura externa de madeira escura
	makePart({ Name = "MullionV", Size = Vector3.new(0.18, height + 0.1, 0.34), CFrame = winCF, Color = timberColor, Material = Enum.Material.Wood, CanCollide = false, CanQuery = false, Parent = parent })
	makePart({ Name = "MullionH", Size = Vector3.new(width + 0.1, 0.18, 0.34), CFrame = winCF, Color = timberColor, Material = Enum.Material.Wood, CanCollide = false, CanQuery = false, Parent = parent })
	makePart({ Name = "FrameTop", Size = Vector3.new(width + 0.45, 0.26, 0.38), CFrame = winCF * CFrame.new(0, height * 0.5 + 0.1, 0), Color = timberColor, Material = Enum.Material.Wood, CanCollide = false, CanQuery = false, Parent = parent })
	makePart({ Name = "FrameBot", Size = Vector3.new(width + 0.55, 0.28, 0.52), CFrame = winCF * CFrame.new(0, -height * 0.5 - 0.12, 0.08), Color = timberColor, Material = Enum.Material.Wood, CanCollide = false, CanQuery = false, Parent = parent })
	-- Nevinhazinha acumulada no parapeito da janela
	makePart({ Name = "SillSnow", Size = Vector3.new(width + 0.4, 0.22, 0.45), CFrame = winCF * CFrame.new(0, -height * 0.5 + 0.06, 0.14), Color = Color3.fromRGB(236, 244, 255), Material = Enum.Material.Snow, CanCollide = false, CanQuery = false, Parent = parent })
end

-- Chalé Alpino de 2 Andares na Neve (Pedra + Madeira WoodPlanks + Vigas + Varanda + RoofShingles + Snow + Luz Âmbar!)
local function buildChalet(parent: Instance, pos: Vector3, yawDeg: number, roofColor: Color3, wallColor: Color3?, houseSign: string?): Part
	local chalet = Instance.new("Model")
	chalet.Name = "AlpineSnowChalet"
	chalet.Parent = parent

	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local timberDark = Color3.fromRGB(62, 38, 24)
	local upperWood = wallColor or Color3.fromRGB(116, 72, 44)

	-- 1. Térreo de Pedra Alpina (Cobblestone PBR) + Andar Superior de Madeira (WoodPlanks PBR)
	makePart({
		Name = "StoneBase",
		Size = Vector3.new(16.4, 4.6, 13.4),
		CFrame = cf * CFrame.new(0, 2.3, 0),
		Color = Color3.fromRGB(124, 120, 118),
		Material = Enum.Material.Cobblestone,
		Parent = chalet,
	})
	makePart({
		Name = "UpperWalls",
		Size = Vector3.new(16, 7.6, 13),
		CFrame = cf * CFrame.new(0, 8.4, 0),
		Color = upperWood,
		Material = Enum.Material.WoodPlanks,
		Parent = chalet,
	})

	-- Vigas estruturais de madeira escura nos cantos e entre andares
	for _, sx in ipairs({ -8.05, 8.05 }) do
		for _, sz in ipairs({ -6.55, 6.55 }) do
			makePart({
				Name = "CornerBeam",
				Size = Vector3.new(0.75, 12.2, 0.75),
				CFrame = cf * CFrame.new(sx, 6.1, sz),
				Color = timberDark,
				Material = Enum.Material.Wood,
				CanCollide = false,
				CanQuery = false,
				Parent = chalet,
			})
		end
	end
	makePart({
		Name = "FloorDividerBeam",
		Size = Vector3.new(16.7, 0.55, 13.7),
		CFrame = cf * CFrame.new(0, 4.65, 0),
		Color = timberDark,
		Material = Enum.Material.Wood,
		CanCollide = false,
		CanQuery = false,
		Parent = chalet,
	})

	-- 2. Varanda Alpina de Madeira no 2º Andar (cobre a entrada e brilha à noite!)
	makePart({
		Name = "BalconyDeck",
		Size = Vector3.new(14.6, 0.45, 2.5),
		CFrame = cf * CFrame.new(0, 5.95, 7.65),
		Color = Color3.fromRGB(92, 56, 34),
		Material = Enum.Material.WoodPlanks,
		CanCollide = false,
		CanQuery = false,
		Parent = chalet,
	})
	makePart({
		Name = "BalconyRailTop",
		Size = Vector3.new(14.6, 0.28, 0.28),
		CFrame = cf * CFrame.new(0, 7.5, 8.75),
		Color = timberDark,
		Material = Enum.Material.Wood,
		CanCollide = false,
		CanQuery = false,
		Parent = chalet,
	})
	makePart({
		Name = "BalconyRailSnow",
		Size = Vector3.new(14.4, 0.24, 0.36),
		CFrame = cf * CFrame.new(0, 7.72, 8.75),
		Color = Color3.fromRGB(236, 244, 255),
		Material = Enum.Material.Snow,
		CanCollide = false,
		CanQuery = false,
		Parent = chalet,
	})
	for _, bx in ipairs({ -7.0, -4.7, -2.35, 0, 2.35, 4.7, 7.0 }) do
		makePart({
			Name = "BalconyPost",
			Size = Vector3.new(0.24, 1.45, 0.24),
			CFrame = cf * CFrame.new(bx, 6.75, 8.75),
			Color = timberDark,
			Material = Enum.Material.Wood,
			CanCollide = false,
			CanQuery = false,
			Parent = chalet,
		})
	end

	-- 3. Telhado Alpino Inclinado (RoofShingles PBR + Camada Espessa de Snow PBR + Luzinhas Quentes!)
	makeWedge("RoofSlopeRight", Vector3.new(16.2, 5.6, 9.8), cf * CFrame.new(4.9, 14.9, 0) * CFrame.Angles(0, math.rad(-90), 0), roofColor, chalet, Enum.Material.RoofShingles, true, true)
	makeWedge("RoofSlopeLeft", Vector3.new(16.2, 5.6, 9.8), cf * CFrame.new(-4.9, 14.9, 0) * CFrame.Angles(0, math.rad(90), 0), roofColor, chalet, Enum.Material.RoofShingles, true, true)
	makeWedge("RoofSnowRight", Vector3.new(15.8, 5.4, 9.6), cf * CFrame.new(4.9, 15.55, 0) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(236, 244, 255), chalet, Enum.Material.Snow, false, false)
	makeWedge("RoofSnowLeft", Vector3.new(15.8, 5.4, 9.6), cf * CFrame.new(-4.9, 15.55, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(236, 244, 255), chalet, Enum.Material.Snow, false, false)

	local eaveColors = {
		Color3.fromRGB(255, 208, 105),
		Color3.fromRGB(255, 165, 78),
		Color3.fromRGB(255, 224, 132),
		Color3.fromRGB(255, 182, 85),
	}
	for i, xOff in ipairs({ -8.4, -5.6, -2.8, 0, 2.8, 5.6, 8.4 }) do
		local yOff = 12.1 + (1 - math.abs(xOff) / 9.8) * 5.4
		makePart({
			Name = "EaveBulb" .. i,
			Size = Vector3.new(0.54, 0.54, 0.54),
			CFrame = cf * CFrame.new(xOff, yOff, 8.0),
			Color = eaveColors[((i - 1) % #eaveColors) + 1],
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
			Parent = chalet,
		})
	end

	-- 4. Chaminé Rústica de Pedra com Fumaça Branca Subindo na Noite
	local chimney = makePart({
		Name = "Chimney",
		Size = Vector3.new(2.4, 5.6, 2.4),
		CFrame = cf * CFrame.new(4.8, 17.5, -3),
		Color = Color3.fromRGB(118, 112, 110),
		Material = Enum.Material.Cobblestone,
		Parent = chalet,
	})
	makePart({
		Name = "ChimneySnow",
		Size = Vector3.new(2.6, 0.45, 2.6),
		CFrame = cf * CFrame.new(4.8, 20.4, -3),
		Color = Color3.fromRGB(236, 244, 255),
		Material = Enum.Material.Snow,
		CanCollide = false,
		CanQuery = false,
		Parent = chalet,
	})
	local smoke = Instance.new("ParticleEmitter")
	smoke.Color = ColorSequence.new(Color3.fromRGB(220, 228, 242))
	smoke.Size = NumberSequence.new(0.9, 2.8)
	smoke.Transparency = NumberSequence.new(0.45, 1)
	smoke.Rate = 4
	smoke.Lifetime = NumberRange.new(3.2, 5.2)
	smoke.Speed = NumberRange.new(2, 4.2)
	smoke.Parent = chimney

	-- 5. Janelas Douradas Iluminadas (2 térreo + 2 varanda + 1 sótão + 2 laterais!)
	buildAlpineWindow(chalet, cf * CFrame.new(-4.8, 2.5, 6.72), 2.8, 2.2)
	buildAlpineWindow(chalet, cf * CFrame.new(4.8, 2.5, 6.72), 2.8, 2.2)
	buildAlpineWindow(chalet, cf * CFrame.new(-4.4, 9.2, 6.55), 3.1, 2.6)
	buildAlpineWindow(chalet, cf * CFrame.new(4.4, 9.2, 6.55), 3.1, 2.6)
	buildAlpineWindow(chalet, cf * CFrame.new(0, 14.3, 8.05), 2.2, 1.9)
	buildAlpineWindow(chalet, cf * CFrame.new(8.05, 9.0, 2.0) * CFrame.Angles(0, math.rad(90), 0), 2.6, 2.2)
	buildAlpineWindow(chalet, cf * CFrame.new(-8.05, 9.0, 2.0) * CFrame.Angles(0, math.rad(-90), 0), 2.6, 2.2)

	-- Luz âmbar real derramando brilho dourado sobre a neve e o calçamento em frente ao chalé!
	local warmGlowAnchor = makePart({
		Name = "ChaletWarmLight",
		Size = Vector3.new(0.4, 0.4, 0.4),
		CFrame = cf * CFrame.new(0, 7.2, 10.2),
		Color = Color3.new(1, 1, 1),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Parent = chalet,
	})
	addWarmLight(warmGlowAnchor, Color3.fromRGB(255, 176, 78), 2.15, 36, true)

	-- 6. Porta de Madeira Robusta + Degrau de Pedra + Guirlanda + Luminária de Entrada
	local door = makePart({
		Name = "Door",
		Size = Vector3.new(3.6, 5.4, 0.55),
		CFrame = cf * CFrame.new(0, 2.7, 6.65),
		Color = Color3.fromRGB(102, 60, 36),
		Material = Enum.Material.Wood,
		Parent = chalet,
	})
	makePart({
		Name = "Wreath",
		Size = Vector3.new(1.5, 1.5, 0.35),
		CFrame = cf * CFrame.new(0, 3.8, 7.0),
		Color = Color3.fromRGB(38, 138, 76),
		Material = Enum.Material.LeafyGrass,
		Shape = Enum.PartType.Ball,
		CanCollide = false,
		CanQuery = false,
		Parent = chalet,
	})
	makePart({
		Name = "DoorLantern",
		Size = Vector3.new(0.55, 0.7, 0.55),
		CFrame = cf * CFrame.new(2.35, 4.4, 7.05),
		Color = Color3.fromRGB(255, 206, 102),
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Parent = chalet,
	})

	-- Montes fofinhos de neve acumulada na base do chalé
	makePart({
		Name = "BaseSnowDriftL",
		Size = Vector3.new(4.2, 1.4, 2.6),
		CFrame = cf * CFrame.new(-6.0, 0.35, 7.2),
		Color = Color3.fromRGB(232, 242, 255),
		Material = Enum.Material.Snow,
		Shape = Enum.PartType.Ball,
		CanCollide = false,
		CanQuery = false,
		Parent = chalet,
	})
	makePart({
		Name = "BaseSnowDriftR",
		Size = Vector3.new(4.2, 1.4, 2.6),
		CFrame = cf * CFrame.new(6.0, 0.35, 7.2),
		Color = Color3.fromRGB(232, 242, 255),
		Material = Enum.Material.Snow,
		Shape = Enum.PartType.Ball,
		CanCollide = false,
		CanQuery = false,
		Parent = chalet,
	})

	if houseSign then
		local plaque = makePart({
			Name = "HousePlaque",
			Size = Vector3.new(7.4, 1.55, 0.24),
			CFrame = cf * CFrame.new(0, 6.72, 8.98) * CFrame.Angles(0, math.rad(180), 0),
			Color = Color3.fromRGB(28, 78, 58),
			Material = Enum.Material.Wood,
			CanCollide = false,
			CanQuery = false,
			Parent = chalet,
		})
		local pGui = Instance.new("SurfaceGui")
		pGui.Face = Enum.NormalId.Front
		pGui.Parent = plaque
		local pLbl = Instance.new("TextLabel")
		pLbl.Size = UDim2.fromScale(1, 1)
		pLbl.BackgroundTransparency = 1
		pLbl.Font = Enum.Font.FredokaOne
		pLbl.TextScaled = true
		pLbl.TextColor3 = Color3.fromRGB(235, 255, 242)
		pLbl.Text = houseSign
		pLbl.Parent = pGui
	end

	return door
end

-- Poste de Lampião Alpino de Ferro + Luz Dourada na Neve
local function buildAlpineLampPost(parent: Instance, pos: Vector3, withPointLight: boolean)
	local m = Instance.new("Model")
	m.Name = "AlpineLampPost"
	m.Parent = parent

	makePart({ Name = "Base", Size = Vector3.new(1.1, 1.2, 1.1), Position = pos + Vector3.new(0, 0.6, 0), Color = Color3.fromRGB(64, 62, 66), Material = Enum.Material.Cobblestone, CanCollide = false, CanQuery = false, Parent = m })
	makePart({ Name = "Pole", Size = Vector3.new(0.38, 8.4, 0.38), Position = pos + Vector3.new(0, 5.2, 0), Color = Color3.fromRGB(36, 38, 44), Material = Enum.Material.Metal, CanCollide = false, CanQuery = false, Parent = m })
	local glass = makePart({ Name = "LanternGlass", Size = Vector3.new(1.05, 1.35, 1.05), Position = pos + Vector3.new(0, 9.75, 0), Color = Color3.fromRGB(255, 206, 108), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CastShadow = false, Parent = m })
	makePart({ Name = "LanternCap", Size = Vector3.new(1.45, 0.45, 1.45), Position = pos + Vector3.new(0, 10.6, 0), Color = Color3.fromRGB(36, 38, 44), Material = Enum.Material.Metal, CanCollide = false, CanQuery = false, Parent = m })
	makePart({ Name = "CapSnow", Size = Vector3.new(1.25, 0.25, 1.25), Position = pos + Vector3.new(0, 10.9, 0), Color = Color3.fromRGB(236, 244, 255), Material = Enum.Material.Snow, CanCollide = false, CanQuery = false, Parent = m })

	if withPointLight then
		addWarmLight(glass, Color3.fromRGB(255, 186, 88), 1.75, 28, false)
	end
end

local function buildStringLightsArch(parent: Instance, zPos: number)
	makePart({ Name = "PoleL", Size = Vector3.new(0.85, 13, 0.85), Position = Vector3.new(-13, 7.5, zPos), Color = Color3.fromRGB(68, 44, 28), Material = Enum.Material.Wood, Parent = parent })
	makePart({ Name = "PoleR", Size = Vector3.new(0.85, 13, 0.85), Position = Vector3.new(13, 7.5, zPos), Color = Color3.fromRGB(68, 44, 28), Material = Enum.Material.Wood, Parent = parent })

	local colors = {
		Color3.fromRGB(255, 206, 102),
		Color3.fromRGB(255, 110, 95),
		Color3.fromRGB(255, 224, 125),
		Color3.fromRGB(115, 232, 185),
	}
	for i = 0, 8 do
		local t = i / 8
		local x = -12 + t * 24
		local sag = math.sin(t * math.pi) * 2.2
		local bulb = makePart({
			Name = "StringBulb",
			Size = Vector3.new(0.68, 0.68, 0.68),
			Position = Vector3.new(x, 13.5 - sag, zPos),
			Color = colors[(i % #colors) + 1],
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
			Parent = parent,
		})
		if i == 4 then
			addWarmLight(bulb, Color3.fromRGB(255, 192, 98), 1.4, 30, false)
		end
	end
end

local function buildRockStage(parent: Instance, pos: Vector3)
	local stage = Instance.new("Model")
	stage.Name = "RockStage"
	stage.Parent = parent

	makePart({ Name = "PlatformBase", Size = Vector3.new(18.4, 1.2, 12.4), Position = pos + Vector3.new(0, 0.6, 0), Color = Color3.fromRGB(108, 104, 106), Material = Enum.Material.Cobblestone, Parent = stage })
	makePart({ Name = "Platform", Size = Vector3.new(18, 1.4, 12), Position = pos + Vector3.new(0, 1.5, 0), Color = Color3.fromRGB(118, 74, 46), Material = Enum.Material.WoodPlanks, Parent = stage })
	local backboard = makePart({ Name = "Backboard", Size = Vector3.new(18, 9, 1.2), Position = pos + Vector3.new(0, 6.5, 5.5), Color = Color3.fromRGB(36, 34, 48), Material = Enum.Material.WoodPlanks, Parent = stage })
	makePart({ Name = "StageRoofSnow", Size = Vector3.new(18.6, 0.6, 2.0), Position = pos + Vector3.new(0, 11.2, 5.5), Color = Color3.fromRGB(236, 244, 255), Material = Enum.Material.Snow, CanCollide = false, CanQuery = false, Parent = stage })

	local stageGui = Instance.new("SurfaceGui")
	stageGui.Face = Enum.NormalId.Front
	stageGui.Parent = backboard
	local stageLbl = Instance.new("TextLabel")
	stageLbl.Size = UDim2.new(1, -24, 0.55, 0)
	stageLbl.Position = UDim2.fromOffset(12, 16)
	stageLbl.BackgroundTransparency = 1
	stageLbl.Font = Enum.Font.FredokaOne
	stageLbl.TextScaled = true
	stageLbl.TextColor3 = Color3.fromRGB(255, 178, 92)
	stageLbl.Text = "🎄 ROCK NATAL 🎸"
	stageLbl.Parent = stageGui

	local stageLightPart = makePart({ Name = "StageLightAnchor", Size = Vector3.new(0.4, 0.4, 0.4), Position = pos + Vector3.new(0, 9.2, 0), Color = Color3.new(1, 1, 1), Transparency = 1, CanCollide = false, CanQuery = false, Parent = stage })
	addWarmLight(stageLightPart, Color3.fromRGB(255, 165, 95), 2.0, 32, false)

	for _, side in ipairs({ -7.5, 7.5 }) do
		makePart({ Name = "Speaker", Size = Vector3.new(3.5, 6.5, 3), Position = pos + Vector3.new(side, 5.4, 3.5), Color = Color3.fromRGB(30, 30, 38), Material = Enum.Material.Metal, Parent = stage })
		makePart({ Name = "Woofer", Size = Vector3.new(2.2, 2.2, 0.4), Position = pos + Vector3.new(side, 4.5, 1.9), Color = Color3.fromRGB(240, 72, 85), Material = Enum.Material.Neon, CastShadow = false, Parent = stage })
	end
end

local function buildWarmMilkStand(parent: Instance, pos: Vector3)
	local stand = Instance.new("Model")
	stand.Name = "DonaCanelaMilkStand"
	stand.Parent = parent

	makePart({ Name = "Counter", Size = Vector3.new(7, 3.2, 3.5), Position = pos + Vector3.new(0, 1.6, 0), Color = Color3.fromRGB(122, 78, 48), Material = Enum.Material.WoodPlanks, Parent = stand })
	makePart({ Name = "PostL", Size = Vector3.new(0.5, 6.5, 0.5), Position = pos + Vector3.new(-3.2, 4.5, -1.4), Color = Color3.fromRGB(72, 46, 28), Material = Enum.Material.Wood, Parent = stand })
	makePart({ Name = "PostR", Size = Vector3.new(0.5, 6.5, 0.5), Position = pos + Vector3.new(3.2, 4.5, -1.4), Color = Color3.fromRGB(72, 46, 28), Material = Enum.Material.Wood, Parent = stand })
	local awning = makePart({ Name = "Awning", Size = Vector3.new(8.2, 0.85, 4.8), Position = pos + Vector3.new(0, 7.8, 0), Color = Color3.fromRGB(168, 48, 56), Material = Enum.Material.RoofShingles, Parent = stand })
	makePart({ Name = "AwningSnow", Size = Vector3.new(8.0, 0.45, 4.6), Position = pos + Vector3.new(0, 8.4, 0), Color = Color3.fromRGB(236, 244, 255), Material = Enum.Material.Snow, CanCollide = false, CanQuery = false, Parent = stand })

	local awningGui = Instance.new("SurfaceGui")
	awningGui.Face = Enum.NormalId.Front
	awningGui.Parent = awning
	local awningLbl = Instance.new("TextLabel")
	awningLbl.Size = UDim2.fromScale(1, 1)
	awningLbl.BackgroundTransparency = 1
	awningLbl.Font = Enum.Font.FredokaOne
	awningLbl.TextScaled = true
	awningLbl.TextColor3 = Color3.fromRGB(255, 242, 205)
	awningLbl.Text = "☕ LEITE QUENTE"
	awningLbl.Parent = awningGui

	local milkPot = makePart({ Name = "MilkPot", Size = Vector3.new(1.4, 1.4, 1.4), Position = pos + Vector3.new(1.2, 3.9, 0), Color = Color3.fromRGB(255, 248, 232), Material = Enum.Material.Metal, Shape = Enum.PartType.Cylinder, Parent = stand })
	local steam = Instance.new("ParticleEmitter")
	steam.Color = ColorSequence.new(Color3.fromRGB(255, 250, 245))
	steam.Size = NumberSequence.new(0.35, 1.1)
	steam.Transparency = NumberSequence.new(0.45, 1)
	steam.Rate = 5
	steam.Lifetime = NumberRange.new(1.2, 2.0)
	steam.Speed = NumberRange.new(1.2, 2.2)
	steam.Parent = milkPot

	local standLamp = makePart({ Name = "StandLantern", Size = Vector3.new(0.65, 0.65, 0.65), Position = pos + Vector3.new(0, 6.9, -1.6), Color = Color3.fromRGB(255, 206, 108), Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, CanCollide = false, CanQuery = false, CastShadow = false, Parent = stand })
	addWarmLight(standLamp, Color3.fromRGB(255, 188, 92), 1.8, 22, false)
end

-- Pico Alpino Nevado de Fundo (Rocha Escura + Encostas de Neve PBR — 100% fora da área jogável!)
local function buildAlpinePeak(parent: Instance, pos: Vector3, width: number, height: number, depth: number, yawDeg: number)
	local peak = Instance.new("Model")
	peak.Name = "AlpineSnowPeak"
	peak.Parent = parent

	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local rockColor = Color3.fromRGB(54, 58, 70)
	local snowColor = Color3.fromRGB(216, 228, 244)

	-- Núcleo rochoso escarpado
	makeWedge("RockFaceF", Vector3.new(width, height, depth * 0.55), cf * CFrame.new(0, height * 0.5, -depth * 0.25), rockColor, peak, Enum.Material.Rock, false, false)
	makeWedge("RockFaceB", Vector3.new(width * 0.96, height * 0.95, depth * 0.55), cf * CFrame.new(0, height * 0.47, depth * 0.25) * CFrame.Angles(0, math.rad(180), 0), rockColor, peak, Enum.Material.Slate, false, false)

	-- Manto de neve brilhante cobrindo grande parte da encosta voltada para o vilarejo
	makeWedge("SnowSlopeMain", Vector3.new(width * 0.88, height * 0.82, depth * 0.58), cf * CFrame.new(-width * 0.04, height * 0.43, -depth * 0.27), snowColor, peak, Enum.Material.Snow, false, false)
	makeWedge("SnowRidgeSide", Vector3.new(width * 0.52, height * 0.62, depth * 0.48), cf * CFrame.new(width * 0.28, height * 0.31, -depth * 0.14) * CFrame.Angles(0, math.rad(-25), 0), snowColor, peak, Enum.Material.Snow, false, false)
end

-- Chalé Miniatura Iluminado na Encosta com base nevada firme (zero chalé flutuando!)
local function buildDistantChalet(parent: Instance, pos: Vector3, yawDeg: number, scale: number)
	local m = Instance.new("Model")
	m.Name = "DistantAlpineChalet"
	m.Parent = parent

	-- Morro de neve natural sustentando o chalé na encosta até o chão (Y = 0)
	local moundH = math.max(4, pos.Y * 2 + 4)
	makePart({
		Name = "HillMound",
		Size = Vector3.new(34 * scale, moundH, 30 * scale),
		Position = Vector3.new(pos.X, 0, pos.Z + 4 * scale),
		Color = Color3.fromRGB(220, 232, 246),
		Material = Enum.Material.Snow,
		Shape = Enum.PartType.Ball,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Parent = m,
	})

	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	makePart({ Name = "StoneFoundation", Size = Vector3.new(11.4 * scale, 4.5 * scale, 9.4 * scale), CFrame = cf * CFrame.new(0, -1.2 * scale, 0), Color = Color3.fromRGB(108, 104, 106), Material = Enum.Material.Cobblestone, CanCollide = false, CanQuery = false, CastShadow = false, Parent = m })
	makePart({ Name = "Body", Size = Vector3.new(11 * scale, 7.5 * scale, 9 * scale), CFrame = cf * CFrame.new(0, 3.75 * scale, 0), Color = Color3.fromRGB(84, 54, 36), Material = Enum.Material.WoodPlanks, CanCollide = false, CanQuery = false, CastShadow = false, Parent = m })
	makeWedge("RoofR", Vector3.new(10.5 * scale, 3.8 * scale, 6.4 * scale), cf * CFrame.new(3.2 * scale, 9.4 * scale, 0) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(230, 240, 252), m, Enum.Material.Snow, false, false)
	makeWedge("RoofL", Vector3.new(10.5 * scale, 3.8 * scale, 6.4 * scale), cf * CFrame.new(-3.2 * scale, 9.4 * scale, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(230, 240, 252), m, Enum.Material.Snow, false, false)

	local glowWin = makePart({ Name = "WarmWindows", Size = Vector3.new(8.2 * scale, 2.2 * scale, 0.3), CFrame = cf * CFrame.new(0, 4.6 * scale, 4.6 * scale), Color = Color3.fromRGB(255, 198, 92), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CastShadow = false, Parent = m })
	makePart({ Name = "WarmWindowsLow", Size = Vector3.new(6.8 * scale, 1.6 * scale, 0.3), CFrame = cf * CFrame.new(0, 1.8 * scale, 4.6 * scale), Color = Color3.fromRGB(255, 182, 78), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CastShadow = false, Parent = m })
	addWarmLight(glowWin, Color3.fromRGB(255, 178, 76), 1.6, 28 * scale, false)
end

-- Anel Completo de Montanhas Alpinas Nevadas + Encostas com Pinheiros e Chalés Dourados!
local function buildAlpineMountainBackdrop(parent: Instance)
	local backdrop = Instance.new("Folder")
	backdrop.Name = "AlpineMountainsBackdrop"
	backdrop.Parent = parent

	-- Cordilheira majestosa ao fundo (+Z, logo atrás do Portão do Bosque do Caju!)
	local backPeaks = {
		{ Pos = Vector3.new(0, 0, 235), W = 115, H = 138, D = 95, Yaw = 0 },
		{ Pos = Vector3.new(-85, 0, 220), W = 105, H = 118, D = 90, Yaw = 16 },
		{ Pos = Vector3.new(88, 0, 222), W = 108, H = 122, D = 92, Yaw = -14 },
		{ Pos = Vector3.new(-165, 0, 195), W = 98, H = 102, D = 88, Yaw = 34 },
		{ Pos = Vector3.new(168, 0, 198), W = 100, H = 106, D = 88, Yaw = -32 },
		{ Pos = Vector3.new(-46, 0, 258), W = 92, H = 152, D = 88, Yaw = 8 },
		{ Pos = Vector3.new(52, 0, 265), W = 96, H = 144, D = 90, Yaw = -10 },
	}
	for _, pk in ipairs(backPeaks) do
		buildAlpinePeak(backdrop, pk.Pos, pk.W, pk.H, pk.D, pk.Yaw)
	end

	-- Encostas nevadas laterais emoldurando o vale da vila (+X esquerda, -X direita)
	local sideFlanks = {
		{ Pos = Vector3.new(112, 0, 128), W = 95, H = 74, D = 78, Yaw = -72 },
		{ Pos = Vector3.new(-112, 0, 128), W = 95, H = 78, D = 78, Yaw = 72 },
		{ Pos = Vector3.new(118, 0, 62), W = 90, H = 58, D = 74, Yaw = -86 },
		{ Pos = Vector3.new(-118, 0, 62), W = 90, H = 62, D = 74, Yaw = 86 },
		{ Pos = Vector3.new(142, 0, 168), W = 105, H = 96, D = 85, Yaw = -52 },
		{ Pos = Vector3.new(-142, 0, 168), W = 105, H = 92, D = 85, Yaw = 52 },
	}
	for _, fl in ipairs(sideFlanks) do
		buildAlpinePeak(backdrop, fl.Pos, fl.W, fl.H, fl.D, fl.Yaw)
	end

	-- Chalés distantes acesos subindo as encostas nevadas (efeito cartão-postal alpino!)
	local hillsideChalets = {
		{ Pos = Vector3.new(-62, 6, 158), Yaw = 160, Scale = 0.85 },
		{ Pos = Vector3.new(-42, 11, 174), Yaw = 175, Scale = 0.8 },
		{ Pos = Vector3.new(44, 10, 172), Yaw = -170, Scale = 0.82 },
		{ Pos = Vector3.new(66, 7, 154), Yaw = -152, Scale = 0.85 },
		{ Pos = Vector3.new(-74, 11, 118), Yaw = 105, Scale = 0.78 },
		{ Pos = Vector3.new(74, 12, 114), Yaw = -105, Scale = 0.78 },
		{ Pos = Vector3.new(-22, 18, 192), Yaw = 180, Scale = 0.72 },
		{ Pos = Vector3.new(26, 17, 190), Yaw = 178, Scale = 0.72 },
	}
	for _, hc in ipairs(hillsideChalets) do
		buildDistantChalet(backdrop, hc.Pos, hc.Yaw, hc.Scale)
	end

	-- Floresta densa de pinheiros escuros nevados firmemente apoiados ao redor do vale!
	local slopeTrees = {
		{ Vector3.new(-54, 1, 56), 1.1 }, { Vector3.new(54, 1, 56), 1.05 },
		{ Vector3.new(-58, 1, 78), 1.2 }, { Vector3.new(58, 1, 78), 1.15 },
		{ Vector3.new(-62, 1, 102), 1.25 }, { Vector3.new(62, 1, 102), 1.2 },
		{ Vector3.new(-56, 1, 132), 1.15 }, { Vector3.new(56, 1, 132), 1.15 },
		{ Vector3.new(-72, 1, 142), 1.3 }, { Vector3.new(72, 1, 142), 1.3 },
		{ Vector3.new(-36, 1, 156), 1.1 }, { Vector3.new(36, 1, 156), 1.1 },
		{ Vector3.new(-16, 1, 162), 1.05 }, { Vector3.new(16, 1, 162), 1.05 },
		{ Vector3.new(-50, 1, 164), 1.2 }, { Vector3.new(50, 1, 164), 1.2 },
		{ Vector3.new(-78, 1, 88), 1.3 }, { Vector3.new(78, 1, 88), 1.3 },
	}
	for _, st in ipairs(slopeTrees) do
		buildPineTree(backdrop, st[1], st[2], false, true)
	end
end

local function buildCatNPC(parent: Instance, id: string, displayName: string, pos: Vector3, furColor: Color3, outfitColor: Color3, hatColor: Color3?): ProximityPrompt
	local m = Instance.new("Model")
	m.Name = "CatNPC_" .. id
	m.Parent = parent

	local body = makePart({ Name = "Body", Size = Vector3.new(1.5, 1.7, 1.2), Position = pos + Vector3.new(0, 1.85, 0), Color = outfitColor, Material = Enum.Material.Fabric, Parent = m })
	local head = makePart({ Name = "Head", Size = Vector3.new(1.65, 1.55, 1.55), Position = pos + Vector3.new(0, 3.4, 0), Color = furColor, Shape = Enum.PartType.Ball, Parent = m })

	-- Olhinhos e focinho virados para a câmera (-Z)
	for _, side in ipairs({ -0.34, 0.34 }) do
		makePart({ Name = "Eye", Size = Vector3.new(0.28, 0.28, 0.16), Position = pos + Vector3.new(side, 3.5, -0.74), Color = Color3.fromRGB(255, 232, 115), Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, CanCollide = false, Parent = m })
	end
	makePart({ Name = "Nose", Size = Vector3.new(0.22, 0.16, 0.16), Position = pos + Vector3.new(0, 3.28, -0.78), Color = Color3.fromRGB(220, 130, 145), Shape = Enum.PartType.Ball, CanCollide = false, Parent = m })

	for _, side in ipairs({ -0.58, 0.58 }) do
		makePart({ Name = "Ear", Size = Vector3.new(0.42, 0.62, 0.42), Position = pos + Vector3.new(side, 4.2, 0), Color = furColor, CanCollide = false, Parent = m })
	end
	if hatColor then
		makePart({ Name = "HatBrim", Size = Vector3.new(1.15, 0.25, 1.15), Position = pos + Vector3.new(0, 4.25, 0), Color = Color3.fromRGB(250, 250, 252), Material = Enum.Material.Fabric, CanCollide = false, Parent = m })
		makePart({ Name = "Hat", Size = Vector3.new(0.9, 0.72, 0.9), Position = pos + Vector3.new(0, 4.68, 0), Color = hatColor, Material = Enum.Material.Fabric, CanCollide = false, Parent = m })
	end

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(145, 30)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = true
	bb.Parent = head

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 0.25
	lbl.BackgroundColor3 = Color3.fromRGB(28, 40, 36)
	lbl.TextColor3 = Color3.fromRGB(255, 230, 145)
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.Text = "🐱 " .. displayName
	lbl.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = lbl

	return addPrompt(body, "Conversar", displayName, Enum.KeyCode.F)
end

function MapBuilder.BuildAll()
	MapBuilder.SetupLighting()

	-- Remove Baseplate e SpawnLocation padrão do Studio (caso o projeto rode via Rojo em um Baseplate novo!)
	local defaultBaseplate = workspace:FindFirstChild("Baseplate")
	if defaultBaseplate and defaultBaseplate:IsA("BasePart") then
		defaultBaseplate:Destroy()
	end
	for _, child in ipairs(workspace:GetChildren()) do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end

	local existing = workspace:FindFirstChild("Chapter1Map")
	if existing then existing:Destroy() end

	local map = Instance.new("Folder")
	map.Name = "Chapter1Map"
	map.Parent = workspace

	-- =====================================================================
	-- 1. QUARTO VERDE DA HADASSA (Iluminação interna quente + janela de noite alpina!)
	--    Câmera olha para +Z: +X = ESQUERDA da tela, -X = DIREITA da tela!
	-- =====================================================================
	local bedroom = Instance.new("Folder")
	bedroom.Name = "Bedroom"
	bedroom.Parent = map

	local bedOrigin = GameConfig.Positions.BedroomOrigin

	makePart({ Name = "BedroomFloor", Size = Vector3.new(34, 2, 34), Position = bedOrigin + Vector3.new(0, 0, 0), Color = Color3.fromRGB(196, 154, 108), Material = Enum.Material.WoodPlanks, Parent = bedroom })
	makePart({ Name = "MintRug", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 14, 14), CFrame = CFrame.new(bedOrigin + Vector3.new(0, 1.1, -1)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(108, 212, 166), Material = Enum.Material.Carpet, Parent = bedroom })

	-- Luzes aconchegantes do quarto (garantem claridade quentinha mesmo com o mundo à noite!)
	local ceilingLightA = makePart({ Name = "CeilingLightA", Size = Vector3.new(0.5, 0.5, 0.5), Position = bedOrigin + Vector3.new(0, 12.5, -1), Color = Color3.new(1, 1, 1), Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false, Parent = bedroom })
	addWarmLight(ceilingLightA, Color3.fromRGB(255, 232, 196), 1.85, 38, false)
	local ceilingLightB = makePart({ Name = "CeilingLightB", Size = Vector3.new(0.5, 0.5, 0.5), Position = bedOrigin + Vector3.new(2, 12.0, 9), Color = Color3.new(1, 1, 1), Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false, Parent = bedroom })
	addWarmLight(ceilingLightB, Color3.fromRGB(255, 224, 182), 1.45, 32, false)

	local wallColor = Color3.fromRGB(142, 204, 166)
	-- Parede frontal (-Z, lado da câmera): rodapé baixo visível + barreira invisível (ZERO obstrução de câmera!)
	makePart({ Name = "CutawayTrim", Size = Vector3.new(34, 1.4, 1.2), Position = bedOrigin + Vector3.new(0, 1.7, -17), Color = Color3.fromRGB(235, 225, 205), Material = Enum.Material.Wood, Parent = bedroom })
	makePart({ Name = "CutawayCollider", Size = Vector3.new(34, 14, 1.2), Position = bedOrigin + Vector3.new(0, 8, -17), Color = Color3.new(1, 1, 1), Transparency = 1, CastShadow = false, Parent = bedroom })
	-- Paredes laterais (+X = Esquerda da tela, -X = Direita da tela) e parede ao fundo (+Z) sem Z-fighting nos cantos!
	makePart({ Name = "WallScreenLeft", Size = Vector3.new(1.5, 13, 34), Position = bedOrigin + Vector3.new(17, 7.5, 0), Color = wallColor, Material = Enum.Material.Plaster, Parent = bedroom })
	makePart({ Name = "WallScreenRight", Size = Vector3.new(1.5, 13, 34), Position = bedOrigin + Vector3.new(-17, 7.5, 0), Color = wallColor, Material = Enum.Material.Plaster, Parent = bedroom })
	makePart({ Name = "WallFarRight", Size = Vector3.new(12.25, 13, 1.5), Position = bedOrigin + Vector3.new(-10.125, 7.5, 17), Color = wallColor, Material = Enum.Material.Plaster, Parent = bedroom })
	makePart({ Name = "WallFarLeft", Size = Vector3.new(12.25, 13, 1.5), Position = bedOrigin + Vector3.new(10.125, 7.5, 17), Color = wallColor, Material = Enum.Material.Plaster, Parent = bedroom })
	makePart({ Name = "WallFarTop", Size = Vector3.new(8, 4.5, 1.5), Position = bedOrigin + Vector3.new(0, 11.75, 17), Color = wallColor, Material = Enum.Material.Plaster, Parent = bedroom })

	-- Janela noturna nevada na parede direita (-X) com moldura de madeira + quadros ilustrados na parede ao fundo!
	makePart({ Name = "NightWindow", Size = Vector3.new(0.4, 5.5, 7.5), Position = bedOrigin + Vector3.new(-16.1, 7.5, 4), Color = Color3.fromRGB(78, 114, 172), Material = Enum.Material.Neon, CastShadow = false, Parent = bedroom })
	makePart({ Name = "NightWindowMullionH", Size = Vector3.new(0.5, 0.22, 7.6), Position = bedOrigin + Vector3.new(-16.05, 7.5, 4), Color = Color3.fromRGB(92, 62, 42), Material = Enum.Material.Wood, CanCollide = false, CanQuery = false, Parent = bedroom })
	makePart({ Name = "NightWindowMullionV", Size = Vector3.new(0.5, 5.6, 0.22), Position = bedOrigin + Vector3.new(-16.05, 7.5, 4), Color = Color3.fromRGB(92, 62, 42), Material = Enum.Material.Wood, CanCollide = false, CanQuery = false, Parent = bedroom })

	local posterSpecs = {
		{ X = -10.5, Bg = Color3.fromRGB(255, 232, 235), Ink = Color3.fromRGB(185, 42, 60), Text = "🎸\nOZZY\nROCK!" },
		{ X = 7.5, Bg = Color3.fromRGB(224, 250, 236), Ink = Color3.fromRGB(32, 132, 88), Text = "💚\nVET\nCLUB 🐾" },
		{ X = 12.2, Bg = Color3.fromRGB(235, 244, 255), Ink = Color3.fromRGB(52, 108, 175), Text = "🎄\nVILA\nNATAL" },
	}
	for i, ps in ipairs(posterSpecs) do
		local poster = makePart({ Name = "PetPoster" .. i, Size = Vector3.new(2.8, 3.4, 0.3), Position = bedOrigin + Vector3.new(ps.X, 8.8, 16.1), Color = Color3.fromRGB(112, 76, 48), Material = Enum.Material.Wood, CanCollide = false, CanQuery = false, Parent = bedroom })
		local pGui = Instance.new("SurfaceGui")
		pGui.Face = Enum.NormalId.Front
		pGui.Parent = poster
		local pLbl = Instance.new("TextLabel")
		pLbl.Size = UDim2.new(1, -16, 1, -16)
		pLbl.Position = UDim2.fromOffset(8, 8)
		pLbl.BackgroundColor3 = ps.Bg
		pLbl.TextColor3 = ps.Ink
		pLbl.Font = Enum.Font.FredokaOne
		pLbl.TextScaled = true
		pLbl.Text = ps.Text
		pLbl.Parent = pGui
	end

	-- Cama verde aconchegante na DIREITA da tela (-X) + criado-mudo com abajur quentinho!
	makePart({ Name = "BedFrame", Size = Vector3.new(8, 2, 11), Position = bedOrigin + Vector3.new(-11.5, 2, -3.5), Color = Color3.fromRGB(232, 224, 212), Material = Enum.Material.Wood, Parent = bedroom })
	makePart({ Name = "BedBlanket", Size = Vector3.new(8.2, 1.1, 8.2), Position = bedOrigin + Vector3.new(-11.5, 3.3, -4.9), Color = Color3.fromRGB(75, 195, 138), Material = Enum.Material.Fabric, Parent = bedroom })
	makePart({ Name = "Pillow", Size = Vector3.new(5.5, 1.2, 2.2), Position = bedOrigin + Vector3.new(-11.5, 3.5, 0.6), Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.Fabric, Parent = bedroom })

	makePart({ Name = "Nightstand", Size = Vector3.new(3.2, 2.4, 3.2), Position = bedOrigin + Vector3.new(-13.8, 2.2, 4.6), Color = Color3.fromRGB(165, 122, 82), Material = Enum.Material.Wood, Parent = bedroom })
	makePart({ Name = "LampBase", Size = Vector3.new(0.8, 0.6, 0.8), Position = bedOrigin + Vector3.new(-13.8, 3.7, 4.6), Color = Color3.fromRGB(122, 84, 52), Material = Enum.Material.Wood, CanCollide = false, Parent = bedroom })
	local lampShade = makePart({ Name = "LampShade", Size = Vector3.new(1.6, 1.2, 1.6), Position = bedOrigin + Vector3.new(-13.8, 4.6, 4.6), Color = Color3.fromRGB(255, 226, 152), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false, Parent = bedroom })
	addWarmLight(lampShade, Color3.fromRGB(255, 206, 128), 1.8, 24, false)

	-- Escrivaninha + Cadeira de estudo + Notebook interativo jogando ROBLOX! (Direita-fundo, 100% fora da frente da porta!)
	local deskPos = GameConfig.Positions.DeskPos
	makePart({ Name = "Desk", Size = Vector3.new(8, 3.5, 4), Position = deskPos, Color = Color3.fromRGB(218, 196, 168), Material = Enum.Material.Wood, Parent = bedroom })
	makePart({ Name = "ChairLeg", Size = Vector3.new(0.5, 1.2, 0.5), Position = bedOrigin + Vector3.new(-10.0, 1.6, 8.9), Color = Color3.fromRGB(72, 76, 86), Material = Enum.Material.Metal, Parent = bedroom })
	makePart({ Name = "ChairSeat", Size = Vector3.new(2.4, 0.45, 2.2), Position = bedOrigin + Vector3.new(-10.0, 2.2, 8.9), Color = Color3.fromRGB(85, 205, 152), Material = Enum.Material.Fabric, Parent = bedroom })
	makePart({ Name = "ChairBack", Size = Vector3.new(2.4, 2.0, 0.35), Position = bedOrigin + Vector3.new(-10.0, 3.3, 7.9), Color = Color3.fromRGB(72, 188, 138), Material = Enum.Material.Fabric, CanCollide = false, Parent = bedroom })

	local laptopBase = makePart({ Name = "LaptopBase", Size = Vector3.new(2.8, 0.25, 2.0), Position = deskPos + Vector3.new(0, 1.88, -0.3), Color = Color3.fromRGB(60, 68, 82), Material = Enum.Material.Metal, Parent = bedroom })
	local laptopScreen = makePart({
		Name = "LaptopScreen",
		Size = Vector3.new(2.8, 1.9, 0.2),
		CFrame = CFrame.new(deskPos + Vector3.new(0, 2.82, 0.7)) * CFrame.Angles(math.rad(12), 0, 0),
		Color = Color3.fromRGB(30, 36, 46),
		Parent = bedroom,
	})
	local sgui = Instance.new("SurfaceGui")
	sgui.Face = Enum.NormalId.Front
	sgui.Parent = laptopScreen
	local screenBg = Instance.new("TextLabel")
	screenBg.Size = UDim2.fromScale(1, 1)
	screenBg.BackgroundColor3 = Color3.fromRGB(35, 150, 235)
	screenBg.TextColor3 = Color3.fromRGB(255, 255, 255)
	screenBg.Font = Enum.Font.FredokaOne
	screenBg.TextScaled = true
	screenBg.Text = "ROBLOX\nJogando..."
	screenBg.Parent = sgui
	local laptopPrompt = addPrompt(laptopBase, "Olhar Notebook", "Notebook da Hadassa", Enum.KeyCode.F)

	-- Guarda-Roupa Verde-Menta Interativo na ESQUERDA da tela (+X) com detalhe de portas e puxadores!
	local wardrobePos = GameConfig.Positions.WardrobePos
	local wardrobe = makePart({ Name = "Wardrobe", Size = Vector3.new(4, 9.5, 7), Position = wardrobePos, Color = Color3.fromRGB(80, 185, 138), Material = Enum.Material.Wood, Parent = bedroom })
	makePart({ Name = "WardrobeSeam", Size = Vector3.new(0.15, 8.6, 0.15), Position = wardrobePos + Vector3.new(-2.02, 0, 0), Color = Color3.fromRGB(48, 128, 92), CanCollide = false, Parent = bedroom })
	for _, zHandle in ipairs({ -0.6, 0.6 }) do
		makePart({ Name = "WardrobeHandle", Size = Vector3.new(0.3, 1.0, 0.25), Position = wardrobePos + Vector3.new(-2.12, 0.2, zHandle), Color = Color3.fromRGB(245, 222, 125), Material = Enum.Material.Metal, CanCollide = false, Parent = bedroom })
	end
	local wardrobePrompt = addPrompt(wardrobe, "Vestir Roupa de Veterinária", "Guarda-Roupa da Hadassa", Enum.KeyCode.F)
	wardrobePrompt.Enabled = false

	-- Vasinho de planta verde no canto esquerdo ao fundo (aconchego sem bloquear o caminho!)
	makePart({ Name = "PlantPot", Size = Vector3.new(2.2, 2.0, 2.2), Position = bedOrigin + Vector3.new(13.2, 2.0, 13.0), Color = Color3.fromRGB(178, 102, 72), Material = Enum.Material.Plaster, Parent = bedroom })
	makePart({ Name = "PlantLeaves", Size = Vector3.new(3.0, 3.0, 3.0), Position = bedOrigin + Vector3.new(13.2, 4.1, 13.0), Color = Color3.fromRGB(54, 168, 108), Material = Enum.Material.LeafyGrass, Shape = Enum.PartType.Ball, CanCollide = false, CanQuery = false, Parent = bedroom })

	-- Porta do Quarto -> Vila (Caminho 100% livre no centro da parede +Z!)
	local doorIn = makePart({ Name = "DoorToVillage", Size = Vector3.new(7, 9, 0.8), Position = GameConfig.Positions.DoorInside, Color = Color3.fromRGB(132, 82, 52), Material = Enum.Material.Wood, Parent = bedroom })
	local doorInPrompt = addPrompt(doorIn, "Sair para a Vila", "Porta do Quarto", Enum.KeyCode.F)

	-- =====================================================================
	-- 2. VILA NATALINA ALPINA DO ROCK À NOITE (Chalés na Neve + Luzes Âmbar + Montanhas!)
	-- =====================================================================
	local village = Instance.new("Folder")
	village.Name = "Village"
	village.Parent = map

	-- Chão inteiro de neve alpina PBR estendendo-se até o sopé das montanhas!
	makePart({ Name = "VillageSnowBase", Size = Vector3.new(280, 2, 280), Position = Vector3.new(0, 0, 108), Color = Color3.fromRGB(224, 234, 246), Material = Enum.Material.Snow, Parent = village })
	makePart({ Name = "SnowBorderL", Size = Vector3.new(58, 0.32, 132), Position = Vector3.new(40, 1.1, 98), Color = Color3.fromRGB(234, 242, 254), Material = Enum.Material.Snow, Parent = village })
	makePart({ Name = "SnowBorderR", Size = Vector3.new(58, 0.32, 132), Position = Vector3.new(-40, 1.1, 98), Color = Color3.fromRGB(234, 242, 254), Material = Enum.Material.Snow, Parent = village })
	-- Estrada principal de paralelepípedos alpinos (Cobblestone PBR reflete lindamente as luzes âmbar!)
	makePart({ Name = "MainPath", Size = Vector3.new(20, 0.36, 122), Position = Vector3.new(0, 1.15, 98), Color = Color3.fromRGB(124, 118, 120), Material = Enum.Material.Cobblestone, Parent = village })

	-- Casa Verde-Menta Alpina da Hadassa (+X Esquerda, madeira verde-menta com base de pedra e luzes quentes!)
	local doorOut = buildChalet(
		village,
		Vector3.new(24, 1, 62),
		-90,
		Color3.fromRGB(36, 98, 72),
		Color3.fromRGB(118, 186, 150),
		"💚 Casa da Hadassa 🐾"
	)
	doorOut.Name = "DoorToBedroom"
	local doorOutPrompt = addPrompt(doorOut, "Voltar ao Quarto", "Casa Verde da Hadassa", Enum.KeyCode.F)

	-- Chalés Alpinos de Madeira Escura & Pedra ladeando a Rua das Luzinhas (como na foto!)
	buildChalet(village, Vector3.new(-26, 1, 62), 90, Color3.fromRGB(72, 48, 44), Color3.fromRGB(118, 74, 46))
	buildChalet(village, Vector3.new(30, 1, 98), -75, Color3.fromRGB(58, 66, 78), Color3.fromRGB(106, 66, 42))
	buildChalet(village, Vector3.new(-30, 1, 102), 75, Color3.fromRGB(82, 46, 48), Color3.fromRGB(126, 80, 50))

	-- Postes de Lampião Alpinos ao longo da rua principal pintando a neve em dourado!
	for idx, zLamp in ipairs({ 52, 70, 90, 110, 130 }) do
		buildAlpineLampPost(village, Vector3.new(10.8, 1, zLamp), idx % 2 == 1)
		buildAlpineLampPost(village, Vector3.new(-10.8, 1, zLamp), idx % 2 == 0)
	end

	-- Arcos de fios de pisca-pisca cruzando a rua
	buildStringLightsArch(village, 60)
	buildStringLightsArch(village, 80)
	buildStringLightsArch(village, 100)

	-- Grande Árvore-Guitarra da Praça (Esquerda) + Palco do Rock (Direita) + Barraquinha de Leite Quente (Esquerda)
	buildPineTree(village, Vector3.new(16, 1, 82), 1.45, true, false)
	buildRockStage(village, Vector3.new(-24, 1, 82))
	buildWarmMilkStand(village, Vector3.new(18, 1, 94))

	for _, pos in ipairs({ Vector3.new(34, 1, 122), Vector3.new(-34, 1, 122), Vector3.new(22, 1, 138), Vector3.new(-22, 1, 138) }) do
		buildPineTree(village, pos, 0.95, false, false)
	end

	-- Cordilheira de Montanhas Alpinas Nevadas + Chalés Iluminados nas Encostas cercando todo o vale!
	buildAlpineMountainBackdrop(village)

	-- Neve fofa caindo sob o céu estrelado da vila
	local snowCloud = makePart({ Name = "SnowEmitterPart", Size = Vector3.new(145, 1, 145), Position = Vector3.new(0, 50, 100), Color = Color3.new(1, 1, 1), Transparency = 1, CanCollide = false, CastShadow = false, Parent = village })
	local snow = Instance.new("ParticleEmitter")
	snow.Color = ColorSequence.new(Color3.fromRGB(240, 248, 255))
	snow.Size = NumberSequence.new(0.45)
	snow.Rate = 68
	snow.Lifetime = NumberRange.new(6, 9)
	snow.Speed = NumberRange.new(5, 8)
	snow.EmissionDirection = Enum.NormalId.Bottom
	snow.Parent = snowCloud

	-- 5 NPCs Gatos Natalinos e Rockeiros (com rostinho virado para a jogadora!)
	local npcFolder = Instance.new("Folder")
	npcFolder.Name = "CatNPCs"
	npcFolder.Parent = village
	local npcPrompts: { [string]: ProximityPrompt } = {
		TioNoelton = buildCatNPC(npcFolder, "TioNoelton", "Tio Noelton", Vector3.new(12, 1, 55), Color3.fromRGB(40, 40, 48), Color3.fromRGB(215, 45, 55), Color3.fromRGB(220, 35, 45)),
		BibiBaixista = buildCatNPC(npcFolder, "BibiBaixista", "Bibi Baixista", Vector3.new(-18, 3.2, 82), Color3.fromRGB(235, 145, 65), Color3.fromRGB(35, 35, 42), Color3.fromRGB(225, 55, 70)),
		Baterino = buildCatNPC(npcFolder, "Baterino", "Baterino", Vector3.new(11, 1, 77), Color3.fromRGB(135, 142, 150), Color3.fromRGB(55, 165, 115), Color3.fromRGB(55, 185, 115)),
		DonaCanela = buildCatNPC(npcFolder, "DonaCanela", "Dona Canela", Vector3.new(13, 1, 93), Color3.fromRGB(235, 195, 145), Color3.fromRGB(215, 75, 85), nil),
		Riff = buildCatNPC(npcFolder, "Riff", "Riff (Mini-Fã)", Vector3.new(-11, 1, 102), Color3.fromRGB(28, 28, 34), Color3.fromRGB(220, 45, 55), nil),
	}

	-- Portão do Bosque do Caju em Pedra Alpina + Madeira + Neve + Barreira de Esporos viva!
	local gatePos = GameConfig.Positions.GatePos
	makePart({ Name = "GatePillarL", Size = Vector3.new(3.5, 14, 3.5), Position = gatePos + Vector3.new(-10, 0, 0), Color = Color3.fromRGB(118, 112, 110), Material = Enum.Material.Cobblestone, Parent = village })
	makePart({ Name = "GatePillarR", Size = Vector3.new(3.5, 14, 3.5), Position = gatePos + Vector3.new(10, 0, 0), Color = Color3.fromRGB(118, 112, 110), Material = Enum.Material.Cobblestone, Parent = village })
	local gateArch = makePart({ Name = "GateArch", Size = Vector3.new(24, 3.5, 4), Position = gatePos + Vector3.new(0, 8, 0), Color = Color3.fromRGB(68, 128, 96), Material = Enum.Material.WoodPlanks, Parent = village })
	makePart({ Name = "GateArchSnow", Size = Vector3.new(23.6, 0.7, 3.8), Position = gatePos + Vector3.new(0, 10.0, 0), Color = Color3.fromRGB(236, 244, 255), Material = Enum.Material.Snow, CanCollide = false, CanQuery = false, Parent = village })
	local archGui = Instance.new("SurfaceGui")
	archGui.Face = Enum.NormalId.Front
	archGui.Parent = gateArch
	local archText = Instance.new("TextLabel")
	archText.Size = UDim2.fromScale(1, 1)
	archText.BackgroundTransparency = 1
	archText.TextColor3 = Color3.fromRGB(255, 248, 224)
	archText.Font = Enum.Font.FredokaOne
	archText.TextScaled = true
	archText.Text = "BOSQUE DO CAJU ->"
	archText.Parent = archGui

	local barrier = makePart({ Name = "SporeBarrier", Size = Vector3.new(18, 12, 2), Position = gatePos, Color = Color3.fromRGB(175, 65, 235), Material = Enum.Material.ForceField, Transparency = 0.25, CanCollide = true, CastShadow = false, Parent = village })
	local barrierSpores = Instance.new("ParticleEmitter")
	barrierSpores.Name = "BarrierSpores"
	barrierSpores.Color = ColorSequence.new(Color3.fromRGB(185, 70, 255), Color3.fromRGB(95, 240, 125))
	barrierSpores.Size = NumberSequence.new(1.1, 0.25)
	barrierSpores.Transparency = NumberSequence.new(0.25, 1)
	barrierSpores.Rate = 28
	barrierSpores.Lifetime = NumberRange.new(1.4, 2.4)
	barrierSpores.Speed = NumberRange.new(2, 5)
	barrierSpores.Parent = barrier

	-- Paredes invisíveis nas bordas da vila
	makePart({ Name = "BorderFront", Size = Vector3.new(96, 25, 2), Position = Vector3.new(0, 12, 42), Color = Color3.new(1, 1, 1), Transparency = 1, CastShadow = false, Parent = village })
	makePart({ Name = "BorderL", Size = Vector3.new(2, 25, 150), Position = Vector3.new(-46, 12, 100), Color = Color3.new(1, 1, 1), Transparency = 1, CastShadow = false, Parent = village })
	makePart({ Name = "BorderR", Size = Vector3.new(2, 25, 150), Position = Vector3.new(46, 12, 100), Color = Color3.new(1, 1, 1), Transparency = 1, CastShadow = false, Parent = village })
	makePart({ Name = "BorderBack", Size = Vector3.new(96, 25, 2), Position = Vector3.new(0, 12, 150), Color = Color3.new(1, 1, 1), Transparency = 1, CastShadow = false, Parent = village })

	return {
		MapFolder = map,
		LaptopPrompt = laptopPrompt,
		DoorToVillagePrompt = doorInPrompt,
		DoorToBedroomPrompt = doorOutPrompt,
		WardrobePrompt = wardrobePrompt,
		SporeBarrier = barrier,
		CatNPCPrompts = npcPrompts,
	}
end

return MapBuilder
