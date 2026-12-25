# Bears Bootcamp — Campanha "A Última Noite em Pinheiral"

**Status:** Fase 1, documento de design. Nada de código mudou nesta fase.
**Data:** 23 dez 2026.
**Base:** a análise e o plano de 23 dez 2026 (Parte B), o escopo de defesa de 12 dez ([`zombie-defense-scope.md`](zombie-defense-scope.md), agora histórico) e o código em `main` no commit `35923fb`.
**Decisões:** as escolhas de engenharia e as 10 decisões de produto estão em [`DECISIONS.md`](DECISIONS.md). **Tudo que depende de uma decisão está marcado com (D1) … (D10).**
**Revisão:** 23 dez 2026, correções do Cleber por voz e pedido para seguir em ciclos de iteração:
- **17:54** — os botões Pular e Atirar se sobrepõem hoje; a próxima build precisa de interface totalmente polida, sem controles sobrepostos (seção 10.3).
- **17:56** — os ursos são os jogadores (e os ursos aliados), nunca os inimigos. Os inimigos são zumbis, e os três tipos atuais (Zumbi, Zumbi de lava, Zumbi rei) ficam como estão. Os especiais propostos estão **fora do escopo** (seção 4.2).
- **18:38** — seguir em ciclos de iteração sem parar para perguntar, até um épico completo estar pronto para o Cleber testar, com boa interface, história e dinâmica. Para isso, D1 e D3 a D8 usam as recomendações do plano como **padrão de trabalho até o teste do Cleber**. Isso **não** é aprovação do plano. D9 e D10 continuam aguardando. O primeiro épico completo jogável é o **Ato 1 completo** (seção 14.1).
**Backlog:** [`campanha-backlog.md`](campanha-backlog.md).

Legenda dos números:
- **Travado** = regra do Cleber já em vigor (escopo de 12 a 17 dez ou código atual confirmado por ele).
- **Inicial** = chute de design para o primeiro playtest. Muda com playtest sem precisar de nova decisão.
- **(Dn)** = depende da decisão número n.
- **Padrão de trabalho até o teste do Cleber** = recomendação do plano usada para seguir o desenvolvimento (pedido de 18:38). Não é aprovação; o Cleber pode mudar no teste.

---

## 0. Regras que não mudam

| Regra | Origem |
| --- | --- |
| Público de **9 a 14 anos**. Noite e susto leve sim; terror, gore e sangue não. | Travado, 12 dez |
| **1 a 5 jogadores** por servidor. | Travado, 12 dez (D8: manter, padrão de trabalho até o teste do Cleber) |
| **Somente português** no que o jogador vê e ouve. Sem seletor de idioma. | Travado, 17 dez |
| **Nada no centro da tela durante o jogo.** Só **Fim de jogo**, **Vitória** e **Pausa** podem usar modal central. | Travado (regra de UX), PR #14 e #15 |
| Zumbis derrotados **viram névoa** e somem. Sem sangue, sem membros, sem gritos. | Travado |
| Armas na ordem **faca → martelo → taco → pistola → escopeta**. Começa com a faca. Sem metralhadora. | Travado, 12 dez |
| Dinheiro vem de **zumbis afastados**, **etapas concluídas** e **locais protegidos**, mais um **bônus da campanha**. | Travado, 12 dez |
| Construção de cobertura com materiais achados no local. | Travado, 12 dez |
| Sem fogo amigo. Sem PvP. Zumbis nunca são jogadores. | Travado, 12 dez |
| Sem monetização com Robux. | Travado, 12 dez |
| Todo conteúdo visto e ouvido é **original**. Só ideias gerais de design são adaptadas (capítulos, ciclos de ritmo, resgate de colega caído, finais). | Pedido do Cleber, 23 dez |
| **Ursos são só os jogadores e os ursos aliados. Os inimigos são zumbis.** Os três tipos atuais (Zumbi, Zumbi de lava, Zumbi rei) ficam como estão: visual, nome e comportamento. | Correção do Cleber, 23 dez 17:56 |
| **Interface polida, sem controles sobrepostos** (começando por Pular × Atirar), em celular, tablet, desktop e controle. | Correção do Cleber, 23 dez 17:54 |

---

## 1. Resumo do produto

### 1.1 Para quem

Crianças de **9 a 14 anos** que jogam Roblox com amigos ou com um adulto da família, em sessões de **20 a 30 minutos**. Muitos jogam no celular. Leem português, mas não querem ler parágrafos. Gostam de susto leve, de salvar o amigo e de ganhar coisas.

### 1.2 O único trabalho do jogo

> **Atravessar a noite juntos e chegar ao ônibus antes do amanhecer, salvando os amigos pelo caminho.**

Toda mecânica nova precisa servir a esse trabalho. Se não ajuda a "avançar juntos", "salvar o amigo" ou "chegar ao fim", fica para depois.

### 1.3 Critérios de sucesso

Medidos nos portões de playtest (seção 14) e, depois de publicado, nos dados do Roblox.

| # | Critério | Meta inicial | Como medir |
| --- | --- | --- | --- |
| S1 | Uma criança entende o objetivo sem ajuda | 9 de 10 crianças dizem o objetivo do capítulo quando perguntadas | Teste humano |
| S2 | O Ato 1 tem começo, meio e fim | 100% dos playtests conseguem começar, atravessar e terminar o Ato 1 sem trava | Playtest multiagente + humano |
| S3 | Duração | Ato 1 entre **15 e 25 min** em grupo de 2 a 5 | Telemetria de playtest |
| S4 | Dá para vencer | Grupo de 2 vence o Ato 1 em até **2 tentativas** no Normal | Playtest |
| S5 | Resgate acontece | Em co-op, **≥ 70%** das quedas terminam em socorro antes de "fora" | Contador no servidor |
| S6 | Ritmo | Cada capítulo tem pelo menos **1 pico e 1 descanso** registrados pelo Diretor | Log do Diretor |
| S7 | Faixa etária | Zero relato de "fiquei com medo de verdade" ou "não gostei do susto" em teste com crianças | Pergunta direta após o teste |
| S8 | Interface | Zero elemento no centro da tela durante o jogo nas capturas de desktop e celular | Auditoria de UX |
| S9 | Desempenho | ≥ 50 fps no desktop e ≥ 30 fps num celular médio, com 5 jogadores e 30 zumbis ativos | MicroProfiler |
| S10 | Vontade de voltar | No teste humano, a criança pede para jogar o Ato 2 | Teste humano |

---

## 2. História original: "A Última Noite em Pinheiral" (D5)

*Padrão de trabalho até o teste do Cleber: recomendação do plano (23 dez, 18:38). Não é aprovação.*

### 2.1 Premissa

Na última sexta-feira antes das férias, a escola de Pinheiral faz a **Noite do Acampamento dos Ursos**: os alunos dormem na escola, com gincana, fogueira no pátio e cinema na quadra. Perto da meia-noite, uma **névoa azulada** sobe dos bueiros do bairro. Quem é tocado pela névoa fica **sonâmbulo**: anda devagar, resmunga e quer levar todo mundo para dentro da névoa.

Não há sangue, mordida ou ferimento. O sonâmbulo encosta, o urso perde **energia**, e sem energia o urso **cai sentado, tonto e com sono**.

### 2.2 O grupo e o rádio

Cinco ursos do clube Bears Bootcamp ficaram acordados depois da hora. Na secretaria, a professora deixou um rádio ligado. Pelo rádio fala o **Seu Tobias**, zelador aposentado do bairro, que conhece cada rua. Ele avisa: o **ônibus das férias** sai da **estação no fim da avenida** ao amanhecer, e o caminho passa por vários pontos do bairro. Seu Tobias só aparece pela voz (texto na borda da tela, com um bipe de rádio).

### 2.3 Os cinco atos

