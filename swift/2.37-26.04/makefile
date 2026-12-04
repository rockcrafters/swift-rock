.SUFFIXES:

.DEFAULT_GOAL := help

.PHONY: help
help:  ## Show this help
	@awk 'BEGIN {FS = ":.*?## "} /^##@/ {printf "\n\033[1m%s\033[0m\n", substr($$0, 5)} /^[a-zA-Z_.\/-]+:.*?## / {printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

DOCKER ?= docker

# macos reports arm64, linux reports aarch64
UNAME_M := $(shell uname -m)
ifeq ($(UNAME_M),x86_64)
  NATIVE_ARCH := amd64
else ifneq ($(filter $(UNAME_M),aarch64 arm64),)
  NATIVE_ARCH := arm64
else
  $(error unsupported host arch: $(UNAME_M))
endif

PLATFORMS ?= $(NATIVE_ARCH)
SPREAD_FILTER ?= craft-adhoc:ubuntu-26.04-$(NATIVE_ARCH)

ROCK := swift_2.37-26.04_$(NATIVE_ARCH).rock
SRCS := rockcraft.yaml $(shell find slices rootfs patches -type f)

.PHONY: build
build: $(ROCK)  ## Pack the rock for the native arch

# rockcraft is linux-only. a mac can still `make test` against a prebuilt rock.
$(ROCK): $(SRCS) makefile
	@[ "$$(uname -s)" = Linux ] || { \
		echo "packing needs linux: rockcraft is linux-only" >&2 ; exit 1 ; }
	rockcraft pack

.PHONY: build-test-image
build-test-image:  ## Build the spread sshd test image (narrow via PLATFORMS=..)
	@$(foreach arch,$(PLATFORMS), \
		$(DOCKER) build \
			--tag sshd-ubuntu-26.04-$(arch) \
			--file hack/Dockerfile.sshd-ubuntu-26.04 \
			--platform linux/$(arch) . ; )

.PHONY: test
test: $(ROCK) build-test-image  ## Run the spread tests (narrow via SPREAD_FILTER=..)
	spread $(SPREAD_FILTER)

.PHONY: clean-test-image
clean-test-image:  ## Remove the spread sshd test images
	@$(foreach arch,$(PLATFORMS), \
		$(DOCKER) rmi -f sshd-ubuntu-26.04-$(arch) || true ; )

.PHONY: clean
clean:  ## Remove the packed rocks
	rm -f swift_2.37-26.04_*.rock
