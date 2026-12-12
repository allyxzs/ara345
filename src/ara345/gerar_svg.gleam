// gerar_svg.gleam — regenera assets/grafico.svg a partir do código.
// Rode com `make grafico`; o CI regenera e confere com git diff.

import ara345/svg
import ara345/util

pub fn main() {
  case util.escreve_arquivo("assets/grafico.svg", svg.gerar_grafico_svg()) {
    True -> util.imprime_linha("assets/grafico.svg regenerado.")
    False -> {
      util.imprime_linha("Erro ao escrever assets/grafico.svg")
      util.sai(1)
    }
  }
}
