# Install OpenShift Local (CRC) on Windows 11 — OpenShift 5.0 Step-by-Step Guide

![OpenShift](https://img.shields.io/badge/OpenShift-5.0.0-EE0000?logo=redhatopenshift&logoColor=white)
![CRC](https://img.shields.io/badge/OpenShift%20Local%20(CRC)-2.65.0-blue)
![Kubernetes](https://img.shields.io/badge/Kubernetes-v1.36.5-326CE5?logo=kubernetes&logoColor=white)
![Windows](https://img.shields.io/badge/Windows%2011-Hyper--V-0078D6?logo=windows&logoColor=white)
![CI](https://github.com/SarmadBytes/openshift-local-crc-windows-install-guide/actions/workflows/ci.yml/badge.svg)

A complete, tested walkthrough for running a full **Red Hat OpenShift 5.0** cluster on a **Windows 11 laptop** with **OpenShift Local (CRC)** and Hyper-V — from the download page to a healthy cluster, with every command, the real install output, the resource tuning, and every problem I hit along the way with its fix.

Everything on this page was run on a real machine on **1 December 2026**. Nothing is copied from a template.

---

## Table of contents

1. [What you get](#1-what-you-get)
2. [Tested environment](#2-tested-environment)
3. [How the install works](#3-how-the-install-works)
4. [Step 1 — Check your machine](#step-1--check-your-machine)
5. [Step 2 — Download CRC and the pull secret](#step-2--download-crc-and-the-pull-secret)
6. [Step 3 — Install the CRC binary](#step-3--install-the-crc-binary)
7. [Step 4 — Prepare the host with `crc setup`](#step-4--prepare-the-host-with-crc-setup)
8. [Step 5 — Start the cluster with `crc start`](#step-5--start-the-cluster-with-crc-start)
9. [Step 6 — Use `oc` from PowerShell](#step-6--use-oc-from-powershell)
10. [Step 7 — Verify the cluster is healthy](#step-7--verify-the-cluster-is-healthy)
11. [Step 8 — Change the cluster resources (CPU and RAM)](#step-8--change-the-cluster-resources-cpu-and-ram)
12. [Step 9 — Take a full cluster snapshot](#step-9--take-a-full-cluster-snapshot)
13. [Daily use](#daily-use)
14. [Optional settings](#optional-settings)
15. [Troubleshooting — problems I hit and how I fixed them](#troubleshooting--problems-i-hit-and-how-i-fixed-them)
16. [Command cheat sheet](#command-cheat-sheet)
17. [Appendix A — Full install output](#appendix-a--full-install-output)
18. [Appendix B — Running CRC inside WSL2 (older method)](#appendix-b--running-crc-inside-wsl2-older-method)
19. [Repository layout](#repository-layout)
20. [References](#references)

---

## 1. What you get

OpenShift Local (the project is called **CRC**) runs a **single-node OpenShift cluster inside a Hyper-V virtual machine**. The one node is control plane and worker at the same time.

| Good for | Not for |
|---|---|
| Learning OpenShift and practising admin tasks (EX280 style) | Production workloads |
| Testing operators from OperatorHub | Multi-node or HA testing |
| Building and deploying apps with `oc`, routes, builds, templates | In-place OpenShift upgrades (a new CRC release = a new cluster) |
| A real OpenShift web console on your laptop | GPU workloads, OpenShift Virtualization (no nested virtualization) |

Things CRC turns off by default to save memory: **cluster monitoring**, cloud-credential, cluster-autoscaler and cloud-controller-manager operators. The cluster uses the fixed domains `*.crc.testing` (API) and `*.apps-crc.testing` (apps).

## 2. Tested environment

| Item | Value |
|---|---|
| Host OS | Windows 11 Pro, Hyper-V on, PowerShell 7.7 |
| Host hardware | 24-core / 32-thread Intel CPU · 64 GB RAM · NVMe SSD |
| CRC | **2.65.0** · bundle `crc_hyperv_5.0.0_amd64` (4.99 GiB download → 21.23 GiB VM disk) |
| OpenShift | **5.0.0** · Kubernetes v1.36.5 · `oc` 5.0.0 · Kustomize v5.8.1 |
| Node OS | Red Hat Enterprise Linux CoreOS 10.2 (kernel 6.12) · CRI-O 1.36.6 |
| Network | OVN-Kubernetes · cluster network 10.217.0.0/22 |
| Storage | `crc-csi-hostpath-provisioner` (default StorageClass, `WaitForFirstConsumer`) |
| API | `https://api.crc.testing:6443` |
| Web console | `https://console-openshift-console.apps-crc.testing` |
| Fresh cluster size | 24 cluster operators · 66 namespaces · 69 pods · 129 CRDs · 240 API resources · 413 OperatorHub packages |

## 3. How the install works

```mermaid
flowchart LR
    A[Check host<br/>Win 11 Pro + Hyper-V] --> B[Download CRC .msi<br/>+ pull secret]
    B --> C[Install .msi<br/>+ reboot]
    C --> D[crc setup<br/>host prep + 5 GiB bundle]
    D --> E[crc start<br/>VM boots, operators settle]
    E --> F[oc login<br/>crc-admin context]
    F --> G[Verify health]
    G --> H[Resize CPU/RAM<br/>crc stop → config → start]
```

| Phase | Real time on this machine |
|---|---|
| `crc setup` (incl. 4.99 GiB download at ~5.3 MiB/s) | 16 min 46 s |
| First `crc start` | ~22 min |
| `crc start` after a resize | ~5 min |

---

## Step 1 — Check your machine

Official minimum for the OpenShift preset (crc.dev): **4 physical cores, 10.5 GB free RAM, 35 GB free disk**, a **fully updated Windows 11** (not Home edition), Hyper-V, and **no nested virtualization**. CRC must be installed on the local `C:` drive.

| Need | Official minimum | Recommended for real learning |
|---|---|---|
| CPU | 4 physical cores | 8+ vCPU for the VM |
| RAM | 10.5 GB free | 16–32 GiB for the VM |
| Disk | 35 GB free on `C:` | 60+ GB (cache ~28 GB + VM disk) |
| Windows | Windows 11 Pro / Enterprise / Education | — |
| Network | Stable line, **no VPN** during `crc start` | — |

Check from PowerShell:

```powershell
Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors
Get-CimInstance Win32_OperatingSystem | Select-Object Caption, @{n='RAM_GB';e={[math]::Round($_.TotalVisibleMemorySize/1MB,1)}}
# Run in an admin shell — must show "Enabled"
(Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All).State
```

> **Why size matters:** a fresh OpenShift 5.0 cluster already **requests ~9.3 GiB of RAM and ~2.3 CPU** before you deploy anything. With the default VM size that is **95 % of memory** — install one operator and pods start to stay `Pending`. See [Step 8](#step-8--change-the-cluster-resources-cpu-and-ram).

## Step 2 — Download CRC and the pull secret

1. Open **https://console.redhat.com/openshift/create/local** and sign in with a free Red Hat account.
2. Choose **Windows** and click **Download OpenShift Local** (a zip containing the `.msi` installer).
3. Click **Download pull secret** and save it as `pull-secret.txt`.

> 🔒 The pull secret is a personal credential. Never commit it to Git or paste it into a public page.

## Step 3 — Install the CRC binary

1. Extract the zip and run the `.msi`. Keep the default path on `C:`.
2. **Reboot.** The installer adds your user to the `crc-users` group, and Windows applies group changes only at the next sign-in.
3. Confirm the binary works:

```powershell
crc version
```

```text
CRC version: 2.65.0+
OpenShift version: 5.0.0
MicroShift version: 5.0.0
```

## Step 4 — Prepare the host with `crc setup`

> 💡 **Tip:** if you already know how big you want the VM, set CPU and RAM now (see [Step 8](#step-8--change-the-cluster-resources-cpu-and-ram)) so the first start is already the right size. You can also change it later.

```powershell
crc setup
```

What it does:

- asks once about anonymous telemetry (`y`/`N` — change later with `crc config set consent-telemetry no`)
- checks RAM, Windows edition, Hyper-V, the `crc-users` group and vsock
- downloads the bundle `crc_hyperv_5.0.0_amd64.crcbundle` (**4.99 GiB**) and extracts the VM disk `crc.vhdx` (**21.23 GiB**) and `oc.exe`
- installs and starts the CRC daemon task and admin helper service

It ends with:

```text
Your system is correctly setup for using CRC. Use 'crc start' to start the instance
```

On this machine it took **16 min 46 s**, most of it downloading. Full output: [Appendix A](#a1-crc-setup).

## Step 5 — Start the cluster with `crc start`

```powershell
crc start
# or, to skip the paste prompt:
crc config set pull-secret-file C:\path\to\pull-secret.txt
crc start
```

Paste the pull secret when asked. What happens, in order:

| # | Stage | Note |
|---|---|---|
| 1 | Pre-flight checks | Same checks as `crc setup` |
| 2 | VM created, SSH key + kubeadmin password generated | Password is new for every cluster |
| 3 | DNS checks, kubelet certificates checked, kubelet started | |
| 4 | Waits for kube-apiserver | ~2 min |
| 5 | Pull secret added, developer + kubeadmin passwords set, cluster ID updated | |
| 6 | Waits for all operators to become Available, then **3 stability checks** | Some operators show "degraded" for a minute — normal |
| 7 | `crc-admin` and `crc-developer` contexts written to your kubeconfig | |

Success looks like this:

```text
Started the OpenShift cluster.

The server is accessible via web console at:
  https://console-openshift-console.apps-crc.testing

Log in as administrator:
  Username: kubeadmin
  Password: <generated>

Log in as user:
  Username: developer
  Password: developer
```

Show the credentials again at any time:

```powershell
crc console --credentials   # prints both login commands
crc console                 # opens the web console in your browser
```

Full output: [Appendix A](#a2-crc-start).

## Step 6 — Use `oc` from PowerShell

CRC ships its own `oc` in `%USERPROFILE%\.crc\bin\oc`. The hint at the end of `crc start` (`@FOR /f ... DO @call %i`) is **cmd.exe** syntax and does not work in PowerShell. Ask for PowerShell syntax instead:

```powershell
crc oc-env --shell powershell | Invoke-Expression
oc config use-context crc-admin     # log in as kubeadmin (cluster-admin)
oc whoami                           # → kubeadmin
```

Switch users:

```powershell
oc config use-context crc-developer
# or log in by hand
oc login -u developer -p developer https://api.crc.testing:6443
```

**Make it permanent** — add this to your PowerShell profile (`notepad $PROFILE`). It puts `oc` on the PATH without calling `crc` at every shell start:

```powershell
# OpenShift Local (CRC): put the bundled oc on PATH
$crcOc = "$env:USERPROFILE\.crc\bin\oc"
if ((Test-Path "$crcOc\oc.exe") -and ($env:PATH -notlike "*$crcOc*")) { $env:PATH = "$crcOc;$env:PATH" }
```

Need a token for another tool? Open `https://oauth-openshift.apps-crc.testing/oauth/token/request`.

## Step 7 — Verify the cluster is healthy

```powershell
crc status
oc get nodes -o wide
oc get co                                  # every operator: Available=True, Progressing=False, Degraded=False
oc get clusterversion
oc get clusterversion version -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}: {.message}{"\n"}{end}'
oc get mcp
oc get csr | Select-String Pending         # should print nothing
oc get pods -A --field-selector=status.phase!=Running,status.phase!=Succeeded
oc get catalogsource -n openshift-marketplace -o custom-columns=NAME:.metadata.name,STATE:.status.connectionState.lastObservedState
oc get events -A --field-selector type=Warning --sort-by=.lastTimestamp
```

What a healthy cluster looked like here:

| Check | Expected result |
|---|---|
| `crc status` | `CRC VM: Running` · `OpenShift: Running (v5.0.0)` |
| Node | `crc` · `Ready` · roles `control-plane,master,worker` |
| Cluster operators | 24 / 24 Available, 0 Progressing, 0 Degraded |
| ClusterVersion | `Available=True`, `Failing=False`, `Upgradeable=False` *(by design — see troubleshooting)* |
| MachineConfigPool `master` | Updated, 0 degraded |
| Pending CSRs | none |
| OperatorHub catalogs | `certified-operators`, `community-operators`, `redhat-operators` → `READY` |

> The OperatorHub catalogs can show `TRANSIENT_FAILURE` for the first minutes after a start while their 0.8–1.5 GB index images download. Give them time before installing operators.

## Step 8 — Change the cluster resources (CPU and RAM)

The default VM is **4 vCPU and ~10.75 GiB RAM**. That is only enough to run OpenShift itself. CPU and memory changes apply at the next start, so stop, change, start:

```powershell
crc stop
crc config set cpus 24          # vCPUs for the VM (stay below your host's thread count)
crc config set memory 32768     # MiB → 32 GiB
crc config view                 # check the new values
crc start
```

Confirm the node sees the new size:

```powershell
oc get node crc -o jsonpath='{.status.capacity.cpu} CPU / {.status.capacity.memory} RAM{"\n"}'
oc describe node crc | Select-String -Pattern "^\s+(cpu|memory)\s+\d"
```

Result on this machine (host: 32 threads, 64 GB):

| | Default (4 vCPU / ~10.9 GB) | After resize (24 vCPU / 32 GiB) |
|---|---|---|
| CPU requests | 2306m (**60 %**) | 2286m (**9 %**) |
| Memory requests | 9496 Mi (**95 %**) | 9336 Mi (**29 %**) |
| `crc start` time | ~22 min (first start) | ~5 min |

**Disk:** the VM disk defaults to ~31 GiB. Grow it with `crc config set disk-size <GiB>` (grow only — it cannot shrink).

**How much to give it?** Leave at least 8 GB RAM and a few threads for Windows. A good rule: half of the host RAM and up to three quarters of the threads.

## Step 9 — Take a full cluster snapshot

[`scripts/extract_cluster_info.ps1`](scripts/extract_cluster_info.ps1) is a **read-only** script. It runs ~55 `oc` / `crc` commands and saves each output to its own file, plus an `INDEX.md`. It covers version, node, operators, OperatorHub, workloads, networking, storage, auth, API surface and etcd. It never reads secret contents.

```powershell
pwsh -File .\scripts\extract_cluster_info.ps1                          # → cluster-info\<yyyy-MM-dd_HHmm>\
pwsh -File .\scripts\extract_cluster_info.ps1 -OutDir .\cluster-info\my-run
```

The snapshot of the fresh cluster is in [`cluster-info/2026-12-01_baseline/`](cluster-info/2026-12-01_baseline/INDEX.md). Run it again after big changes and compare with `git diff --no-index`.

---

## Daily use

| Task | Command |
|---|---|
| Is it running? | `crc status` |
| Stop (keeps the cluster and your work) | `crc stop` |
| Start again | `crc start` |
| Open the web console | `crc console` |
| Show passwords | `crc console --credentials` |
| Follow the debug log | `Get-Content $env:USERPROFILE\.crc\crc.log -Tail 50 -Wait` |
| Start with verbose logging | `crc start --log-level debug` |
| Show config | `crc config view` |
| SSH into the node | `ssh -i $env:USERPROFILE\.crc\machines\crc\id_ed25519 -p 2222 core@127.0.0.1` |
| ⚠️ Delete the cluster (all data lost) | `crc delete` |
| ⚠️ Undo the host setup | `crc cleanup` |

**Upgrading:** CRC has no in-place OpenShift upgrade. Install the new CRC release, then `crc delete` → `crc setup` → `crc start`. Save anything you need from the old cluster first.

## Optional settings

All are `crc config set <key> <value>`; most apply at the next `crc start`.

| Key | What it does |
|---|---|
| `cpus` / `memory` / `disk-size` | VM size (vCPU / MiB / GiB) |
| `enable-cluster-monitoring true` | Turns on Prometheus + metrics (`oc adm top`, console graphs). Needs ≥14 GiB RAM |
| `pull-secret-file <path>` | Reads the pull secret from a file instead of a prompt |
| `consent-telemetry no` | Stops anonymous usage data |
| `disable-update-check true` | No "new version" message |
| `kubeadmin-password <pw>` | Fixed kubeadmin password instead of a generated one (keep it out of notes and screenshots) |
| `host-network-access true` | Lets the VM reach services running on the host |
| `enable-shared-dirs true` | Shares your home folder into the VM |
| `enable-emergency-login true` | Allows console login to the VM for break-glass debugging |
| `skip-check-<name> true` | Skips one pre-flight check (e.g. `skip-check-ram`) — only when the check is wrong for your host |

---

## Troubleshooting — problems I hit and how I fixed them

### 1. Every new PowerShell window prints `%PATH%` and `REM` errors

```text
%PATH%: The term '%PATH%' is not recognized as a name of a cmdlet, function, script file, or executable program.
REM: The term 'REM' is not recognized as a name of a cmdlet, function, script file, or executable program.
```

**Cause:** the PowerShell profile ran `crc oc-env | Invoke-Expression`. On Windows, `crc oc-env` prints **cmd.exe** syntax by default (`SET PATH=...;%PATH%` and `REM` lines), which PowerShell cannot run.

**Fix:** use `crc oc-env --shell powershell`, or better, the profile block from [Step 6](#step-6--use-oc-from-powershell), which does not call `crc` at all.

### 2. OperatorHub catalogs stuck in `TRANSIENT_FAILURE` / `ImagePullBackOff`

```text
Failed to pull image "registry.redhat.io/redhat/community-operator-index:v5.0": ... unauthorized: Please login to the Red Hat Registry
Failed to pull image "registry.redhat.io/redhat/certified-operator-index:v5.0": ... net/http: TLS handshake timeout
```

**Cause:** two things. (a) The first pull started **before** CRC had written the pull secret into the VM, so the registry said `unauthorized`. (b) Later pulls of the large index images (0.8–1.5 GB each) timed out on a slow international route to the image CDN.

**Fix:** wait — the pods retry with back-off and all three catalogs reached `READY` after the next restart. If one stays stuck for more than ~15 minutes, delete just that catalog pod; the CatalogSource recreates it at once:

```powershell
oc get pods -n openshift-marketplace
oc delete pod -n openshift-marketplace <stuck-catalog-pod>
```

### 3. `oc` says `connection refused`

```text
Unable to connect to the server: dial tcp 127.0.0.1:20513: connectex: No connection could be made because the target machine actively refused it.
```

**Cause:** the current kubeconfig context pointed to another cluster (Docker Desktop), not CRC.

**Fix:** `oc config get-contexts` → `oc config use-context crc-admin`.

### 4. ClusterVersion says `Error while reconciling 5.0.0: MultipleErrors`

**Cause:** the cluster-version operator was still reconciling while operators warmed up after the start.

**Fix:** none needed — it changed to `Failing=False` within minutes. Check with the `jsonpath` command in [Step 7](#step-7--verify-the-cluster-is-healthy).

### 5. `oc adm top node` → `Metrics API not available`

**Cause:** CRC disables cluster monitoring by default.

**Fix:** `crc config set enable-cluster-monitoring true`, give the VM ≥14 GiB RAM, then `crc stop` and `crc start`.

### 6. ClusterVersion shows `Upgradeable=False`

**Cause:** CRC marks several operators as unmanaged (CVO overrides), which blocks minor and major upgrades.

**Fix:** none — by design. Upgrade by installing a newer CRC release (see [Daily use](#daily-use)).

---

## Command cheat sheet

```powershell
# install + first start
crc version
crc setup
crc config set cpus 24
crc config set memory 32768
crc start

# oc in PowerShell
crc oc-env --shell powershell | Invoke-Expression
oc config use-context crc-admin
crc console --credentials

# health
crc status
oc get nodes -o wide
oc get co
oc get clusterversion
oc get pods -A --field-selector=status.phase!=Running,status.phase!=Succeeded
oc get catalogsource -n openshift-marketplace

# resize
crc stop
crc config set cpus 24
crc config set memory 32768
crc start

# snapshot
pwsh -File .\scripts\extract_cluster_info.ps1

# life cycle
crc stop
crc start
crc delete        # ⚠️ wipes the cluster
```

---

## Appendix A — Full install output

Passwords and the pull secret are replaced with `<REDACTED>`. The full CRC debug log of the start (certificates, keys and signed URLs removed) is in [`logs/crc_2026-12-01_redacted.log`](logs/crc_2026-12-01_redacted.log).

### A.1 `crc setup`

<details>
<summary>Show full output (16 min 46 s)</summary>

```text
❯ crc setup
CRC is constantly improving and we would like to know more about usage (more details at https://developers.redhat.com/article/tool-data-collection)
Your preference can be changed manually if desired using 'crc config set consent-telemetry <yes/no>'
Would you like to contribute anonymous usage statistics? [y/N]: y
Thanks for helping us! You can disable telemetry with the command 'crc config set consent-telemetry no'.
INFO Using bundle path C:\Users\<user>\.crc\cache\crc_hyperv_5.0.0_amd64.crcbundle
INFO Checking minimum RAM requirements
INFO Checking if running in a shell with administrator rights
INFO Checking Windows release
INFO Checking Windows edition
INFO Checking if Hyper-V is installed and operational
INFO Checking if Hyper-V service is enabled
INFO Checking if crc-users group exists
INFO Checking if current user is in crc-users and Hyper-V admins group
INFO Checking if vsock is correctly configured
INFO Checking if CRC bundle is extracted in '$HOME/.crc'
INFO Checking if C:\Users\<user>\.crc\cache\crc_hyperv_5.0.0_amd64.crcbundle exists
INFO Getting bundle for the CRC executable
INFO Downloading bundle: C:\Users\<user>\.crc\cache\crc_hyperv_5.0.0_amd64.crcbundle...
4.99 GiB / 4.99 GiB [-----------------------------------------------------] 100.00% 5.34 MiB/s
INFO Uncompressing C:\Users\<user>\.crc\cache\crc_hyperv_5.0.0_amd64.crcbundle
crc.vhdx:  21.23 GiB / 21.23 GiB [-------------------------------------------] 100.00%
oc.exe:  105.23 MiB / 105.23 MiB [-------------------------------------------] 100.00%
INFO Checking if the win32 background launcher is installed
INFO Checking if the daemon task is installed
INFO Installing the daemon task
INFO Checking if the daemon task is running
INFO Running the daemon task
INFO Checking admin helper service is running
INFO Checking SSH port availability
Your system is correctly setup for using CRC. Use 'crc start' to start the instance
```

</details>

### A.2 `crc start`

<details>
<summary>Show full output (~22 min, first start)</summary>

```text
❯ crc start
INFO Using bundle path C:\Users\<user>\.crc\cache\crc_hyperv_5.0.0_amd64.crcbundle
INFO Checking minimum RAM requirements
INFO Checking if running in a shell with administrator rights
INFO Checking Windows release
INFO Checking Windows edition
INFO Checking if Hyper-V is installed and operational
INFO Checking if Hyper-V service is enabled
INFO Checking if crc-users group exists
INFO Checking if current user is in crc-users and Hyper-V admins group
INFO Checking if vsock is correctly configured
INFO Checking if the win32 background launcher is installed
INFO Checking if the daemon task is installed
INFO Checking if the daemon task is running
INFO Checking admin helper service is running
INFO Checking SSH port availability
INFO Loading bundle: crc_hyperv_5.0.0_amd64...
CRC requires a pull secret to download content from Red Hat.
You can copy it from the Pull Secret section of https://console.redhat.com/openshift/create/local.
? Please enter the pull secret <REDACTED>
INFO Creating CRC VM for OpenShift 5.0.0...
INFO Generating new SSH key pair...
INFO Generating new password for the kubeadmin user
INFO Starting CRC VM for openshift 5.0.0...
INFO CRC instance is running with IP 127.0.0.1
INFO CRC VM is running
INFO Updating authorized keys...
INFO Configuring shared directories
INFO Check internal and public DNS query...
INFO Check DNS query from host...
INFO Verifying validity of the kubelet certificates...
INFO Starting kubelet service
INFO Waiting for kube-apiserver availability... [takes around 2min]
INFO Adding user's pull secret to the cluster...
INFO Updating SSH key to machine config resource...
INFO Overriding password for developer user
INFO Changing the password for the users
INFO Updating cluster ID...
INFO Updating root CA cert to admin-kubeconfig-client-ca configmap...
INFO Starting openshift instance... [waiting for the cluster to stabilize]
INFO Operator openshift-controller-manager is progressing
INFO 2 operators are progressing: authentication, openshift-controller-manager
INFO All operators are available. Ensuring stability...
INFO Operators are stable (2/3)...
INFO Operators are stable (3/3)...
INFO Waiting until the user's pull secret is written to the instance disk...
INFO Adding crc-admin and crc-developer contexts to kubeconfig...
Started the OpenShift cluster.

The server is accessible via web console at:
  https://console-openshift-console.apps-crc.testing

Log in as administrator:
  Username: kubeadmin
  Password: <REDACTED>

Log in as user:
  Username: developer
  Password: developer

Use the 'oc' command line interface:
  > @FOR /f "tokens=*" %i IN ('crc oc-env') DO @call %i
  > oc login -u developer https://api.crc.testing:6443
```

</details>

### A.3 Operator state during the start

From the debug log at the first operator check — all cleared within one minute:

| Operator | State | Reason |
|---|---|---|
| authentication | degraded + not available | OAuth server pod not ready yet, route endpoint unavailable |
| console | degraded + not available | route health check failed |
| image-registry | not available | no replicas yet |
| ingress | degraded | router starting |
| openshift-apiserver | degraded + not available | API server pod not ready yet |
| openshift-controller-manager | progressing | desired state not reached yet |

## Appendix B — Running CRC inside WSL2 (older method)

In 2023 I ran CRC **2.28.0** inside **WSL2 Fedora** with the libvirt driver (OpenShift 4.12.13, 16 vCPU VM). It works but needs nested virtualization, which CRC does **not** support — use the Windows / Hyper-V method above.

```bash
sudo dnf install -y NetworkManager
mkdir -p ~/bin && cp /mnt/c/Users/<user>/Downloads/crc-linux-<version>-amd64/crc ~/bin
export PATH=$PATH:$HOME/bin
echo 'export PATH=$PATH:$HOME/bin' >> ~/.bashrc
crc config set cpus 16
crc config set memory 32768
crc config set disk-size 100
crc setup        # starts libvirtd, checks KVM, creates the 'crc' libvirt network
crc start
```

---

## Repository layout

| Path | What |
|---|---|
| `README.md` | This guide — the single source of truth |
| [`scripts/extract_cluster_info.ps1`](scripts/extract_cluster_info.ps1) | Read-only cluster snapshot script |
| [`cluster-info/2026-12-01_baseline/`](cluster-info/2026-12-01_baseline/INDEX.md) | Snapshot of the fresh OpenShift 5.0 cluster (55 files) |
| [`logs/`](logs/) | CRC debug log of the start, with secrets removed |
| `.github/workflows/ci.yml` | Checks the script parses and that no secrets are committed |

**Security:** no pull secret, kubeadmin password, certificate, private key or signed URL is stored in this repository.

## References

- OpenShift Local (CRC) documentation — https://crc.dev/docs/
- Installing CRC (system requirements) — https://crc.dev/docs/installing/
- Using CRC (presets, setup, start) — https://crc.dev/docs/using/
- Download + pull secret — https://console.redhat.com/openshift/create/local
- CRC source code — https://github.com/crc-org/crc

## License

[MIT](LICENSE)

---

*Written by Sarmad Ahsan — Senior OpenShift Consultant · OpenShift & AI Infrastructure. If this guide helped you, a ⭐ on the repo helps others find it.*
