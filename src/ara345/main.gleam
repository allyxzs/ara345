// main.gleam — CLI do ARA 345.
// Linguagem principal: Gleam.

import ara345/birkhoff
import ara345/demo
import ara345/gauss
import ara345/mapas
import ara345/rotacao
import ara345/util
import ara345/web

pub fn executar() -> Nil {
  case util.argumentos() {
    ["--version"] -> util.imprime_linha("ARA 345 1.0.0")
    ["demo"] -> util.imprime(demo.demo_texto())
    ["rotacao", ..resto] -> comando_rotacao(resto)
    ["logistico", ..resto] -> comando_logistico(resto)
    ["padeiro", ..resto] -> comando_padeiro(resto)
    ["gauss", ..resto] -> comando_gauss(resto)
    ["birkhoff", ..resto] -> comando_birkhoff(resto)
    ["entropia"] -> comando_entropia()
    ["serve", ..resto] -> comando_serve(resto)
    _ -> ajuda_e_sai()
  }
}

fn f6(x: Float) -> String {
  util.formatar(x, 6)
}

fn n_opcional(resto: List(String), padrao: Int) -> Result(Int, Nil) {
  case resto {
    [] -> Ok(padrao)
    [texto] ->
      case util.ler_int(texto) {
        Ok(n) ->
          case n > 0 && n <= 10_000_000 {
            True -> Ok(n)
            False -> Error(Nil)
          }
        Error(_) -> Error(Nil)
      }
    _ -> Error(Nil)
  }
}

fn comando_rotacao(resto: List(String)) -> Nil {
  case n_opcional(resto, 10_000) {
    Error(_) -> ajuda_e_sai()
    Ok(n) -> {
      let alfa = rotacao.alfa_dourado()
      let resultado = rotacao.rotacao(alfa, n)
      util.imprime_linha(
        "Rotação irracional α = (√5−1)/2 ≈ " <> f6(alfa) <> ", n = "
        <> util.int_texto(n),
      )
      util.imprime_linha(
        "  média temporal do indicador [0, 1/2) = "
        <> f6(resultado.media_indicador)
        <> " (média espacial: 0,500000)",
      )
      util.imprime_linha(
        "  média temporal de cos(2πx) = "
        <> f6(resultado.media_cosseno)
        <> " (média espacial: 0,000000)",
      )
      util.imprime_linha(
        "  visitas às 10 caixas: "
        <> util.juntar(mapear_int(resultado.caixas), ", "),
      )
      util.imprime_linha(
        "  discrepância = " <> f6(resultado.discrepancia),
      )
    }
  }
}

fn comando_logistico(resto: List(String)) -> Nil {
  case n_opcional(resto, 100_000) {
    Error(_) -> ajuda_e_sai()
    Ok(n) -> {
      let resultado = mapas.logistico(n)
      util.imprime_linha(
        "Mapa logístico x -> 4x(1−x), n = " <> util.int_texto(n),
      )
      util.imprime_linha(
        "  média temporal de x  = " <> f6(resultado.media) <> " (1/2)",
      )
      util.imprime_linha(
        "  média temporal de x² = "
        <> f6(resultado.media_quadrado)
        <> " (3/8 = 0,375000)",
      )
      util.imprime_linha(
        "  entropia de Kolmogorov–Sinai = ln 2 ≈ "
        <> f6(util.logaritmo(2.0)),
      )
    }
  }
}

fn comando_padeiro(resto: List(String)) -> Nil {
  case n_opcional(resto, 100_000) {
    Error(_) -> ajuda_e_sai()
    Ok(n) -> {
      let resultado = mapas.padeiro(n)
      util.imprime_linha(
        "Mapa do padeiro (x, y) -> (2x mod 1, (y + ⌊2x⌋)/2), n = "
        <> util.int_texto(n),
      )
      util.imprime_linha("  média temporal de x = " <> f6(resultado.media_x))
      util.imprime_linha("  média temporal de y = " <> f6(resultado.media_y))
      util.imprime_linha(
        "  sensibilidade: δ = 0,000001 vira "
        <> f6(mapas.padeiro_sensibilidade(0.000001, 20))
        <> " em 20 passos",
      )
    }
  }
}

fn comando_gauss(resto: List(String)) -> Nil {
  case n_opcional(resto, 200_000) {
    Error(_) -> ajuda_e_sai()
    Ok(n) -> {
      let resultado = gauss.simular(n)
      util.imprime_linha(
        "Transformação de Gauss T(x) = frac(1/x), n = "
        <> util.int_texto(n)
        <> " dígitos",
      )
      util.imprime_linha(
        "  dígitos de 1/π: "
        <> util.juntar(mapear_int(gauss.digitos(1.0 /. util.pi(), 8)), ", ")
        <> ", ...",
      )
      util.imprime_linha(
        "  média geométrica dos dígitos = "
        <> f6(resultado.khinchin)
        <> " (Khinchin: 2,685452)",
      )
      util.imprime_linha(
        "  frequência do dígito 1 = "
        <> f6(resultado.frequencia_um)
        <> " (log2(4/3) = 0,415037)",
      )
      util.imprime_linha(
        "  média aritmética dos dígitos = "
        <> util.formatar(resultado.media_aritmetica, 3)
        <> " (diverge: cauda pesada)",
      )
    }
  }
}

