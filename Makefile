# The shared targets of this umbrella (Ouroboric standards/one-way-in.md). Only the ones listed here exist so far.
.DEFAULT_GOAL := help
.PHONY: help sync test

# odin's tests that need the realms and libraries beside it skip in odin's own CI, so they run here, with every module
# at its pin, in the image odin's CI uses.
GO_IMAGE := ghcr.io/ouroboric-dev/mirror/golang:1.26.12-bookworm@sha256:3b99e9aac875be108f84977411858dff8155b1ee26f154a4c025139f7b3353ff
DOCKER ?= docker
# Rootless Podman: make test DOCKER=podman RUN_FLAGS=--userns=keep-id
RUN_FLAGS ?=
# B-559: the legacy voluspa graphs do not declare `resources` yet. Take this skip away with that item.
TEST_SKIP := ^TestTheSoftwareGraphFromPartsResolvesToTheLegacyGraph$$

help: ## List the targets
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | sed -E 's/:.*## /\t/' | sort

sync: ## Bring every submodule, and theirs, to the latest main of its origin (OU-WI-11)
	@scripts/sync-submodules.sh

test: ## Run odin's tests inside the umbrella, with every module and realm at its pin
	$(DOCKER) run --rm $(RUN_FLAGS) --user $(shell id -u):$(shell id -g) -v "$(CURDIR)":/src -w /src \
		--tmpfs /home/ci:exec,mode=1777 -e HOME=/home/ci -e GOTOOLCHAIN=local -e GOFLAGS=-mod=readonly $(GO_IMAGE) \
		go test -skip '$(TEST_SKIP)' ./engine/odin/...
