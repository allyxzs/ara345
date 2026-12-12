// svg.gleam — grafico.svg gerado à mão, determinístico byte a byte.
//
// Médias temporais do indicador [0, 1/2) na rotação irracional,
// convergindo para a média espacial 1/2 (teorema de Birkhoff/Weyl).

import ara345/rotacao
import ara345/util

pub fn gerar_grafico_svg() -> String {
  let medias = rotacao.medias_parciais(rotacao.alfa_dourado(), 50, 200)
  let pontos = pontos_polyline(medias, 1)
  util.juntar(
    [
      "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"760\" height=\"400\" viewBox=\"0 0 760 400\">",
      "  <rect width=\"760\" height=\"400\" fill=\"#0d1117\"/>",
      "  <text x=\"380\" y=\"44\" fill=\"#e6edf3\" font-family=\"monospace\" font-size=\"22\" font-weight=\"bold\" text-anchor=\"middle\">O tempo vira média</text>",
      "  <text x=\"380\" y=\"72\" fill=\"#8b949e\" font-family=\"monospace\" font-size=\"14\" text-anchor=\"middle\">média temporal do indicador [0, 1/2) na rotação irracional</text>",
      "  <line x1=\"70\" y1=\"110\" x2=\"70\" y2=\"330\" stroke=\"#30363d\" stroke-width=\"2\"/>",
      "  <line x1=\"70\" y1=\"330\" x2=\"710\" y2=\"330\" stroke=\"#30363d\" stroke-width=\"2\"/>",
      "  <line x1=\"70\" y1=\"220\" x2=\"710\" y2=\"220\" stroke=\"#f85149\" stroke-width=\"2\" stroke-dasharray=\"7 6\"/>",
      "  <text x=\"716\" y=\"224\" fill=\"#f85149\" font-family=\"monospace\" font-size=\"14\">1/2</text>",
      "  <polyline points=\"" <> pontos <> "\" fill=\"none\" stroke=\"#3fb950\" stroke-width=\"2.5\"/>",
      "  <text x=\"70\" y=\"356\" fill=\"#8b949e\" font-family=\"monospace\" font-size=\"13\">n = 50</text>",
      "  <text x=\"640\" y=\"356\" fill=\"#8b949e\" font-family=\"monospace\" font-size=\"13\">n = 10000</text>",
      "  <text x=\"380\" y=\"384\" fill=\"#8b949e\" font-family=\"monospace\" font-size=\"13\" text-anchor=\"middle\">ARA 345 — Teoria Ergódica em Gleam</text>",
      "</svg>",
    ],
    "\n",
  )
  <> "\n"
}

// x de 70 a 710 (200 pontos), y: média 0,30 -> 330; 0,70 -> 110.
fn pontos_polyline(medias: List(Float), indice: Int) -> String {
  case medias {
    [] -> ""
    [media, ..resto] -> {
      let x = 70.0 +. util.para_float(indice - 1) *. 640.0 /. 199.0
      let y = 330.0 -. { media -. 0.3 } *. 220.0 /. 0.4
      let ponto =
        util.formatar_ponto(x, 1) <> "," <> util.formatar_ponto(y, 1)
      case resto {
        [] -> ponto
        _ -> ponto <> " " <> pontos_polyline(resto, indice + 1)
      }
    }
  }
}
