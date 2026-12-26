#!/usr/bin/env bash
# Delete the cluster and everything inside it.
set -euo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

kind delete cluster --name "${CLUSTER_NAME}"
