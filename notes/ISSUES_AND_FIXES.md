# Issues and fixes — OpenShift Local (CRC) 5.0.0

> as_of: 2026-12-01

| # | Symptom | Root cause | Fix | Status |
|---|---|---|---|---|
| 1 | Every new PowerShell shows `%PATH%: The term '%PATH%' is not recognized` + 2× `REM ...` | Profile ran `crc oc-env \| Invoke-Expression`; `crc oc-env` prints **cmd.exe** syntax by default on Windows | Add oc to PATH directly in `$PROFILE` (no crc call at startup): see below. Or use `crc oc-env --shell powershell \| Invoke-Expression` | ✅ fixed |
| 2 | OperatorHub catalogs `TRANSIENT_FAILURE`; pods `PodInitializing` / `Init:ImagePullBackOff` | (a) first pull of `community-operator-index:v5.0` ran **before** the pull secret was written to the VM → `unauthorized`; (b) later pulls of 0.8–1.5 GB index images failed with `TLS handshake timeout` to `cdn01.quay.io` (slow international route from the local ISP) | Wait — pods retry with back-off. If stuck >15 min: delete the stale catalog pod (catalog recreates it) | ✅ all 3 READY after the next restart |
| 3 | `oc` → `connection refused 127.0.0.1:20513` | Kubeconfig current context = `docker-desktop`, not CRC | `oc config use-context crc-admin` | ✅ |
| 4 | ClusterVersion message `Error while reconciling 5.0.0: MultipleErrors` right after start | CVO reconciling while operators warm up; CRC also sets CVO overrides (unmanaged monitoring, cloud-credential, autoscaler, CCM) | None — cleared to `Failing=False` within minutes | ✅ |
| 5 | `oc adm top node` → `Metrics API not available` | CRC disables cluster monitoring by default (saves RAM) | `crc config set enable-cluster-monitoring true` + more memory (≥14 GiB) if metrics needed | by design |
| 6 | ClusterVersion `Upgradeable=False` | CVO overrides block minor/major upgrades | None — CRC is upgraded by a new CRC release, not `oc adm upgrade` | by design |

## Fix #1 — PowerShell profile block

```powershell
# CRC (OpenShift Local) oc on PATH
$crcOc = "$env:USERPROFILE\.crc\bin\oc"
if ((Test-Path "$crcOc\oc.exe") -and ($env:PATH -notlike "*$crcOc*")) { $env:PATH = "$crcOc;$env:PATH" }
```

Also guarded `Set-PSReadLineOption -PredictionSource History` so it runs only in a real terminal (it errors in redirected / non-interactive shells).

## Fix #2 — if a catalog stays stuck (asks first; non-destructive, pod is recreated)

```powershell
oc get pods -n openshift-marketplace
oc delete pod -n openshift-marketplace <stuck-catalog-pod>
oc get catalogsource -n openshift-marketplace -o custom-columns=NAME:.metadata.name,STATE:.status.connectionState.lastObservedState
```