| Ato | Nome | Problema | Objetivo concreto | Final do ato | Gancho para o próximo |
| --- | --- | --- | --- | --- | --- |
| 1 | **A Escola** | A névoa entrou no prédio e o portão da frente travou | Ligar o gerador da escola para abrir o portão dos fundos | **Resistência:** segurar o pátio enquanto o gerador esquenta | O portão abre para a rua, e a rua está cheia de névoa |
| 2 | **O Bairro** | Ruas tomadas; Seu Tobias diz que o sino da igreja espanta a névoa por um tempo | Tocar o sino da igreja | **Resistência:** o sino chama a horda; resistir até ele parar de tocar | O sino abre caminho, mas começa uma tempestade |
| 3 | **A Chuva de Névoa** | A tempestade espalha a névoa e o rádio está morrendo | Juntar pilhas para o rádio | **Coleta:** levar pilhas até o rádio enquanto ondas chegam | O rádio volta e Seu Tobias avisa: o mapa da estação ficou na padaria |
| 4 | **O Caminho de Volta** | O caminho para a estação está trancado sem o mapa | Buscar o mapa na padaria e voltar | **Travessia:** atravessar um percurso difícil até a saída com o mapa | O mapa mostra o atalho para a avenida da estação |
| 5 | **A Estação** | O ônibus não vai enxergar o grupo na névoa | Ligar o farol da torre e esperar o ônibus | **Final da campanha:** ligar o farol, resistir até o amanhecer, embarcar | Fim |

### 2.4 Final

O ônibus chega quando o sol nasce e a névoa se desfaz. Os sonâmbulos acordam e voltam a ser moradores do bairro: confusos, de pijama, pedindo desculpas. Tom final: alívio, risada e amizade. **Ninguém morre.** Um zumbi derrotado vira uma nuvenzinha de névoa e some, mantendo a regra visual de hoje (hoje a dissolução é em cubos cinza; a proposta é trocar por névoa azul clara, ver seção 7.4).

### 2.5 Como a história é contada

| Meio | Regra |
| --- | --- |
| **Cartela de ato** | Nome do ato + uma frase de objetivo, no canto superior esquerdo, abaixo da vida, por 4 s. Nunca no centro. |
| **Rádio do Seu Tobias** | Mensagens curtas (até 90 caracteres) na faixa de objetivo do topo, com bipe. Elas trocam o objetivo atual. |
| **Falas dos ursos** | Uma linha curta (até 60 caracteres), na legenda do canto inferior esquerdo, acima do controle de toque, por 3 a 4 s. Nunca duas ao mesmo tempo. |
| **Cenário** | Cartazes da gincana, mochilas e sacos de dormir largados, luzes piscando, névoa mais densa a cada ato. |
| **Placar do ato** | Na tela **Vitória** do fim do ato (modal central permitido): zumbis afastados, colegas salvos, tempo, R$ ganhos. |

Exemplos de texto do Ato 1 (originais, para a fase 6 refinar):

| Momento | Quem | Texto |
| --- | --- | --- |
| Cartela | — | **Ato 1 · A Escola** — Achem um jeito de sair da escola. |
| Início | Seu Tobias | "Alô? Tem alguém acordado aí? Aqui é o Tobias, o zelador." |
| Início | Seu Tobias | "A névoa deixa todo mundo sonâmbulo. Fiquem juntos e saiam pelos fundos." |
| Lanterna achada | Nina | "Achei a lanterna grande! Agora ninguém se perde." |
| Primeiro zumbi | Téo | "Ele tá andando dormindo! Empurra ele, mas sem medo." |
| Colega caiu | Lia | "Calma, eu te levanto!" |
| Gerador | Seu Tobias | "O gerador leva um tempinho pra esquentar. Segurem o pátio!" |
| Portão aberto | Dudu | "Abriu! Corre, corre, corre!" |
| Fim do ato | Bento | "Primeira parte feita. Próxima: o bairro." |

---

## 3. Personagens: os cinco ursos (D6)

*Padrão de trabalho até o teste do Cleber: recomendação do plano (23 dez, 18:38). Não é aprovação.*

Cinco ursos, um por vaga do servidor. Cada um tem personalidade e uma **função** com vantagens pequenas. **Ninguém tem exclusividade:** todos constroem, curam, atiram e socorrem.

| Urso | Personalidade | Função | Vantagens (Inicial) | Cor de destaque |
| --- | --- | --- | --- | --- |
| **Téo** | Líder animado, sempre com um plano | **Construtor** | Mantém a vantagem atual (baús pessoais rendem o dobro). Novo: constrói 25% mais rápido. | Vermelho |
| **Lia** | Cuidadosa, enfermeira do clube | **Médica** | Mantém a vantagem atual (recebe 15% menos dano). Novo: socorre em 1,6 s em vez de 2,5 s; kit de curativos cura +20. | Branco com coração vermelho (nunca cruz vermelha: emblema protegido) |
| **Bento** | Esportista, mira boa, competitivo e leal | **Atirador** | Mantém a vantagem atual (+10% de dano de tiro). Novo: recarrega 15% mais rápido. | Preto com faixa vermelha |
| **Nina** | Curiosa, exploradora | **Exploradora** (nova) | Baús e itens a até 40 studs ficam marcados (contorno) por 8 s a cada 20 s; usa objetivos 30% mais rápido. | Amarelo |
| **Dudu** | O menor e o mais corajoso, faz barulho | **Distração** (nova) | Apito próprio (recarga 30 s): zumbis comuns a até 30 studs vão até o Dudu por 4 s; socorrer um colega caído leva metade do tempo (o texto original falava em "colega agarrado"; como não há zumbis que agarram, seção 4.2, a vantagem passa para o socorro de caídos). | Azul |

Regras:
- Cada jogador escolhe um urso no início do ato. Dois jogadores **não** podem pegar o mesmo urso; quem entra depois pega um livre.
- Visual: ursos originais, cartunescos, com o uniforme vermelho, branco e preto da escola e um acessório que identifica cada um (boné do Téo, bolsa de curativos da Lia, faixa de cabelo do Bento, mochila com lanterna da Nina, apito no pescoço do Dudu). Nada copiado de outro jogo.
- **Ursos aliados do computador** quando faltarem jogadores: D7 como padrão de trabalho até o teste do Cleber, ou seja, opcionais e só depois do Ato 1, se o solo mostrar frustração. Até lá, o solo usa a regra solo da seção 9.4.

---

## 4. Zumbis

Os ursos são os jogadores e os ursos aliados. **Os inimigos são sempre zumbis.** Nenhum urso é inimigo (correção do Cleber, 23 dez 17:56).

### 4.1 Base (já existem no código)

Números atuais de `Balance.luau` (Travado como ponto de partida; ajustáveis por playtest).

| Tipo | Nome no jogo | Velocidade | Vida | Dano (ato 1 / 3 / 5) | R$ | Papel |
| --- | --- | --- | --- | --- | --- | --- |
| Zombie | **Zumbi** | 12 | 40 | 4 / 9 / 12 | 10 | Comum, lento, perigoso em grupo |
| Lava | **Zumbi de lava** | 14 | 70 | 10 / 15 / 20 | 15 | Mais rápido, brilha laranja |
| King | **Zumbi rei** | 10 | 220 | 18 / 27 / 36 | 50 | Chefe dos clímax e finais; empurra |

O dano hoje sobe por **onda** (×1, ×1,5, ×2). Na campanha ele sobe por **ato**: atos 1–2 usam a coluna da onda 1, atos 3–4 a da onda 2, ato 5 a da onda 3. Dentro de um final de ato, as três ondas continuam usando ×1 / ×1,5 / ×2 sobre a base do ato, limitado à coluna da onda 3.

