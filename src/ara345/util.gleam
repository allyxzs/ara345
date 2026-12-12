// util.gleam — utilidades do ARA 345 (sem gleam_stdlib).
//
// Formatação decimal própria (determinística), gerador congruencial
// linear com semente fixa, leitura de números e FFI mínimo com o OTP.

@external(erlang, "ara345_ffi", "imprime")
pub fn imprime(texto: String) -> Nil

@external(erlang, "ara345_ffi", "argumentos")
pub fn argumentos() -> List(String)

@external(erlang, "ara345_ffi", "sai")
pub fn sai(codigo: Int) -> Nil

@external(erlang, "ara345_ffi", "caracteres")
pub fn caracteres(texto: String) -> List(Int)

@external(erlang, "ara345_ffi", "de_caracteres")
pub fn de_caracteres(codigos: List(Int)) -> String

@external(erlang, "ara345_ffi", "para_float")
pub fn para_float(n: Int) -> Float

@external(erlang, "ara345_ffi", "para_int")
pub fn para_int(x: Float) -> Int

@external(erlang, "ara345_ffi", "seno")
pub fn seno(x: Float) -> Float

@external(erlang, "ara345_ffi", "cosseno")
pub fn cosseno(x: Float) -> Float

@external(erlang, "ara345_ffi", "raiz")
pub fn raiz(x: Float) -> Float

@external(erlang, "ara345_ffi", "logaritmo")
pub fn logaritmo(x: Float) -> Float

@external(erlang, "ara345_ffi", "exponencial")
pub fn exponencial(x: Float) -> Float

@external(erlang, "ara345_ffi", "pi")
pub fn pi() -> Float

@external(erlang, "ara345_ffi", "escreve_arquivo")
pub fn escreve_arquivo(caminho: String, conteudo: String) -> Bool

pub fn imprime_linha(texto: String) -> Nil {
  imprime(texto <> "\n")
}

// ------------------------------------------------------------------
// Números -> texto (determinístico, vírgula decimal como na família)
// ------------------------------------------------------------------

fn digito(d: Int) -> String {
  case d {
    0 -> "0"
    1 -> "1"
    2 -> "2"
    3 -> "3"
    4 -> "4"
    5 -> "5"
    6 -> "6"
    7 -> "7"
    8 -> "8"
    _ -> "9"
  }
}

pub fn int_texto(n: Int) -> String {
  case n < 0 {
    True -> "-" <> int_texto(0 - n)
    False ->
      case n < 10 {
        True -> digito(n)
        False -> int_texto(n / 10) <> digito(n % 10)
      }
  }
}

fn potencia10(k: Int) -> Int {
  case k {
    0 -> 1
    _ -> 10 * potencia10(k - 1)
  }
}

fn preencher(texto: String, largura: Int) -> String {
  case comprimento(texto) >= largura {
    True -> texto
    False -> preencher("0" <> texto, largura)
  }
}

pub fn comprimento(texto: String) -> Int {
  contar(caracteres(texto))
}

fn contar(lista: List(a)) -> Int {
  case lista {
    [] -> 0
    [_, ..resto] -> 1 + contar(resto)
  }
}

/// Formata com `casas` decimais, arredondando meio para cima.
/// Ex.: formatar(0.6180339, 6) = "0,618034".
pub fn formatar(x: Float, casas: Int) -> String {
  let sinal = case x <. 0.0 {
    True -> "-"
    False -> ""
  }
  let absoluto = case x <. 0.0 {
    True -> 0.0 -. x
    False -> x
  }
  let escala = potencia10(casas)
  let escalado = para_int(absoluto *. para_float(escala) +. 0.5)
  let inteiro = escalado / escala
  let fracao = escalado % escala
  case casas {
    0 -> sinal <> int_texto(inteiro)
    _ ->
      sinal
      <> int_texto(inteiro)
      <> ","
      <> preencher(int_texto(fracao), casas)
  }
}

/// Como formatar/2, mas com ponto decimal (JSON e SVG).
pub fn formatar_ponto(x: Float, casas: Int) -> String {
  trocar(formatar(x, casas), 44, 46)
}

fn trocar(texto: String, de: Int, para: Int) -> String {
  de_caracteres(trocar_lista(caracteres(texto), de, para))
}

fn trocar_lista(lista: List(Int), de: Int, para: Int) -> List(Int) {
  case lista {
    [] -> []
    [c, ..resto] ->
      case c == de {
        True -> [para, ..trocar_lista(resto, de, para)]
        False -> [c, ..trocar_lista(resto, de, para)]
      }
  }
}

pub fn perto(a: Float, b: Float, tolerancia: Float) -> Bool {
  let diferenca = a -. b
  let absoluto = case diferenca <. 0.0 {
    True -> 0.0 -. diferenca
    False -> diferenca
  }
  absoluto <=. tolerancia
}

// ------------------------------------------------------------------
// Texto -> números (aceita ponto ou vírgula decimal)
// ------------------------------------------------------------------

pub fn ler_int(texto: String) -> Result(Int, Nil) {
  ler_int_codigos(caracteres(texto))
}

fn ler_int_codigos(codigos: List(Int)) -> Result(Int, Nil) {
  case codigos {
    [45, ..resto] ->
      case ler_natural(resto, 0, False) {
        Ok(n) -> Ok(0 - n)
        Error(_) -> Error(Nil)
      }
    _ -> ler_natural(codigos, 0, False)
  }
}

