# Proposta de Atualização: Novos Itens, Raridades com Dados e Mecânica de Traços

Documento de design para **revisão e aprovação** antes da implementação no **RogueRPG**.  
Todos os valores foram calibrados com base na escala atual do jogo (`base_hp` inicial entre 6 e 12 + Força, atributos subindo `+1d4` por nível, poções atuais curando 5–10 HP e custando 3–8 moedas).

---

## 1. Sistema de Raridades e Dados Atrelados

Cada item (consumível ou equipável) passa a ter uma **Raridade** que define sua cor na UI, o **dado atrelado** (`DiceRoller`), a faixa de poder, a chance de aparecer na loja/loot e o preço base.

| Raridade | Cor sugerida | Dado atrelado | Peso na Loja / Loot | Faixa de Custo (Moedas) |
| :--- | :--- | :---: | :---: | :---: |
| **Comum** | Cinza / Branco | `1d4` | 55% | 4 – 8 |
| **Raro** | Azul | `1d6` | 28% | 10 – 16 |
| **Épico** | Roxo | `1d12` | 13% | 20 – 30 |
| **Lendário** | Dourado | `1d20` | 4% | 38 – 55 |

### Como o dado atrelado funciona
- **Consumíveis (Poções e Elixires):** o valor base (dentro da faixa da raridade) + a rolagem do dado são calculados no momento do uso em combate ou acampamento.
- **Equipáveis (Defesa, Ataque e Especial):**
  - Concedem um **bônus passivo base** (definido pela raridade) enquanto equipados.
  - Ativam o **dado atrelado** em combate (dano bônus, redução/escudo ou efeito elemental/especial), mantendo a identidade de RPG de mesa com rolagem de dados do RogueRPG.

---

## 2. Rebalanceamento dos Consumíveis Existentes

### 2.1. Poções de Vida
Seguindo exatamente a fórmula proposta:

| Raridade | Cura Base | Dado | Cura Total (Min – Máx) | Média | Custo sugerido |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Comum** | 1 a 3 HP | `+ 1d4` | 2 – 7 HP | ~4,5 HP | 4 |
| **Raro** | 3 a 7 HP | `+ 1d6` | 4 – 13 HP | ~8,5 HP | 9 |
| **Épico** | 8 a 10 HP | `+ 1d12` | 9 – 22 HP | ~15,5 HP | 18 |
| **Lendário** | 10 a 20 HP | `+ 1d20` | 11 – 40 HP | ~25,5 HP | 32 |

### 2.2. Elixires (Buff Temporário de Atributo)
Hoje o Elixir escolhe um atributo (principal ou agilidade) e aplica buff por 3 turnos. Com raridade + dado:
*(Nota: como buffs de atributo multiplicam com `power_multiplier` e crítico, a proposta abaixo usa o dado para dar **HP temporário / dano bônus imediato** ou **dividido/escalado** no buff, evitando que um `1d20` de ataque quebre o balanceamento logo no nível 1).*

| Raridade | Buff de Atributo | Duração | Efeito do Dado Atrelado | Custo sugerido |
| :--- | :---: | :---: | :--- | :---: |
| **Comum** | `+1 a 2` | 2 turnos | `+1d4` de dano bônus no próximo ataque (ou `+1d4` escudo) | 5 |
| **Raro** | `+2 a 4` | 3 turnos | `+1d6` de dano bônus no próximo ataque (ou `+1d6` escudo) | 11 |
| **Épico** | `+4 a 6` | 3 turnos | `+1d12` de dano bônus no próximo ataque (ou `+1d12` escudo) | 22 |
| **Lendário** | `+6 a 9` | 4 turnos | `+1d20` de dano bônus no próximo ataque (ou `+1d20` escudo) | 38 |

> **Alternativa mais caótica (se preferir):** o dado pode somar diretamente ao valor do buff (ex.: Comum `+1 + 1d4` por 2 turnos; Raro `+2 + 1d6` por 3 turnos; Épico `+3 + 1d12` por 3 turnos; Lendário `+5 + 1d20` por 4 turnos). Podemos escolher qual linha prefere!

---

## 3. Novos Itens Equipáveis (Catálogo para Aprovação)

Os itens equipáveis se dividem em **3 categorias**: **Defesa**, **Ataque** e **Especial**.

---

