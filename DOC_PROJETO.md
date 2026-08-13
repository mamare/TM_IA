# 🏎️ Projeto Robyrton Senna — IA Piloto para Trackmania 2020

> Documento mestre do projeto. Atualizado em: **2026-08-13**
> Objetivo: criar um agente de IA 100% local (NVIDIA RTX 3060 12GB) que pilote o Trackmania 2020,
> evoluindo de "piloto competente" até um **copiloto cooperativo** (modo Puzzle Together) que você comanda por voz/chat.

---

## 1. Objetivo Final

- Ter um bot (`Robyrton Senna`) que dirige tão bem que, quem assiste, duvida que não é humano.
- **Não** é um "fake" que joga no seu lugar: é um **parceiro** para jogar **com** você.
- Caso de uso futuro (meses): **Puzzle Together** (modo co-op 2 carros, colisão ativada) onde o bot controla o outro carro e você se comunica com ele ("segura na rampa que eu subo!").

---

## 2. Abordagem Escolhida: TMRL

**TMRL (TrackMania Reinforcement Learning)** — framework open-source de referência para TM2020.
- Python + PyTorch + Openplanet (AngelScript) + rtgym (tempo real) + vgamepad (controle virtual).
- Arquitetura distribuída:
  - **Server**: gerencia buffer de experiências e comunicação.
  - **Trainer**: treina a rede na GPU (sua RTX 3060).
  - **Worker**: roda no PC do jogo, lê telemetria do Openplanet, faz inferência e injeta comandos via gamepad virtual.

### Modos de observação
- **TM20LIDAR** (usado): raios geométricos + telemetria. Modelo: `SAC_4_LIDAR_pretrained`.
- **TM20IMAGES** (vision/CNN): captura de tela. Modelo: `SAC_4_imgs_pretrained`.

---

## 3. Setup do Ambiente (100% isolado em `D:\GAMES\TM_IA`)

### 3.1 Pré-requisitos do Windows (instalação única no sistema)
- **Trackmania 2020** (Ubisoft/Store).
- **Openplanet for Trackmania** (injeta o plugin no jogo).
- **ViGEmBus** (driver de controle virtual Xbox 360): https://github.com/nefarius/ViGEmBus/releases

### 3.2 Ambiente Python isolado
```powershell
New-Item -ItemType Directory -Force -Path "D:\GAMES\TM_IA"
Set-Location -LiteralPath "D:\GAMES\TM_IA"
python -m venv venv
.\venv\Scripts\Activate.ps1
```
> ⚠️ **Python 3.13**: o PyTorch não tem wheels `cu121` para 3.13. Usar **`cu124`**.
```powershell
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu124
pip install tmrl rtgym vgamepad opencv-python
python -m tmrl --install
```

### 3.3 Plugin Openplanet
```powershell
Copy-Item -Path "$env:USERPROFILE\TmrlData\resources\Plugins\TMRL_GrabData.op" `
          -Destination "D:\GAMES\TM_IA\plugins\" -Force
Copy-Item -Path "D:\GAMES\TM_IA\plugins\TMRL_GrabData.op" `
          -Destination "$env:USERPROFILE\OpenplanetNext\Plugins\" -Force
```
No jogo, aperte **F3** e confirme que `TMRL_GrabData` está ativo.

---

## 4. ⚠️ BUG CRÍTICO DESCOBERTO: TMRL IGNORA `TMRL_DATA_DIR`

