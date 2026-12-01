# OpenShift Local install using CRC — OpenShift 5.0 on Windows 11

A tested, step-by-step install of **Red Hat OpenShift Local (CRC) 2.65.0** with **OpenShift 5.0.0** on Windows 11 + Hyper-V, with the real install log, every command used, the issues hit and their fixes, and a read-only script that snapshots the whole cluster.

> as_of: 2026-12-01 · Status: ✅ installed, resized to 24 vCPU / 32 GiB, all cluster operators healthy

## Why

A full OpenShift cluster on a laptop for daily learning and testing — EX280-style admin tasks, operators, GitOps, app deployment — without starting a server. Work that needs a real multi-disk single-node cluster, GPUs, OpenShift Virtualization or more resources moves to a bare-metal-style single-node OpenShift install.

## Quick start

```powershell
# after installing the CRC .msi from console.redhat.com/openshift/create/local and rebooting
crc config set cpus 24
crc config set memory 32768
crc setup
crc start                                        # paste your pull secret
crc oc-env --shell powershell | Invoke-Expression
oc config use-context crc-admin
oc get co
```

Full walkthrough: **[install/GUIDE.md](install/GUIDE.md)**

## Environment

| Item | Value |
|---|---|
| Host | Windows 11 Pro, Hyper-V, PowerShell 7.7 · 24-core / 32-thread CPU · 64 GB RAM |
| CRC | 2.65.0 · bundle `crc_hyperv_5.0.0_amd64` (4.99 GiB download → 21.23 GiB VHDX) |
| OpenShift | 5.0.0 · Kubernetes v1.36.5 · `oc` 5.0.0 · Kustomize v5.8.1 |
| Node | `crc` · control-plane,master,worker · RHCOS 10.2 (kernel 6.12, el10_2) · CRI-O 1.36.6 |
| VM size | 24 vCPU · 32 GiB RAM · ~32 GB disk · 250 pods max |
| Topology | `platform: None` · control plane + infra `SingleReplica` |
| Network | OVN-Kubernetes · cluster network 10.217.0.0/22 |
| Storage | `crc-csi-hostpath-provisioner` (default, WaitForFirstConsumer) |
| Endpoints | API `https://api.crc.testing:6443` · console `https://console-openshift-console.apps-crc.testing` |
| Baseline size | 24 cluster operators · 66 namespaces · 69 pods · 129 CRDs · 240 API resources · 413 OperatorHub packages |
| Unmanaged by CRC | monitoring, cloud-credential, cluster-autoscaler, cloud-controller-manager |

## Health

| Check | Default size (4 vCPU / ~10.9 GB) | After resize (24 vCPU / 32 GiB) |
|---|---|---|
| Cluster operators | ✅ 24/24 healthy | ✅ 24/24 healthy |
| ClusterVersion | ✅ Available · Upgradeable=False (by design) | ✅ same |
| CPU requests | 2306m (60 %) | 2286m (9 %) |
| Memory requests | 9496 Mi (**95 %**) | 9336 Mi (29 %) |
| OperatorHub catalogs | ⏳ pulling | ✅ 3/3 READY |

## Timings (real run)

| Step | Time |
|---|---|
| `crc setup` (incl. 4.99 GiB download at ~5.3 MiB/s) | 16 min 46 s |
| First `crc start` | ~22 min |
| `crc start` after resize | ~5 min |

## Repository layout

| Path | What |
|---|---|
| [install/GUIDE.md](install/GUIDE.md) | Step-by-step guide: host check → download → install → configure → setup → start → `oc` → verify → resize → life cycle |
| [install/COMMANDS.md](install/COMMANDS.md) | Command reference |
| [install/INSTALL_LOG_2026-12-01.md](install/INSTALL_LOG_2026-12-01.md) | Full `crc setup` / `crc start` output + timeline |
| [notes/ISSUES_AND_FIXES.md](notes/ISSUES_AND_FIXES.md) | 6 issues with root cause and fix |
| [scripts/extract_cluster_info.ps1](scripts/extract_cluster_info.ps1) | Read-only cluster snapshot (55 outputs + index) |
| [cluster-info/2026-12-01_baseline/](cluster-info/2026-12-01_baseline/INDEX.md) | Baseline snapshot of the fresh cluster |
| [logs/](logs/) | CRC debug log of the start (certificates, keys and signed URLs removed) |

## Issues hit (short)

1. PowerShell profile showed `%PATH%` / `REM` errors → `crc oc-env` defaults to cmd syntax; use `--shell powershell` or add `~\.crc\bin\oc` to PATH.
2. OperatorHub catalogs in back-off → first pull ran before the pull secret landed, later pulls hit TLS timeouts on a slow route; they recovered by themselves.
3. `oc` refused connection → kubeconfig context was another cluster; `oc config use-context crc-admin`.
4. ClusterVersion `MultipleErrors` right after start → warm-up; cleared in minutes.
5. `oc adm top` fails → monitoring disabled by default in CRC.
6. `Upgradeable=False` → CRC CVO overrides; upgrade = new CRC release.

## Security

No pull secret, kubeadmin password, certificate, private key or signed URL is stored in this repository. `raw/` (unredacted logs) is git-ignored.

## References

- CRC docs — https://crc.dev/docs/
- Download + pull secret — https://console.redhat.com/openshift/create/local

## License

MIT
