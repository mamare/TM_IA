# 💬 Conversa Completa — Projeto Robyrton Senna (Trackmania IA)

> Exportação da sessão `ses_007542b2affeH2ACCJUYHgP5fg` | 2026-08-13
> Assunto: criar agente/IA/BOT para pilotar e se aperfeiçoar no Trackmania 2020, 100% local (RTX 3060 12GB).

---

## 1. Pesquisa inicial e arquitetura

**User:** Faça uma pesquisa profunda, completa e minuciosa, sobre como podemos criar um agente, mcp, ou o que for possivel, para utilizar uma IA como piloto ou BOT para correr e se aperfeiçoar no jogo Trackmania 2020. Tudo precisa ser LOCAL no meu pc, seja na GPU (3060 12gb) ou nao. Quero que me de todas as possibilidades de uso via qualquer metodo disponivel (ex. Openplanet plugin)

**Kilo:** Apresentou 4 abordagens:
1. **TMRL** (framework padrão open-source): Openplanet Plugin ↔ Sockets ↔ Python/rtgym ↔ SAC/PyTorch (GPU).
2. **Clonagem de Comportamento (Imitation Learning)**: replays de pros → Behavioral Cloning.
3. **Método Híbrido (Linesight)**: otimização geométrica 3D + agente DRL.
4. **Arquitetura Hierárquica 2 Níveis (MCP + LLM + DRL)**: LLM local (via MCP) analisa telemetria e comuta políticas; DRL em PyTorch injeta inputs.

Métodos de IA: SAC (recomendado), PPO, Rainbow DQN, Behavioral Cloning, CMA-ES/NEAT, A*/RRT*+DRL.
Repositórios: github.com/track ish... `trackmania-rl/tmrl`, `Linesight-RL/linesight`, `donadigo/TMInterfaceClientPython`, openplanet.dev.

---

## 2. Setup do zero ao primeiro teste

**User:** me passe em uma mensagem organizada e sequencial os procedimentos do 0 ao primeiro teste... com os codigos de cada parte... Vamos assumir que acabei de instalar o TM2020 e mais nada, e quero um env especifico pra esse projeto, que ira ficar em D:\GAMES\TM_IA

