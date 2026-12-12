GLEAM ?= gleam
ERL ?= erl
EBIN := build/dev/erlang/ara345/ebin

.PHONY: build test demo grafico clean

build:
	$(GLEAM) build

test: build
	$(ERL) -noshell -pa $(EBIN) -eval 'ara345@testes:main().'

demo: build
	./bin/ara345 demo

grafico: build
	$(ERL) -noshell -pa $(EBIN) -eval 'ara345@gerar_svg:main(), init:stop().'

clean:
	rm -rf build
