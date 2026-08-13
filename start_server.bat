@echo off
REM D:\GAMES\TM_IA\start_server.bat
REM Servidor TMRL (gerenciador de conexoes e replay buffer)
cd /d D:\GAMES\TM_IA
call venv\Scripts\Activate.ps1
set TMRL_DATA_DIR=D:\GAMES\TM_IA\TmrlData
python -m tmrl --server