O zumbi "Yard" (segunda noite) sai da campanha. Observação para revisão: o "Yard" é um quarto tipo do código atual (`Balance.Yard`, só na segunda noite), não um dos três tipos. Tirá-lo da campanha não muda o visual, o nome nem o comportamento de Zumbi, Zumbi de lava e Zumbi rei, mas é uma escolha de escopo que o Cleber ainda não confirmou. O código do modo "defesa" não muda. A coroa, o brilho de lava e o lenço vermelho continuam.

Na campanha, os três tipos mantêm o visual, os nomes e o comportamento de hoje. A única mudança prevista é a escala de dano por ato da tabela acima (número ajustável por playtest). A troca da dissolução em cubos cinza por névoa azul clara (seções 2.4 e 13) é só efeito visual e continua como proposta.

### 4.2 Zumbis especiais propostos — NÃO APROVADO / FORA DO ESCOPO (D2)

> **Fora do escopo pela correção do Cleber de 23 dez 2026, 17:56:** os inimigos são zumbis e os três tipos atuais ficam como estão. Os especiais propostos pelo plano (Zumbi Balão, Zumbi Laçador, Zumbi Saltitante, Zumbi Trator, Zumbi Gosma, Zumbi Carona, Zumbi Sonolento) **não estão aprovados e não serão construídos**, a menos que o Cleber os aprove depois. O texto abaixo fica só como registro do que foi proposto. Nada nele é trabalho planejado.

A campanha usa **só os três tipos da seção 4.1**. O "motivo para ficar junto" vem de bandos maiores vindos de trás, de resgatar colegas caídos e das funções dos ursos, não de especiais.

<details>
<summary>Registro da proposta de especiais (não aprovado / fora do escopo)</summary>

Cada especial cria um motivo para **ficar perto do grupo** e uma chance de **salvar o amigo**. Todos seguem a **regra suave**:

1. Nenhum especial derruba de um golpe.
2. Todo especial toca um **aviso sonoro próprio 3 s antes** de agir, e um ícone pequeno aparece na borda direita.
3. Todo "agarrão" **solta sozinho** depois de um tempo máximo, mesmo sem ajuda (o solo nunca trava).
4. A tela nunca escurece. "Cegar" vira um leve embaçado colorido nas bordas.
5. Nenhum especial é feio de propósito: mesmo rosto redondo e olhos de ponto dos zumbis base, com roupa e acessório próprios.

| Nome | Função | Como funciona | Contramedida | Solta sozinho | Vida | Vel. | R$ | Aviso sonoro | Estreia |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **Zumbi Balão** | Chama horda | Balão de festa amarrado no pulso. Se estourar a até 8 studs de um urso, solta **purpurina azul** que marca o urso por 6 s; os comuns preferem quem está marcado | Estourar de longe (1 tiro ou 1 golpe) | — | 20 | 8 | 20 | Rangido de borracha | Ato 1, cap. 3 |
| **Zumbi Laçador** | Puxa à distância | Laça um urso com uma corda de pula-corda a até 30 studs e puxa a 4 studs/s. O urso puxado não ataca; perde 2 de energia/s | Colega acerta o Laçador (qualquer dano) ou chega a 6 studs do urso puxado | 4 s | 60 | 11 | 25 | Corda girando | Ato 2 |
| **Zumbi Saltitante** | Derruba | Pula até 20 studs e derruba um urso, que fica sentado e tonto (perde 3/s) | Colega dá um golpe corpo a corpo no Saltitante | 3 s | 50 | 15 | 25 | Mola "boing" | Ato 2 |
| **Zumbi Trator** | Separa o grupo | Corre em linha reta 30 studs, empurra quem estiver no caminho (8 de dano, 6 studs de empurrão) e leva um urso até 12 studs adiante; bate na parede e fica tonto 3 s | Sair da linha; bater nele enquanto está tonto (dano ×2) | ao bater | 160 | 9 (22 na corrida) | 40 | Motor de brinquedo | Ato 3 |
| **Zumbi Gosma** | Nega área | Joga gosma de slime verde num círculo de 10 studs que dura 8 s; dentro, o urso anda a 60% e perde 2/s | Sair da gosma; ela some sozinha | — | 45 | 10 | 20 | Bolha "plop" | Ato 3 |
| **Zumbi Carona** | Desvia | Pula nas costas de um urso e o faz andar para o lado por até 4 s | Colega dá um empurrão; ou o urso aperta o botão de se soltar 5 vezes | 4 s | 40 | 16 | 25 | Risadinha boba | Ato 4 |
| **Zumbi Sonolento** | Evitar | Dorme sentado num canto, roncando. Acorda com tiro a até 25 studs, lanterna apontada a até 12 studs, ou urso a até 6 studs. Persegue quem acordou por 15 s (12 de dano por golpe) e volta a dormir | Passar devagar e em silêncio; ou derrotar com o grupo junto | — | 300 | 14 | 60 | Ronco alto | Ato 4 |

Limites de população (Inicial): no máximo **1** especial vivo com 1–2 ursos, **2** com 3–5 ursos, e nunca dois do mesmo tipo ao mesmo tempo. Cada especial tem recarga de 40 s depois de ser derrotado.

**Resultado (23 dez, 17:56):** D2 recusada por enquanto. Todos os atos usam só os três tipos base e trocam o "motivo para ficar junto" por bandos maiores vindos de trás.

</details>

### 4.3 Proibido na campanha

Nomes, visuais ou sons parecidos com os especiais de Left 4 Dead (vômito, língua, prender no chão batendo, ácido, choro que mata, pedras arremessadas, montar e guiar). Qualquer zumbi novo, se um dia for aprovado, teria nomes, aparência, efeitos e sons próprios.

---

## 5. Estrutura: capítulos, salas de descanso, objetivos e finais (D4)

*Padrão de trabalho até o teste do Cleber: recomendação do plano (23 dez, 18:38). Não é aprovação.*

### 5.1 Mapa da campanha

**5 atos, 15 capítulos**, de 4 a 7 min cada. Um ato cabe em uma sessão de 20 a 30 min.

| Ato | Capítulo | Tipo | Objetivo | Clímax ou final |
| --- | --- | --- | --- | --- |
| 1. A Escola | 1. A sala do acampamento | Travessia (tutorial) | Pegar a lanterna e a mochila, ouvir o rádio, chegar à sala dos professores | — |
| | 2. Os corredores | Travessia + clímax | Atravessar o prédio até a enfermaria | **Clímax:** a porta de enrolar da cantina sobe devagar e o sinal da escola toca |
| | 3. O pátio e o gerador | Final de ato | Achar a manivela, ligar o gerador, abrir o portão dos fundos | **Resistência:** 3 ondas no pátio |
| 2. O Bairro | 4. A rua da escola | Travessia | Chegar à banca de jornal | — |
| | 5. A praça | Travessia + clímax | Atravessar a praça até a igreja | **Clímax:** o chafariz liga sozinho e faz barulho |
| | 6. A igreja e o sino | Final de ato | Subir a escada e tocar o sino | **Resistência:** até o sino parar de tocar |
| 3. A Chuva de Névoa | 7. O estacionamento | Travessia | Abrir a cancela | — |
| | 8. A loja de conveniência | Travessia + coleta | Pegar a primeira caixa de pilhas | **Clímax:** o alarme da loja dispara |
| | 9. Volta com as pilhas | Final de ato | Levar 6 pilhas até o rádio | **Coleta** sob ondas |
| 4. O Caminho de Volta | 10. A padaria | Travessia | Achar o mapa da estação | — |
| | 11. O beco | Travessia | Atravessar o beco escuro até a mansão | — |
| | 12. A mansão abandonada | Final de ato | Atravessar a mansão até o atalho | **Travessia difícil** até a saída |
| 5. A Estação | 13. A avenida | Travessia | Chegar à estação | **Clímax:** a cancela do trem desce e toca |
| | 14. A plataforma | Travessia + clímax | Ligar a energia da torre | **Clímax:** religar 3 disjuntores |
| | 15. A torre do farol | Final da campanha | Ligar o farol e esperar o ônibus | **Resistência até o amanhecer** + embarque |

