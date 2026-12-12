// birkhoff.gleam — teorema ergódico de Birkhoff em cadeias finitas.
//
// Numa cadeia de Markov irredutível, a média temporal (frequência
// de visitas a cada estado) converge para a distribuição
// estacionária π, qualquer que seja o estado inicial: é o teorema
// de Birkhoff no caso finito. Numa cadeia redutível, a frequência
// depende de em qual classe fechada a cadeia cai: não há
// ergodicidade, e a "média" guarda memória do ponto de partida.

import ara345/util

pub type ResultadoBirkhoff {
  ResultadoBirkhoff(
    exemplo: String,
    n: Int,
    frequencias: List(Float),
    estacionaria: List(Float),
  )
}

/// Cadeia do clima (sol, nublado, chuva), irredutível.
/// π = (21, 13, 12)/46.
pub fn clima(n: Int) -> ResultadoBirkhoff {
  let frequencias =
    simular(
      [
        [0.7, 0.2, 0.1],
        [0.3, 0.4, 0.3],
        [0.2, 0.3, 0.5],
      ],
      0,
      n,
      99,
    )
  ResultadoBirkhoff(
    exemplo: "clima",
    n: n,
    frequencias: frequencias,
    estacionaria: [21.0 /. 46.0, 13.0 /. 46.0, 12.0 /. 46.0],
  )
}

/// Cadeia redutível: estados 0 e 3 absorventes, 1 e 2 transitórios.
/// Começando em 1, a cadeia é absorvida em 0 ou em 3 e a frequência
/// final é (1,0,0,0) ou (0,0,0,1): depende do acaso inicial.
pub fn redutivel(n: Int, semente: Int) -> ResultadoBirkhoff {
  let frequencias =
    simular(
      [
        [1.0, 0.0, 0.0, 0.0],
        [0.5, 0.0, 0.5, 0.0],
        [0.0, 0.5, 0.0, 0.5],
        [0.0, 0.0, 0.0, 1.0],
      ],
      1,
      n,
      semente,
    )
  ResultadoBirkhoff(
    exemplo: "redutivel",
    n: n,
    frequencias: frequencias,
    estacionaria: [],
  )
}

fn simular(
  matriz: List(List(Float)),
  inicial: Int,
  n: Int,
  semente: Int,
) -> List(Float) {
  let estados = contar(matriz)
  let contagens =
    simular_aux(matriz, inicial, n, util.gerador(semente), zeros(estados))
  dividir_todos(contagens, n)
}

fn simular_aux(
  matriz: List(List(Float)),
  estado: Int,
  restantes: Int,
  g: util.Gerador,
  contagens: List(Int),
) -> List(Int) {
  case restantes <= 0 {
    True -> contagens
    False -> {
      let #(u, g2) = util.uniforme(g)
      let proximo = escolher(linha(matriz, estado), u, 0, 0.0)
      simular_aux(
        matriz,
        proximo,
        restantes - 1,
        g2,
        incrementar(contagens, estado),
      )
    }
  }
}

fn escolher(
  probabilidades: List(Float),
  u: Float,
  indice: Int,
  acumulado: Float,
) -> Int {
  case probabilidades {
    [] -> indice - 1
    [p, ..resto] ->
      case u <. acumulado +. p {
        True -> indice
        False -> escolher(resto, u, indice + 1, acumulado +. p)
      }
  }
}

fn linha(matriz: List(List(Float)), indice: Int) -> List(Float) {
  case matriz {
    [] -> []
    [cabeca, ..resto] ->
      case indice {
        0 -> cabeca
        _ -> linha(resto, indice - 1)
      }
  }
}

fn incrementar(lista: List(Int), indice: Int) -> List(Int) {
  case lista {
    [] -> []
    [cabeca, ..resto] ->
      case indice {
        0 -> [cabeca + 1, ..resto]
        _ -> [cabeca, ..incrementar(resto, indice - 1)]
      }
  }
}

fn zeros(n: Int) -> List(Int) {
  case n <= 0 {
    True -> []
    False -> [0, ..zeros(n - 1)]
  }
}

fn contar(lista: List(a)) -> Int {
  case lista {
    [] -> 0
    [_, ..resto] -> 1 + contar(resto)
  }
}

fn dividir_todos(contagens: List(Int), n: Int) -> List(Float) {
  case contagens {
    [] -> []
    [cabeca, ..resto] -> [
      util.para_float(cabeca) /. util.para_float(n),
      ..dividir_todos(resto, n)
    ]
  }
}
