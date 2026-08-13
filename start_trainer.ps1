# D:\GAMES\TM_IA\start_trainer.ps1
# Treinador DRL (GPU NVIDIA RTX 3060 12GB)
Set-Location -LiteralPath "D:\GAMES\TM_IA"
.\venv\Scripts\Activate.ps1
$env:TMRL_DATA_DIR = "D:\GAMES\TM_IA\TmrlData"
python -m tmrl --trainer