Locais já previstos que continuam: escola, igreja, estacionamento, mansão. A praça e a padaria, que eram propostas, viram capítulos. A cidade Pinheiral do `CityBuilder` fornece ruas e avenidas para os atos 2, 4 e 5.

### 5.2 Salas de Descanso

| Regra | Valor |
| --- | --- |
| Onde | No fim de cada capítulo (e uma sala de início no começo de cada ato). |
| Como termina o capítulo | Todos os ursos **em pé** estão dentro e alguém fecha a porta (segurar 1 s). Ursos caídos precisam ser socorridos antes; ursos "fora" não contam. |
| Porta | Abre para dentro, 6 × 8 studs. Zumbis não passam por ela. Fica verde quando todos os ursos em pé estão dentro. |
| Dentro | Energia volta a 100. Lojinha (balcão). Mesa de construção com 6 de madeira. Quadro com o objetivo do próximo capítulo. Caminhas de resgate (seção 9.3). |
| Tempo | Sem relógio. O próximo capítulo começa quando alguém abre a porta de saída. |
| Checkpoint | Perder o capítulo volta para a sala de descanso do início desse capítulo, **com o R$ e as armas que cada urso tinha ao entrar nela.** |
| Interface | Painel da loja e da construção na gaveta da esquerda, como hoje. Nada no centro. |
| Segurança | Zumbis não surgem a menos de 60 studs de uma sala de descanso ocupada, e não entram nela. |

### 5.3 Objetivos

Cada capítulo tem **um objetivo visível por vez**, escrito na faixa do topo, com seta discreta no mundo (o `PathArrows` atual). Tipos de objetivo:

| Tipo | Exemplo | Regra |
| --- | --- | --- |
| Chegar | "Cheguem à sala dos professores" | Zona de chegada |
| Pegar | "Peguem a manivela na zeladoria" | Item brilhante; um urso carrega; se cair, o item fica no chão |
| Usar | "Liguem o gerador" | Segurar o botão por 2 s (Nina: 1,4 s) |
| Levar | "Levem 6 pilhas até o rádio" | Contador na faixa do topo |
| Resistir | "Segurem o pátio" | Barra de progresso na faixa do topo |

### 5.4 Clímax e finais

- **Clímax** é disparado pelos jogadores, nunca pelo relógio. Antes do gatilho, o Diretor espera (só errantes). O gatilho mostra "Preparem-se" na faixa do topo e dá **30 s de construção** antes de começar (botão **Pronto** pula).
- **Durante o clímax** o Diretor manda bandos contínuos até o objetivo terminar. Não há derrota por tempo.
- **Final de ato** segue um roteiro fixo, com as **três ondas** do jogo atual dentro dele (assim a regra "três ondas por local" continua valendo dentro dos finais):

| Fase do final | Ato 1 (Inicial) |
| --- | --- |
| Preparação | 60 s de construção, **Pronto** pula |
| Onda 1 | 3 × número de ursos jogadores, mistura `WaveMix[1]`, relógio 70 s |
| Pausa | 30 s, energia volta a 100 |
| Onda 2 | 10 × número de ursos jogadores, mistura `WaveMix[2]`, relógio 100 s |
| Pausa | 30 s |
| Onda 3 | 18 × número de ursos jogadores, mistura `WaveMix[3]` (Zumbi rei entra), relógio 160 s |
| Fim | Quando a última onda acaba, o objetivo se completa (portão abre) e os ursos correm até a zona de saída |

Os multiplicadores 3 / 10 / 18 são os do código atual (`Balance.WaveMultiplier`, playtest de 14 dez). O limite de 30 corpos ativos e a fila continuam.

---

## 6. Diretor de Ritmo (original)

O **Diretor de Ritmo** decide **quando** e **de onde** os zumbis aparecem nas travessias e nos clímax. Ele muda o ritmo, não a quantidade das ondas dos finais.

### 6.1 Intensidade

Cada urso tem uma **intensidade** de 0 a 100 (Inicial):

| Evento | Intensidade |
| --- | --- |
| Levou dano | + dano × 1,0 |
| Caiu (energia 0) | + 40 |
| Zumbi derrotado a até 8 studs | + 4 |
| Zumbi derrotado entre 8 e 16 studs | + 2 |
| Queda com o tempo | − 6 por segundo, **só** se nenhum zumbi atacou o urso nos últimos 3 s |

**Intensidade do grupo** = a maior entre os ursos em pé.

### 6.2 Fases

```text
Construção ──(grupo ≥ 70)──▶ Pico ──(4 s)──▶ Queda ──(grupo < 35 e nenhum zumbi a 30 studs, ou 20 s)──▶ Descanso ──(25 s ou grupo avançou 120 studs)──▶ Construção
```

| Fase | O que o Diretor faz | Números iniciais |
| --- | --- | --- |
| **Construção** | População completa: errantes e bandos | Bando a cada 100–160 s (sorteado); errantes até a densidade da área |
| **Pico** | Mantém a população por mais um pouco | 4 s depois de passar de 70 |
| **Queda** | Para de criar bandos; deixa o combate atual acabar | Até o grupo cair abaixo de 35 e não haver zumbi a 30 studs, máximo 20 s |
| **Descanso** | Quase nada: só errantes que já existiam | 25 s (faixa 20–40 s), ou até o grupo avançar 120 studs no caminho |

O plano chama a primeira fase de "Construção". Para não confundir com o menu **Construir**, o nome interno no código é `BuildUp` e o jogador nunca vê o nome da fase.

### 6.3 População

| Item | Regra inicial |
| --- | --- |
| **Errantes** | 1 por 1 500 studs² de área andável da zona ativa, máximo 12 vivos. Surgem fora da vista, a 40–120 studs do urso mais próximo. Ficam parados ou andando à toa até perceber um urso a 30 studs. |
| **Bando** | 6 + 2 por urso além do primeiro (máx. 16). Vem **de trás** do grupo (pontos com distância no caminho menor que a do urso mais atrasado), fora da vista, a 60–120 studs, e corre direto para o grupo. |
| **Chefe (Zumbi rei)** | Nas travessias: no máximo 1 por capítulo, sorteado num ponto marcado, com 50% de chance a partir do Ato 2. Sempre nos finais (onda 3). |
| **Limite de corpos** | **30** ativos (Travado como regra de desempenho). O excesso fica numa fila só de dados; entram no máximo 2 por segundo. |
| **"Fora da vista"** | Ponto de surgimento sem linha de visão (raycast) para a cabeça de nenhum urso, e acima da distância mínima. O servidor não conhece a câmera de cada cliente, então a regra usa só raycast + distância. |
| **Perto de sala de descanso** | Nada surge a menos de 60 studs de uma sala ocupada. |

### 6.4 Progresso no caminho

Cada capítulo tem **marcos** (peças invisíveis com atributo `Distancia`) a cada ~24 studs ao longo do caminho principal. O progresso de um urso é a `Distancia` do marco mais próximo. Isso dá ao Diretor "quem está na frente", "quem está atrás" e "quanto o grupo avançou" sem calcular caminhos a cada quadro.

### 6.5 Itens

Cada capítulo marca de 8 a 14 **pontos de item**. No início do capítulo o Diretor sorteia 50% deles. Se a energia média dos ursos em pé ficar abaixo de 40 por mais de 20 s, o Diretor coloca um **suco de caixinha** no próximo ponto livre à frente do grupo (no máximo 1 por capítulo).

### 6.6 Variação entre partidas

Cada capítulo pode ter de 1 a 3 **variantes** marcadas (uma porta trancada ou aberta, uma cerca que muda o caminho). O Diretor sorteia uma por variante no início do capítulo.

### 6.7 Dificuldade

O primeiro lançamento tem **um nível só (Normal)**. Um nível "Fácil" (bandos 30% menores, dano −30%) fica no backlog como "Could".

