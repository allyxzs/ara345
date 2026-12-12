// json.gleam — JSON montado à mão (sem dependências).

import ara345/util

pub type Json {
  Texto(String)
  Numero(Float)
  Inteiro(Int)
  Lista(List(Json))
  Objeto(List(#(String, Json)))
}

pub fn codificar(json: Json) -> String {
  case json {
    Texto(texto) -> "\"" <> escapar(texto) <> "\""
    Numero(x) -> util.formatar_ponto(x, 6)
    Inteiro(n) -> util.int_texto(n)
    Lista(itens) -> "[" <> util.juntar(mapear(itens), ", ") <> "]"
    Objeto(pares) -> "{" <> util.juntar(mapear_pares(pares), ", ") <> "}"
  }
}

fn mapear(itens: List(Json)) -> List(String) {
  case itens {
    [] -> []
    [cabeca, ..resto] -> [codificar(cabeca), ..mapear(resto)]
  }
}

fn mapear_pares(pares: List(#(String, Json))) -> List(String) {
  case pares {
    [] -> []
    [#(chave, valor), ..resto] -> [
      "\"" <> escapar(chave) <> "\": " <> codificar(valor),
      ..mapear_pares(resto)
    ]
  }
}

fn escapar(texto: String) -> String {
  util.de_caracteres(escapar_codigos(util.caracteres(texto)))
}

fn escapar_codigos(codigos: List(Int)) -> List(Int) {
  case codigos {
    [] -> []
    [c, ..resto] ->
      case c {
        34 -> [92, 34, ..escapar_codigos(resto)]
        92 -> [92, 92, ..escapar_codigos(resto)]
        10 -> [92, 110, ..escapar_codigos(resto)]
        _ -> [c, ..escapar_codigos(resto)]
      }
  }
}