### 3.1. Categoria: DEFESA (Armaduras, Capas, Escudos e Vestes)
Foco em **Armadura (Defesa Física)**, **Defesa Mágica**, **Vida Máxima** e mitigação de dano.

| # | Item | Foco Principal | Efeito Passivo (Comum / Raro / Épico / Lendário) | Efeito do Dado Atrelado (`d4 / d6 / d12 / d20`) |
| :-: | :--- | :--- | :--- | :--- |
| D1 | **Gibão de Couro Reforçado** | Defesa Física + HP | `+1 / +2 / +4 / +6` Defesa Física e `+2 / +4 / +7 / +12` HP Máx | No início de cada combate, ganha `1dX` de **Escudo** temporário. |
| D2 | **Cota de Malha do Guarda** | Armadura Pesada | `+2 / +4 / +6 / +9` Defesa Física | Ao receber um ataque físico, 25% de chance de bloquear `1dX` de dano extra. |
| D3 | **Manto das Runas Antigas** | Defesa Mágica | `+2 / +4 / +6 / +9` Defesa Mágica | Ao receber dano mágico, reduz `1dX` do dano (1x por combate, ou 25% por golpe). |
| D4 | **Capa do Viajante Sombrio** | Agilidade + Esquiva | `+1 / +2 / +4 / +6` Agilidade e `+1 / +2 / +3 / +5` Defesa | Ao esquivar ou receber golpe abaixo de 50% HP, recupera `1dX` de HP (1x por batalha). |
| D5 | **Peitoral do Colosso** | Vida Máxima | `+4 / +8 / +14 / +22` HP Máx e `+1 / +2 / +3 / +5` Defesa Física | Ao subir de nível ou vencer batalha, cura `1dX` de HP adicional. |
| D6 | **Escudo do Bastião Sagrado** | Defesa Híbrida | `+1 / +2 / +4 / +6` Def. Física e `+1 / +2 / +4 / +6` Def. Mágica | Quando usa uma habilidade defensiva/cura, ganha `1dX` de Escudo. |
| D7 | **Veste da Neblina Arcana** | Proteção contra Magia | `+2 / +3 / +5 / +8` Defesa Mágica e `+1 / +2 / +3 / +5` Inteligência/Fé | No 1º turno do combate, cria barreira que absorve `1dX` de dano. |

---

### 3.2. Categoria: ATAQUE (Espadas, Arcos, Cajados e Lâminas)
Foco em **Dano Físico**, **Dano Mágico** e **Dano Geral / Crítico**.

| # | Item | Foco Principal | Efeito Passivo (Comum / Raro / Épico / Lendário) | Efeito do Dado Atrelado (`d4 / d6 / d12 / d20`) |
| :-: | :--- | :--- | :--- | :--- |
| A1 | **Espada Longa do Veterano** | Dano Físico | `+1 / +3 / +5 / +8` Dano Físico | Em ataques físicos, 30% de chance de somar `+1dX` de dano cortante. |
| A2 | **Machado Quebra-Escudos** | Dano Físico + Penetração | `+2 / +3 / +5 / +8` Força; ignora `10% / 15% / 25% / 35%` da Defesa | Ao atacar inimigo com Defesa alta, causa `+1dX` de dano extra de impacto. |
| A3 | **Arco Longo de Caça** | Dano Físico + Crítico | `+1 / +2 / +4 / +6` Dano Físico e `+1 / +2 / +3 / +4` bolinhas de Crítico | Em acertos críticos, adiciona `+1dX` de dano perfurante. |
| A4 | **Cajado das Brasas Arcanas** | Dano Mágico (Int) | `+1 / +3 / +5 / +8` Dano Mágico (`Inteligência`) | Habilidades mágicas têm 30% de chance de causar `+1dX` de dano arcano extra. |
| A5 | **Cetro da Fé Luminosa** | Dano Mágico (Fé) + Cura | `+1 / +2 / +4 / +7` Fé | Ataques e curas somam `+1dX` (em curas, metade do dado se necessário). |
| A6 | **Adaga da Víbora** | Dano Geral + Precisão | `+1 / +2 / +3 / +5` Ataque e `+5% / +10% / +15% / +20%` Precisão | 1º ataque do combate sempre causa `+1dX` de dano surpresa. |
| A7 | **Lâmina do Equilíbrio** | Dano Geral (Todas Classes) | `+1 / +2 / +4 / +7` Dano Geral (físico e mágico) | A cada 3 turnos, seu próximo ataque causa `+1dX` de dano puro garantido. |