---

## 7. Itens

### 7.1 Inventário

Hotbar de baixo, como hoje, com espaços fixos:

| Espaço | Conteúdo |
| --- | --- |
| 1 | Corpo a corpo (faca, martelo ou taco) |
| 2 | À distância (pistola ou escopeta) |
| 3 | Cura grande (kit de curativos) |
| 4 | Cura pequena (suco de caixinha) |
| 5 | Arremessável (um tipo por vez) |

### 7.2 Lista

| Item | Categoria | Efeito (Inicial) | Uso | Onde aparece | Preço na loja |
| --- | --- | --- | --- | --- | --- |
| Faca, martelo, taco | Corpo a corpo | Números atuais | — | Já existem | 0 / 80 / 200 |
| Pistola, escopeta | À distância | Números atuais | — | Já existem | 450 / 960 |
| Caixa de balas | Munição | Pistola +36; escopeta +12 | — | Loja e pontos de item | 10 / 70 |
| **Kit de curativos** | Cura grande | +60 de energia (Lia: +80) em si ou num colega | Segurar 3 s parado | Salas de descanso, pontos raros | 60 |
| **Suco de caixinha** | Cura pequena | +20 de energia | 1 s, pode andar | Pontos de item | 25 |
| **Despertador** | Reviver | Acorda um colega "fora" no lugar, com 50 de energia | Segurar 3 s perto da caminha ou do ponto onde ele saiu (D3) | Loja da sala de descanso (máx. 1 por urso) | 80 |
| **Apito luminoso** | Arremessável | Zumbis comuns a até 30 studs vão até onde caiu por 6 s | Arremessar | Pontos de item | 30 |
| **Pote de gosma azul** | Arremessável | Marca um zumbi por 6 s; os comuns vão atrás dele | Arremessar | Pontos de item | 35 |
| **Bomba de espuma** | Arremessável | Espuma num círculo de 12 studs por 8 s; zumbis andam a 40% | Arremessar | Pontos de item, raro | 45 |
| **Lanterna grande** | Objetivo / luz | Ilumina áreas escuras | Liga e desliga | Objetivo do Ato 1 | — |

Peças de construção (portas, muro, escada, armadilha, posto do urso), baús e materiais ficam como estão. Nas travessias a construção é menor: tampar uma passagem ou pôr uma armadilha.

Sem fogo, sem explosivos com dano visual forte: espuma, luz e som no lugar.

---

## 8. Economia

| Fonte | R$ (Inicial) | Observação |
| --- | --- | --- |
| Zumbi | 10 | Código atual |
| Zumbi de lava | 15 | Código atual |
| Zumbi rei | 50 | Código atual |
| Capítulo concluído | 60 para cada urso conectado | Equivale à "onda concluída" das regras travadas |
| Ondas do final do ato | 40 / 80 / 140 | `Balance.WavePay` atual |
| Ato concluído | 200 para cada urso | Equivale ao "local protegido" (`Balance.PlacePay`) |
| Campanha concluída | **1 000** para cada urso, uma vez | Bônus da campanha (Travado como fonte; valor do escopo de 12 dez) |

Regras:
- **Moeda na tela é R$**, como no código atual (`CoinsWord = "R$"`, decisão do Cleber de 14 dez). O plano fala em "Coins"; ver conflitos na seção 15.
- Quem dá o golpe final ganha o R$ daquele zumbi. Os prêmios de capítulo, onda e ato vão para todos os ursos conectados, inclusive quem está "fora".
- Loja só nas salas de descanso e nas preparações dos finais, na ordem atual das armas.
- Perder o capítulo devolve o R$ e as armas ao estado de entrada na sala de descanso (seção 5.2).
- R$, armas compradas e progresso da campanha **são salvos** entre sessões (ADR-004).
- Recompensas semanais e o cachecol continuam como estão.
- A **caixa misteriosa** (`Balance.MysteryCrate`) não entra na campanha: o escopo de 12 dez proíbe caixas misteriosas e a regra de itens pagos aleatórios do Roblox exige `PolicyService` e chances visíveis. Ver seção 15.

---

## 9. Queda, socorro, vitória e derrota (D3, D7)

*Padrão de trabalho até o teste do Cleber: recomendação do plano (23 dez, 18:38). Não é aprovação.*

### 9.1 Estados do urso

```text
Em pé ──(energia 0)──▶ Caído ──(colega segura 2,5 s)──▶ Em pé (50 de energia)
                         │
                         ├─(40 s sem socorro, ou +30 de dano enquanto caído)──▶ Fora
                         │
Fora ──(grupo fecha a sala de descanso e um colega acorda a caminha, ou Despertador)──▶ Em pé (50)
```

| Estado | Regras (Inicial) |
| --- | --- |
| **Em pé** | Normal. Energia 0 a 100. |
| **Caído** | Senta tonto, não ataca, não anda. A câmera baixa e as bordas ficam levemente dessaturadas. Uma barra de 40 s aparece na linha dele na lista de colegas. Zumbis perdem o interesse em caídos depois de 2 golpes (o portão de golpe de 0,4 s continua). |
| **Socorro** | Colega segura o botão de interação a até 6 studs por **2,5 s** (Lia: 1,6 s). Soltar zera o progresso. O caído volta com **50**. |
| **Fora** | Sai do capítulo. A câmera segue um colega (troca com os botões da borda). Faixa do topo: "Seus amigos vão te acordar na Sala de Descanso." |
| **Caminha de resgate** | Quando o grupo fecha a porta da próxima sala de descanso, cada urso "fora" aparece dormindo numa caminha. Um colega segura 3 s para acordá-lo, com 50 de energia (a sala de descanso depois completa para 100). |

### 9.2 Vitória e derrota

| Situação | Resultado |
| --- | --- |
| Todos os ursos em pé dentro da sala de descanso com a porta fechada | **Vitória do capítulo** |
| Final do ato completo (portão, sino, rádio, saída, farol) e ursos em pé na zona de saída | **Vitória do ato** — tela **Vitória** (modal central permitido) com placar |
| Embarcar no ônibus ao amanhecer | **Vitória da campanha** — tela **Vitória** com placar e bônus de R$ 1 000 |
| Todos os ursos caídos ou fora ao mesmo tempo | **Derrota do capítulo** — tela **Fim de jogo** (modal central permitido) com **Tentar de novo** (volta à sala de descanso do capítulo) e **Voltar ao início do ato** |

Não existe derrota por tempo.

### 9.3 Fim das 3 vidas (D3)

O sistema atual (`LivesRule`, 3 vidas com retorno automático depois de 3 s) é substituído pela máquina de estados acima no **modo campanha**, usando D3 como padrão de trabalho até o teste do Cleber. No modo "defesa" e em `main`, o código das 3 vidas continua (ADR-005).

### 9.4 Solo (D7)

| Opção | Regra |
| --- | --- |
| **Recomendada sem aliados** | Uma **levantada automática por capítulo**: na primeira queda, o urso levanta sozinho depois de 3 s com 50 de energia (parecido com as vidas de hoje). Na segunda queda, derrota do capítulo, com volta à sala de descanso. |
| **Com aliados do computador (D7, opcional)** | O jogador leva até 2 ursos aliados controlados pelo servidor, que seguem o grupo, atacam zumbis próximos e socorrem caídos. Aliados não pegam itens de objetivo, não compram e não contam para a cota das ondas. |

---

## 10. Interface: só nas bordas

### 10.1 Zonas

```text
┌────────────────────────────────────────────────────────────┐
│ [Energia][R$]      [ faixa de objetivo / rádio ]   [Botões]│  ← borda de cima
│ [Cartela do ato]                                   [Lista  │
│ [Gaveta: Loja /                                     de     │
│  Construir /            ZONA PROIBIDA               colegas│  ← borda direita
│  Funções]          (terço do meio, 20%–80% da altura)  ]   │
│                                                            │
│ [Legenda de fala]                                          │
│ [Controle de toque]  [ hotbar 1-5 ]   [Atirar]   [Pular]   │  ← borda de baixo
└────────────────────────────────────────────────────────────┘
```

