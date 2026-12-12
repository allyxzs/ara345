// demo.gleam — demonstração determinística do ARA 345.

import ara345/birkhoff
import ara345/gauss
import ara345/mapas
import ara345/rotacao
import ara345/util

fn f6(x: Float) -> String {
  util.formatar(x, 6)
}

fn f4(x: Float) -> String {
  util.formatar(x, 4)
}

pub fn demo_texto() -> String {
  let alfa = rotacao.alfa_dourado()
  let rot = rotacao.rotacao(alfa, 10_000)
  let racional = rotacao.rotacao(1.0 /. 3.0, 3000)
  let logi = mapas.logistico(100_000)
  let pad = mapas.padeiro(100_000)
  let g = gauss.simular(200_000)
  let clima = birkhoff.clima(200_000)
  let #(retornos, tempo_medio) = rotacao.retorno_medio(alfa, 0.01, 200_000)
  let palavras_rot = mapas.palavras_rotacao(alfa, 12, 5000)
  let palavras_shift = mapas.palavras_shift(12, 100_000)
  util.juntar(
    [
      "ARA 345 — Teoria Ergódica em Gleam",
      "\"O tempo vira média.\"",
      "",
      "== Rotação irracional (α = (√5−1)/2 ≈ " <> f6(alfa) <> ") ==",
      "  órbita de 0, n = 10000 passos",
      "  média temporal do indicador [0, 1/2) = "
        <> f6(rot.media_indicador)
        <> "  (espacial: 0,500000)",
      "  média temporal de cos(2πx)           = "
        <> f6(rot.media_cosseno)
        <> "  (espacial: 0,000000)",
      "  discrepância nas 10 caixas           = " <> f6(rot.discrepancia),
      "  rotação racional α = 1/3: indicador  = "
        <> f6(racional.media_indicador)
        <> "  (órbita finita, não ergódica)",
      "",
      "== Caos ergódico ==",
      "  logístico r = 4, n = 100000: média de x  = "
        <> f6(logi.media)
        <> "  (1/2)",
      "                               média de x² = "
        <> f6(logi.media_quadrado)
        <> "  (3/8 = 0,375000)",
      "  shift de Bernoulli: média do 1º bit      = "
        <> f6(mapas.shift_media(100_000)),
      "  mapa do padeiro: média de x = "
        <> f6(pad.media_x)
        <> ", média de y = "
        <> f6(pad.media_y),
      "",
      "== Transformação de Gauss (frações contínuas) ==",
      "  dígitos de 1/π: "
        <> util.juntar(mapear_int(gauss.digitos(1.0 /. util.pi(), 8)), ", ")
        <> ", ...",
      "  média geométrica dos dígitos = "
        <> f6(g.khinchin)
        <> "  (Khinchin: 2,685452)",
      "  frequência do dígito 1       = "
        <> f6(g.frequencia_um)
        <> "  (log2(4/3) = 0,415037)",
      "",
      "== Birkhoff em cadeia de Markov (clima) ==",
      "  frequências temporais = (" <> juntar_floats(clima.frequencias) <> ")",
      "  distribuição π        = ("
        <> juntar_floats(clima.estacionaria)
        <> ")",
      "",
      "== Entropia e recorrência ==",
      "  palavras de 12 símbolos: rotação = "
        <> util.int_texto(palavras_rot)
        <> ", shift = "
        <> util.int_texto(palavras_shift),
      "  entropia estimada: rotação ≈ "
        <> f4(mapas.entropia_estimada(palavras_rot, 12))
        <> ", shift ≈ "
        <> f4(mapas.entropia_estimada(palavras_shift, 12))
        <> "  (ln 2 = 0,6931)",
      "  Poincaré/Kac: retorno a [0, 0,01) em média a cada "
        <> util.formatar(tempo_medio, 2)
        <> " passos ("
        <> util.int_texto(retornos)
        <> " retornos; esperado: 100)",
    ],
    "\n",
  )
  <> "\n"
}

fn mapear_int(lista: List(Int)) -> List(String) {
  case lista {
    [] -> []
    [cabeca, ..resto] -> [util.int_texto(cabeca), ..mapear_int(resto)]
  }
}

fn juntar_floats(lista: List(Float)) -> String {
  util.juntar(mapear_float(lista), "; ")
}

fn mapear_float(lista: List(Float)) -> List(String) {
  case lista {
    [] -> []
    [cabeca, ..resto] -> [f6(cabeca), ..mapear_float(resto)]
  }
}