O TMRL **hardcoded** a pasta de dados:
```python
TMRL_FOLDER = Path.home() / "TmrlData"   # sempre C:\Users\<user>\TmrlData
```
A variável de ambiente `TMRL_DATA_DIR` **NÃO É LIDA**. Portanto:
- Todo o `config.json`, modelos e `reward.pkl` reais ficam em **`C:\Users\Administrador\TmrlData\`**.
- Os atalhos/launchers que setavam `TMRL_DATA_DIR` não surtiram efeito no TMRL (funcionaram apenas como organização).
- **Sempre edite `C:\Users\Administrador\TmrlData\config\config.json`** para mudar configurações.

### Estrutura real de dados
```
C:\Users\Administrador\TmrlData\
├── config\config.json        <- CONFIGURAÇÃO QUE O TMRL LÊ
├── weights\                  <- modelos .tmod (SAC_4_LIDAR_pretrained.tmod etc.)
├── checkpoints\             <- checkpoints .tcpt (retomada do treino)
├── reward\reward.pkl         <- trajetória de demo (obrigatória por mapa)
└── resources\                <- mapas (tmrl-test.Map.Gbx) e plugins
```

---

## 5. Correção do "carro não sai do lugar"

Sintoma: o jogo recebia inputs, mas **gas + freio simultâneos** (travando as rodas).
Causa: `config.json` usava `TM20IMAGES` + `SAC_4_imgs_pretrained` (modelo de visão, sem tela alinhada → ações aleatórias).

**Correção aplicada em `C:\Users\Administrador\TmrlData\config\config.json`:**
```json
"RUN_NAME": "SAC_4_LIDAR_pretrained",
"ENV": { "RTGYM_INTERFACE": "TM20LIDAR", ... }
```
Após isso o carro passou a acelerar e completar a pista.

---

## 6. Como Parar e Retomar (persistência)

- O Trainer salva **checkpoint ao fim de cada época**:
  - `TmrlData\checkpoints\SAC_4_LIDAR_pretrained_t.tcpt`
  - `TmrlData\weights\SAC_4_LIDAR_pretrained_t.tmod`
- O checkpoint **inclui o replay buffer**.
- Com `RESET_TRAINING: false` (atual), na reabertura ele **retoma de onde parou**.
- Ordem de parada recomendada: **Worker → Trainer → Server** (`Ctrl+C` ou fechar janela).
- ⚠️ Nunca mude `RESET_TRAINING` para `true` a menos que queira apagar o progresso.

### Alteração de segurança aplicada
```json
"SAVE_MODEL_EVERY": 1   // salva histórico de políticas (já vale na próxima abertura)
```
> `LR_*` (LR_ACTOR/LR_CRITIC) **não** surtem efeito ao retomar, pois o otimizador é restaurado do checkpoint picklado. Só aplicariam num treino do zero.

---

## 7. Arquivos do Projeto (`D:\GAMES\TM_IA\`)

| Arquivo | Função |
|---|---|
| `config\config.json` | Backup/cópia do config LIDAR (referência; TMRL lê o da home) |
| `plugins\TMRL_GrabData.op` | Backup do plugin Openplanet |
| `test_telemetry.py` | Teste de conexão TCP (porta 9000) com o jogo |
| `debug_car.py` | Testa aceleração do gamepad virtual por 5s |
| `run_worker.py` | Worker/piloto (configura env e roda RolloutWorker) |
| `setup_isolated.ps1` | Copia recursos/modelos p/ TmrlData (referência) |
| `make_shortcuts.ps1` | Gera atalhos na Área de Trabalho |
| `start_server.ps1` / `start_trainer.ps1` / `start_worker.ps1` | Launchers por componente |

### Atalhos na Área de Trabalho (criados)
- `TM_IA - 1. Server.lnk`
- `TM_IA - 2. Trainer.lnk`
- `TM_IA - 3. Worker.lnk`

Para rodar: abra os 3 em ordem, com o Trackmania 2020 no mapa `tmrl-test`.

---

## 8. Modos do Trackmania Relevantes

### 8.1 Week Shorts vs Weekly Grand
- **Week Shorts**: 5 mapas curtos por semana, time attack, **sem colisão**.
- **Weekly Grand** (desde fev/2026): 1 mapa por semana, **10 voltas**, **32 carros com colisão ativada**.

### 8.2 Weekly Grand — como funcionam os "32 carros"
- São **Clones**: seu próprio **ghost de validação** (Medalha de Autor) reproduzido em **32 velocidades escalonadas**.
- 1º clone ≈ tempo de Autor; 32º (você) = mais lento.
- Objetivo: começar em 32º e ultrapassar todos.
- **Oficial**: fixo em 32 carros, independente do tamanho.
- **Mapa CUSTOM com Clones ativado**: o gerador **escalona a quantidade pela extensão do mapa**
  (observação empírica validada do usuário):
  - Mapa `tmrl-test` (~25s): **4-5 clones** à frente, nenhum atrás; você larga atrás do pelotão.
  - Mapa `train`: **7 clones** na frente.
  - Quanto maior/mais longo o mapa, mais clones (até 32 no Weekly Grand oficial).
- Conclusão: a contagem NÃO é fixa em mapas custom — **escala com o tamanho do mapa**.

#### Como habilitar Clones no editor (interface 2026)
1. Abra o mapa no **Track Editor** (menu Create → Track Editor).
2. Clique na **Bandeira Amarela (`🚩`)** na barra inferior (ao lado das setas de zoom/câmera) → abre Validação/Opções do mapa.
3. Ative a opção **Clones / Clone mode** (adicionada no Update 2026, 27/jan). Defina **Number of Laps** se quiser voltas.
4. Clique em **Validar** e dê uma volta limpa cruzando a linha verde de **LARGADA/CHEGADA** (bloco verde no meio da pista, tipo Multilap). Ao validar, o status muda de `NÃO VALIDADO` → `VALIDADO` 🏁 e os clones são gerados do seu ghost.
5. Jogue em modo **solo/normal** (não o test-mode do editor) para ver os clones na pista.
> Nota: `tmrl-test` é um mapa de Multilap — o "fim" é cruzar a linha verde de LARGADA/CHEGADA. Para chegada separada, troque o bloco verde por um bloco de **CHEGADA**.

### 8.3 Puzzle Together (objetivo final de co-op)
- Modo cooperativo 2–4 jogadores, **colisão ativada**.
- Mecânica central: um jogador usa **Stadium**, outro **Snow** (física de gelo). A colisão entre os carros é a ferramenta (um serve de rampa/plataforma, bloqueia, posiciona).
- Exige **coordenação intencional** (não só "dirigir rápido").

---

## 9. Roteiro de Treinamento (Currículo)

| Fase | Mapa/Superfície | Objetivo |
|---|---|---|
| 0 (agora) | `tmrl-test` (asfalto) | Base de direção — 24h+ de treino SAC |
| 1 | Terra/Dirt | Perda de aderência, drift controlado |
| 2 | Gelo/Snow | Grip mínimo, suavização de volante |
| 3 | Misto/Longo | Generalização |
| 4 | **BC das suas voltas** | Estilo humano (warm-start) + SAC fine-tune |
| 5 | Puzzle Together (2 carros) | Cooperação com colisão |

### Gravar recompensa para novos mapas
Cada mapa precisa do seu `reward.pkl` (trajetória de demo). Sem ele, a recompensa é "dummy" e nada aprende.
```powershell
# venv ativado, jogo no mapa alvo, dar 1 volta limpa:
python -m tmrl.tools.record
```
Ao cruzar a linha de chegada ele salva `TmrlData\reward\reward.pkl` automaticamente.
> Faça backup antes de regravar: copie `reward.pkl` para `reward_backup.pkl`.

---

## 10. Arquitetura do "Copiloto" (LLM + MCP + DRL)

```
Você (voz/chat)
   │  "segura na rampa que eu subo!"
   ▼