| Elemento | Lugar | Regra |
| --- | --- | --- |
| Energia, R$ | Canto superior esquerdo | `HudSlots` atual (o espaço de vidas vira "Energia" no modo campanha, D3 como padrão de trabalho) |
| Faixa de objetivo e rádio | Topo, entre os vitais e os botões | Reusa o espaço `trophy` atual; uma linha; contador ou barra de progresso dentro dela |
| Cartela do ato | Abaixo dos vitais, à esquerda | 4 s, desliza e some |
| Botões Construir, Loja, Funções, Pausa | Canto superior direito | Como hoje |
| Gaveta de menus | Esquerda | Como hoje; nunca passa do terço esquerdo |
| **Lista de colegas** | Borda direita, abaixo dos botões | Até 5 linhas: ícone do urso, nome, barra de energia, ícone de estado (caído com barra de 40 s, fora) |
| Legenda de fala | Canto inferior esquerdo, acima do controle | 1 linha, 3–4 s |
| Hotbar | Embaixo, como hoje | 5 espaços. No toque, a mochila padrão do Roblox mostra só 3 espaços: a hotbar própria precisa mostrar os 5 também no celular e no tablet, com toque para escolher |
| Progresso de socorro ou de uso | Logo acima da hotbar | Barra fina; nunca anel no centro |
| Contorno de colegas | No mundo | `Highlight` só de contorno, visível através das paredes, na cor do urso |
| Setas de caminho | No mundo | `PathArrows` atual, discretas |
| Mira | — | Sem mira fixa no centro; a pistola e a escopeta mantêm o comportamento atual |
| **Atirar** | Canto inferior direito, **à esquerda** do Pular | Botão próprio do jogo, separado do Pular por pelo menos 12 px de folga (seção 10.3) |
| **Pular** | Canto inferior direito | Botão de pulo padrão do Roblox (`JumpButton` em `PlayerGui.TouchGui`); a posição do Atirar é calculada a partir dele |

### 10.2 Regras

1. **Zona proibida:** durante o jogo, nada de interface no terço do meio da tela entre 20% e 80% da altura. A checagem automática em `HudSlots` (`tests/lives.luau`) deve ganhar esse teste.
2. Só **Fim de jogo**, **Vitória** e **Pausa** usam modal central.
3. Texto só em português; frases curtas; nenhuma linha com mais de 60 caracteres na tela de jogo.
4. Celular, tablet e controle: alvos de toque ≥ 44 px (preferir **48 px** para crianças), folga de pelo menos 8 px entre controles (12 px entre Atirar e Pular), nada atrás do controle de toque nem do botão de pulo.
5. Escala, não pixel fixo, para tudo que deve se adaptar (padrão `HudSlots` + `UIListLayout`).
6. Animações de abrir e fechar com `TweenService` (0,2 a 0,3 s), como hoje.
7. Nenhum par de controles que pode aparecer ao mesmo tempo se sobrepõe, em nenhum aparelho (correção do Cleber, 23 dez 17:54). Critérios na seção 10.3.

### 10.3 Frente de trabalho de interface e controles (correção de 23 dez, 17:54)

Hoje os botões **Pular** e **Atirar** se sobrepõem. O Cleber pediu que a próxima build tenha a interface "completamente perfeita". Por isso a interface vira uma frente de trabalho própria, que começa já na Fase 2 e não fica para a Fase 6 (épico E15 do backlog).

**Auditoria dos controles na tela (ordem):**
1. **Pular × Atirar** (sobreposição relatada). Hoje `MatchChrome` posiciona o Atirar a partir do `JumpButton`, mas o Atirar também é criado em `Controls` e reposicionado em outros pontos; medir os retângulos reais em jogo antes de corrigir.
2. Hotbar (embaixo). No toque, a mochila padrão do Roblox mostra só 3 espaços; a campanha prevê 5.
3. Construir, Loja, Funções e Pausa (canto superior direito). Hoje `HudSlots` usa altura de 30 px em tela baixa e 34 px nas outras, abaixo dos 44 px mínimos.
4. Controle de toque (analógico, canto inferior esquerdo) e botão de pulo padrão do Roblox.
5. Controles padrão do Roblox: menu e chat (canto superior esquerdo), lista de jogadores, mochila.
6. Gavetas da esquerda, legendas, lista de colegas, faixa de objetivo e barras de progresso.

**Regras de layout:**
- **Área segura:** interface interativa em `ScreenGui` com `ScreenInsets = CoreUISafeInsets` (evita recorte, notch e barra de gestos). Miras e fundos podem usar `None`. Medir pelo `AbsoluteSize` do próprio `ScreenGui`, lembrando que `AbsolutePosition` é contado a partir de baixo da barra do topo.
- **Posição a partir dos controles do Roblox:** colocar os botões próprios a partir do `JumpButton` e do analógico reais em `PlayerGui.TouchGui`, convertendo os insets (o `TouchGui` tem insets próprios). O `TouchGui` pode aparecer depois do primeiro layout: recalcular quando ele surgir e quando `PreferredInput` mudar.
- **Escolha do layout pelo aparelho em uso:** usar `UserInputService.PreferredInput` (toque, teclado e mouse, controle) e refazer o layout quando ele mudar, sem respawn. Não decidir pelo `TouchEnabled`.
- **Alvos de toque:** mínimo 44 px, preferir 48 px. Folga mínima de 8 px; 12 px entre Atirar e Pular.
- **Orientação:** jogo em paisagem (`StarterGui.ScreenOrientation = LandscapeSensor`).
- **Controle (gamepad):** todo botão alcançável pelo foco; foco preso dentro de menus e gavetas; ao fechar um menu, limpar o foco para o pulo e o ataque voltarem a funcionar; ícones de botão de acordo com o controle (Xbox, PlayStation).
- **Teclado e mouse:** nenhuma tecla nova em cima das reservadas do Roblox (Esc, Tab, números 1–0, F9–F12).
- **Mantido:** somente português; nada no centro durante o jogo; só Fim de jogo, Vitória e Pausa em modal central.

**Critérios de aceite da interface:** ver épico E15 no backlog. Em resumo: zero sobreposição entre qualquer par de controles visíveis ao mesmo tempo, alvos ≥ 44 px (meta 48), áreas seguras respeitadas, em celular pequeno (~667 × 375), celular comum (~780–850 × 360–390), tablet (1024 × 768), desktop e controle, com capturas e medidas registradas.

---

## 11. Sensação de câmera (metas)

| Item | Meta inicial |
| --- | --- |
| Modo | Terceira pessoa, câmera padrão do Roblox com `Invisicam` (como hoje). |
| Zoom | Mínimo 6, máximo 18 studs durante a campanha (a criança vê ao redor e os colegas). |
| Campo de visão | 70°. Sem mudança de FOV ao andar. |
| Mirar arma | O deslocamento de câmera atual do recuo fica; sem zoom forçado. |
| Tremida | Pequena e rara: levar dano 0,15 s; golpe do Zumbi rei 0,25 s; nada nos menus. Nunca em sequência por mais de 0,5 s. |
| Caído | Câmera desce para a altura do urso sentado; bordas 30% dessaturadas; nunca escurece. |
| Fora | Câmera segue um colega, troca pelos botões da borda. |
| Cartelas e rádio | Nunca tomam a câmera. Sem cena cortada nas travessias. |
| Final da campanha | Única cena: o ônibus chegando ao amanhecer, até 8 s, com botão para pular. |
| Conforto | Sem balanço de cabeça. Sem piscar a tela inteira. |

---

## 12. Protótipo cinza (greybox) do Ato 1

