#!/usr/bin/env bash
# Shared settings and helpers. The other scripts load this file.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=versions.env
source "${ROOT_DIR}/versions.env"

CLUSTER_NAME=incident-lab
KUBE_CONTEXT="kind-${CLUSTER_NAME}"

log() { printf '==> %s\n' "$*"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# Always name the context, so a script can never touch another cluster.
kc() { kubectl --context "${KUBE_CONTEXT}" "$@"; }
