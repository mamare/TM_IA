# D:\GAMES\TM_IA\debug_car.py
# Teste pratico: forca 5s de aceleracao total via gamepad virtual.
# Use para confirmar que o Trackmania 2020 "ouve" o controle virtual.
import vgamepad as vg
import time

print("Iniciando teste de movimento de 5 segundos...")
print(">>> VOCE TEM 5 SEGUNDOS PARA CLICAR NA JANELA DO TRACKMANIA <<<")
time.sleep(5)

gamepad = vg.VX360Gamepad()

print("ENVIANDO ACELERACAO TOTAL (Gatilho Direito / RT)...")
gamepad.right_trigger_float(value_float=1.0)  # Acelera 100%
gamepad.update()

time.sleep(5)  # Mantem acelerando por 5 segundos

print("PARANDO...")
gamepad.right_trigger_float(value_float=0.0)
gamepad.reset()
gamepad.update()
print("Teste concluido. O carro acelerou?")
