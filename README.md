# 🎮 Hadassa RPG — Capítulo 1 (Revisado e Polido)

Protótipo jogável completo e revisado do **Capítulo 1** (*Quarto Verde da Hadassa + Vila Natalina do Rock + 5 NPCs Gatos + Combate com Troca Estilo Genshin + IA Aliada + Trilha & SFX*).

## 🚀 Como testar no Roblox Studio (2 cliques!)
1. Copie **`HadassaRPG_Capitulo1.rbxlx`** (ou esta pasta inteira) para o PC onde está o **Roblox Studio**.
2. Dê **2 cliques** em **`HadassaRPG_Capitulo1.rbxlx`** para abrir no Roblox Studio.
3. Aperte **`F5`** (ou clique em **Play**) e jogue!

## 🎮 Controles
- **`W A S D`**: Mover (câmera elevada estilo *Pokémon Sun & Moon*, zero obstrução!)
- **`Espaço`**: Pular / Avançar diálogos *(sem pular enquanto lê!)*
- **`F`**: Interagir (Porta, Guarda-roupa, Notebook e 5 NPCs Gatos da Vila)
- **`↑` / `←`** *(ou `1` / `2` ou clicar nos cards)*: Trocar o personagem controlado entre **Hadassa** (`↑`) e **Ozzy** (`←`)
- **`Clique Esquerdo`**: Ataque Básico (*Raio Vet* com cura passiva / *Acorde Rock* com splash sônico)
- **`Q`**: Habilidade Especial (*Pulso Estetoscópio* com cura / *Solo Natalino* com atordoamento)
- **`E`**: Suporte (*Tratamento Vet* + imunidade a toxina / *Acorde Protetor* com Escudo -50% + Velocidade)
- **`Shift`**: Esquiva (*Dash* instantâneo no cliente + invulnerabilidade real de `0.5s`)
- **`M`**: Abrir / fechar o **Mapa dos Reinos dos Sonhos**

## 🔌 Usar com GitHub + Rojo (`rojo serve` ou `rojo build`)
1. Clone o repositório privado no seu PC:
```powershell
git clone https://github.com/LeleoApenas/hadassa-rpg-roblox.git C:\Projetos\hadassa-rpg-roblox
cd C:\Projetos\hadassa-rpg-roblox
```
2. **Para gerar o arquivo `.rbxl` pronto (com Future Lighting, StreamingEnabled=false e CharacterAutoLoads=false):**
```powershell
rojo build default.project.json -o HadassaRPG_Capitulo1.rbxl
```
3. **Para live-sync no Roblox Studio:** abra o `.rbxl`, rode `rojo serve` e clique em **Connect** no plugin do Rojo.
4. **Auto-pull automático do GitHub (opcional):** rode `.\auto-sync.ps1` em outro terminal. Veja o fluxo completo com seu amigo em `docs/GUIA_GIT_E_ROJO.md`.

## 🔄 Recompilar o `.rbxlx` sem Rojo
```powershell
powershell -ExecutionPolicy Bypass -File build_rbxlx.ps1
```
