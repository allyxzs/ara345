// mapas.gleam — mapa logístico, deslocamento de Bernoulli, padeiro.
//
// O mapa logístico x -> 4x(1-x) é conjugado ao deslocamento
// (shift) de Bernoulli via x = sen²(πθ): é ergódico com medida
// invariante de densidade 1/(π√(x(1-x))) (arco-seno), média 1/2,
// média de x² igual a 3/8 e entropia ln 2.
//
// Armadilha numérica: o shift x -> 2x (mod 1) em ponto flutuante
// apaga um bit por iteração e chega a 0 em ~53 passos. Por isso o
// shift e o padeiro são simulados simbolicamente, com uma fita de
// bits determinística (LCG com semente fixa).

import ara345/util

pub type ResultadoLogistico {
  ResultadoLogistico(n: Int, media: Float, media_quadrado: Float)
}

pub fn logistico(n: Int) -> ResultadoLogistico {
  let #(soma, soma2) = logistico_aux(n, 0.3, 0.0, 0.0)
  ResultadoLogistico(
    n: n,
    media: soma /. util.para_float(n),
    media_quadrado: soma2 /. util.para_float(n),
  )
}

fn logistico_aux(
  restantes: Int,
  x: Float,
  soma: Float,
  soma2: Float,
) -> #(Float, Float) {
  case restantes <= 0 {
    True -> #(soma, soma2)
    False -> {
      let proximo = 4.0 *. x *. { 1.0 -. x }
      logistico_aux(
        restantes - 1,
        proximo,
        soma +. proximo,
        soma2 +. proximo *. proximo,
      )
    }
  }
}

/// Média temporal do primeiro bit do shift de Bernoulli
/// (observável indicador de [1/2, 1)): deve tender a 1/2.
pub fn shift_media(n: Int) -> Float {
  let bits = util.bits(42, n)
  util.para_float(somar(bits)) /. util.para_float(n)
}

fn somar(lista: List(Int)) -> Int {
  case lista {
    [] -> 0
    [cabeca, ..resto] -> cabeca + somar(resto)
  }
}

pub type ResultadoPadeiro {
  ResultadoPadeiro(n: Int, media_x: Float, media_y: Float)
}

/// Mapa do padeiro no quadrado: (x, y) -> (2x mod 1, (y + ⌊2x⌋)/2).
/// Mistura (mixing): as médias de x e de y tendem a 1/2.
/// x é mantido com 24 bits da fita simbólica, exato em float.
pub fn padeiro(n: Int) -> ResultadoPadeiro {
  let bits = util.bits(7, n + 24)
  let #(iniciais, resto) = separar(bits, 24)
  let x0 = bits_para_float(iniciais)
  let #(soma_x, soma_y) = padeiro_aux(resto, n, x0, 0.25, 0.0, 0.0)
  ResultadoPadeiro(
    n: n,
    media_x: soma_x /. util.para_float(n),
    media_y: soma_y /. util.para_float(n),
  )
}

fn separar(lista: List(Int), k: Int) -> #(List(Int), List(Int)) {
  separar_aux(lista, k, [])
}

fn separar_aux(
  lista: List(Int),
  k: Int,
  acumulado: List(Int),
) -> #(List(Int), List(Int)) {
  case k <= 0 {
    True -> #(util.inverter(acumulado), lista)
    False ->
      case lista {
        [] -> #(util.inverter(acumulado), [])
        [cabeca, ..resto] ->
          separar_aux(resto, k - 1, [cabeca, ..acumulado])
      }
  }
}

fn bits_para_float(bits: List(Int)) -> Float {
  bits_para_float_aux(bits, 0.5, 0.0)
}

fn bits_para_float_aux(
  bits: List(Int),
  peso: Float,
  acumulado: Float,
) -> Float {
  case bits {
    [] -> acumulado
    [bit, ..resto] ->
      bits_para_float_aux(
        resto,
        peso /. 2.0,
        acumulado +. util.para_float(bit) *. peso,
      )
  }
}

fn padeiro_aux(
  bits: List(Int),
  restantes: Int,
  x: Float,
  y: Float,
  soma_x: Float,
  soma_y: Float,
) -> #(Float, Float) {
  case restantes <= 0 {
    True -> #(soma_x, soma_y)
    False ->
      case bits {
        [] -> #(soma_x, soma_y)
        [novo_bit, ..resto] -> {
          // bit que sai pela esquerda é ⌊2x⌋
          let sai = case x >=. 0.5 {
            True -> 1
            False -> 0
          }
          let x2 =
            2.0 *. x
            -. util.para_float(sai)
            +. util.para_float(novo_bit) /. 16_777_216.0
          let y2 = { y +. util.para_float(sai) } /. 2.0
          padeiro_aux(
            resto,
            restantes - 1,
            x2,
            y2,
            soma_x +. x2,
            soma_y +. y2,
          )
        }
      }
  }
}

