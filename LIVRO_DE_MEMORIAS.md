# BREU — Livro de Memórias & Diário de Desenvolvimento

> Este documento registra toda a visão criativa, regras de gameplay, decisões técnicas, arquitetura de arquivos e próximos passos do projeto **BREU** para que o desenvolvimento possa ser retomado exatamente de onde parou em qualquer máquina ou sessão.

---

## 1. Conceito & Identidade Visual
* **Nome do Jogo:** **BREU**
* **Engine:** Godot **4.5.1** (GL Compatibility — PC + WebGL 2 / iPhone Safari)
* **Estética:** Terror psicológico 3D estilo **PlayStation 1 / GameCube** (resolução interna `320x240`, *Bayer 4x4 dithering*, filtro `Nearest` sem anti-aliasing, texturas granuladas procedurais e vinheta claustrofóbica dinâmica que fecha ao agachar).
* **Premissa:** Uma madrugada de tempestade e apagão. O elevador parou e a porta do **Térreo** está travada por uma **Trava Noturna de 4 dígitos**. Você começa no **10º Andar** e precisa descer pela escadaria pressurizada sobrevivendo às assombrações, ao Perseguidor e caçando as **4 pistas enigmáticas pintadas em sangue** (`◈`, `✕`, `☾`, `▲`) escondidas pelos andares (incluindo dentro das Antecâmaras) para destravar a saída.
* **Pilares de Terror:**
  * **Escuridão & Sensor de Presença:** Iluminação depende das lâmpadas fluorescentes por sensor de movimento. Parado por ~4,6s, a luz apaga (*click*) e entra uma pressão de silêncio nos ouvidos; ao voltar a se mexer, o LED pisca e há um delay de ~0,34s antes de a lâmpada reacender.
  * **Prédio Físico Real (Euclidiano):** Todos os **10 andares (10º ao Térreo)** existem fisicamente empilhados sem teletransporte. A grade de ferro só existe no topo (**10º Andar**, rente ao piso e fechada atrás). Nos demais andares você sobe e desce livremente.
  * **Morte Seca (Opção A):** Sem telas vermelhas explicativas. Susto 3D rápido com glitch PS1 → corte seco para o preto absoluto → você acorda ofegante de volta no **10º Andar**.

---

## 2. Regras de Gameplay & Narrativa (Estado Atual)

