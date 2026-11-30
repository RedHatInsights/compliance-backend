BASE_IMAGE ?= $(shell sed -n 's/^ARG BASE_IMAGE="\(.*\)"/\1/p' Dockerfile)

.PHONY: ubi.repo rpms.in.yaml generate-rpm-lockfile update-cargo-lockfile

# Extract the UBI repo configuration from the base image
ubi.repo:
	podman run --rm $(BASE_IMAGE) bash -c 'cat /etc/yum.repos.d/ubi.repo' > ubi.repo
	sed -i 's/ubi-10-codeready-builder/codeready-builder-for-ubi-10-$$basearch/' ubi.repo
	sed -i 's/\[ubi-10/[ubi-10-for-$$basearch/' ubi.repo

# Parse Dockerfile ARG declarations and generate rpms.in.yaml
rpms.in.yaml: Dockerfile .hermetic_builds/parse_dockerfile.rb
	ruby .hermetic_builds/parse_dockerfile.rb

# Resolve and lock all RPM dependencies, including packages already present in
# the base image. Minimal images can contain package metadata without the full
# package contents required at runtime (for example, tzdata zoneinfo files).
generate-rpm-lockfile: ubi.repo rpms.in.yaml
	rpm-lockfile-prototype --bare rpms.in.yaml --outfile rpms.lock.yaml

# Copy Cargo.toml and Cargo.lock from the prometheus-client-mmap gem into
# .hermetic_builds/cargo/ so Hermeto can pre-fetch the required Rust crates.
# Run this after upgrading prometheus-client-mmap in Gemfile.lock.
update-cargo-lockfile:
	GEM=$$(bundle show prometheus-client-mmap)/ext/fast_mmaped_file_rs && \
	cp "$$GEM/Cargo.toml" .hermetic_builds/cargo/ && \
	cp "$$GEM/Cargo.lock" .hermetic_builds/cargo/
