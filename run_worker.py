# D:\GAMES\TM_IA\run_worker.py
# Worker / Agente Piloto: conecta ao servidor TMRL e controla o carro no jogo.
# Garante que todos os dados/checkpoints sejam lidos da pasta isolada do projeto.
import os
import logging

# Pasta isolada do projeto (modelos, configs, logs ficam aqui)
os.environ["TMRL_DATA_DIR"] = r"D:\GAMES\TM_IA\TmrlData"

from tmrl.config.config_constants import CONFIG_DICT, TMRL_FOLDER
from tmrl.networking import RolloutWorker

if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    print("--- INICIANDO AGENTE PILOTO LOCAL (TMRL) ---")
    print(f"Dados e modelos lidos de: {os.environ['TMRL_DATA_DIR']}")
    print(f"Config RUN_NAME: {CONFIG_DICT.get('RUN_NAME')}")
    print(f"Interface: {CONFIG_DICT['ENV'].get('RTGYM_INTERFACE')}")

    worker = RolloutWorker(
        env_cls=CONFIG_DICT["ENV_CLS"],
        actor_module_cls=CONFIG_DICT["ACTOR_MODULE_CLS"],
        device="cuda" if CONFIG_DICT["DEVICE"] == "cuda" else "cpu",
        server_ip="127.0.0.1",
        server_port=CONFIG_DICT["PORT"]
    )

    worker.run()