---

### 3.3. Categoria: ESPECIAL (Anéis, Colares e Relíquias — Clássicos de RPG + Cultura Brasileira)
Itens com efeitos únicos (elementais, status, utilidade e humor).

#### Parte A — Clássicos de RPG

| # | Item | Tema / Elemento | Efeito Passivo (Comum / Raro / Épico / Lendário) | Efeito do Dado Atrelado (`d4 / d6 / d12 / d20`) |
| :-: | :--- | :--- | :--- | :--- |
| E1 | **Anel das Brasas** | Fogo (Queimadura) | Ataques têm `25% / 35% / 45% / 60%` de aplicar **Queimadura** (2 turnos) | Queimadura causa `1dX` de dano de fogo por turno (ignora armadura). |
| E2 | **Colar do Inverno Eterno** | Gelo (Lentidão) | Ataques têm `25% / 35% / 45% / 60%` de aplicar **Frio** (-2 Ataque inimigo por 1 turno) | Ao aplicar Frio, causa `+1dX` de dano de gelo imediato. |
| E3 | **Amuleto do Vampiro** | Roubo de Vida | Cura `10% / 15% / 20% / 25%` do dano causado em ataques | Ao derrotar um inimigo, drena `1dX` de HP extra. |
| E4 | **Orbe da Tempestade** | Raio (Choque) | `20% / 30% / 40% / 50%` de chance de disparar um raio após atacar | O raio causa `1dX` de dano elétrico que ignora 100% da defesa. |
| E5 | **Talismã do Trevo Negro** | Sorte / Crítico | `+1 / +2 / +3 / +5` bolinhas extras na Marble Bag de Crítico | Ao acertar um crítico, rola `1dX`: ganha o resultado em **Moedas** (ou dano extra). |

#### Parte B — Cultura Brasileira (Divertidos e Memoráveis!)

| # | Item | Tema / Referência BR | Efeito Passivo (Comum / Raro / Épico / Lendário) | Efeito do Dado Atrelado (`d4 / d6 / d12 / d20`) |
| :-: | :--- | :--- | :--- | :--- |
| B1 | **Geladinho** | Gelo + Refresco | Ataques causam dano de **Gelo** e têm `25% / 35% / 45% / 60%` de causar **"Dor de Cabeça Gelada"** (-15% precisão inimiga por 1 turno) | Causa `+1dX` de dano de gelo; no início da luta, refresca e cura `1dX` de HP (máx 1x por combate). |
| B2 | **Havaiana de Pau** | Acerto Teleguiado | **Precisão 100%** (seus ataques nunca erram!) + `+1 / +2 / +3 / +5` Ataque | Quando acerta um ataque à distância ou crítico, aplica **"Trauma"** (-2 Defesa) e `+1dX` de dano de impacto. |
| B3 | **Conserva de pimenta** | Fogo Ardido | Aplica **Ardência** (Queimadura) garantida no 1º golpe de cada combate; `+1 / +2 / +3 / +5` Dano de Fogo | A Ardência causa `1dX` de dano de fogo por 2 turnos; o jogador também "suor frio" e ganha `+2` Ataque no próximo turno. |
| B4 | **Cafezin** | Energia / Agilidade | `+1 / +2 / +4 / +6` Agilidade; no 1º turno do combate, seu golpe ganha `+15% / +20% / +30% / +40%` de dano | Ao começar a batalha, rola `1dX`: se cair no topo da metade do dado, você age com um ataque bônus de `1dX` de dano rápido! |
| B5 | **Filtro de Barro** | Purificação / Defesa | Imunidade parcial a debuffs (`30% / 50% / 75% / 100%` de chance de ignorar debuff inimigo) | Ao fim de cada combate vencido, "água sempre fresquinha" restaura `1dX` de HP. |
| B6 | **Pingente do Dog caramelo** | Companheiro / Caos | Todo turno o Caramelo tem `25% / 35% / 45% / 60%` de chance de surgir e morder a canela do inimigo | A mordida causa `1dX` de dano físico extra e distrai o inimigo (-1 Ataque no próximo turno). |
| B7 | **Paçoquita** | Sustância / Sobrevivência | `+3 / +6 / +10 / +16` HP Máximo ("dá sustância!") | Começa cada combate com `1dX` de Escudo. **Bônus de Traço:** se sacrificada ao chegar a 0 HP, recupera o **dobro** do dado em vida! |
| B8 | **Guaraná** | Virada / Adrenalina | Quando o jogador está abaixo de 50% de HP, ganha `+2 / +4 / +6 / +10` Ataque | Abaixo de 50% de HP, seus ataques somam `+1dX` de dano bônus de "gás extra". |

