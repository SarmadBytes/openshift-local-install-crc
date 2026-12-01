# Step-by-step guide — OpenShift Local (CRC) on Windows 11

> as_of: 2026-12-01 · Tested: CRC 2.65.0 · OpenShift 5.0.0 · Windows 11 Pro · Hyper-V · PowerShell 7.7 · Host: 24-core / 32-thread CPU, 64 GB RAM
> Official docs: https://crc.dev/docs/installing/ · https://crc.dev/docs/using/ · Download + pull secret: https://console.redhat.com/openshift/create/local

## 0. What you get

A single-node OpenShift cluster in a Hyper-V VM. The node is control plane + worker. Good for learning, EX280-style practice, operator tests and app development. Not for production, no upgrade path (new CRC release = new cluster), cluster monitoring off by default.

## 1. Check the host

| Need | Minimum (official) | Used here |
|---|---|---|
| OS | Fully updated Windows 11 **Pro/Enterprise** (not Home) | Windows 11 Pro |
| CPU | 4 physical cores | 24 cores / 32 threads → VM gets 24 vCPU |
| Free RAM | 10.5 GB | 64 GB host → VM gets 32 GiB |
| Disk | 35 GB free on `C:` (no network drive) | ~50 GB used (`~\.crc` cache 28 GB + VM disk) |
| Virtualization | Hyper-V on, no nested virtualization | Hyper-V on |
| Network | No VPN during start, stable line | — |

```powershell
Get-CimInstance Win32_Processor | Select Name, NumberOfCores, NumberOfLogicalProcessors
Get-CimInstance Win32_OperatingSystem | Select Caption, @{n='RAM_GB';e={[math]::Round($_.TotalVisibleMemorySize/1MB,1)}}
(Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All).State   # admin shell; must be Enabled
```

## 2. Download

1. Open https://console.redhat.com/openshift/create/local (free Red Hat account).
2. Download **OpenShift Local for Windows** (zip with the `.msi`).
3. Click **Download pull secret** → save as `pull-secret.txt` (keep it private; never commit it).

## 3. Install the CRC binary

1. Extract the zip, run the `.msi`, accept the defaults (install on `C:`).
2. **Reboot** — the installer adds you to the `crc-users` group and the change needs a new login.
3. Check:

```powershell
crc version
```

## 4. Configure before the first start (optional but recommended)

```powershell
crc config set consent-telemetry no          # or yes
crc config set cpus 24                        # default 4
crc config set memory 32768                   # MiB; default ~10.75 GiB
crc config set disk-size 100                  # GiB; default ~31 GiB (grow-only)
crc config set enable-cluster-monitoring true # optional: Prometheus/metrics, needs ≥14 GiB RAM
crc config set pull-secret-file C:\path\pull-secret.txt   # skips the paste prompt
crc config view
```

Sizing rule of thumb: the fresh cluster already **requests ~9.3 GiB RAM and ~2.3 CPU**. At the default size that is 95 % of memory before you install anything — give it more if the host allows.

## 5. Set up the host

```powershell
crc setup
```

- Downloads the bundle (`crc_hyperv_5.0.0_amd64.crcbundle`, 4.99 GiB) and extracts the VM disk (21.23 GiB).
- Creates the daemon task, admin helper service, vsock config.
- Took **16 min 46 s** here (download at ~5.3 MiB/s). Ends with `Your system is correctly setup for using CRC`.

## 6. Start the cluster

```powershell
crc start            # paste the pull secret when asked (or use pull-secret-file from step 4)
```

What happens (from the real run): VM created → SSH key + kubeadmin password generated → kubelet starts → kube-apiserver up (~2 min) → pull secret added → operators settle (3 stability checks) → `crc-admin` / `crc-developer` contexts added to kubeconfig. First start took **~22 min**; a restart after resize took **~5 min**.

End of output:

```text
Started the OpenShift cluster.
The server is accessible via web console at:
  https://console-openshift-console.apps-crc.testing
Log in as administrator:  Username: kubeadmin  Password: <generated>
Log in as user:           Username: developer  Password: developer
```

