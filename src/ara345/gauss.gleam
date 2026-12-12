// gauss.gleam — transformação de Gauss e frações contínuas.
//
// T(x) = frac(1/x) desloca os dígitos da fração contínua de x.
// É ergódica para a medida de Gauss, de densidade 1/((1+x) ln 2).
// Consequências clássicas, conferidas aqui por simulação
// determinística:
//   - P(dígito = 1) = log2(4/3) ≈ 0,415037
//   - média geométrica dos dígitos -> constante de Khinchin
//     K ≈ 2,685452 (a média aritmética diverge!)
// Os dígitos são amostrados da medida de Gauss pela inversa da
// distribuição: se U é uniforme, x = 2^U − 1 tem a densidade de
// Gauss, e o dígito é ⌊1/x⌋. Iterar T em float perderia os dígitos
// após ~15 passos, por isso a amostragem é pela medida invariante.

import ara345/util

/// Primeiros dígitos da fração contínua de x (float, poucos passos).
pub fn digitos(x: Float, quantos: Int) -> List(Int) {
  digitos_aux(x, quantos, [])
}

fn digitos_aux(x: Float, restantes: Int, acumulado: List(Int)) -> List(Int) {
  case restantes <= 0 || x <=. 0.0 {
    True -> util.inverter(acumulado)
    False -> {
      let inverso = 1.0 /. x
      let digito = util.para_int(inverso)
      digitos_aux(
        inverso -. util.para_float(digito),
        restantes - 1,
        [digito, ..acumulado],
      )
    }
  }
}

pub type ResultadoGauss {
  ResultadoGauss(
    n: Int,
    khinchin: Float,
    frequencia_um: Float,
    media_aritmetica: Float,
  )
}

pub fn simular(n: Int) -> ResultadoGauss {
  let #(soma_log, uns, soma) =
    simular_aux(util.gerador(123), n, 0.0, 0, 0.0)
  ResultadoGauss(
    n: n,
    khinchin: util.exponencial(soma_log /. util.para_float(n)),
    frequencia_um: util.para_float(uns) /. util.para_float(n),
    media_aritmetica: soma /. util.para_float(n),
  )
}

fn simular_aux(
  g: util.Gerador,
  restantes: Int,
  soma_log: Float,
  uns: Int,
  soma: Float,
) -> #(Float, Int, Float) {
  case restantes <= 0 {
    True -> #(soma_log, uns, soma)
    False -> {
      let #(u, g2) = util.uniforme(g)
      // x = 2^u − 1 segue a medida de Gauss em (0, 1)
      let x = util.exponencial(u *. util.logaritmo(2.0)) -. 1.0
      let digito = case x <=. 0.0 {
        True -> 1
        False -> util.para_int(1.0 /. x)
      }
      let digito_seguro = case digito < 1 {
        True -> 1
        False -> digito
      }
      simular_aux(
        g2,
        restantes - 1,
        soma_log +. util.logaritmo(util.para_float(digito_seguro)),
        uns
          + case digito_seguro {
            1 -> 1
            _ -> 0
          },
        soma +. util.para_float(digito_seguro),
      )
    }
  }
}

/// Constante de Khinchin (valor de referência).
pub fn khinchin_referencia() -> Float {
  2.685452001
}

/// P(dígito = 1) = log2(4/3).
pub fn probabilidade_um() -> Float {
  util.logaritmo(4.0 /. 3.0) /. util.logaritmo(2.0)
}
