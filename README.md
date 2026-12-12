<p align="center">
  <img src="assets/logo.svg" alt="Logo do ARA 345" width="180">
</p>

<h1 align="center">ARA 345 — Teoria Ergódica em Gleam</h1>

<p align="center"><em>"O tempo vira média."</em></p>

<p align="center">
  <img src="assets/print.png" alt="Terminal executando o demo do ARA 345" width="820">
</p>

<p align="center">
  <img src="assets/demo.gif" alt="Animação do demo do ARA 345" width="820">
</p>

Agente de **teoria ergódica** da família ARA, de **allyxzs**, escrito em
**Gleam** com **zero dependências Hex** — nem `gleam_stdlib`. Só a
linguagem, um módulo Erlang de FFI para o OTP (`src/ara345_ffi.erl`) e um
harness de testes próprio.

A pergunta central da teoria ergódica: se um sistema evolui por uma regra
determinística, a **média ao longo do tempo** de um observável converge
para a **média no espaço** (sobre a medida invariante)? Quando sim, o
sistema é **ergódico** — e uma única órbita longa conta a história toda.

## O que ele calcula

- **Rotação irracional** `x -> x + α (mod 1)`, com `α = (√5−1)/2`:
  equidistribuição (Weyl), médias temporais do indicador `[0, 1/2)` e de
  `cos(2πx)`, discrepância em 10 caixas — e o contraste com a rotação
  racional `α = 1/3`, cuja órbita finita **não** é ergódica.
- **Caos ergódico**: mapa logístico `x -> 4x(1−x)` (médias `1/2` e `3/8`,
  medida arco-seno), deslocamento de Bernoulli simbólico e **mapa do
  padeiro** (mistura e sensibilidade às condições iniciais).
- **Transformação de Gauss** `T(x) = frac(1/x)`: dígitos de frações
  contínuas, medida de Gauss, frequência do dígito 1 (`log2(4/3)`) e a
  **constante de Khinchin** `K ≈ 2,685452` como média geométrica dos
  dígitos — enquanto a média aritmética diverge.
- **Teorema de Birkhoff em cadeias de Markov**: na cadeia do clima
  (irredutível), as frequências temporais convergem para
  `π = (21, 13, 12)/46`; numa cadeia redutível, a frequência final depende
  da classe absorvente em que a cadeia cai.
- **Entropia de Kolmogorov–Sinai** por contagem de palavras: rotação
  irracional tem `~2k` palavras de comprimento `k` (entropia 0); o shift
  tem `2^k` (entropia `ln 2`).
- **Recorrência de Poincaré / lema de Kac**: o retorno da órbita ao
  intervalo `[0, 0,01)` leva em média 100 passos `= 1/0,01`.

Tudo é **determinístico**: sementes fixas e um LCG próprio. Duas armadilhas
numéricas são tratadas de frente e documentadas no código: o shift
`x -> 2x (mod 1)` em ponto flutuante apaga um bit por iteração (por isso a
simulação é simbólica, com fita de bits), e iterar a transformação de
Gauss em float destrói os dígitos após ~15 passos (por isso os dígitos são
amostrados da medida invariante pela inversa da distribuição).

## Demonstração

```
$ ./bin/ara345 demo
ARA 345 — Teoria Ergódica em Gleam
"O tempo vira média."

== Rotação irracional (α = (√5−1)/2 ≈ 0,618034) ==
  órbita de 0, n = 10000 passos
  média temporal do indicador [0, 1/2) = 0,500000  (espacial: 0,500000)
  média temporal de cos(2πx)           = -0,000093  (espacial: 0,000000)
  discrepância nas 10 caixas           = 0,000200
  rotação racional α = 1/3: indicador  = 0,666667  (órbita finita, não ergódica)

== Caos ergódico ==
  logístico r = 4, n = 100000: média de x  = 0,500469  (1/2)
                               média de x² = 0,375353  (3/8 = 0,375000)
  shift de Bernoulli: média do 1º bit      = 0,500660
  mapa do padeiro: média de x = 0,498799, média de y = 0,498801

== Transformação de Gauss (frações contínuas) ==
  dígitos de 1/π: 3, 7, 15, 1, 292, 1, 1, 1, ...
  média geométrica dos dígitos = 2,687540  (Khinchin: 2,685452)
  frequência do dígito 1       = 0,414165  (log2(4/3) = 0,415037)

== Birkhoff em cadeia de Markov (clima) ==
  frequências temporais = (0,456520; 0,281820; 0,261660)
  distribuição π        = (0,456522; 0,282609; 0,260870)

== Entropia e recorrência ==
  palavras de 12 símbolos: rotação = 24, shift = 4096
  entropia estimada: rotação ≈ 0,2648, shift ≈ 0,6931  (ln 2 = 0,6931)
  Poincaré/Kac: retorno a [0, 0,01) em média a cada 99,97 passos (1999 retornos; esperado: 100)
```

<p align="center">
  <img src="assets/grafico.svg" alt="Médias temporais convergindo para 1/2" width="760">
</p>

## Uso

