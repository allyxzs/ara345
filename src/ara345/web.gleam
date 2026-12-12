// web.gleam — servidor HTTP próprio via gen_tcp (FFI), só 127.0.0.1.

import ara345/birkhoff
import ara345/gauss
import ara345/json
import ara345/mapas
import ara345/rotacao
import ara345/svg
import ara345/util

pub type Socket

@external(erlang, "ara345_ffi", "escuta")
fn escuta(porta: Int) -> Result(Socket, String)

@external(erlang, "ara345_ffi", "aceita")
fn aceita(socket: Socket) -> Result(Socket, String)

@external(erlang, "ara345_ffi", "recebe")
fn recebe(cliente: Socket) -> Result(String, String)

@external(erlang, "ara345_ffi", "envia")
fn envia(cliente: Socket, dados: String) -> Bool

@external(erlang, "ara345_ffi", "fecha")
fn fecha(socket: Socket) -> Nil

pub fn servir(porta: Int) -> Nil {
  case escuta(porta) {
    Ok(socket) -> {
      util.imprime_linha(
        "ARA 345 ouvindo em http://127.0.0.1:"
        <> util.int_texto(porta)
        <> "/ (Ctrl+C para parar)",
      )
      atender(socket)
    }
    Error(motivo) -> {
      util.imprime_linha(
        "Erro: não consegui ouvir na porta "
        <> util.int_texto(porta)
        <> " (" <> motivo <> ").",
      )
      util.sai(1)
    }
  }
}

fn atender(socket: Socket) -> Nil {
  case aceita(socket) {
    Ok(cliente) -> {
      case recebe(cliente) {
        Ok(requisicao) -> {
          let _ = envia(cliente, responder(requisicao))
          Nil
        }
        Error(_) -> Nil
      }
      fecha(cliente)
      atender(socket)
    }
    Error(_) -> atender(socket)
  }
}

fn responder(requisicao: String) -> String {
  let linhas = util.dividir(requisicao, 10)
  case linhas {
    [primeira, ..] -> {
      let partes = util.dividir(primeira, 32)
      case partes {
        [metodo, caminho, ..] ->
          case metodo {
            "GET" -> rotear(caminho)
            _ -> erro(405, "Method Not Allowed", "método não permitido")
          }
        _ -> erro(400, "Bad Request", "requisição malformada")
      }
    }
    [] -> erro(400, "Bad Request", "requisição vazia")
  }
}

fn rotear(caminho: String) -> String {
  let #(rota, parametros) = separar_consulta(caminho)
  case rota {
    "/" -> html(pagina_inicial())
    "/api/rotacao" -> api_rotacao(parametros)
    "/api/logistico" -> api_logistico(parametros)
    "/api/gauss" -> api_gauss(parametros)
    "/api/birkhoff" -> api_birkhoff(parametros)
    "/api/grafico.svg" -> resposta(200, "OK", "image/svg+xml; charset=utf-8", svg.gerar_grafico_svg())
    _ -> erro(404, "Not Found", "rota não encontrada: " <> rota)
  }
}

fn separar_consulta(caminho: String) -> #(String, List(#(String, String))) {
  case util.dividir(caminho, 63) {
    [rota] -> #(rota, [])
    [rota, consulta, ..] -> #(rota, ler_parametros(consulta))
    [] -> #("", [])
  }
}

fn ler_parametros(consulta: String) -> List(#(String, String)) {
  mapear_parametros(util.dividir(consulta, 38))
}

