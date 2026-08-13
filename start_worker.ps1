# D:\GAMES\TM_IA\start_worker.ps1
# Agente Piloto (Worker) - controla o carro no Trackmania 2020
Set-Location -LiteralPath "D:\GAMES\TM_IA"
.\venv\Scripts\Activate.ps1
$env:TMRL_DATA_DIR = "D:\GAMES\TM_IA\TmrlData"
python -m tmrl --worker
