// rotacao.gleam — rotação no círculo e equidistribuição.
//
// A rotação x -> x + alfa (mod 1) com alfa irracional é o exemplo
// clássico de sistema ergódico: a órbita de qualquer ponto visita
// cada intervalo com frequência igual ao seu comprimento (teorema
// de Weyl), e a média temporal de um observável converge para a
// média espacial. Com alfa = p/q racional, a órbita é finita e a
// média depende do ponto inicial: não é ergódica.

import ara345/util

/// Alfa dourado conjugado: (√5 − 1)/2 = 0,618034...
pub fn alfa_dourado() -> Float {
  { util.raiz(5.0) -. 1.0 } /. 2.0
}

pub fn fracionario(x: Float) -> Float {
  x -. util.para_float(util.para_int(x))
}

pub type ResultadoRotacao {
  ResultadoRotacao(
    alfa: Float,
    n: Int,
    media_indicador: Float,
    media_cosseno: Float,
    caixas: List(Int),
    discrepancia: Float,
  )
}

/// Órbita de x0 = 0 sob rotação por alfa, n passos.
/// Observáveis: indicador de [0, 1/2) (média espacial 1/2) e
/// cos(2πx) (média espacial 0). Também conta visitas a 10 caixas.
pub fn rotacao(alfa: Float, n: Int) -> ResultadoRotacao {
  let #(indicador, cosseno, caixas) =
    orbitar(alfa, n, 0.0, 0, 0.0, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
  ResultadoRotacao(
    alfa: alfa,
    n: n,
    media_indicador: util.para_float(indicador) /. util.para_float(n),
    media_cosseno: cosseno /. util.para_float(n),
    caixas: caixas,
    discrepancia: discrepancia(caixas, n),
  )
}

fn orbitar(
  alfa: Float,
  restantes: Int,
  x: Float,
  indicador: Int,
  cosseno: Float,
  caixas: List(Int),
) -> #(Int, Float, List(Int)) {
  case restantes <= 0 {
    True -> #(indicador, cosseno, caixas)
    False -> {
      let proximo = fracionario(x +. alfa)
      let dentro = case proximo <. 0.5 {
        True -> 1
        False -> 0
      }
      let caixa = util.para_int(proximo *. 10.0)
      orbitar(
        alfa,
        restantes - 1,
        proximo,
        indicador + dentro,
        cosseno +. util.cosseno(2.0 *. util.pi() *. proximo),
        incrementar(caixas, caixa),
      )
    }
  }
}

fn incrementar(caixas: List(Int), indice: Int) -> List(Int) {
  case caixas {
    [] -> []
    [cabeca, ..resto] ->
      case indice {
        0 -> [cabeca + 1, ..resto]
        _ -> [cabeca, ..incrementar(resto, indice - 1)]
      }
  }
}

fn discrepancia(caixas: List(Int), n: Int) -> Float {
  discrepancia_aux(caixas, n, 0.0)
}

fn discrepancia_aux(caixas: List(Int), n: Int, maior: Float) -> Float {
  case caixas {
    [] -> maior
    [contagem, ..resto] -> {
      let desvio =
        util.para_float(contagem) /. util.para_float(n) -. 0.1
      let absoluto = case desvio <. 0.0 {
        True -> 0.0 -. desvio
        False -> desvio
      }
      let novo_maior = case absoluto >. maior {
        True -> absoluto
        False -> maior
      }
      discrepancia_aux(resto, n, novo_maior)
    }
  }
}

/// Médias temporais parciais do indicador, para o gráfico:
/// devolve a média após k*passo passos, para k = 1..pontos.
pub fn medias_parciais(
  alfa: Float,
  passo: Int,
  pontos: Int,
) -> List(Float) {
  medias_aux(alfa, passo, pontos, 0.0, 0, 0, [])
}

fn medias_aux(
  alfa: Float,
  passo: Int,
  pontos: Int,
  x: Float,
  feitos: Int,
  indicador: Int,
  acumulado: List(Float),
) -> List(Float) {
  case pontos <= 0 {
    True -> util.inverter(acumulado)
    False -> {
      let #(x2, indicador2) = avancar(alfa, passo, x, indicador)
      let total = feitos + passo
      medias_aux(
        alfa,
        passo,
        pontos - 1,
        x2,
        total,
        indicador2,
        [util.para_float(indicador2) /. util.para_float(total), ..acumulado],
      )
    }
  }
}

fn avancar(
  alfa: Float,
  restantes: Int,
  x: Float,
  indicador: Int,
) -> #(Float, Int) {
  case restantes <= 0 {
    True -> #(x, indicador)
    False -> {
      let proximo = fracionario(x +. alfa)
      let dentro = case proximo <. 0.5 {
        True -> 1
        False -> 0
      }
      avancar(alfa, restantes - 1, proximo, indicador + dentro)
    }
  }
}

/// Recorrência de Poincaré / lema de Kac: tempo médio de retorno da
/// órbita ao intervalo [0, largura). Para a rotação irracional com
/// medida de Lebesgue, o tempo médio é 1/largura.
pub fn retorno_medio(alfa: Float, largura: Float, n: Int) -> #(Int, Float) {
  retorno_aux(alfa, largura, n, 0.0, 0, -1, 0, 0)
}

fn retorno_aux(
  alfa: Float,
  largura: Float,
  restantes: Int,
  x: Float,
  passo: Int,
  ultimo: Int,
  retornos: Int,
  soma_tempos: Int,
) -> #(Int, Float) {
  case restantes <= 0 {
    True ->
      case retornos {
        0 -> #(0, 0.0)
        _ -> #(
          retornos,
          util.para_float(soma_tempos) /. util.para_float(retornos),
        )
      }
    False -> {
      let proximo = fracionario(x +. alfa)
      let passo2 = passo + 1
      case proximo <. largura {
        True ->
          case ultimo < 0 {
            True ->
              retorno_aux(
                alfa,
                largura,
                restantes - 1,
                proximo,
                passo2,
                passo2,
                retornos,
                soma_tempos,
              )
            False ->
              retorno_aux(
                alfa,
                largura,
                restantes - 1,
                proximo,
                passo2,
                passo2,
                retornos + 1,
                soma_tempos + { passo2 - ultimo },
              )
          }
        False ->
          retorno_aux(
            alfa,
            largura,
            restantes - 1,
            proximo,
            passo2,
            ultimo,
            retornos,
            soma_tempos,
          )
      }
    }
  }
}
