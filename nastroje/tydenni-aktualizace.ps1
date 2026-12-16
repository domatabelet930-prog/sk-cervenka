<#
  Stáhne zápasy, výsledky a tabulky mužů i mládeže a nahraje je na web.
  Běží z tohoto počítače, protože is.fotbal.cz automat na GitHubu nepustí. GitHub dál stahuje muže jako záloha.

  Spouští ji každý den v 9:00 naplánovaná úloha "SK Cervenka data". Stahuje se jednou týdně: když už je
  na GitHubu mládež z tohoto týdne, hned skončí. Když se pondělní běh přeruší nebo nepovede, zkusí to další den.
  Když je počítač vypnutý, doběhne po zapnutí. Co se stalo, je v souboru nastroje\posledni-aktualizace.log.
#>

$koren = Split-Path $PSScriptRoot -Parent
$log = Join-Path $PSScriptRoot 'posledni-aktualizace.log'
Set-Location -LiteralPath $koren
[Console]::OutputEncoding = [Text.Encoding]::UTF8   # čeština z node v záznamu

function Spust-Vse {
  Get-Date -Format 'yyyy-MM-dd HH:mm'
  $node = (Get-Command node -ErrorAction SilentlyContinue).Source
  if (-not $node) { $node = Join-Path $env:ProgramFiles 'nodejs\node.exe' }

  git pull --ff-only --autostash
  if ($LASTEXITCODE -ne 0) { 'Stažení novinek z GitHubu se nepovedlo, končím.'; return }

  # datum u každé kategorie mládeže (odsazené 4 mezerami) musí být z tohoto týdne
  $pondeli = (Get-Date).AddDays(-((([int](Get-Date).DayOfWeek) + 6) % 7)).ToString('yyyy-MM-dd')
  $data = @(git show origin/main:sk-cervenka/assets/data.js | Select-String "^ {4}aktualizovano: '([^']*)'" | ForEach-Object { $_.Matches[0].Groups[1].Value })
  if ($data.Count -gt 0 -and -not ($data | Where-Object { $_ -lt $pondeli })) { 'Tento týden už je staženo.'; return }

  & $node nastroje/aktualizovat-tabulku.mjs

  git diff --quiet HEAD -- sk-cervenka/assets/data.js
  if ($LASTEXITCODE -eq 0) { 'Data se nezměnila.' }
  else {
    git add sk-cervenka/assets/data.js
    git commit -m "Data k $(Get-Date -Format 'yyyy-MM-dd')" -- sk-cervenka/assets/data.js
  }
  git push
}

Spust-Vse *>&1 | Out-File -LiteralPath $log -Encoding utf8