Requer **Gleam 1.x** e **Erlang/OTP** (o Gleam compila para a BEAM).
Sem pacotes Hex para baixar: `gleam.toml` não declara dependências.

```sh
make build          # compila com o Gleam
make test           # harness próprio, 46 verificações
./bin/ara345 --version
./bin/ara345 demo
./bin/ara345 rotacao 10000
./bin/ara345 logistico 100000
./bin/ara345 padeiro 100000
./bin/ara345 gauss 200000
./bin/ara345 birkhoff clima      # ou: birkhoff redutivel
./bin/ara345 entropia
./bin/ara345 serve               # http://127.0.0.1:3450/
```

O lançador usa as variáveis `GLEAM` e `ERL` se definidas, ou `gleam`/`erl`
do `PATH`, e compila na primeira execução se `build/` não existir.

### Exemplo

```
$ ./bin/ara345 rotacao 10000
Rotação irracional α = (√5−1)/2 ≈ 0,618034, n = 10000
  média temporal do indicador [0, 1/2) = 0,500000 (média espacial: 0,500000)
  média temporal de cos(2πx) = -0,000093 (média espacial: 0,000000)
  visitas às 10 caixas: 1000, 1000, 999, 1002, 999, 1000, 1000, 1001, 1000, 999
  discrepância = 0,000200
```

### API web (somente 127.0.0.1:3450)

```sh
curl "http://127.0.0.1:3450/api/rotacao?n=10000"
curl "http://127.0.0.1:3450/api/logistico?n=100000"
curl "http://127.0.0.1:3450/api/gauss?n=200000"
curl "http://127.0.0.1:3450/api/birkhoff?exemplo=clima"
curl "http://127.0.0.1:3450/api/grafico.svg"
```

JSON montado à mão, `charset=utf-8`, erros 400/404/405 em JSON.

## A matemática, passo a passo

1. **Média temporal × média espacial.** Para uma transformação `T` que
   preserva uma medida `μ` e um observável `f`, a média temporal é
   `(f(x) + f(Tx) + ... + f(Tⁿ⁻¹x))/n`. O teorema ergódico de Birkhoff diz
   que ela converge para uma função invariante; se `T` é ergódica, essa
   função é a constante `∫f dμ` — o tempo vira média.
2. **Rotação irracional.** Com `α` irracional, a órbita nunca se repete e
   visita cada intervalo com frequência igual ao comprimento (Weyl). Com
   `α = 1/3`, a órbita tem 3 pontos e a frequência do indicador `[0, 1/2)`
   é `2/3 ≠ 1/2`: a média guarda memória do ponto inicial.
3. **Logístico e shift.** `x -> 4x(1−x)` é conjugado ao deslocamento de
   Bernoulli via `x = sen²(πθ)`; a medida invariante tem densidade
   `1/(π√(x(1−x)))`, média `1/2`, segundo momento `3/8` e entropia `ln 2`.
4. **Padeiro.** Estica numa direção, comprime na outra e corta ao meio:
   o protótipo da mistura (mixing), mais forte que ergodicidade.
5. **Gauss e Khinchin.** Deslocar os dígitos da fração contínua é
   ergódico para a medida de Gauss `dx/((1+x) ln 2)`. Daí
   `P(dígito = 1) = log2(4/3) ≈ 0,415037` e a média geométrica dos
   dígitos de quase todo número é a constante de Khinchin.
6. **Birkhoff finito.** Numa cadeia irredutível, frequência temporal =
   distribuição estacionária. Na redutível, cada classe fechada tem sua
   própria "média" — ergodicidade falha exatamente aí.
7. **Entropia.** Contar palavras distintas de comprimento `k` mede a
   produção de informação: crescimento linear (`2k`, rotação) dá entropia
   0; exponencial (`2^k`, shift) dá `ln 2` por passo.
8. **Poincaré/Kac.** Quase todo ponto retorna infinitas vezes a qualquer
   conjunto de medida positiva, e o tempo médio de retorno é o inverso da
   medida: `1/0,01 = 100` passos.

## Estrutura

```
src/ara345.gleam        entrada (main)
src/ara345_ffi.erl      ponte mínima com o OTP (imprimir, TCP, matemática)
src/ara345/util.gleam   formatação, LCG determinístico, leitura de números
src/ara345/rotacao.gleam   rotação, equidistribuição, Poincaré/Kac
src/ara345/mapas.gleam     logístico, shift, padeiro, entropia por palavras
src/ara345/gauss.gleam     transformação de Gauss e Khinchin
src/ara345/birkhoff.gleam  Birkhoff em cadeias de Markov
src/ara345/json.gleam      JSON à mão
src/ara345/svg.gleam       grafico.svg determinístico
src/ara345/demo.gleam      demonstração
src/ara345/web.gleam       HTTP próprio via gen_tcp, só 127.0.0.1
src/ara345/main.gleam      CLI
src/ara345/testes.gleam    harness de testes (make test)
tools/make_gifs.py         gera demo.gif e print.png da saída real
assets/                    logo, gráfico, print e GIF
```

## Licença

MIT — veja [LICENSE](LICENSE). Projeto de allyxzs, família ARA.
