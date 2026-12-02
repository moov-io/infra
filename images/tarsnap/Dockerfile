FROM debian:trixie-slim
LABEL maintainer="Moov <oss@moov.io>"

# Docs: https://www.tarsnap.com/pkg-deb.html
#
# Pin the base image and apt packages to Debian Trixie (current stable) so
# Renovate can update them. The tarsnap package comes from a flat apt repo
# that the Debian datasource cannot read, so its version is an ARG.
# When this image moves to a new Debian suite, also update the registry
# URLs and the tarsnap package index URL in renovate.json.

RUN apt-get update -qq && apt-get install -y \
  ca-certificates=20250419+deb13u1 \
  lsb-release=12.1-1 \
  gnupg2=2.4.7-21+deb13u1 \
  wget=1.25.0-2
RUN wget https://pkg.tarsnap.com/tarsnap-deb-packaging-key.asc

# To verify this key, run:
# gpg --list-packets tarsnap-deb-packaging-key.asc | grep signature

# Import the GPG key directly to /etc/apt/trusted.gpg.d/
RUN gpg --no-default-keyring --keyring gnupg-ring:/etc/apt/trusted.gpg.d/tarsnap.gpg --import tarsnap-deb-packaging-key.asc
RUN chmod 644 /etc/apt/trusted.gpg.d/tarsnap.gpg

RUN echo "deb http://pkg.tarsnap.com/deb/$(lsb_release -s -c) ./" | tee -a /etc/apt/sources.list.d/tarsnap.list

# renovate: datasource=custom.tarsnap-deb depName=tarsnap versioning=deb
ARG TARSNAP_VERSION=1.0.41-1
RUN apt-get update -qq && apt-get install -y tarsnap=${TARSNAP_VERSION}

USER backup
RUN tarsnap --version
