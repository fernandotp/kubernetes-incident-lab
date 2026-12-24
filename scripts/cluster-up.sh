#!/usr/bin/env bash
# Create the cluster and install its network.
set -euo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

for tool in docker kind kubectl helm; do
  command -v "${tool}" >/dev/null || fail "${tool} not found, run scripts/install-tools.sh"
done

if grep -qx "${CLUSTER_NAME}" < <(kind get clusters 2>/dev/null); then
  fail "cluster ${CLUSTER_NAME} already exists, run scripts/cluster-down.sh first"
fi

# All nodes share the inotify limits of the machine. kind recommends these values.
raise_limit() {
  local key="$1" minimum="$2"
  if (( $(sysctl -n "${key}") < minimum )); then
    log "raising ${key} to ${minimum}"
    sudo sysctl -q -w "${key}=${minimum}"
  fi
}
raise_limit fs.inotify.max_user_watches 524288
raise_limit fs.inotify.max_user_instances 512

log "creating the cluster (Kubernetes ${KUBERNETES_VERSION})"
kind create cluster --config "${ROOT_DIR}/kind/cluster.yaml" --image "${KIND_NODE_IMAGE}"

# The nodes stay NotReady until a CNI is running.
log "installing Cilium ${CILIUM_VERSION}"
helm install cilium "oci://quay.io/cilium/charts/cilium@${CILIUM_CHART_DIGEST}" \
  --kube-context "${KUBE_CONTEXT}" \
  --namespace kube-system \
  --values "${ROOT_DIR}/platform/cilium/values.yaml" \
  --wait --timeout 10m

kc wait --for=condition=Ready nodes --all --timeout=5m
log "cluster ready, run scripts/cluster-check.sh to test it"
