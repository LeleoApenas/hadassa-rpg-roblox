# 🚀 Guia de Continuação (Para abrir no PC Local com Rojo + Roblox Studio)

Este arquivo serve para o Antigravity recuperar **100% do contexto atual do jogo surpresa da Hadassa** instantaneamente ao abrir a pasta local **`C:\Projetos\hadassa-rpg-roblox`** no seu computador.

---

## 📋 Resumo Rápido do Projeto
- **Repositório GitHub (privado):** `https://github.com/LeleoApenas/hadassa-rpg-roblox` *(veja `docs/GUIA_GIT_E_ROJO.md` e `auto-sync.ps1` para sincronizar automaticamente com Rojo e fazer merge com seu amigo!)*
- **Objetivo:** Jogo surpresa fechado (single-player) no Roblox para a **Hadassa** (estudante de Medicina Veterinária, cor favorita **verde**) jogar enquanto você assiste.
- **Estilo Visual & Câmera:** Personagens **meio chibi**, câmera 3ª pessoa elevada/semi-fixa estilo **Pokémon Sun & Moon** (`PokemonCamera.client.luau`), e **Capítulo 1 em clima de Noite Alpina na Neve** (chalés europeus de 2 andares iluminados em âmbar dourado contrastando com neve azulada, céu estrelado e cordilheira de montanhas nevadas ao fundo).
- **Regra Narrativa Importante (Definida pelo Criador):**
  - Na cidade inicial (**Vila Natalina do Rock**), aparecem **apenas a Hadassa, o Ozzy e os 5 gatos moradores** (*Tio Noelton, Bibi Baixista, Baterino, Dona Canela e Riff*).
  - **Todos os demais animais companheiros ficam exclusivamente em suas próprias regiões e capítulos** (NÃO devem aparecer fisicamente na praça inicial!).
- **Protagonista & Esquadrão (9 Companheiros ao longo dos 6 Capítulos):**
  1. **Ozzy Osbourne Natalino Gatorino** *(Cap. 1 — Vila Natalina do Rock — Inicial no time)*: Bardo do Rock/Natalino com coleira verde-limão, gorro natalino e guitarra-machado vermelha estilo Marceline.
  2. **Caju** *(Cap. 2 — Bosque do Caju)*: Cadela — Patrulheira da Natureza.
  3. **Milo Miloide** *(Cap. 2 — Campo de Treino)*: Cachorro — Guerreiro/Lutador.
  4. **Atena Tete** *(Cap. 3 — Templo do Sol & da Sabedoria)*: Cadela — Paladina/Estrategista.
  5. **Apolo** *(Cap. 3 — Templo do Sol & da Sabedoria)*: Gato — Mago Solar.
  6. **Madonna** *(Cap. 4 — Cidade das Estrelas)*: Cadela — Diva Suporte.
  7. **Gamora** *(Cap. 4 — Cidade das Estrelas)*: Gata — Assassina Ágil.
  8. **Lord** *(Cap. 5 — Fortaleza Real das Sementes)*: Hamster — O Chefe / Tanque Irônico na Bola Real Gigante.
  9. **Otto** *(Cap. 6 — Nuvem do Berçário)*: Bebê Humano — Poder Caótico Supremo.
- **Boss Final & Lore:** **Patógeno Zero** — antiga lenda que retornou e espalhou esporos pelos Reinos dos Sonhos. Luta final em 3 fases com **Resistência Adaptativa** exigindo a união de estilos diferentes do time.
- **NPC do namorado:** vai aparecer mais para frente na história (ainda não inserido no Cap. 1).

---

## ✅ Tudo que Já Foi Feito e Validado no Capítulo 1 (12 Scripts Luau)

### 1. Arquitetura Rojo 7 & Setup Local (`C:\Projetos\hadassa-rpg-roblox`)
- `default.project.json` corrigido para **Rojo 7**:
  - `"emitLegacyScripts": true` (garante `Script` / `LocalScript` clássicos sem execução duplicada em `StarterPlayerScripts`).
  - `"$className"` explícito e `"$ignoreUnknownInstances": true` em `Workspace`, `Players`, `Lighting`, `ReplicatedStorage`, `ServerScriptService`, `StarterPlayer` e `StarterPlayerScripts`.
  - `Lighting.Technology = "Future"`, `ClockTime = 20.0`, `Workspace.StreamingEnabled = false`, `Players.CharacterAutoLoads = false`.