/// Sensibilidade às condições iniciais no padeiro (float, poucos
/// passos): distância em x entre duas órbitas que começam a
/// `delta` uma da outra, após `passos` iterações.
pub fn padeiro_sensibilidade(delta: Float, passos: Int) -> Float {
  sensibilidade_aux(passos, 0.123456789, 0.123456789 +. delta)
}

fn sensibilidade_aux(restantes: Int, x1: Float, x2: Float) -> Float {
  case restantes <= 0 {
    True -> {
      let d = x1 -. x2
      case d <. 0.0 {
        True -> 0.0 -. d
        False -> d
      }
    }
    False ->
      sensibilidade_aux(
        restantes - 1,
        dobro_mod1(x1),
        dobro_mod1(x2),
      )
  }
}

fn dobro_mod1(x: Float) -> Float {
  let dobro = 2.0 *. x
  case dobro >=. 1.0 {
    True -> dobro -. 1.0
    False -> dobro
  }
}

// ------------------------------------------------------------------
// Entropia de Kolmogorov–Sinai por contagem de palavras.
// Partição em dois intervalos; palavras de comprimento k da órbita.
// Shift/logístico: 2^k palavras -> entropia ln 2.
// Rotação irracional: ~2k palavras -> entropia 0.
// ------------------------------------------------------------------

pub fn palavras_rotacao(alfa: Float, k: Int, n: Int) -> Int {
  let sequencia = sequencia_rotacao(alfa, n, 0.0, [])
  contar_palavras(sequencia, k)
}

fn sequencia_rotacao(
  alfa: Float,
  restantes: Int,
  x: Float,
  acumulado: List(Int),
) -> List(Int) {
  case restantes <= 0 {
    True -> util.inverter(acumulado)
    False -> {
      let soma = x +. alfa
      let proximo = soma -. util.para_float(util.para_int(soma))
      let bit = case proximo <. 0.5 {
        True -> 0
        False -> 1
      }
      sequencia_rotacao(alfa, restantes - 1, proximo, [bit, ..acumulado])
    }
  }
}

pub fn palavras_shift(k: Int, n: Int) -> Int {
  contar_palavras(util.bits(42, n), k)
}

@external(erlang, "ara345_ffi", "ordena_ints")
fn ordena_ints(lista: List(Int)) -> List(Int)

fn contar_palavras(sequencia: List(Int), k: Int) -> Int {
  contar_distintos(ordena_ints(codigos_janelas(sequencia, k, [])))
}

fn codigos_janelas(
  sequencia: List(Int),
  k: Int,
  acumulado: List(Int),
) -> List(Int) {
  case janela(sequencia, k) {
    Error(_) -> acumulado
    Ok(#(codigo, resto)) ->
      codigos_janelas(resto, k, [codigo, ..acumulado])
  }
}

fn contar_distintos(ordenados: List(Int)) -> Int {
  case ordenados {
    [] -> 0
    [primeiro, ..resto] -> 1 + contar_distintos_de(resto, primeiro)
  }
}

fn contar_distintos_de(lista: List(Int), anterior: Int) -> Int {
  case lista {
    [] -> 0
    [cabeca, ..resto] ->
      case cabeca == anterior {
        True -> contar_distintos_de(resto, anterior)
        False -> 1 + contar_distintos_de(resto, cabeca)
      }
  }
}

/// Código inteiro da janela de k bits e a sequência avançada de 1.
fn janela(sequencia: List(Int), k: Int) -> Result(#(Int, List(Int)), Nil) {
  case sequencia {
    [] -> Error(Nil)
    [_, ..resto] ->
      case codigo_janela(sequencia, k, 0) {
        Ok(codigo) -> Ok(#(codigo, resto))
        Error(_) -> Error(Nil)
      }
  }
}

fn codigo_janela(
  sequencia: List(Int),
  k: Int,
  acumulado: Int,
) -> Result(Int, Nil) {
  case k <= 0 {
    True -> Ok(acumulado)
    False ->
      case sequencia {
        [] -> Error(Nil)
        [bit, ..resto] ->
          codigo_janela(resto, k - 1, acumulado * 2 + bit)
      }
  }
}



/// Estimativa de entropia (nats por passo): ln(palavras) / k.
pub fn entropia_estimada(palavras: Int, k: Int) -> Float {
  util.logaritmo(util.para_float(palavras)) /. util.para_float(k)
}
