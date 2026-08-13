# D:\GAMES\TM_IA\make_shortcuts.ps1
# Cria 3 atalhos na Area de Trabalho que abrem o PowerShell e rodam cada no TMRL.
$ws = New-Object -ComObject WScript.Shell
$project = "D:\GAMES\TM_IA"
$desktop = [Environment]::GetFolderPath("Desktop")

$launchers = @(
    @{name = "TM_IA - 1. Server";  script = "start_server.ps1" },
    @{name = "TM_IA - 2. Trainer"; script = "start_trainer.ps1" },
    @{name = "TM_IA - 3. Worker";  script = "start_worker.ps1" }
)

foreach ($l in $launchers) {
    $lnkPath = Join-Path $desktop ($l.name + ".lnk")
    $lnk = $ws.CreateShortcut($lnkPath)
    $lnk.TargetPath = "powershell.exe"
    $lnk.Arguments = "-NoExit -ExecutionPolicy Bypass -File `"$project\$($l.script)`""
    $lnk.WorkingDirectory = $project
    $lnk.Description = $l.name
    $lnk.Save()
    Write-Host "Criado: $lnkPath"
}
Write-Host "`nPronto! 3 atalhos criados na Area de Trabalho."
