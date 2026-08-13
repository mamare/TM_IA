# D:\GAMES\TM_IA\setup_isolated.ps1
# Popula a pasta isolada D:\GAMES\TM_IA\TmrlData com recursos, modelos e config.
# Execute UMA VEZ para isolar tudo do sistema.

$src = "$env:USERPROFILE\TmrlData"
$dst = "D:\GAMES\TM_IA\TmrlData"

Write-Host "==> Inicializando estrutura TMRL isolada em $dst"
$env:TMRL_DATA_DIR = $dst
python -m tmrl --install

Write-Host "==> Copiando recursos e modelos do TMRL padrao para a pasta do projeto..."
Copy-Item -Path "$src\resources" -Destination $dst -Recurse -Force
Copy-Item -Path "$src\weights"   -Destination $dst -Recurse -Force
Copy-Item -Path "$src\reward"    -Destination $dst -Recurse -Force -ErrorAction SilentlyContinue
Copy-Item -Path "$src\config"    -Destination $dst -Recurse -Force

Write-Host "==> Gravando configuracao LIDAR isolada em $dst\config\config.json"
Copy-Item -Path "D:\GAMES\TM_IA\config\config.json" -Destination "$dst\config\config.json" -Force

Write-Host "==> Concluido. Ambiente isolado pronto em D:\GAMES\TM_IA\TmrlData"
Get-ChildItem -LiteralPath $dst
