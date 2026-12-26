#!/usr/bin/env bash
# Prove that the cluster is healthy. Every incident starts from this state.
set -euo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

manifest="${ROOT_DIR}/tests/network-check.yaml"
namespace=network-check

log "Kubernetes version"
versions="$(kc get nodes -o jsonpath='{range .items[*]}{.status.nodeInfo.kubeletVersion}{"\n"}{end}' | sort -u)"
[[ "${versions}" == "v${KUBERNETES_VERSION}" ]] || fail "expected v${KUBERNETES_VERSION}, found: ${versions}"

log "four nodes ready"
kc wait --for=condition=Ready nodes --all --timeout=2m >/dev/null
nodes="$(kc get nodes --no-headers | wc -l)"
(( nodes == 4 )) || fail "expected 4 nodes, found ${nodes}"

log "workers in three zones"
zones="$(kc get nodes -l topology.kubernetes.io/zone \
  -o jsonpath='{range .items[*]}{.metadata.labels.topology\.kubernetes\.io/zone}{"\n"}{end}' | sort -u | wc -l)"
(( zones == 3 )) || fail "expected 3 zones, found ${zones}"

log "Cilium is the only pod network"
if kc -n kube-system get daemonset kindnet >/dev/null 2>&1; then
  fail "kindnet is installed"
fi
kc -n kube-system rollout status daemonset/cilium --timeout=3m
kc -n kube-system exec daemonset/cilium -c cilium-agent -- cilium-dbg status --brief

log "kube-proxy and CoreDNS running"
kc -n kube-system rollout status daemonset/kube-proxy --timeout=2m
kc -n kube-system rollout status deployment/coredns --timeout=3m

log "starting one test pod on each worker"
trap 'kc delete --filename "${manifest}" --ignore-not-found --wait=false >/dev/null' EXIT
kc apply --filename "${manifest}"
kc -n "${namespace}" rollout status daemonset/network-check --timeout=3m

mapfile -t pods < <(kc -n "${namespace}" get pods -l app=network-check -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}')
mapfile -t addresses < <(kc -n "${namespace}" get pods -l app=network-check -o jsonpath='{range .items[*]}{.status.podIP}{"\n"}{end}')
(( ${#pods[@]} == 3 )) || fail "expected 3 test pods, found ${#pods[@]}"

connect() { kc -n "${namespace}" exec "$1" -- /agnhost connect "$2" --timeout=5s; }

log "every pod reaches every pod, on every worker"
for pod in "${pods[@]}"; do
  for address in "${addresses[@]}"; do
    connect "${pod}" "${address}:8080" || fail "${pod} cannot reach ${address}"
  done
done

log "every pod resolves a name and reaches a Service"
for pod in "${pods[@]}"; do
  connect "${pod}" "network-check.${namespace}.svc.cluster.local:80" || fail "${pod} cannot reach the Service"
done

log "the cluster is healthy"