- `MapBuilder.BuildAll()` remove automaticamente `Baseplate` e `SpawnLocation` padrão se o usuário der `rojo serve` em um Baseplate novo.
- `GameBootstrap.server.luau` desativa `Players.CharacterAutoLoads = false` logo na linha 1.
- Todos os 4 LocalScripts clientes fazem `ReplicatedStorage:WaitForChild("Shared")` antes dos `require(...)`.
- `PartyManager` usa `ModelStreamingMode.Persistent` nos personagens e `player:RequestStreamAroundAsync(...)` antes de spawnar/teleportar (seguro mesmo se `StreamingEnabled` estiver ativo!).
- `build_rbxlx.py` e `build_rbxlx.ps1` também estão sincronizados com `Future`, `Use2022MaterialsXml = true`, `StreamingEnabled = false` e `CharacterAutoLoads = false`.

### 2. Troca de Personagens Blindada (`PartyManager.luau`)
- Troca instantânea estilo Genshin Impact por **setinhas (`↑` Hadassa / `←` Ozzy)**, **teclas `1`/`2`** ou **clique nos cards do HUD**.
- 100% compatível com `PlayerCharacterDestroyBehavior` do Roblox: ao reatribuir `player.Character`, o personagem anterior é recriado de forma transparente no mesmo CFrame/HP como aliado vivo (`SetNetworkOwner(nil)`), sem morrer nem sumir.
- Estados `Dead`, `Ragdoll` e `FallingDown` desabilitados no servidor e no cliente; botão `Reset` e `Backpack` desabilitados; `CollisionGroup = "PartyMembers"` (aliados não se empurram); watchdog de auto-recuperação contra queda no vazio.

### 3. Kits 100% Distintos (`GameConfig.luau`, `CombatServer.luau`, `AudioManager.client.luau`)
- **Hadassa (`↑` / `1` — 💚 Guardiã Veterinária):**
  - `[M1] Raio Vet`: feixe + orbe esmeralda de longo alcance (`26` studs), SFX próprio (`HadassaBasic`) e cura passiva `+2 HP` no time por acerto.
  - `[Q] Pulso Estetoscópio`: duplo anel de batimento cardíaco (`TweenService`), dano em área + `+18 HP` ao time + knockback.
  - `[E] Tratamento Vet`: pilar curativo verde-dourado (`+50 HP`) + **3s de imunidade a poças tóxicas (`Detox`)**.
- **Ozzy (`←` / `2` — 🎸 Bardo do Rock / Natalino):**
  - `[M1] Acorde Rock`: onda sonora larga vermelho/azul-gelo, SFX grave (`OzzyBasic`) e **50% dano splash em área**.
  - `[Q] Solo Natalino`: 3 ondas concêntricas (vermelho, neve e azul-gelo), alto dano em área (`52`) e **Atordoamento real por 2,2s (`⭐ ATORDOADO!`)**.
  - `[E] Acorde Protetor`: onda vermelho-dourada (`OzzyShield`) + **Escudo Rock (-50% dano por 5s)** com `ShieldHalo` visual nos personagens + **+25% velocidade por 4s** + `+15 HP` + empurrão nos inimigos próximos.
- **Combate desbloqueado no Guarda-Roupa:** antes de vestir o jaleco no guarda-roupa, o HUD mostra os ícones trancados (`🔒`) e tentativas de ataque exibem o aviso `🔒 Vista o traje no Guarda-Roupa!`.

