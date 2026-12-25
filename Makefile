.PHONY: check format spec lint build

check: format lint spec build

format:
	crystal tool format --check

lint: bin/ameba
	bin/ameba

bin/ameba:
	make -C lib/ameba bin/ameba
	mkdir -p bin && cp lib/ameba/bin/ameba bin/ameba

spec:
	crystal spec

build:
	shards build --release --no-debug