Detalhado para a Fase 2 construir sem novas decisões. **Só os três zumbis base.** Sem especiais, sem ursos com personalidade e sem itens novos (isso é Fase 3 e 4). Medidas em studs; um urso tem 5 de altura; portas 6 × 8.

### 12.1 Como é construído

- Um novo construtor em código, `src/server/Campaign/Act1Builder.luau`, no mesmo estilo do `ChurchBuilder` e do `SchoolBuilder`: peças ancoradas criadas numa pasta solta e colocadas no `Workspace` de uma vez.
- Raiz: `Workspace.Campanha.Ato1`, com uma pasta por capítulo (`Cap1`, `Cap2`, `Cap3`) e uma por sala de descanso (`Descanso0` … `Descanso3`).
- O greybox fica **fora da cidade**, com origem em `(0, 0, 1400)` para não encostar no mapa atual da Pinheiral (a cidade vai até cerca de ±870 studs). A base do `default.project.json` (2048 × 2048) já cobre até ±1024, então o construtor cria o próprio chão.
- Só é construído quando o modo de jogo é `"campanha"` (ADR-005). O modo `"defesa"` atual continua sendo o padrão em `main` até a campanha passar no portão da Fase 3.
- Cores do greybox: chão cinza, paredes brancas, portas e objetivos **amarelos**, salas de descanso **verdes**, entradas de zumbi **vermelhas** (só no modo de depuração).

### 12.2 Etiquetas e atributos (contrato com o Diretor e o capítulo)

| Etiqueta (CollectionService) | Em quê | Atributos |
| --- | --- | --- |
| `SalaDescanso` | Volume da sala (invisível, sem colisão) | `Capitulo` (número do capítulo que começa nela), `Final` (bool) |
| `PortaDescanso` | Porta da sala | `Capitulo`, `Lado` = `"entrada"` ou `"saida"` |
| `Marco` | Peça invisível no caminho | `Capitulo`, `Distancia` (studs desde o início do capítulo) |
| `PontoZumbi` | Ponto de surgimento | `Capitulo`, `Tipo` = `"errante"`, `"bando"`, `"chefe"` ou `"onda"` |
| `PontoItem` | Ponto de item | `Capitulo`, `Categoria` = `"cura"`, `"arremesso"`, `"municao"` |
| `Objetivo` | Peça interativa | `ObjetivoId`, `Capitulo`, `Tipo` = `"chegar"`, `"pegar"`, `"usar"`, `"resistir"` |
| `Variante` | Pasta com opções | `Capitulo`, `Opcoes` (número) |
| `ZonaSaida` | Volume do fim do ato | `Ato` |

Nomes estáveis ficam em `src/shared/Campaign/Names.luau` (a criar na Fase 2), no mesmo padrão de `Defense/Names.luau`.

### 12.3 Sala de início: `Descanso0` — "Sala do Acampamento"

- 48 × 36, pé-direito 12. Sacos de dormir (blocos baixos), um telão (bloco fino) e a mesa da professora.
- Ursos nascem aqui. Loja fechada (todo mundo começa com a faca e R$ 0, ou com o salvo, ADR-004).
- Porta de saída amarela no lado leste. Abre quando alguém segura 1 s, ou quando todos apertam **Pronto**.
- Cartela: **Ato 1 · A Escola**.

### 12.4 Capítulo 1 — "A sala do acampamento" (tutorial, 4–5 min)

```text
 Descanso0 ──▶ Corredor A (12 × 96) ──┬─ Sala de artes (24×24): LANTERNA (objetivo "pegar")
 (Sala do                              ├─ Sala 2 (24×24): baú + ponto de item
  Acampamento)                         ├─ Banheiro (fechado, variante: porta aberta/trancada)
                                       └─ Secretaria (24×20): RÁDIO (objetivo "usar")
                                                 │
                                        Corredor B (12 × 60) ──▶ Descanso1 "Sala dos professores" (24×20)
```

| Item | Detalhe |
| --- | --- |
| Caminho principal | ~230 studs. Marcos a cada 24 (10 marcos). |
| Objetivos | (1) Pegar a lanterna grande na sala de artes. (2) Usar o rádio na secretaria (abre a fala do Seu Tobias). (3) Chegar à sala dos professores. |
| Zumbis | Só errantes (máx. 6 vivos), Zumbi comum. Depois do rádio, **1 bando roteirizado** de 6 + 2 por urso vindo do Corredor A (de trás). |
| Ensina | Andar, golpear, abrir baú, construir uma porta de madeira (a passagem do Corredor B tem um vão marcado), socorrer (o primeiro urso que cair recebe a dica "Segure E perto do amigo" na faixa de cima). |
| Pontos de item | 8 (só munição e madeira na Fase 2). |
| Pontos de zumbi | 6 errantes (salas laterais), 3 de bando (fundo do Corredor A, banheiro, sala 2). |
| Variante | Porta do banheiro aberta ou trancada. |

### 12.5 Capítulo 2 — "Os corredores" (5–6 min, com clímax)

```text
 Descanso1 ──▶ Corredor leste (12 × 140) ──▶ Cantina (64 × 48) ══ porta de enrolar ══▶ Corredor oeste (12 × 120) ──▶ Descanso2 "Enfermaria" (24×20)
                     │                          │  ▲ CLÍMAX: botão da porta
                     └─ Biblioteca (40×32,       │    2 entradas de bando: cozinha (N) e pátio interno (S)
                        variante: mesas viradas) └─ Cozinha (24×24)
```

| Item | Detalhe |
| --- | --- |
| Caminho principal | ~330 studs. 14 marcos. |
| Objetivos | (1) Chegar à cantina. (2) Usar o botão da porta de enrolar. (3) **Resistir** enquanto a porta sobe (barra de 45 s). (4) Chegar à enfermaria. |
| Clímax | Apertar o botão toca o **sinal da escola** e mostra "Preparem-se". **30 s de construção** (Pronto pula) com 6 de madeira extra no balcão da cantina. Depois, bandos contínuos pelas duas entradas (cozinha e pátio interno): um bando de 4 + 2 por urso a cada 12 s, até a barra encher. 10% Zumbi de lava. |
| Diretor | Fases normais antes e depois do clímax; durante o clímax o Diretor fica em "Construção" travada e não cria errantes. |
| Pontos de item | 10. |
| Pontos de zumbi | 8 errantes, 4 de bando, 2 de clímax (marcados `onda`). |
| Variante | Biblioteca com mesas viradas (rota curta bloqueada) ou livre. |

### 12.6 Capítulo 3 — "O pátio e o gerador" (final do Ato 1, 8–10 min)

```text
                       Portão da frente (travado, só cenário)
          ┌──────────────────────────────────────────────────┐
          │  Pátio 120 × 100, postes de luz, bancos           │  ◀ entrada de onda O (oeste)
 Descanso2│  (cobertura fixa: 2 canteiros, palco da fogueira) │
 Enfermaria──▶  ▲                                         Casa do gerador (16×16, N/L)
          │   Zeladoria (20×16, S/O): MANIVELA              │
          │                                                  │  ◀ entrada de onda N (quadra)
          └───────────────────────┬─ Portão dos fundos (16 de largura, L) ─▶ ZonaSaida (24×24)
                                  ▲ entrada de onda S (fundos)
```

| Item | Detalhe |
| --- | --- |
| Objetivos | (1) Pegar a **manivela** na zeladoria. (2) **Usar** a manivela na casa do gerador (2 s). (3) **Resistir:** "O gerador está esquentando. Segurem o pátio!" (as 3 ondas da seção 5.4). (4) O portão dos fundos abre: "Corram para o portão!" (5) Todos os ursos em pé na `ZonaSaida` → **Vitória do ato**. |
| Preparação | 60 s de construção; 4 baús no pátio; balcão de loja na enfermaria fica aberto durante a preparação e as pausas. |
| Ondas | 3 × / 10 × / 18 × número de ursos jogadores com `WaveMix` atual, pelas 3 entradas (O, N, S). Pausas de 30 s. Zumbi rei na onda 3. |
| Cobertura fixa | Dois canteiros (16 × 4 × 3) e o palco da fogueira (20 × 12 × 2) para quem não construir nada não ficar sem abrigo. |
| Antes do gerador | Diretor normal, só com os três zumbis base. |
| Pontos de item | 12. |
| Pontos de zumbi | 6 errantes, 3 de onda (um por entrada, com 3 pontos cada para espalhar). |