### 4. HUD, Câmera e Visual Alpino Noturno (`HudClient`, `PokemonCamera`, `MapBuilder`, `StoryManager`, `DialogueData`)
- **HUD dinâmico (`HudClient.client.luau`):** barra de habilidades muda banner, cor/tema, nomes das 3 skills, recargas individuais (com barra visual de cooldown) e banner de buffs ativos (`🛡️ -50%`, `💚 Detox`, `⚡ Vel+`) ao alternar entre Hadassa e Ozzy; cards clicáveis com HP numérico; proteção de cliques/ataques durante diálogos (`DialogueOpen`) e mapa (`MapOpen`).
- **Câmera e animações (`PokemonCamera.client.luau`):** anel luminoso pulsante no chão sob o personagem controlado (`ActiveCharRing`, verde/vermelho) + animações procedurais de ataque (`Basic`, giro 360° do `Solo Natalino`, salto curativo) via `RootTorsoMotor.Transform`.
- **Cenário Alpino Noturno na Neve (`MapBuilder.luau`):**
  - Materiais PBR 2022 (`Snow`, `Cobblestone`, `WoodPlanks`, `Wood`, `RoofShingles`, `LeafyGrass`, `Rock`, `Slate`, `Plaster`, `Carpet`).
  - Chalés alpinos de 2 andares (térreo de pedra + madeira + vigas + varanda nevada + janelas com grade e brilho âmbar + `PointLight` dourado na neve), mantendo a **💚 Casa da Hadassa 🐾** em madeira verde-menta em destaque.
  - Rua central em `Cobblestone`, postes de lampião, arcos de luzinhas, palco `🎄 ROCK NATAL 🎸`, barraquinha `☕ LEITE QUENTE` com vapor, cordilheira de montanhas nevadas e **8 chalés iluminados nas encostas** ao fundo.
  - Quarto da Hadassa isolado em `BedroomOrigin = Vector3.new(-600, 0, 0)` com luzes quentes internas (`CeilingLightA/B` + abajur), pôsteres ilustrados, cadeira, vasinho de planta e janela noturna azulada.
  - Barreira de esporos no Portão do Bosque do Caju com névoa viva que explode em partículas dourado-esmeralda na vitória, mudando a iluminação noturna de névoa roxa para noite alpina estrelada cristalina.

---

## ⚠️ Regras Técnicas Importantes para Continuar sem Bugs
1. **Eixo X da Câmera:** `PokemonCamera` fica em `-Z` olhando para `+Z` → **`+X` é ESQUERDA da tela** e **`-X` é DIREITA da tela**.
2. **Luau Estrito (`--!strict`):** nunca usar `wait()`/`spawn()`/`delay()` (sempre `task.*`), nunca iniciar linha com `(` após outro comando, nunca inventar `rbxassetid://` não verificado (áudios validados estão em `AudioManager.client.luau`).
3. **Fluxo Rojo no Windows (`C:\Projetos\hadassa-rpg-roblox`):**
   - Gerar `.rbxl` limpo com todas as propriedades de `Lighting`/`Workspace`/`Players`:
     ```powershell
     rojo build default.project.json -o HadassaRPG_Capitulo1.rbxl
     ```
   - Sincronizar ao vivo enquanto edita código:
     ```powershell
     rojo serve
     ```
     e clicar em **Connect** no plugin Rojo do Roblox Studio.

---

## 🎯 Próximos Passos Sugeridos
1. Testar no PC com `rojo build` + `rojo serve` e corrigir qualquer detalhe fino que aparecer no Output do Studio.
2. *(Opcional)* Se o criador quiser texturas ainda mais fotorrealistas, orientar a criar `MaterialVariant` no **Material Manager → Material Generator** do Studio sobrescrevendo `Snow`, `WoodPlanks` e `Cobblestone`.
3. Iniciar o **Capítulo 2 — Bosque do Caju & Campo de Treino** (mapa novo após o portão, foco de biofilme, resgate e recrutamento da **Caju** no slot `→` e do **Milo Miloide** no slot `↓`, completando a party de 4!).

---

## 📂 Documentos & Artes Inclusos Nesta Pasta (`docs/`)
- `fichas_personagens.md` — Fichas técnicas da Hadassa e dos 9 companheiros + direção de arte.
- `roteiro_inicial.md` — Lore da Antiga Lenda, 6 capítulos e especificações completas do Patógeno Zero.
- `sistema_combate_prologo.md` — Controles, troca nas setinhas, tipos de dano e passo a passo do Prólogo.
- `analise_imersao_capitulo1.md` — Bíblia de imersão da Vila Natalina do Rock, 5 NPCs gatos, OST e SFX.
- `imagens/` — Artes conceituais + fotos originais de referência.

---

## 💬 Prompt pronto para colar no Antigravity Local (`C:\Projetos\hadassa-rpg-roblox`)
Quando abrir `C:\Projetos\hadassa-rpg-roblox` no Antigravity no seu PC, cole a mensagem abaixo:

> Lê `docs/CONTINUAR_NO_OUTRO_PC.md` e os scripts em `src/` para retomar o projeto do jogo surpresa da Hadassa no Roblox exatamente de onde paramos! Já estou usando Rojo nesta pasta local (`rojo serve` / `rojo build`).
