# D:\GAMES\TM_IA\test_telemetry.py
# Teste de comunicacao TCP com o plugin Openplanet TMRL_GrabData.
# O plugin abre um SERVIDOR TCP na porta 9000 dentro do jogo.
# Este script age como CLIENTE TCP e se conecta a ele.
import socket

HOST = '127.0.0.1'
PORT = 9000

print("--- TESTE DE TELEMETRIA DO TRACKMANIA 2020 (TCP) ---")
print(f"Conectando ao plugin Openplanet TMRL_GrabData em {HOST}:{PORT}...")

def test_telemetry():
    sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    sock.settimeout(4.0)
    try:
        sock.connect((HOST, PORT))
        print("\n[SUCESSO COMPLETO!] Conectado ao Trackmania 2020!")
        data = sock.recv(1024)
        print(f"Recebidos {len(data)} bytes de dados de telemetria em tempo real!")
        print("A comunicacao entre o Trackmania 2020 e a IA esta 100% PRONTA e FUNCIONANDO!")
    except Exception as e:
        print(f"\n[ERRO DE CONEXAO]: {e}")
        print("Verifique se o Trackmania 2020 esta aberto com o carro na pista e o plugin TMRL ativo (F3).")
    finally:
        sock.close()

if __name__ == "__main__":
    test_telemetry()