fn ler_natural(
  codigos: List(Int),
  acumulado: Int,
  algum: Bool,
) -> Result(Int, Nil) {
  case codigos {
    [] ->
      case algum {
        True -> Ok(acumulado)
        False -> Error(Nil)
      }
    [c, ..resto] ->
      case c >= 48 && c <= 57 {
        True -> ler_natural(resto, acumulado * 10 + { c - 48 }, True)
        False -> Error(Nil)
      }
  }
}

pub fn ler_float(texto: String) -> Result(Float, Nil) {
  ler_float_codigos(caracteres(texto))
}

fn ler_float_codigos(codigos: List(Int)) -> Result(Float, Nil) {
  case codigos {
    [45, ..resto] ->
      case ler_float_positivo(resto) {
        Ok(x) -> Ok(0.0 -. x)
        Error(_) -> Error(Nil)
      }
    _ -> ler_float_positivo(codigos)
  }
}

fn ler_float_positivo(codigos: List(Int)) -> Result(Float, Nil) {
  let #(inteiros, resto) = separar_digitos(codigos, [])
  case resto {
    [] -> digitos_para_float(inteiros)
    [c, ..fracao] ->
      case c == 46 || c == 44 {
        True ->
          case separar_digitos(fracao, []) {
            #(fracionarios, []) ->
              case
                digitos_para_float(inteiros),
                digitos_para_float(fracionarios)
              {
                Ok(i), Ok(f) ->
                  Ok(
                    i
                    +. f
                    /. para_float(potencia10(contar(fracionarios))),
                  )
                _, _ -> Error(Nil)
              }
            _ -> Error(Nil)
          }
        False -> Error(Nil)
      }
  }
}

fn separar_digitos(
  codigos: List(Int),
  acumulado: List(Int),
) -> #(List(Int), List(Int)) {
  case codigos {
    [c, ..resto] ->
      case c >= 48 && c <= 57 {
        True -> separar_digitos(resto, [c, ..acumulado])
        False -> #(inverter(acumulado), codigos)
      }
    [] -> #(inverter(acumulado), [])
  }
}

fn digitos_para_float(digitos: List(Int)) -> Result(Float, Nil) {
  case digitos {
    [] -> Error(Nil)
    _ -> Ok(dobrar_digitos(digitos, 0.0))
  }
}

fn dobrar_digitos(digitos: List(Int), acumulado: Float) -> Float {
  case digitos {
    [] -> acumulado
    [c, ..resto] ->
      dobrar_digitos(resto, acumulado *. 10.0 +. para_float(c - 48))
  }
}

pub fn inverter(lista: List(a)) -> List(a) {
  inverter_aux(lista, [])
}

fn inverter_aux(lista: List(a), acumulado: List(a)) -> List(a) {
  case lista {
    [] -> acumulado
    [cabeca, ..resto] -> inverter_aux(resto, [cabeca, ..acumulado])
  }
}

/// Divide por um caractere separador (código), descartando vazios.
pub fn dividir(texto: String, separador: Int) -> List(String) {
  dividir_codigos(caracteres(texto), separador, [], [])
}

fn dividir_codigos(
  codigos: List(Int),
  separador: Int,
  atual: List(Int),
  partes: List(String),
) -> List(String) {
  case codigos {
    [] ->
      case atual {
        [] -> inverter(partes)
        _ -> inverter([de_caracteres(inverter(atual)), ..partes])
      }
    [c, ..resto] ->
      case c == separador {
        True ->
          case atual {
            [] -> dividir_codigos(resto, separador, [], partes)
            _ ->
              dividir_codigos(
                resto,
                separador,
                [],
                [de_caracteres(inverter(atual)), ..partes],
              )
          }
        False -> dividir_codigos(resto, separador, [c, ..atual], partes)
      }
  }
}

pub fn juntar(partes: List(String), separador: String) -> String {
  case partes {
    [] -> ""
    [unica] -> unica
    [primeira, ..resto] -> primeira <> separador <> juntar(resto, separador)
  }
}

// ------------------------------------------------------------------
// Aleatoriedade determinística: LCG clássico (glibc), semente fixa.
// ------------------------------------------------------------------

pub type Gerador {
  Gerador(estado: Int)
}

pub fn gerador(semente: Int) -> Gerador {
  Gerador(semente % 2_147_483_648)
}

/// Devolve #(uniforme em [0,1), novo gerador).
pub fn uniforme(g: Gerador) -> #(Float, Gerador) {
  let proximo = { 1_103_515_245 * g.estado + 12_345 } % 2_147_483_648
  #(para_float(proximo) /. 2_147_483_648.0, Gerador(proximo))
}

/// Lista de `n` bits (0/1) determinísticos a partir da semente.
pub fn bits(semente: Int, n: Int) -> List(Int) {
  bits_aux(gerador(semente), n, [])
}

fn bits_aux(g: Gerador, n: Int, acumulado: List(Int)) -> List(Int) {
  case n <= 0 {
    True -> inverter(acumulado)
    False -> {
      let #(u, g2) = uniforme(g)
      let bit = case u <. 0.5 {
        True -> 1
        False -> 0
      }
      bits_aux(g2, n - 1, [bit, ..acumulado])
    }
  }
}