### 12.7 Pronto para o portão da Fase 2

- Dá para começar na Sala do Acampamento, atravessar os 3 capítulos e terminar o ato com 1 e com 5 jogadores.
- Nenhum ponto onde o urso fica preso (testar todas as quinas com o boneco de 5 studs).
- Zumbis chegam aos ursos em todas as áreas (sem buracos de navegação).
- Todas as etiquetas e atributos da 12.2 existem e passam numa checagem automática.

---

## 13. Conteúdo e segurança

- Sem gore: névoa azul clara na derrota do zumbi, sem sangue, sem membros, sem gritos. Sons de "boing", "puf" e bipe.
- Sustos leves: aviso antes de bandos e do Zumbi rei (som e sinal na borda); nada de susto de pulo na cara; sem tela preta.
- Sem textos pedindo nome real, endereço ou foto. Chat do Roblox como está.
- Assets: só originais ou gratuitos auditados da Creator Store, com licença registrada num arquivo `docs/campanha-assets.md` (criado na Fase 4 quando entrar o primeiro asset; o greybox não usa nenhum).
- Antes de publicar: revisão de originalidade (nada parecido com nomes, personagens, mapas, falas, arte ou sons de Left 4 Dead).

---

## 14. Portões de playtest (todas as fases a partir da 2)

1. **Teste automático de regras** fora do Studio (`lune run tests/...`): queda, socorro, fora, derrota, vitória, Diretor, economia, zona proibida da interface.
2. **Playtest com 5 jogadores simulados** no Studio (Server and Clients): início, cada capítulo, sala de descanso, final, vitória e derrota.
3. **Auditoria de interface** com capturas e medidas em celular pequeno, celular comum, tablet, desktop e controle: bordas, contraste, sem sobreposição entre controles, alvos ≥ 44 px (meta 48), português, nada no centro (seções 10.2 e 10.3).
4. **Auditoria de conteúdo**: sem gore, sem asset pago, só original ou gratuito auditado.
5. **Revisão de código** e conferência de que o `.rbxlx` bate com `src/`.
6. **Teste humano**: Cleber e jogadores da família (9–14) jogam antes de a fase valer para o público.

### 14.1 Primeiro épico completo jogável: o Ato 1 completo

Pelo pedido do Cleber de 23 dez, 18:38, o desenvolvimento segue em ciclos (construir → jogar → anotar o que ficou ruim → corrigir uma coisa por vez → repetir) sem parar para perguntar, até um épico completo estar pronto para ele testar. O primeiro é o **Ato 1 "A Escola" completo**, jogável do começo ao fim no Studio:

- **Mapa e fluxo:** sala de início, 3 capítulos, salas de descanso, objetivos, clímax da cantina, final do gerador com as três ondas e a zona de saída (E1, E2, E3).
- **Dinâmica:** queda → socorro → fora e derrota do grupo (D3, padrão de trabalho), regra solo de uma levantada automática por capítulo, Diretor de Ritmo v1, itens de cura e arremessáveis, economia e checkpoint (E4, E5, E6, E7).
- **Inimigos:** só Zumbi, Zumbi de lava e Zumbi rei, como hoje.
- **História:** cartela do Ato 1, rádio do Seu Tobias e falas curtas dos ursos, em português, nas bordas (E12, D5 padrão de trabalho).
- **Interface:** frente de interface concluída, com Pular e Atirar separados e sem nenhum controle sobreposto em celular, tablet, desktop e controle (E15, E11).
- **Personagens:** os cinco ursos com funções (E8, D6 padrão de trabalho) entram se couberem antes do teste; se não, o Ato 1 usa as funções atuais e isso é dito no relatório.
- **Portões:** testes automáticos de regras, playtest com 1 e com 5 jogadores, auditoria de interface com medidas, auditoria de conteúdo e revisão de código. Depois disso o Ato 1 vai para o teste do Cleber (e co-op com família).

Os atos 2 a 5 só começam depois desse teste.

A publicação pública continua bloqueada pelo nível de criador da conta dona (D10). Até isso ser resolvido, os testes são no Studio.

---

## 15. Conflitos com regras travadas e com o código

| # | O plano diz | O que está travado ou no código | Proposta |
| --- | --- | --- | --- |
| C1 | Campanha em capítulos com travessia | Escopo de 12 dez: "exatamente três ondas por local", "vencer matando todos os zumbis" | As três ondas continuam **dentro de cada final de ato**. D1 é **padrão de trabalho até o teste do Cleber** (18:38). |
| C2 | Zumbis especiais | Escopo de 12 dez (§8) deixou de fora agarrões e prisões; 13 dez travou "três tipos só" | **Resolvido pela correção de 23 dez 17:56:** sem especiais. Só Zumbi, Zumbi de lava e Zumbi rei, como hoje (4.2). |
| C3 | Caído → socorro → fora até a sala | Código atual: 3 vidas com retorno automático (`LivesRule`, PR #13) | Máquina de estados da seção 9. D3 é **padrão de trabalho até o teste do Cleber**. |
| C4 | Diretor muda quando e por onde | Escopo de 12 dez: o Diretor não reduz a onda | O Diretor não mexe nas cotas dos finais; nas travessias não há cota travada. D1 é **padrão de trabalho até o teste do Cleber**. |
| C5 | Moeda "Coins" | Código e textos usam **R$** ("Reais (R$) são o dinheiro do jogo", decisão de 14 dez) | Manter **R$**; este documento usa R$. |
| C6 | Um Place por ato | Escopo de 12 dez: um Place por local; código atual põe escola e igreja **no mesmo Place** (`ChurchOrigin`) | ADR-001: um Place por ato no lançamento, um único projeto Rojo, ato escolhido por atributo. |
| C7 | Construtor: "barricadas mais rápido e com desconto" | Código: Construtor = baús pessoais rendem o dobro | Manter a vantagem atual e somar construir 25% mais rápido (seção 3). |
| C8 | Sem caixas pagas aleatórias | Código tem `Balance.MysteryCrate` (R$ ganho, com chances) | Fora da campanha; se voltar, precisa de `PolicyService` e chances visíveis. |
| C9 | — | Texto "Comprar balas R$40" em `Strings.luau`, mas `Balance.Ammo.PistolAmmo.price = 10` | Corrigir na Fase 3 (texto deve vir do `Balance`). |
| C10 | Somente português | `Strings.luau` ainda tem a tabela em inglês (sem uso; o servidor força `pt`) | Remover a tabela `en` na Fase 6. |
| C11 | Descanso de 20 a 40 s | Booth/L4D usa 30–45 s | 25 s inicial, ajustado para crianças. Sem conflito com regra travada. |
| C12 | Plano cita "B.12" como lista de decisões em B.0 e B.8 | A lista está em **B.14** | Este documento usa B.14. |

---

## 16. Fora desta campanha (por enquanto)

Zumbis especiais (Zumbi Balão, Zumbi Laçador, Zumbi Saltitante, Zumbi Trator, Zumbi Gosma, Zumbi Carona, Zumbi Sonolento — não aprovados, correção de 23 dez 17:56), Versus/PvP, modo sobrevivência por tempo (D9), fogo amigo, metralhadora, fogo e explosivos com dano visual, caixas misteriosas, monetização com Robux, mais de 5 jogadores, troca de idioma, dificuldade "Especialista".
