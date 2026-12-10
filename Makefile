# Makefile for local development

ifdef in_jenkins
unexport interactive
else
export interactive := -it
endif


TAPIPY_DIR ?= $(abspath ../tapipy)
PY_SITE := /usr/local/lib/python3.12/site-packages

build:
	rm -rf dist
	uv build

install: build
	uv pip uninstall tapisservice
	uv pip install dist/*.whl

# Token via env: UV_PUBLISH_TOKEN=pypi-... make publish
publish-test: build
	uv publish --publish-url https://test.pypi.org/legacy/ --check-url https://test.pypi.org/simple/

publish: build
	uv publish

build-flask: 
	rm -rf dist
	docker build -t tapis/flaskbase -f Dockerfile-flask .

# flaskbase with local ../tapipy + this repo instead of the PyPI releases -> tapis/flaskbase:latest
build-flask-local:
	docker build --build-arg TAPISSERVICE_VERSION= -t tapis/flaskbase:base -f Dockerfile-flask .
	docker build --build-context tapipy=$(TAPIPY_DIR) -t tapis/flaskbase:latest -f Dockerfile-flask-local .

build-test:
	rm -rf dist
	docker build -t tapis/tapisservice-tests -f Dockerfile-tests .

run-tests:
	docker run $$interactive --rm  tapis/tapisservice-tests

# Same image, but the tapipy package is the live source in $(TAPIPY_DIR) (read-only bind mount).
# Pure-python, so no rebuild needed between tapipy edits. Deps still come from the image.
run-tests-local:
	docker run $$interactive --rm -v $(TAPIPY_DIR)/tapipy:$(PY_SITE)/tapipy:ro tapis/tapisservice-tests

test-local: build-test run-tests-local

test: build-flask build-test run-tests

docker-only: build-flask test-only
