# 🤝 Guia Prático: GitHub + Rojo + Trabalho com Amigo

Repositório oficial (privado): **`https://github.com/LeleoApenas/hadassa-rpg-roblox`**

---

## 1. Primeira configuração no PC onde está o Roblox Studio
Abra o PowerShell e rode:

```powershell
mkdir C:\Projetos -Force
cd C:\Projetos
git clone https://github.com/LeleoApenas/hadassa-rpg-roblox.git
cd C:\Projetos\hadassa-rpg-roblox
```

Gere o arquivo `.rbxl` inicial (já com `Future Lighting`, `StreamingEnabled = false` e `CharacterAutoLoads = false`):

```powershell
rojo build default.project.json -o HadassaRPG_Capitulo1.rbxl
```

Abra o `HadassaRPG_Capitulo1.rbxl` no **Roblox Studio** e deixe rodando no PowerShell:
- **Terminal 1 (Rojo ao vivo):**
  ```powershell
  rojo serve
  ```
  *(Depois clique em **Connect** no plugin do Rojo dentro do Studio.)*
- **Terminal 2 (opcional — puxa updates do GitHub sozinho a cada 10s):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\auto-sync.ps1
  ```
  Assim, toda vez que o **Antigravity** ou seu **amigo** mandar código novo pro GitHub, o seu PC baixa automaticamente e o Rojo atualiza o Studio na hora!

---

## 2. Como adicionar seu amigo no repositório privado
1. Abra `https://github.com/LeleoApenas/hadassa-rpg-roblox/settings/access`
2. Clique em **Add people** e digite o usuário ou e-mail GitHub dele.
3. Assim que ele aceitar o convite, ele já pode dar `git clone` no PC dele!

---

## 3. Como trabalhar vocês 2 + Antigravity sem conflito
Regra de ouro: **cada pessoa trabalha na sua própria branch!**

- **`main`**: versão principal funcionando e testada.
- **Você (Leo):**
  ```powershell
  git checkout -b leo
  # edita os arquivos...
  git add .
  git commit -m "descreva o que voce mudou"
  git push -u origin leo
  ```
- **Seu amigo:**
  ```powershell
  git checkout -b amigo
  # edita os arquivos...
  git add .
  git commit -m "descreva o que ele mudou"
  git push -u origin amigo
  ```

### Como juntar (merge) os dois códigos
Você nem precisa sofrer resolvendo conflito na mão! Quando ambos tiverem feito `git push`:
- Abra um **Pull Request** no GitHub **OU** simplesmente mande aqui no **Antigravity**:
  > *"Junta a branch `amigo` com a `main` e resolve os conflitos"*
- O Antigravity baixa as duas branches, compara linha por linha, junta o trabalho dos dois sem perder nada, valida os scripts e faz o `git push` da versão unificada!

---

## 4. Dica de ouro para construções 3D no Roblox Studio
- **Código (`src/*.luau`):** o Git junta automaticamente!
- **Arquivos `.rbxl` / `.rbxlx`:** ficam no `.gitignore` (não vão pro Git) porque arquivos de mapa completo não dão merge.
- **Se seu amigo construir casas, árvores ou fases 3D à mão no Studio:**
  1. Agrupe a construção em um `Model` no Explorer (ex.: `BosqueDoCaju`).
  2. Clique com o botão direito no `Model` → **Save to File...** e salve como `.rbxm` dentro de uma pasta `assets/` (ex.: `assets/BosqueDoCaju.rbxm`).
  3. Faça `git add assets/BosqueDoCaju.rbxm`, `commit` e `push` — assim nunca sobrescreve o trabalho do outro!