---

## 4. Nova Mecânica: Itens como "Traços" (Sacrifício / Último Suspiro)

A ideia de transformar os **itens equipados (máximo 3)** em uma rede de segurança tática muda completamente a dinâmica de risco/recompensa do jogo:

```mermaid
flowchart TD
    A["Jogador recebe dano fatal (HP chega a 0)"] --> B{"Tem algum item equipado? (máx 3)"}
    B -- "Não (0 itens)" --> C["Morte Permanente (Permadeath)"]
    B -- "Sim (1 a 3 itens)" --> D["Modal: ÚLTIMO SUSPIRO — Sacrificar 1 item equipado?"]
    D -- "Escolhe um item" --> E["Item é DELETADO permanentemente"]
    E --> F["Bônus do item são removidos + Jogador recupera HP (volta ao combate!)"]
    D -- "Recusa / Desiste" --> C
    C --> G["Personagem, nível, XP e itens equipados são PERDIDOS"]
    G --> H["Apenas itens guardados no Baú / Estoque sobrevivem no perfil"]
```

### Regras propostas para aprovação
1. **Limite de Equipados:** O jogador pode levar até **3 itens equipados** para o combate.
2. **Ativação do Último Suspiro (Traço):**
   - Ao chegar a `0 HP`, o combate pausa antes de acionar `_on_player_died()`.
   - Abre-se um painel exibindo os itens equipados atuais (1 a 3).
   - O jogador escolhe **qual item sacrificar** (deletar permanentemente) para continuar lutando.
   - Isso pode ser feito **até 3 vezes** (uma para cada item equipado).
3. **Recuperação de HP ao sacrificar um item:**
   - Sugestão vinculada à raridade + dado do item sacrificado (valoriza equipar itens melhores!):
     - Sacrificar item **Comum**: recupera `20% HP Máx + 1d4`
     - Sacrificar item **Raro**: recupera `30% HP Máx + 1d6`
     - Sacrificar item **Épico**: recupera `40% HP Máx + 1d12`
     - Sacrificar item **Lendário**: recupera `50% HP Máx + 1d20`
   - Além disso, o inimigo perde o restante do dano excedente (sem overkill).
4. **Permadeath vs. Estoque (Baú):**
   - No `SaveManager`, já temos `stash_items` (Baú) separado de `backpack_items` (Mochila).
   - Adicionaremos `equipped_items` (até 3 slots) na run ativa.
   - **Se o personagem morrer:** `equipped_items` são apagados permanentemente. Apenas o que o jogador deixou guardado no **Baú / Estoque (`stash_items`)** continua salvo no perfil!
   - *(Ponto para decidir abaixo: a Mochila de poções/elixires também zera na morte, ou apenas os itens equipados?)*

---

## 5. Decisões Aprovadas

- **Nomes Especiais BR:** `Geladinho`, `Havaiana de Pau`, `Conserva de pimenta`, `Cafezin`, `Filtro de Barro`, `Pingente do Dog caramelo`, `Paçoquita`, `Guaraná`.
- **Slots de Equipamento:** **3 slots fixos por tipo** (1 Defesa + 1 Ataque + 1 Especial).
- **Defesa Física vs. Mágica:** `magic_defense` adicionado ao `StatsComponent` e `damage_type` (`physical` / `magic`) no `AttackData`.
- **Morte Permanente (Permadeath):** perde **itens equipados E itens da mochila**; apenas o que está guardado no **Baú / Estoque (`stash_items`)** sobrevive no perfil.
- **Vida recuperada ao sacrificar um Traço:** **escalada por raridade** (`Comum 20% + 1d4`, `Raro 30% + 1d6`, `Épico 40% + 1d12`, `Lendário 50% + 1d20`; `Paçoquita` dobra o dado).
- **Elixires:** **bônus pontual** com o dado atrelado (`+1dX` de dano bônus no próximo ataque / escudo) + buff de atributo temporário.
