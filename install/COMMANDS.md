# Commands — OpenShift Local (CRC) on Windows (PowerShell)

> as_of: 2026-12-01 · Tested on CRC 2.65.0 / OpenShift 5.0.0 / Hyper-V. Step-by-step version: [GUIDE.md](GUIDE.md).

## 1. Install + first start

| Step | Command | Note |
|---|---|---|
| Download | https://console.redhat.com/openshift/create/local → CRC installer (.msi) + pull secret | Reboot after MSI (adds `crc-users` group) |
| Setup host | `crc setup` | Admin shell; downloads ~5 GiB bundle |
| (opt.) size before first start | `crc config set cpus 8` · `crc config set memory 20480` · `crc config set disk-size 100` | Defaults: 4 vCPU / ~10.9 GB RAM / ~32 GB disk |
| Start | `crc start` (or `crc start -p <pull-secret.txt>`) | Paste pull secret when asked |
| Credentials | `crc console --credentials` | kubeadmin + developer |
| Web console | `crc console` | https://console-openshift-console.apps-crc.testing |

## 2. oc in PowerShell

```powershell
crc oc-env --shell powershell | Invoke-Expression     # one shell
oc config use-context crc-admin                         # kubeadmin
oc config use-context crc-developer                     # developer
oc login -u developer -p developer https://api.crc.testing:6443
```

## 3. Daily life cycle

| Action | Command |
|---|---|
| Status | `crc status` |
| Stop (keeps cluster) | `crc stop` |
| Start again | `crc start` |
| Debug log | `Get-Content $env:USERPROFILE\.crc\crc.log -Tail 50 -Wait` |
| Verbose start | `crc start --log-level debug` |
| Config | `crc config view` |
| SSH into VM | `ssh -i $env:USERPROFILE\.crc\machines\crc\id_ed25519 -p 2222 core@127.0.0.1` |
| Delete VM (⚠️ wipes cluster) | `crc delete` |
| Remove host setup (⚠️) | `crc cleanup` |

## 4. Health checks (read-only)

```powershell
oc whoami; oc whoami --show-server
oc get nodes -o wide
oc get co
oc get clusterversion
oc get clusterversion version -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}: {.message}{"\n"}{end}'
oc get mcp
oc get csr | Select-String Pending
oc get pods -A --field-selector=status.phase!=Running,status.phase!=Succeeded
oc get catalogsource -n openshift-marketplace -o custom-columns=NAME:.metadata.name,STATE:.status.connectionState.lastObservedState
oc get events -A --field-selector type=Warning --sort-by=.lastTimestamp
```

## 5. Full snapshot

```powershell
pwsh -File .\scripts\extract_cluster_info.ps1        # → cluster-info\<date_time>\ (55 files + INDEX.md)
```

## 6. Optional features

| Feature | Command |
|---|---|
| Cluster monitoring (metrics, `oc adm top`) | `crc config set enable-cluster-monitoring true` then `crc stop; crc start` (needs ≥14 GiB RAM) |
| Telemetry off | `crc config set consent-telemetry no` |
| No update nag | `crc config set disable-update-check true` |
| VM → host services | `crc config set host-network-access true` |
| Fixed kubeadmin password | `crc config set kubeadmin-password <pw>` |
| Pull secret from file | `crc config set pull-secret-file C:\path\pull-secret.txt` |
| Shared host dirs | `crc config set enable-shared-dirs true` |
| Break-glass console login | `crc config set enable-emergency-login true` |
| Skip a wrong preflight check | `crc config set skip-check-<name> true` (e.g. `skip-check-ram`) |