LLM Agente (via MCP Server)  ← mantém memória do estado da corrida
   │  entende pedido + vê telemetria dos 2 carros
   ▼
Política DRL (o "volante" do bot, na RTX 3060)
   │  executa: freia, posiciona, espera
   ▼
Trackmania 2020 (carro do bot)
```
- **LLM + MCP**: recebe comando, tem ferramentas (`get_partner_state()`, `hold_position()`, etc.), conversa e decide.
- **DRL**: o músculo — recebe o comando e executa a direção via gamepad virtual.
- **STT/TTS** (opcional): Whisper local (roda na 3060) para fala.

---

## 11. Deployment / Onde cada peça mora

| Componente | Onde PRECISA estar | Precisa de GPU? |
|---|---|---|
| Trackmania 2020 + Openplanet | Windows com o jogo | Não (roda o jogo) |
| Worker (Robyrton Senna) | **Mesma máquina do jogo** | Não obrigatório (CPU dá conta a 20Hz) |
| Trainer (treino SAC) | Qualquer máquina com GPU | **Sim** (sua 3060 é perfeita) |
| Server | Qualquer máquina acessível via TCP | Não |

Regras:
- **Jogo + Worker sempre juntos** (Openplanet lê memória local; ViGEmBus injeta gamepad local).
- O bot **não precisa** estar no seu PC principal, mas no PC onde o Trackmania dele roda.
- Para **Puzzle Together** (você + bot): você num PC, bot em outro PC na mesma sessão co-op. O PC do bot não precisa de 3060 (inferência leve).
- Trainer (3060) pode ficar remoto, conectado via rede ao Worker.

---

## 12. Estado Atual (2026-08-13)

- ✅ Ambiente isolado em `D:\GAMES\TM_IA\venv` (Python 3.13 + PyTorch cu124 + TMRL).
- ✅ CUDA detectado: `NVIDIA GeForce RTX 3060`.
- ✅ ViGEmBus instalado; `vgamepad` cria controle virtual com sucesso.
- ✅ Plugin `TMRL_GrabData.op` ativo no Openplanet.
- ✅ Telemetria TCP (porta 9000) conectando jogo ↔ Python.
- ✅ Config LIDAR aplicado; carro dirige até o fim no `tmrl-test`.
- ✅ Atalhos criados na Área de Trabalho.
- 🔄 Treinando `tmrl-test` (chegou a ~86/100 rounds; leave 24h rodando).
- 🧪 Editor: testado modo **Clones** em mapas custom. Validação empírica:
  - `tmrl-test` (~25s) → **4-5 clones** à frente.
  - `train` → **7 clones** à frente.
  - Confirma escalonamento da quantidade de clones pela extensão do mapa (até 32 no Weekly Grand oficial).
- 📌 Próximo uso: mapa `train` com 7 clones será o laboratório leve para ensinar o bot a desviar/ultrapassar (após as 24h de solo).

---

## 13. Próximos Passos (TODO)

- [ ] Deixar treinar as 24h no asfalto até estar rápido.
- [ ] Testar `tmrl-test` com **Clones ativados** (4-5 carros) para ensinar a desviar/ultrapassar.
- [ ] Fase 2: gravar `reward.pkl` de pista de gelo (`python -m tmrl.tools.record`) e treinar.
- [ ] Fase 3: terra, depois misto.
- [ ] BC das voltas do usuário (estilo humano) + SAC fine-tune.
- [ ] Esboçar MCP server do "copiloto" (comandos de voz/chat → ações do bot).
- [ ] Puzzle Together: gravar demo com 2 carros + colisão; treinar comportamento cooperativo.
- [ ] Deployment remoto: Worker+bot em PC dedicado, Trainer na 3060.

---

## 14. Comandos Quick Reference

```powershell
# Ativar venv
Set-Location -LiteralPath "D:\GAMES\TM_IA"; .\venv\Scripts\Activate.ps1

# Testar telemetria
python D:\GAMES\TM_IA\test_telemetry.py

# Testar aceleração do gamepad
python D:\GAMES\TM_IA\debug_car.py

# Rodar componentes (3 terminais, jogo no tmrl-test)
python -m tmrl --server
python -m tmrl --trainer
python -m tmrl --worker

# Gravar recompensa de novo mapa
python -m tmrl.tools.record

# Verificar CUDA
python -c "import torch; print(torch.cuda.is_available(), torch.cuda.get_device_name(0))"
```
