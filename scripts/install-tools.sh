#!/usr/bin/env bash
# Install the pinned versions of kind, kubectl and Helm in /usr/local/bin.
set -euo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

[[ "$(uname -s)-$(uname -m)" == "Linux-x86_64" ]] || fail "only linux/amd64 is supported"

work_dir="$(mktemp -d)"
trap 'rm -rf "${work_dir}"' EXIT
cd "${work_dir}"

download() { curl --fail --silent --show-error --location --retry 3 --output "$1" "$2"; }

log "kind ${KIND_VERSION}"
download kind "https://github.com/kubernetes-sigs/kind/releases/download/v${KIND_VERSION}/kind-linux-amd64"
echo "${KIND_SHA256}  kind" | sha256sum --check --quiet

log "kubectl ${KUBECTL_VERSION}"
download kubectl.tar.gz "https://dl.k8s.io/v${KUBECTL_VERSION}/kubernetes-client-linux-amd64.tar.gz"
echo "${KUBECTL_SHA512}  kubectl.tar.gz" | sha512sum --check --quiet
tar -xzf kubectl.tar.gz --strip-components=3 kubernetes/client/bin/kubectl

log "helm ${HELM_VERSION}"
download helm.tar.gz "https://get.helm.sh/helm-v${HELM_VERSION}-linux-amd64.tar.gz"
echo "${HELM_SHA256}  helm.tar.gz" | sha256sum --check --quiet
tar -xzf helm.tar.gz --strip-components=1 linux-amd64/helm

sudo install -m 0755 kind kubectl helm /usr/local/bin/
log "tools installed"