### A. A Trava Noturna do Térreo & Pistas Enigmáticas em Sangue
* No **Térreo (0º Andar)**, ao pressionar **`[E]`** na saída, abre um **Teclado Numérico de 4 Dígitos** (clique ou teclado `0–9`, `Backspace`, `Enter`, `ESC`).
* Um bilhete ao lado mostra a ordem dos 4 símbolos: **`◈   ✕   ☾   ▲`**.
* A cada partida, 4 números aleatórios são sorteados e escondidos em 4 andares diferentes (9º..1º) com **caligrafia trêmula feita à mão em sangue** (com gotas escorrendo e marcas de mãos) em 4 esconderijos: parede de concreto do patamar, **parede interna de uma Antecâmara destrancada**, abaixo de um pôster, e próximo à janela noturna/quadro de luz.
* **Bloco de Notas (`[TAB]`):** Ao chegar perto de uma pista, ela é anotada automaticamente para consulta rápida com `TAB`.
* **Storytelling Ambiental:** Cada andar (10º ao Térreo) possui um **Mural de Avisos único** contando a história daquela madrugada, além de decorações variadas por andar (múltiplos pôsteres retrô, caixas de mudança, balde e esfregão do zelador, cadeira velha, poças d'água, interfone vermelho, hidrante e quadro de luz).

### B. As 10 Anomalias + 2 Micro-Eventos
Sorteio via **baralho embaralhado** a cada partida. Se ignorar uma assombração e passar reto pelo 2º lance → morte 3D (*"O Puxão no Breu"*). Para sobreviver, **suba de volta para o andar de cima e espere a luz do andar assombrado apagar** (70% de chance de purificar, 30% de trocar para outra assombração):
1. `DOOR_WINDOW_WATCHER`: Rosto pálido no vidro da porta corta-fogo (`*TOC-TOC*` e batida forte se ignorado).
2. `STATIC_DARK_FIGURE`: Vulto parado no patamar intermediário que vira e desce as escadas abaixo com passos ecoando.
3. `HANDS_ON_DOOR`: Porta entreaberta com mãos 3D segurando a beirada que puxam e fecham a porta sozinha.
4. `INVISIBLE_CAST_SHADOW`: Sombra humana 3D real (`SHADOWS_ONLY`) projetada na parede sem nenhum corpo visível.
5. `HAUNTED_POSTER_WINDOW`: Pôsteres se deformam + figura pálida com mãos batendo na janela noturna gradeada.
6. `UPPER_FLOOR_STALKER`: Luz do andar de cima acende sozinha e passos descem atrás de você.
7. `HAUNTED_DECOR_POSTERS`: Todos os pôsteres do andar ficam assombrados, placa `↓ SAÍDA` vira `↑ NÃO DESÇA`, cavalete amarelo derrubado e LED do quadro de luz vermelho.
8. `RED_LIGHT_SHOCK`: As duas luzes do andar acendem subitamente em vermelho-sangue forte com acorde/impacto assustador e tremor de câmera.
9. `RINGING_INTERCOM`: O interfone vermelho na parede toca sozinho (`*TRIIIIIM!*`); ao atender (`[E]`), sai estática/voz distorcida e as luzes apagam.
10. `BROKEN_SENSOR_DARK`: O sensor do patamar intermediário dá um curto-circuito com faísca e não acende, deixando breu total com respiração oca lá embaixo.

* **Micro-Eventos:**
  * **Relâmpagos na Janela:** Trovões distantes disparam clarões azulados nas janelas do patamar (às vezes revelando um rosto colado do lado de fora por 0,16s!).
  * **Passos Atrasados ("O Eco"):** Raramente, quando você para de andar na escada, ouve mais 2 passos secos colando atrás das suas costas.

### C. O Perseguidor Progressivo & A Antecâmara (Defesa Opção C)
* **Silhueta Macabra:** Mais alto (`1.18x`), braços finos e compridos, pescoço torto (20°) e rosto pálido maior.
* **Evento Guiado por Áudio:** Porta bate com força 2 andares abaixo → passos humanos lentos subindo (com atenuação real por distância e filtro abafado de longe, acendendo os sensores lá embaixo!) → corra para uma Antecâmara destrancada e feche a porta (`[E]`).
* **Defesa (Opção C):** Agache (`CTRL`) no ponto cego (enquanto agachado, `[E]` nunca abre a porta!). A luz lá fora permanece acesa enquanto ele está na janela. Ele encosta o rosto de súbito no vidro (`*TUM!*`) e pode forçar a porta → **segure `[E]`** para travar contra ele até ele desistir, subir ao andar acima e bater a porta agressivamente (sinal sonoro para sair).
* **Porta de Trás da Antecâmara:** Pausada enquanto o Perseguidor está ativo. Se demorar depois que está seguro: 9s → `*tok... tok... tok...*` → 15s mais perto → 20s maçaneta gira → 24,5s morte 3D.

---

## 3. Áudio & Acústica DSP
* **Barramentos no `AudioServer`:** `Stairwell` (Reverb de concreto), `Muffled` (Low-Pass 920Hz + Reverb), `Scare` (Overdrive PS1).
* **Acústica Dinâmica:** Fechar a porta da Antecâmara abafa o drone externo e deixa seus passos secos (`Master`), voltando ao eco (`Stairwell`) ao abrir a porta.
* **Ambiente Vivo:** Chuva noturna 3D nas janelas, goteiras nos canos, estalos térmicos, trovões distantes, motor/freio de elevador velho, batimento cardíaco dinâmico com o Perseguidor e pressão de silêncio no breu.

---

## 4. Menus, Controles & Atalhos
* **Menu Principal & Pausa (`ESC`):** Câmera 3D ao vivo na escadaria, `JOGAR / CONTINUAR`, `REINICIAR`, `CONTROLES`, sliders de **Sensibilidade do Mouse** e **Volume Geral**, e `SAIR`.
* **Controles:** `WASD` (andar), `SHIFT` (correr), `CTRL` / `C` (agachar), `E` / Clique (portas / interfone / travar porta), `TAB` (Bloco de Notas), `ESC` (Pausa).
* **Debug:** `F1` (alterna as 10 anomalias no andar atual), `F2` (dispara o Perseguidor 2 andares abaixo).

---

## 5. Atualização — Estrutura em 3 Atos, Reforma Visual PS1, Laboratório `[F4]` e Assets PNG
* **Estrutura Contínua em 3 Atos (`scripts/building_acts.gd`):**
  * **Ato 1 — Prólogo Jogável (`Sala 1004` + `Hall do 10º Andar`):** Começa às `02:47` (relógio digital 3D com display LED 7-segmentos piscando, monitor CRT interativo, abajur, memorando no armário). Pegar chaves/crachá → abrir porta da sala → chamar elevador → apagão geral + trovão → entrar pela porta da escada de emergência (bate e tranca atrás de você + title card `B R E U`). Morrer na escada continua renascendo direto no 10º andar da escada.
  * **Ato 2 — A Escadaria (10º ao Térreo):** `ANM-02` (`STATIC_DARK_FIGURE`) removida do jogo por feedback de playtest.
  * **Ato 3 — Epílogo Jogável (`Portaria` + `Rua Chuvosa`):** Destravar o teclado do Térreo abre fisicamente a porta verde para a Portaria deserta (balcão, livro de ocorrências legível, rádio AM interativo, monitor de segurança em estática) → portas duplas de vidro para a calçada molhada sob poste alaranjado e chuva aberta → silhueta imóvel observando dentro do vidro da portaria ao olhar para trás.
* **Pistas Híbridas (Opção C):** 2 documentos físicos legíveis em tela cheia (`[E]`, sem frases cafonas) + 2 marcas visuais contáveis na parede (`||||` / `Ø`) sem texto.
* **Estilo PS1/CRT, Tipografia & Interação Direcional:**
  * Shader [ps1_post.gdshader](file:///C:/Breu/shaders/ps1_post.gdshader) atualizado para `426x240` (pixels quadrados 16:9), dithering Bayer 4×4, granulação CRT e aberração cromática sutil.
  * Barra de controles fixa no topo removida; UI 2D estilizada com tema retrô escuro; todas as placas 3D usam fonte industrial condensada `shaded = true` (escuridão preservada no breu).
  * Checagem de visão direcional (`is_looking_at`) em todas as interações + mira central reativa + *item glint* PS1 nos documentos e quadros de aviso.
  * Perseguidor redesenhado com silhueta corcunda/assimétrica + 3 novos sons 3D (respiração gutural, garras no ferro e grunhido).
* **Laboratório de Testes (`[F4]`):** Painel para testar isoladamente cada anomalia/evento/ato pelos códigos fixos (`ANM-00`..`ANM-10`, `EVT-01`..`EVT-02`, `ATO-01`/`ATO-03`) com `[R]` para repetir no 5º andar.
* **Assets PNG Reais (`assets/textures/`):** Concreto real, porta corta-fogo, rosto sombrio, mão no vidro e pôster fotográfico brasileiro `ALUGA-SE SALAS — TORRE SUL` (normal + macabro), sem telefones ou nomes pessoais legíveis.

## 6. Próximos Passos Planejados
* **Exportação Web (HTML5) para iPhone / Safari — PREPARAÇÃO CONCLUÍDA:**
  1. Renderizador alterado para **`GL Compatibility` (WebGL 2)** em `project.godot` + orientação paisagem mobile e shader `ps1_post.gdshader` seguro para GLSL ES 3.00 / Safari.
  2. **Controles Touch multi-toque automáticos (`scripts/touch_controls.gd`)** implementados (invisíveis no PC; ativação automática em iPhone/iPad/Android/touch): joystick esquerdo com corrida automática na borda, arraste direito para câmera, botões `E / USAR` (toque + segurar para travar porta contra o Perseguidor), `AGACHAR` (toggle), `NOTAS` e `PAUSA`.
  3. `procedural_textures.gd` prioriza `ResourceLoader.exists` / `load(...)` para o `.pck` na Web, áudio desbloqueia no 1º toque (`JOGAR`) no Safari iOS e botão `SAIR` fica oculto na Web.
  4. **Próximo passo do criador:** Exportar **Web (Single-Threaded, `Thread Support` desligado)** no Godot 4.5.1 e subir no **itch.io** ou **GitHub Pages**.
* **Mais Pôsteres Fotográficos Reais:** Substituir os cartazes gráficos simples (que o usuário não curtiu tanto quanto o da Torre Sul) por mais anúncios comerciais fotográficos retrô anos 90 (naturais, sem cartaz de desaparecido, sem telefones nem nomes pessoais).
* **Samples Reais de Áudio (`assets/sfx/`):** **11 gravações reais em `.mp3` integradas** no `audio_synth.gd`, `player_controller.gd`, `stairwell_segment.gd` e `main.gd` mantendo os barramentos DSP (`Stairwell`, `Muffled`, `Scare`): `passos lentos.mp3` (loop contínuo sincronizado à velocidade do jogador), `Perseguidor passos.mp3` + `respiracao perseguidor.mp3` (Perseguidor 3D), `abrindo porta.mp3` / `fechando porta.mp3`, `morte som.mp3` (sustos 3D), `Nome Breu.mp3` (title card `B R E U`), `ruidos enventuais.mp3` (trechos aleatórios no escuro), `som ambiente.mp3`, `som de chuva.mp3` (chuva suave constante que aumenta ao chegar perto das janelas e na rua) e `trovao.mp3` (sincronizado aos relâmpagos e apagão).
* **Modelos 3D (`.scn` / Mixamo em `assets/models/`):** **Perseguidor e entidade de susto 3D já atualizados com o modelo animado `Maynard` do Mixamo** (`assets/models/pursuer_maynard.scn`, 1,44 MB otimizado com texturas PS1 256×256 `Nearest` e 3 animações: `walk` / *Mutant Walking*, `idle` / *Thriller Idle* e `attack` / *Mutant Punch*; backups `.fbx` originais preservados em `assets/models/raw_fbx/` com `.gdignore`). Próximo passo opcional: props-chave 3D.
* **Fase 2 (Opcional no futuro):** Aumentar agressividade das luzes/Perseguidor quando o jogador volta subindo do Térreo após descobrir a trava.

---

## 7. Memória de Contexto & Preferências Inegociáveis do Criador
* **Pasta Oficial do Projeto:** `C:\Breu` (renomeada de `C:\Torre 12`)
* **Repositório GitHub:** `https://github.com/PedroAlenckar/Breu` (branch `main`, último commit `5a5c86e`)
* **Executável do Godot:** `"C:\Users\Pedro Alencar\Documents\Godot\Godot_v4.5.1-stable_win64.exe"` (usar `--headless --path "C:\Breu" --log-file ... --quit-after 3` via `Start-Process -Wait -NoNewWindow` no PowerShell 5.1 para validar).
* **O que o criador EXIGE manter / evitar:**
  * **Comunicação:** Português do Brasil, direta e objetiva.
  * **NUNCA** colocar números de telefone/celular reais nem nomes pessoais legíveis em pôsteres ou documentos (risco jurídico/LGPD).
  * **NUNCA** usar cartazes de "Desaparecido" — apenas **anúncios comerciais e informativos naturais de prédio** (estilo o pôster fotográfico `ALUGA-SE SALAS — TORRE SUL`, que o criador amou!).
  * **NUNCA** reativar `ANM-02` (`STATIC_DARK_FIGURE`), som de respiração ao correr, barra de controles fixa no topo, texto vermelho na morte (manter Opção A: corte seco pro preto → acordar ofegante no 10º andar da escada, sem repetir o prólogo), nem luz fixa iluminando o patamar no breu.
  * **NUNCA** implementar Fase 2 de dificuldade agora (usuário pediu explicitamente para deixar para depois).
  * **MANTER** checagem direcional (`is_looking_at`) nas interações, leitor de documentos `[E]`, Laboratório de Testes `[F4]` (códigos `ANM-00`..`ANM-10`, `EVT-01`..`EVT-02`, `ATO-01`/`ATO-03`), e agachado + `[E]` exclusivamente para travar porta contra o Perseguidor.