fn mapear_parametros(partes: List(String)) -> List(#(String, String)) {
  case partes {
    [] -> []
    [parte, ..resto] ->
      case util.dividir(parte, 61) {
        [chave, valor, ..] -> [#(chave, valor), ..mapear_parametros(resto)]
        [chave] -> [#(chave, ""), ..mapear_parametros(resto)]
        [] -> mapear_parametros(resto)
      }
  }
}

fn parametro(
  parametros: List(#(String, String)),
  chave: String,
) -> Result(String, Nil) {
  case parametros {
    [] -> Error(Nil)
    [#(k, v), ..resto] ->
      case k == chave {
        True -> Ok(v)
        False -> parametro(resto, chave)
      }
  }
}

fn parametro_int(
  parametros: List(#(String, String)),
  chave: String,
  padrao: Int,
) -> Result(Int, String) {
  case parametro(parametros, chave) {
    Error(_) -> Ok(padrao)
    Ok(texto) ->
      case util.ler_int(texto) {
        Ok(n) ->
          case n > 0 && n <= 1_000_000 {
            True -> Ok(n)
            False -> Error("parâmetro " <> chave <> " fora do intervalo")
          }
        Error(_) -> Error("parâmetro " <> chave <> " inválido: " <> texto)
      }
  }
}

fn api_rotacao(parametros: List(#(String, String))) -> String {
  case parametro_int(parametros, "n", 10_000) {
    Error(mensagem) -> erro(400, "Bad Request", mensagem)
    Ok(n) -> {
      let alfa = rotacao.alfa_dourado()
      let resultado = rotacao.rotacao(alfa, n)
      json_resposta(
        json.Objeto([
          #("alfa", json.Numero(alfa)),
          #("n", json.Inteiro(n)),
          #("media_indicador", json.Numero(resultado.media_indicador)),
          #("media_cosseno", json.Numero(resultado.media_cosseno)),
          #("discrepancia", json.Numero(resultado.discrepancia)),
          #(
            "caixas",
            json.Lista(mapear_inteiros(resultado.caixas)),
          ),
        ]),
      )
    }
  }
}

fn api_logistico(parametros: List(#(String, String))) -> String {
  case parametro_int(parametros, "n", 100_000) {
    Error(mensagem) -> erro(400, "Bad Request", mensagem)
    Ok(n) -> {
      let resultado = mapas.logistico(n)
      json_resposta(
        json.Objeto([
          #("n", json.Inteiro(n)),
          #("media", json.Numero(resultado.media)),
          #("media_quadrado", json.Numero(resultado.media_quadrado)),
          #("entropia", json.Numero(util.logaritmo(2.0))),
        ]),
      )
    }
  }
}

fn api_gauss(parametros: List(#(String, String))) -> String {
  case parametro_int(parametros, "n", 200_000) {
    Error(mensagem) -> erro(400, "Bad Request", mensagem)
    Ok(n) -> {
      let resultado = gauss.simular(n)
      json_resposta(
        json.Objeto([
          #("n", json.Inteiro(n)),
          #("khinchin", json.Numero(resultado.khinchin)),
          #("frequencia_um", json.Numero(resultado.frequencia_um)),
          #("media_aritmetica", json.Numero(resultado.media_aritmetica)),
        ]),
      )
    }
  }
}

fn api_birkhoff(parametros: List(#(String, String))) -> String {
  case parametro(parametros, "exemplo") {
    Error(_) -> erro(400, "Bad Request", "parâmetro exemplo é obrigatório")
    Ok("clima") -> {
      let resultado = birkhoff.clima(200_000)
      json_resposta(
        json.Objeto([
          #("exemplo", json.Texto("clima")),
          #("n", json.Inteiro(resultado.n)),
          #(
            "frequencias",
            json.Lista(mapear_numeros(resultado.frequencias)),
          ),
          #(
            "estacionaria",
            json.Lista(mapear_numeros(resultado.estacionaria)),
          ),
        ]),
      )
    }
    Ok(outro) ->
      erro(400, "Bad Request", "exemplo desconhecido: " <> outro)
  }
}

fn mapear_inteiros(lista: List(Int)) -> List(json.Json) {
  case lista {
    [] -> []
    [cabeca, ..resto] -> [json.Inteiro(cabeca), ..mapear_inteiros(resto)]
  }
}

fn mapear_numeros(lista: List(Float)) -> List(json.Json) {
  case lista {
    [] -> []
    [cabeca, ..resto] -> [json.Numero(cabeca), ..mapear_numeros(resto)]
  }
}

fn pagina_inicial() -> String {
  util.juntar(
    [
      "<!DOCTYPE html>",
      "<html lang=\"pt-BR\">",
      "<head><meta charset=\"utf-8\"><title>ARA 345 — Teoria Ergódica</title></head>",
      "<body style=\"background:#0d1117;color:#e6edf3;font-family:monospace;text-align:center\">",
      "<h1>ARA 345 — Teoria Ergódica em Gleam</h1>",
      "<p><em>\"O tempo vira média.\"</em></p>",
      "<img src=\"/api/grafico.svg\" alt=\"Médias temporais convergindo para 1/2\" width=\"760\">",
      "<p>API: /api/rotacao?n=10000 · /api/logistico?n=100000 · /api/gauss?n=200000 · /api/birkhoff?exemplo=clima</p>",
      "</body></html>",
    ],
    "\n",
  )
  <> "\n"
}

fn html(corpo: String) -> String {
  resposta(200, "OK", "text/html; charset=utf-8", corpo)
}

fn json_resposta(valor: json.Json) -> String {
  resposta(
    200,
    "OK",
    "application/json; charset=utf-8",
    json.codificar(valor) <> "\n",
  )
}

fn erro(codigo: Int, motivo: String, mensagem: String) -> String {
  resposta(
    codigo,
    motivo,
    "application/json; charset=utf-8",
    json.codificar(json.Objeto([#("erro", json.Texto(mensagem))])) <> "\n",
  )
}

fn resposta(
  codigo: Int,
  motivo: String,
  tipo: String,
  corpo: String,
) -> String {
  "HTTP/1.1 "
  <> util.int_texto(codigo)
  <> " "
  <> motivo
  <> "\r\nContent-Type: "
  <> tipo
  <> "\r\nContent-Length: "
  <> util.int_texto(tamanho_bytes(corpo))
  <> "\r\nConnection: close\r\n\r\n"
  <> corpo
}

fn tamanho_bytes(texto: String) -> Int {
  somar_bytes(util.caracteres(texto))
}

fn somar_bytes(codigos: List(Int)) -> Int {
  case codigos {
    [] -> 0
    [c, ..resto] -> bytes_do_caractere(c) + somar_bytes(resto)
  }
}

fn bytes_do_caractere(c: Int) -> Int {
  case c < 128 {
    True -> 1
    False ->
      case c < 2048 {
        True -> 2
        False ->
          case c < 65_536 {
            True -> 3
            False -> 4
          }
      }
  }
}
