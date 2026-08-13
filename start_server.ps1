# D:\GAMES\TM_IA\start_server.ps1
# Servidor TMRL (gerenciador de conexoes e replay buffer)
Set-Location -LiteralPath "D:\GAMES\TM_IA"
.\venv\Scripts\Activate.ps1
$env:TMRL_DATA_DIR = "D:\GAMES\TM_IA\TmrlData"
python -m tmrl --server
