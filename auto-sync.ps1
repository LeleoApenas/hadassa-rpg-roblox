# auto-sync.ps1
# Mantem C:\Projetos\hadassa-rpg-roblox sincronizado automaticamente com o GitHub!
# Deixe este script aberto junto com `rojo serve` para receber alteracoes ao vivo no Roblox Studio.
# Para encerrar, pressione Ctrl + C.

param(
    [int]$IntervalSeconds = 10
)

$ErrorActionPreference = "Continue"
$branch = (git rev-parse --abbrev-ref HEAD).Trim()

Write-Host "==========================================================" -ForegroundColor Green
Write-Host " Hadassa RPG — Auto-Sync GitHub ativo na branch: $branch" -ForegroundColor Green
Write-Host " Verificando atualizacoes a cada $IntervalSeconds segundos (Ctrl+C para parar)" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Green

while ($true) {
    git fetch origin --quiet 2>$null
    $localHash = (git rev-parse HEAD 2>$null)
    $remoteHash = (git rev-parse "origin/$branch" 2>$null)

    if ($localHash -and $remoteHash -and ($localHash -ne $remoteHash)) {
        $dirty = git status --porcelain
        if ($dirty) {
            Write-Host "[$(Get-Date -Format 'HH:mm:ss')] Ha novidades no GitHub, mas voce tem alteracoes locais nao salvas. Faca commit/stash para sincronizar sem perder nada." -ForegroundColor Yellow
        } else {
            Write-Host "[$(Get-Date -Format 'HH:mm:ss')] Atualizacao detectada no GitHub! Puxando mudancas..." -ForegroundColor Cyan
            git pull --ff-only origin $branch
            if ($LASTEXITCODE -eq 0) {
                Write-Host "[$(Get-Date -Format 'HH:mm:ss')] Sincronizado! O Rojo ja atualizou o Roblox Studio." -ForegroundColor Green
            } else {
                Write-Host "[$(Get-Date -Format 'HH:mm:ss')] A branch divergiu do GitHub. Rode 'git pull --rebase' ou peca para o Antigravity fazer o merge!" -ForegroundColor Red
            }
        }
    }

    Start-Sleep -Seconds $IntervalSeconds
}