fn comando_birkhoff(resto: List(String)) -> Nil {
  case resto {
    [] -> birkhoff_clima()
    ["clima"] -> birkhoff_clima()
    ["redutivel"] -> {
      util.imprime_linha(
        "Cadeia redutível (0 e 3 absorventes), início no estado 1:",
      )
      mostrar_redutivel([1, 2, 3])
    }
    _ -> ajuda_e_sai()
  }
}

fn birkhoff_clima() -> Nil {
  let resultado = birkhoff.clima(200_000)
  util.imprime_linha("Birkhoff na cadeia do clima (sol, nublado, chuva):")
  util.imprime_linha(
    "  frequências temporais = ("
    <> util.juntar(mapear_float(resultado.frequencias), "; ")
    <> ")",
  )
  util.imprime_linha(
    "  distribuição π        = ("
    <> util.juntar(mapear_float(resultado.estacionaria), "; ")
    <> ")",
  )
}

fn mostrar_redutivel(sementes: List(Int)) -> Nil {
  case sementes {
    [] -> Nil
    [semente, ..resto] -> {
      let resultado = birkhoff.redutivel(10_000, semente)
      util.imprime_linha(
        "  semente "
        <> util.int_texto(semente)
        <> ": frequências = ("
        <> util.juntar(mapear_float(resultado.frequencias), "; ")
        <> ")",
      )
      mostrar_redutivel(resto)
    }
  }
}

fn comando_entropia() -> Nil {
  let alfa = rotacao.alfa_dourado()
  util.imprime_linha("Entropia de Kolmogorov–Sinai por palavras:")
  mostrar_entropia(alfa, [4, 8, 12])
  util.imprime_linha(
    "  rotação irracional: entropia 0 (palavras ~ 2k)",
  )
  util.imprime_linha(
    "  shift/logístico:    entropia ln 2 ≈ "
    <> f6(util.logaritmo(2.0))
    <> " (palavras = 2^k)",
  )
}

fn mostrar_entropia(alfa: Float, ks: List(Int)) -> Nil {
  case ks {
    [] -> Nil
    [k, ..resto] -> {
      let palavras_rot = mapas.palavras_rotacao(alfa, k, 5000)
      let palavras_shift = mapas.palavras_shift(k, 100_000)
      util.imprime_linha(
        "  k = "
        <> util.int_texto(k)
        <> ": rotação "
        <> util.int_texto(palavras_rot)
        <> " palavras (h ≈ "
        <> util.formatar(mapas.entropia_estimada(palavras_rot, k), 4)
        <> "), shift "
        <> util.int_texto(palavras_shift)
        <> " palavras (h ≈ "
        <> util.formatar(mapas.entropia_estimada(palavras_shift, k), 4)
        <> ")",
      )
      mostrar_entropia(alfa, resto)
    }
  }
}

fn comando_serve(resto: List(String)) -> Nil {
  case resto {
    [] -> web.servir(3450)
    ["--port", texto] ->
      case util.ler_int(texto) {
        Ok(porta) ->
          case porta > 0 && porta < 65_536 {
            True -> web.servir(porta)
            False -> ajuda_e_sai()
          }
        Error(_) -> ajuda_e_sai()
      }
    _ -> ajuda_e_sai()
  }
}

fn mapear_int(lista: List(Int)) -> List(String) {
  case lista {
    [] -> []
    [cabeca, ..resto] -> [util.int_texto(cabeca), ..mapear_int(resto)]
  }
}

fn mapear_float(lista: List(Float)) -> List(String) {
  case lista {
    [] -> []
    [cabeca, ..resto] -> [f6(cabeca), ..mapear_float(resto)]
  }
}

fn ajuda_e_sai() -> Nil {
  util.imprime_linha("ARA 345 — Teoria Ergódica em Gleam")
  util.imprime_linha("Uso: ./bin/ara345 <comando> [argumentos]")
  util.imprime_linha("Comandos:")
  util.imprime_linha("  --version            mostra a versão")
  util.imprime_linha("  demo                 demonstração determinística")
  util.imprime_linha("  rotacao [n]          rotação irracional e equidistribuição")
  util.imprime_linha("  logistico [n]        mapa logístico r = 4")
  util.imprime_linha("  padeiro [n]          mapa do padeiro")
  util.imprime_linha("  gauss [n]            transformação de Gauss e Khinchin")
  util.imprime_linha("  birkhoff [exemplo]   clima (padrão) ou redutivel")
  util.imprime_linha("  entropia             entropia de Kolmogorov–Sinai")
  util.imprime_linha("  serve [--port 3450]  interface web em 127.0.0.1")
  util.sai(1)
}
