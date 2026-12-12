%% -*- coding: utf-8 -*-
%% ara345_ffi — ponte mínima com o OTP (FFI do Gleam).
%%
%% O ARA 345 tem ZERO dependências Hex: nem gleam_stdlib. Tudo o que
%% a linguagem não oferece (imprimir bytes UTF-8, argumentos, sair,
%% matemática elementar, arquivo e TCP) passa por este módulo, que só
%% usa kernel/stdlib do Erlang/OTP.
-module(ara345_ffi).
-export([imprime/1, argumentos/0, sai/1, caracteres/1, de_caracteres/1,
         para_float/1, para_int/1, seno/1, cosseno/1, raiz/1,
         logaritmo/1, exponencial/1, pi/0, escreve_arquivo/2,
         escuta/1, aceita/1, recebe/1, envia/2, fecha/1, le_arquivo/1, ordena_ints/1]).

%% Imprime um binário UTF-8 exatamente como está (sem re-codificar).
%% O encoding latin1 impede que o io, em locale UTF-8, interprete os
%% bytes do binário como pontos de código e os re-codifique.
imprime(Texto) ->
    io:setopts([{encoding, latin1}]),
    io:format("~s", [Texto]),
    nil.

%% Argumentos da linha de comando como binários UTF-8 crus.
argumentos() ->
    [list_to_binary(A) || A <- init:get_plain_arguments()].

sai(Codigo) ->
    halt(Codigo).

%% String (binário UTF-8) <-> lista de pontos de código.
caracteres(Texto) ->
    unicode:characters_to_list(Texto).

de_caracteres(Codigos) ->
    unicode:characters_to_binary(Codigos).

para_float(N) -> float(N).
para_int(X) -> trunc(X).

seno(X) -> math:sin(X).
cosseno(X) -> math:cos(X).
raiz(X) -> math:sqrt(X).
logaritmo(X) -> math:log(X).
exponencial(X) -> math:exp(X).
pi() -> math:pi().

escreve_arquivo(Caminho, Conteudo) ->
    case file:write_file(Caminho, Conteudo) of
        ok -> true;
        {error, _} -> false
    end.

%% TCP somente em 127.0.0.1. Retornos {ok, _} / {error, _} casam com
%% o Result do Gleam.
escuta(Porta) ->
    case gen_tcp:listen(Porta, [binary, {packet, raw}, {active, false},
                                {reuseaddr, true},
                                {ip, {127, 0, 0, 1}}]) of
        {ok, Socket} -> {ok, Socket};
        {error, Motivo} ->
            {error, list_to_binary(io_lib:format("~p", [Motivo]))}
    end.

aceita(Socket) ->
    case gen_tcp:accept(Socket) of
        {ok, Cliente} -> {ok, Cliente};
        {error, Motivo} ->
            {error, list_to_binary(io_lib:format("~p", [Motivo]))}
    end.

recebe(Cliente) ->
    case gen_tcp:recv(Cliente, 0, 5000) of
        {ok, Dados} -> {ok, Dados};
        {error, Motivo} ->
            {error, list_to_binary(io_lib:format("~p", [Motivo]))}
    end.

envia(Cliente, Dados) ->
    case gen_tcp:send(Cliente, Dados) of
        ok -> true;
        {error, _} -> false
    end.

fecha(Socket) ->
    gen_tcp:close(Socket),
    nil.

le_arquivo(Caminho) ->
    case file:read_file(Caminho) of
        {ok, Conteudo} -> {ok, Conteudo};
        {error, Motivo} ->
            {error, list_to_binary(io_lib:format("~p", [Motivo]))}
    end.

ordena_ints(Lista) -> lists:sort(Lista).