## 7. Use `oc` from PowerShell

`crc oc-env` prints **cmd.exe** syntax by default — in PowerShell ask for PowerShell syntax:

```powershell
crc oc-env --shell powershell | Invoke-Expression
oc config use-context crc-admin       # kubeadmin
oc whoami                             # kubeadmin
```

Permanent (in `$PROFILE`, no crc call at shell start):

```powershell
$crcOc = "$env:USERPROFILE\.crc\bin\oc"
if ((Test-Path "$crcOc\oc.exe") -and ($env:PATH -notlike "*$crcOc*")) { $env:PATH = "$crcOc;$env:PATH" }
```

Credentials again any time: `crc console --credentials` · Web console: `crc console` · Token login page: `https://oauth-openshift.apps-crc.testing/oauth/token/request`

## 8. Verify health

```powershell
crc status
oc get nodes -o wide
oc get co                                  # all Available=True, Progressing=False, Degraded=False
oc get clusterversion
oc get mcp
oc get pods -A --field-selector=status.phase!=Running,status.phase!=Succeeded
oc get catalogsource -n openshift-marketplace -o custom-columns=NAME:.metadata.name,STATE:.status.connectionState.lastObservedState
```

Expected right after start: OperatorHub catalogs show `TRANSIENT_FAILURE` for a few minutes while 0.8–1.5 GB index images pull, then `READY`.

Full read-only snapshot (55 outputs + index):

```powershell
pwsh -File .\scripts\extract_cluster_info.ps1
```

## 9. Resize later

```powershell
crc stop
crc config set cpus 24
crc config set memory 32768
crc start
oc get node crc -o jsonpath='{.status.capacity.cpu} / {.status.capacity.memory}{"\n"}'
```

Result here: 24 CPU / ~31.3 GiB capacity · memory requests 95 % → 29 % · CPU requests 60 % → 9 %.

## 10. Daily life cycle

| Action | Command |
|---|---|
| Stop (keeps everything) | `crc stop` |
| Start | `crc start` |
| Status | `crc status` |
| Live debug log | `Get-Content $env:USERPROFILE\.crc\crc.log -Tail 50 -Wait` |
| SSH into the node | `ssh -i $env:USERPROFILE\.crc\machines\crc\id_ed25519 -p 2222 core@127.0.0.1` |
| ⚠️ Delete the cluster | `crc delete` |
| ⚠️ Undo host setup | `crc cleanup` |
| Upgrade CRC | install new CRC → `crc delete` → `crc setup` → `crc start` (no in-place upgrade) |

## 11. Troubleshooting

See [`../notes/ISSUES_AND_FIXES.md`](../notes/ISSUES_AND_FIXES.md): PowerShell `%PATH%`/`REM` errors · catalog pull back-off · wrong kubeconfig context · CVO `MultipleErrors` · no metrics · `Upgradeable=False`.

## Appendix — 2023 run on WSL2 (Linux/libvirt path)

Earlier the same course lab ran CRC **2.28.0** inside **WSL2 Fedora** with the libvirt driver (OpenShift 4.12.13, 16 vCPU VM). Steps: `sudo dnf install NetworkManager` → copy the Linux `crc` binary to `~/bin` → `export PATH=$PATH:$HOME/bin` → `crc config set ...` → `crc setup` (starts libvirtd, checks KVM) → `crc start`. Useful extra config keys from that run:

| Key | Purpose |
|---|---|
| `disable-update-check true` | No update nag |
| `host-network-access true` | VM can reach host services (user-mode networking) |
| `kubeadmin-password <pw>` | Fixed kubeadmin password instead of a generated one |
| `enable-shared-dirs true` | Share host home dir into the VM |
| `enable-emergency-login true` | Console login on the VM for break-glass debugging |
| `skip-check-*` | Skip preflight checks (only when a check is wrong for your host) |

The Windows/Hyper-V path above is the supported one; WSL2 needs nested virtualization, which CRC does not support.
