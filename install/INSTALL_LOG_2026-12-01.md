# Install log — OpenShift Local (CRC) 5.0.0 on Windows 11 / Hyper-V

> as_of: 2026-12-01 · Terminal output as run (pull secret and kubeadmin password redacted). Full debug log of the start: `logs/crc_2026-12-01_redacted.log`.

## Timeline

| Step | Time (PKT) | Took | Result |
|---|---|---|---|
| `crc setup` (incl. 4.99 GiB bundle download @ ~5.3 MiB/s + 21.23 GiB VHDX extract) | before 10:08 | 16m46s | ✅ "Your system is correctly setup" |
| `crc start` | 10:08 → ~10:30 | ~22 min (last prompt segment 4m19s) | ✅ "Started the OpenShift cluster" |
| kube-apiserver up | ~10:26 | ~2 min | ✅ |
| All operators Available | 10:29:50 | — | ✅ then 3/3 stability checks |
| OperatorHub catalogs Ready | — | still pulling at 10:42 | ⚠️ see `notes/ISSUES_AND_FIXES.md` #2 |

## 1. `crc setup`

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
(took 16m46s)
```

## 2. `crc start`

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
  Password: <REDACTED — run: crc console --credentials>

Log in as user:
  Username: developer
  Password: developer

Use the 'oc' command line interface:
  > @FOR /f "tokens=*" %i IN ('crc oc-env') DO @call %i      # cmd.exe syntax — in PowerShell see notes #1
  > oc login -u developer https://api.crc.testing:6443
```

## 3. Operator state during start (from debug log, 10:28:50)

| Operator | State | Reason |
|---|---|---|
| authentication | degraded + not available | OAuthServerDeployment_NoPod, route endpoint unavailable |
| console | degraded + not available | RouteHealth_FailedGet |
| image-registry | not available | NoReplicasAvailable |
| ingress | degraded | IngressDegraded |
| openshift-apiserver | degraded + not available | APIServerDeployment_NoPod |
| openshift-controller-manager | progressing | DesiredStateNotYetAchieved |

All cleared by 10:29:50 (normal warm-up after the VM boots from the pre-built bundle).
