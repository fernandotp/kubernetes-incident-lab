# kubernetes-incident-lab

Realistic Kubernetes incidents to practise troubleshooting, based on public postmortems.

**Status:** the base cluster is ready. The incidents are not published yet.

## What you get

A [kind](https://kind.sigs.k8s.io/) cluster with one control plane and three workers, using
[Cilium](https://cilium.io/) as the pod network. All versions are pinned in [`versions.env`](versions.env).

## How to use it

Open the repository in GitHub Codespaces with a 4-core machine, then run:

```bash
./scripts/cluster-up.sh      # create the cluster
./scripts/cluster-check.sh   # prove that it is healthy
./scripts/cluster-down.sh    # delete it
```

Delete the codespace when you finish. A stopped codespace still uses storage.

## What is not like production

| Here | In production |
|---|---|
| Nodes are containers on one machine | Nodes are separate machines |
| Zones are only labels | Zones fail independently |
| One control plane, so no high availability | At least three etcd members in three zones |
| Cilium with a VXLAN tunnel | On Amazon EKS, the Amazon VPC CNI is the default |

## How it is tested

Every pull request creates the cluster in GitHub Actions and runs `cluster-check.sh` against it.

## Use of AI

An AI agent (Claude) writes part of this repository through pull requests. A person chooses the
scenarios, reviews every change and merges it.
