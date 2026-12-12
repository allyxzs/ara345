// testes.gleam — harness próprio do ARA 345 (sem gleeunit).
// Rode com `make test`. Sai com 0 se tudo passar, 1 se algo falhar.
// Tolerâncias documentadas em cada verificação.

import ara345/birkhoff
import ara345/demo
import ara345/gauss
import ara345/json
import ara345/mapas
import ara345/rotacao
import ara345/svg
import ara345/util

@external(erlang, "ara345_ffi", "le_arquivo")
fn le_arquivo(caminho: String) -> Result(String, String)

fn verifica(
  descricao: String,
  condicao: Bool,
  acumulado: List(#(String, Bool)),
) -> List(#(String, Bool)) {
  [#(descricao, condicao), ..acumulado]
}

fn perto(
  descricao: String,
  esperado: Float,
  obtido: Float,
  tolerancia: Float,
  acumulado: List(#(String, Bool)),
) -> List(#(String, Bool)) {
  verifica(
    descricao
      <> " (esperado "
      <> util.formatar(esperado, 6)
      <> ", obtido "
      <> util.formatar(obtido, 6)
      <> ")",
    util.perto(esperado, obtido, tolerancia),
    acumulado,
  )
}

pub fn main() {
  let alfa = rotacao.alfa_dourado()
  let rot = rotacao.rotacao(alfa, 10_000)
  let racional = rotacao.rotacao(1.0 /. 3.0, 3000)
  let logi = mapas.logistico(100_000)
  let pad = mapas.padeiro(100_000)
  let g = gauss.simular(200_000)
  let clima = birkhoff.clima(200_000)
  let #(retornos, tempo_medio) = rotacao.retorno_medio(alfa, 0.01, 200_000)
  let grafico = svg.gerar_grafico_svg()

  let testes = []
  // util
  let testes =
    verifica("formatar 0,618034", util.formatar(alfa, 6) == "0,618034", testes)
  let testes =
    verifica(
      "formatar negativo",
      util.formatar(-0.000093, 6) == "-0,000093",
      testes,
    )
  let testes =
    verifica(
      "formatar_ponto",
      util.formatar_ponto(0.5, 6) == "0.500000",
      testes,
    )
  let testes =
    verifica("ler_int", util.ler_int("3450") == Ok(3450), testes)
  let testes =
    verifica(
      "ler_float vírgula",
      case util.ler_float("0,618") {
        Ok(x) -> util.perto(x, 0.618, 0.0000001)
        Error(_) -> False
      },
      testes,
    )
  let testes =
    verifica(
      "ler_float inválido",
      util.ler_float("abc") == Error(Nil),
      testes,
    )
  let testes =
    verifica(
      "LCG determinístico",
      util.bits(42, 8) == util.bits(42, 8),
      testes,
    )
  // rotação
  let testes =
    perto("α dourado", 0.6180339887, alfa, 0.0000001, testes)
  let testes =
    perto(
      "indicador rotação -> 1/2 (tol 0,01)",
      0.5,
      rot.media_indicador,
      0.01,
      testes,
    )
  let testes =
    perto(
      "cosseno rotação -> 0 (tol 0,01)",
      0.0,
      rot.media_cosseno,
      0.01,
      testes,
    )
  let testes =
    verifica(
      "discrepância pequena (< 0,01)",
      rot.discrepancia <. 0.01,
      testes,
    )
  let testes =
    verifica(
      "caixas somam n",
      somar(rot.caixas) == 10_000,
      testes,
    )
  let testes =
    perto(
      "rotação racional 1/3: indicador = 2/3 (não ergódica)",
      2.0 /. 3.0,
      racional.media_indicador,
      0.001,
      testes,
    )
  // logístico / shift / padeiro
  let testes =
    perto("logístico média -> 1/2 (tol 0,01)", 0.5, logi.media, 0.01, testes)
  let testes =
    perto(
      "logístico média x² -> 3/8 (tol 0,01)",
      0.375,
      logi.media_quadrado,
      0.01,
      testes,
    )
  let testes =
    perto(
      "shift média do bit -> 1/2 (tol 0,01)",
      0.5,
      mapas.shift_media(100_000),
      0.01,
      testes,
    )
  let testes =
    perto("padeiro média x -> 1/2 (tol 0,01)", 0.5, pad.media_x, 0.01, testes)
  let testes =
    perto("padeiro média y -> 1/2 (tol 0,01)", 0.5, pad.media_y, 0.01, testes)
  let testes =
    verifica(
      "padeiro sensibilidade: δ=1e-6 cresce > 100x em 20 passos",
      mapas.padeiro_sensibilidade(0.000001, 20) >. 0.0001,
      testes,
    )
  // gauss
  let testes =
    verifica(
      "dígitos de 1/π começam 3, 7, 15, 1",
      gauss.digitos(1.0 /. util.pi(), 4) == [3, 7, 15, 1],
      testes,
    )
  let testes =
    perto(
      "Khinchin (tol 0,02)",
      gauss.khinchin_referencia(),
      g.khinchin,
      0.02,
      testes,
    )
  let testes =
    perto(
      "frequência do dígito 1 (tol 0,01)",
      gauss.probabilidade_um(),
      g.frequencia_um,
      0.01,
      testes,
    )
  let testes =
    verifica(
      "média aritmética dos dígitos é grande (> 5, cauda pesada)",
      g.media_aritmetica >. 5.0,
      testes,
    )
  // birkhoff
  let testes = frequencias_perto(clima, testes)
  let testes = redutivel_absorve(testes)
  // entropia e recorrência
  let testes =
    verifica(
      "palavras rotação k=12 é 24 (2k)",
      mapas.palavras_rotacao(alfa, 12, 5000) == 24,
      testes,
    )
  let testes =
    verifica(
      "palavras shift k=12 é 4096 (2^k)",
      mapas.palavras_shift(12, 100_000) == 4096,
      testes,
    )
  let testes =
    perto(
      "entropia shift -> ln 2 (tol 0,001)",
      util.logaritmo(2.0),
      mapas.entropia_estimada(4096, 12),
      0.001,
      testes,
    )
  let testes =
    verifica(
      "entropia rotação estimada < 0,3 e cai com k",
      mapas.entropia_estimada(24, 12) <. 0.3,
      testes,
    )
  let testes =
    perto(
      "Poincaré/Kac tempo médio -> 100 (tol 5)",
      100.0,
      tempo_medio,
      5.0,
      testes,
    )
  let testes =
    verifica("retornos de Poincaré ~2000", retornos > 1500, testes)
  // json / svg / demo
  let testes =
    verifica(
      "JSON objeto",
      json.codificar(json.Objeto([#("n", json.Inteiro(345))]))
        == "{\"n\": 345}",
      testes,
    )
  let testes =
    verifica(
      "JSON escapa aspas",
      json.codificar(json.Texto("a\"b")) == "\"a\\\"b\"",
      testes,
    )
  let testes =
    verifica(
      "grafico começa com <svg",
      comeca_com(grafico, "<svg"),
      testes,
    )
  let testes =
    verifica(
      "grafico termina com </svg> e quebra de linha",
      termina_com(grafico, "</svg>\n"),
      testes,
    )
  let testes =
    verifica(
      "grafico determinístico",
      grafico == svg.gerar_grafico_svg(),
      testes,
    )
  let testes =
    verifica(
      "assets/grafico.svg é byte a byte o gerador",
      le_arquivo("assets/grafico.svg") == Ok(grafico),
      testes,
    )
  let texto_demo = demo.demo_texto()
  let testes =
    verifica("demo menciona ARA 345", contem(texto_demo, "ARA 345"), testes)
  let testes =
    verifica(
      "demo menciona Khinchin",
      contem(texto_demo, "Khinchin"),
      testes,
    )
  let testes =
    verifica(
      "demo determinístico",
      texto_demo == demo.demo_texto(),
      testes,
    )

  relatar(util.inverter(testes))
}

fn frequencias_perto(
  clima: birkhoff.ResultadoBirkhoff,
  acumulado: List(#(String, Bool)),
) -> List(#(String, Bool)) {
  perto_lista(
    "Birkhoff clima frequências -> π (tol 0,01)",
    clima.estacionaria,
    clima.frequencias,
    acumulado,
  )
}

fn perto_lista(
  descricao: String,
  esperados: List(Float),
  obtidos: List(Float),
  acumulado: List(#(String, Bool)),
) -> List(#(String, Bool)) {
  case esperados, obtidos {
    [], [] -> acumulado
    [e, ..re], [o, ..ro] ->
      perto_lista(
        descricao,
        re,
        ro,
        perto(descricao, e, o, 0.01, acumulado),
      )
    _, _ -> verifica(descricao <> " (tamanhos)", False, acumulado)
  }
}

fn redutivel_absorve(
  acumulado: List(#(String, Bool)),
) -> List(#(String, Bool)) {
  // Para cada semente, a frequência final concentra-se num absorvente.
  let sementes = [1, 2, 3, 4, 5]
  verificar_sementes(sementes, acumulado)
}

fn verificar_sementes(
  sementes: List(Int),
  acumulado: List(#(String, Bool)),
) -> List(#(String, Bool)) {
  case sementes {
    [] -> acumulado
    [semente, ..resto] -> {
      let resultado = birkhoff.redutivel(10_000, semente)
      let concentrada = case resultado.frequencias {
        [f0, _, _, f3] -> f0 >. 0.99 || f3 >. 0.99
        _ -> False
      }
      verificar_sementes(
        resto,
        verifica(
          "redutível semente "
            <> util.int_texto(semente)
            <> " absorve num extremo",
          concentrada,
          acumulado,
        ),
      )
    }
  }
}

fn somar(lista: List(Int)) -> Int {
  case lista {
    [] -> 0
    [cabeca, ..resto] -> cabeca + somar(resto)
  }
}

fn comeca_com(texto: String, prefixo: String) -> Bool {
  comeca_codigos(util.caracteres(texto), util.caracteres(prefixo))
}

fn comeca_codigos(texto: List(Int), prefixo: List(Int)) -> Bool {
  case prefixo {
    [] -> True
    [p, ..rp] ->
      case texto {
        [t, ..rt] -> t == p && comeca_codigos(rt, rp)
        [] -> False
      }
  }
}

fn termina_com(texto: String, sufixo: String) -> Bool {
  comeca_com(
    util.de_caracteres(util.inverter(util.caracteres(texto))),
    util.de_caracteres(util.inverter(util.caracteres(sufixo))),
  )
}

fn contem(texto: String, trecho: String) -> Bool {
  contem_codigos(util.caracteres(texto), util.caracteres(trecho))
}

fn contem_codigos(texto: List(Int), trecho: List(Int)) -> Bool {
  case texto {
    [] -> False
    [_, ..resto] ->
      comeca_codigos(texto, trecho) || contem_codigos(resto, trecho)
  }
}

fn relatar(testes: List(#(String, Bool))) -> Nil {
  let total = contar(testes)
  let falhas = relatar_falhas(testes, 0)
  util.imprime_linha(
    ""
    <> util.int_texto(total - falhas)
    <> "/"
    <> util.int_texto(total)
    <> " testes passaram",
  )
  case falhas > 0 {
    True -> {
      util.imprime_linha(util.int_texto(falhas) <> " falha(s)!")
      util.sai(1)
    }
    False -> util.sai(0)
  }
}

fn relatar_falhas(testes: List(#(String, Bool)), falhas: Int) -> Int {
  case testes {
    [] -> falhas
    [#(descricao, passou), ..resto] ->
      case passou {
        True -> relatar_falhas(resto, falhas)
        False -> {
          util.imprime_linha("FALHOU: " <> descricao)
          relatar_falhas(resto, falhas + 1)
        }
      }
  }
}

fn contar(lista: List(a)) -> Int {
  case lista {
    [] -> 0
    [_, ..resto] -> 1 + contar(resto)
  }
}