**Kilo:** Guiou do zero:
- Estrutura `D:\GAMES\TM_IA\` (venv, TmrlData, plugins, scripts).
- Pré-requisitos: ViGEmBus, Openplanet.
- Criar venv, instalar PyTorch CUDA + TMRL.
- Copiar plugin `TMRL_GrabData.op`.
- Otimizar gráficos do jogo.
- Teste de telemetria e execução (Server/Trainer/Worker).

---

## 3. Isolamento total na pasta

**User:** Gostaria de recomeçar a partir da pasta para que tudo, INCLUSIVE O PYTHON, seja instalado e executado dessa pasta... é possivel?

**Kilo:** Sim. Tabela do que PODE x NÃO PODE ser isolado:
- Código, venv, modelos, configs → 100% em `D:\GAMES\TM_IA`.
- Trackmania 2020, ViGEmBus, Openplanet → instalação no Windows (não portáveis).
- Python do sistema só como "semente" pro venv.

Deu os passos 0-7 com scripts.

---

## 4. Erro de instalação do PyTorch (Python 3.13)

**User:** `pip install torch ... --index-url cu121` → ERROR: Could not find a version that satisfies the requirement torch

**Kilo:** Causa: **Python 3.13** não tem wheels `cu121`. Solução: usar **`cu124`** (RTX 3060 suporta CUDA 12.4):
```powershell
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu124
```
Depois: `pip install tmrl rtgym vgamepad opencv-python` e `python -m tmrl --install`.

---

## 5. Plugin não encontrado

**User:** `Copy-Item ...\TmrlData\plugin\TMRL_GrabData.op` → Não é possível localizar o caminho (não existe)

**Kilo:** O TMRL instala em `C:\Users\<user>\TmrlData\resources\Plugins\TMRL_GrabData.op` (subpasta é `resources\Plugins`). Comando corrigido:
```powershell
Copy-Item -Path "$env:USERPROFILE\TmrlData\resources\Plugins\TMRL_GrabData.op" -Destination "D:\GAMES\TM_IA\plugins\" -Force
Copy-Item -Path "D:\GAMES\TM_IA\plugins\TMRL_GrabData.op" -Destination "$env:USERPROFILE\OpenplanetNext\Plugins\" -Force
```

---

## 6. ViGEmBus não instalado

**User:** o virtual gamepad emulator apresentou um erro e diz que nao foi instalado

**Kilo:** Baixar/instalar ViGEmBus (github.com/nefarius/ViGEmBus/releases). Testar:
```powershell
python -c "import vgamepad as vg; g = vg.VX360Gamepad(); print('SUCESSO: Joystick Virtual Xbox 360 criado com sucesso!')"
```
→ Retornou SUCESSO.

---

## 7. Teste de telemetria (timeout → correção TCP)

**User:** rodou `test_telemetry.py` → [TIMEOUT]. Logs do Openplanet mostravam: `TMRL_GrabData] Server socket ready`.

**Kilo:** Descobriu que o plugin abre **servidor TCP na porta 9000**; o teste anterior usava UDP. Corrigiu para TCP:
```python
import socket
sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
sock.connect(('127.0.0.1', 9000))
```
→ Conectou e recebeu 44 bytes. Telemetria 100% funcional.

---

## 8. Carro não saía do lugar

**User:** ao iniciar ele acelerou, e agora nao sai do lugar mas os inputs aparecem no plugin dashboard, mas o carro nao sai do lugar...

**Kilo:** Diagnóstico: o jogo recebia inputs mas **gas + freio simultâneos** (travando as rodas). Causa: config usava `TM20IMAGES` + `SAC_4_imgs_pretrained`. Correção para **LIDAR**:
```json
"RUN_NAME": "SAC_4_LIDAR_pretrained",
"RTGYM_INTERFACE": "TM20LIDAR"
```
→ Após isso o carro andou até o fim.

---

## 9. BUG CRÍTICO: TMRL ignora TMRL_DATA_DIR

**User:** mesma loucura de inputs, mas o isolated acelerou

**Kilo:** Investigou `config_constants.py` e confirmou:
```python
TMRL_FOLDER = Path.home() / "TmrlData"   # HARDCODED
```
A env var `TMRL_DATA_DIR` **NÃO É LIDA**. Toda config real fica em `C:\Users\Administrador\TmrlData\config\config.json`. Aplicou a correção LIDAR nesse arquivo real.

---

## 10. Comportamento de treino

**User:** agora ele esta andando, claro que ainda ta dirigindo colado na parede do lado direito, mas ta indo ate o fim... ou seja esta sendo treinado?

**Kilo:** Sim, está treinando. O "colado na parede" é o política de início frio do modelo LIDAR. Worker coleta, Trainer roda SAC na GPU, return sobe.

**User:** a curva de aprendizado dele ta pessima... agora ele vira tanto que finca na parede logo na saida... no round 98 agora ele voltou a dirigir escorado na parede rs

**Kilo:** Recompensa (`reward.pkl` existe, válida). Sintoma = instabilidade de fine-tuning (catastrophic forgetting leve no início). Por volta do round 98 já recuperou. Recomendou manter treinando; LR_* não adianta mudar (checkpoint picklado restaura otimizador).

---

## 11. Parar e retomar + atalhos

**User:** como paro pra voce aplicar as mudanças... e poderia me fazer um favor? criar um atalho pra abrir cada console e ja rodar seu respectivo comando?

**Kilo:** Explicou persistência (checkpoint por época em `checkpoints/..._t.tcpt` + `weights/..._t.tmod`, inclui buffer; `RESET_TRAINING:false` retoma). Aplicou `"SAVE_MODEL_EVERY": 1`. Criou `make_shortcuts.ps1` que gerou na Área de Trabalho:
- `TM_IA - 1. Server.lnk`
- `TM_IA - 2. Trainer.lnk`
- `TM_IA - 3. Worker.lnk`

---

## 12. Objetivo final — copiloto, não fake

**User:** nao quero q ele seja um fake ou joge no meu lugar, e sim q seja um parceiro para jogar, e para q eu possa testar modos como puzzle q precisa de 2 carros e usa colisao ativada, mas isso eh daqui uns meses rs

**Kilo:** Confirmou que BC das voltas do usuário é o caminho p/ "parecer humano". Puzzle (2 carros + colisão) encaixa no LIDAR (enxerga o outro carro). Roteiro: asfalto → terra → gelo → misto → BC → Puzzle.

---

## 13. Pesquisa Puzzle Together

**User:** faz uma busca sobre esse modo puzzle do tm2020... precisamos cooperar, 2 carros precisam trabalhar juntos

**Kilo:** Puzzle Together (YannexTM, 2023): co-op 2-4 jogadores, colisão ativada, um carro **Stadium** + outro **Snow** (gelo). A colisão é a ferramenta (um serve de rampa/plataforma, bloqueia, posiciona). Exige coordenação intencional.

---

## 14. Agente conversável (LLM + MCP)

**User:** sim no caso vamos criar um agente de ia, que manda no outro carro rs... ou seja eu falo com ele, e ele conversa comigo e executa meus pedidos... tipo isso?

**Kilo:** Sim — LLM via MCP como copiloto comunicável. Arquitetura: Você → LLM (MCP, ferramentas `get_partner_state()`, `hold_position()`) → Política DRL (volante) → Trackmania. STT (Whisper local) opcional.

---

## 15. Deployment — onde o bot mora

**User:** o Robyrton Senna nao precisa estar NO MEU PC, certo? precisa estar num pc capaz de rodar localmente na GPU?

**Kilo:** 
- Jogo + Worker **sempre no mesmo PC** (Openplanet lê memória local; ViGEmBus injeta gamepad local).
- Trainer (GPU) pode ficar remoto na 3060, via rede.
- Inferência é leve (CPU dá conta a 20Hz); 3060 só obrigatória no treino.

---

## 16. Weekly Grand (32 carros)

**User:** no esquema dos mapas semanais GRAND... existem 32 carros, com colisao ativada (ai sim corrida msm evitar colisao rs) que sao escalonados pra o 32 ser nao sei qto mais lento que o 1o... me explica plz

**Kilo:** Weekly Grand (desde fev/2026): 1 mapa/semana, 10 voltas, **32 carros com colisão**. Os "32" são **Clones**: seu ghost de validação (Medalha de Autor) reproduzido em 32 velocidades escalonadas. 1º ≈ tempo de Autor; 32º (você) = mais lento. Objetivo: largar em 32º e ultrapassar todos. É ótimo laboratório para dirigibilidade com colisão (preparação pro Puzzle).

---

## 17. Clones em mapa custom

**User:** eu posso pegar qualquer mapa, abrir no editor, e salvar nesse modo... inclusive o test map... a quantidade depende da extensao do mapa, se for 1min tem poucos carros, se for 10min sao 32... me explica ao

**Kilo:** Confirmou Clones é propriedade do mapa (editor). Oficial = fixo 32. **Custom escalona pela extensão** (observação do usuário). Corrigiu: a contagem não é "calculada por fórmula pública"; no oficial é 32, no custom o gerador escala.

**User:** eu usei um mapa curto acho q 20 ou 30 seg... eu largava com 4 ou 5 na minha frente apenas e ninguem atras...

**Kilo:** Validou a observação: custom escala; você larga atrás do pelotão. Curto → ~4-5 clones.

---

## 18. Editor 2026 — habilitar Clones

**User:** a interface do editor mudou, como eu vejo o menu pra poder alterar

**Kilo:** Changelog Update 2026 (27/jan): "Added Clone feature in the track editor." Passo a passo:
1. Editor → **Bandeira Amarela (🚩)** na barra inferior → Validação/Opções.
2. Ativar **Clones / Clone mode**.
3. Definir **Number of Laps**.
4. **Validar** (dar volta cruzando LARGADA/CHEGADA verde) → gera clones do seu ghost.
5. Jogar em modo solo para ver os clones.

**User:** o mapa test nao tem fim

**Kilo:** `tmrl-test` é Multilap — o "fim" é cruzar a linha verde de LARGADA/CHEGADA (bloco verde no meio). Validar = dar volta e cruzar ela.

---

## 19. Teste no mapa train — 7 clones

**User:** o mapa train colocou 7 carros e eu

**Kilo:** Confirmou a regra: `tmrl-test` (~25s) → 4-5 clones; **`train` → 7 clones**; escalonamento pela extensão validado. Documentado no DOC_PROJETO.md.

---

## 20. Documentação do projeto

**User:** quero um doc com tudo isso sim

**Kilo:** Criou `D:\GAMES\TM_IA\DOC_PROJETO.md` (Markdown completo: objetivo, arquitetura, setup, bugs, config, parar/retomar, atalhos, modos do jogo, currículo, copiloto LLM+MCP, deployment, estado atual, TODO, quick reference).

**User:** sim por favor (atualizar doc com 7 clones no train)

**Kilo:** Atualizou seção 8.2 (observações validadas + passo a passo do editor 2026) e seção 12 (estado atual com teste de Clones).

---

## 21. Salvar a conversa

**User:** ajuda ai, como eu salvo toda essa conversa?

**Kilo:** (esta resposta) — sessão já auto-salva pelo Kilo (`ses_007542b2affeH2ACCJUYHgP5fg`). Gerado este arquivo `CONVERSA.md` como cópia portátil.

---

## 📌 Arquivos do projeto
- `D:\GAMES\TM_IA\DOC_PROJETO.md` — documentação técnica completa.
- `D:\GAMES\TM_IA\CONVERSA.md` — este transcript.
- `D:\GAMES\TM_IA\config\config.json`, `test_telemetry.py`, `debug_car.py`, `run_worker.py`, `setup_isolated.ps1`, `make_shortcuts.ps1`, `start_*.ps1`.
- Config real do TMRL: `C:\Users\Administrador\TmrlData\config\config.json`.
- Atalhos: Área de Trabalho (`TM_IA - 1/2/3 .lnk`).
