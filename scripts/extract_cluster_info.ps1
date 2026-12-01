<#
.SYNOPSIS
  Read-only snapshot of an OpenShift Local (CRC) cluster. Saves every command + output as text files.

.USAGE
  pwsh -File .\scripts\extract_cluster_info.ps1                 # writes cluster-info\<yyyy-MM-dd_HHmm>\
  pwsh -File .\scripts\extract_cluster_info.ps1 -OutDir .\x     # custom folder

.PREREQUISITES
  - CRC running (`crc status` = Running), logged in as kubeadmin (`oc config use-context crc-admin`).
  - oc on PATH (script adds ~\.crc\bin\oc if missing).

.SAFETY
  Read-only: only get / describe / version / status / api-resources. No secrets content is read
  (secret NAMES only are not collected either). Pull secret and kubeadmin password are never written.
#>
param(
    [string]$OutDir = (Join-Path (Split-Path $PSScriptRoot -Parent) ("cluster-info\" + (Get-Date -Format 'yyyy-MM-dd_HHmm')))
)

$crcOc = "$env:USERPROFILE\.crc\bin\oc"
if ((Test-Path "$crcOc\oc.exe") -and ($env:PATH -notlike "*$crcOc*")) { $env:PATH = "$crcOc;$env:PATH" }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$index = New-Object System.Collections.Generic.List[string]
function Save-Cmd {
    param([string]$File, [string]$Cmd)
    $path = Join-Path $OutDir $File
    $out  = try { Invoke-Expression "$Cmd 2>&1" | Out-String -Width 400 } catch { $_.Exception.Message }
    Set-Content -Path $path -Value ("# " + $Cmd + "`n# " + (Get-Date -Format s) + "`n`n" + $out) -Encoding utf8
    $lines = ($out -split "`n").Count
    $index.Add("| ``$File`` | ``$Cmd`` | $lines |")
    Write-Host "saved $File"
}

# --- CRC host side
Save-Cmd '00_crc_version.txt'        'crc version'
Save-Cmd '01_crc_status.txt'         'crc status'
Save-Cmd '02_crc_config.txt'         'crc config view'
Save-Cmd '03_oc_version.txt'         'oc version'
Save-Cmd '04_whoami.txt'             'oc whoami; oc whoami --show-server; oc whoami --show-console; oc config get-contexts'

# --- Cluster identity + version
Save-Cmd '10_clusterversion.yaml'    'oc get clusterversion version -o yaml'
Save-Cmd '11_infrastructure.yaml'    'oc get infrastructure cluster -o yaml'
Save-Cmd '12_featuregate.yaml'       'oc get featuregate cluster -o yaml'
Save-Cmd '13_capabilities.txt'       'oc get clusterversion version -o jsonpath="{.status.capabilities}"'
Save-Cmd '14_cvo_overrides.txt'      "oc get clusterversion version -o jsonpath='{range .spec.overrides[*]}{.kind}/{.namespace}/{.name}={.unmanaged}{`"\n`"}{end}'"

# --- Node
Save-Cmd '20_nodes.txt'              'oc get nodes -o wide --show-labels'
Save-Cmd '21_node_describe.txt'      'oc describe node crc'
Save-Cmd '22_mcp.txt'                'oc get mcp'
Save-Cmd '23_machineconfigs.txt'     'oc get machineconfig'
Save-Cmd '24_kubeletconfig.txt'      'oc get kubeletconfig,containerruntimeconfig -A'

# --- Operators
Save-Cmd '30_clusteroperators.txt'   'oc get co'
Save-Cmd '31_clusteroperators.yaml'  'oc get co -o yaml'
Save-Cmd '32_catalogsources.txt'     'oc get catalogsource -n openshift-marketplace -o wide'
Save-Cmd '33_packagemanifests.txt'   'oc get packagemanifests -n openshift-marketplace'
Save-Cmd '34_csv_all.txt'            'oc get csv -A'
Save-Cmd '35_subscriptions.txt'      'oc get subscriptions -A'
Save-Cmd '36_operatorhub.yaml'       'oc get operatorhub cluster -o yaml'

# --- Workloads
Save-Cmd '40_namespaces.txt'         'oc get ns'
Save-Cmd '41_projects.txt'           'oc get projects'
Save-Cmd '42_pods_all.txt'           'oc get pods -A -o wide'
Save-Cmd '43_deployments.txt'        'oc get deploy -A'
Save-Cmd '44_daemonsets.txt'         'oc get ds -A'
Save-Cmd '45_statefulsets.txt'       'oc get sts -A'
Save-Cmd '46_pods_not_running.txt'   'oc get pods -A --field-selector=status.phase!=Running,status.phase!=Succeeded'
Save-Cmd '47_events_warnings.txt'    'oc get events -A --field-selector type=Warning --sort-by=.lastTimestamp'
Save-Cmd '48_resource_requests.txt'  'oc describe node crc | Select-String -Pattern "Allocated resources" -Context 0,12'

# --- Networking
Save-Cmd '50_network_config.yaml'    'oc get network.config cluster -o yaml'
Save-Cmd '51_network_operator.yaml'  'oc get network.operator cluster -o yaml'
Save-Cmd '52_dns.yaml'               'oc get dns.config cluster -o yaml; oc get dns.operator default -o yaml'
Save-Cmd '53_ingresscontroller.yaml' 'oc get ingresscontroller -n openshift-ingress-operator default -o yaml'
Save-Cmd '54_routes.txt'             'oc get routes -A'
Save-Cmd '55_services.txt'           'oc get svc -A'
Save-Cmd '56_proxy.yaml'             'oc get proxy cluster -o yaml'

# --- Storage
Save-Cmd '60_storageclass.txt'       'oc get sc -o wide'
Save-Cmd '61_pv_pvc.txt'             'oc get pv; oc get pvc -A'
Save-Cmd '62_csidrivers.txt'         'oc get csidriver'

# --- Auth + config
Save-Cmd '70_oauth.yaml'             'oc get oauth cluster -o yaml'
Save-Cmd '71_users_groups.txt'       'oc get users; oc get groups; oc get identities'
Save-Cmd '72_clusterrolebindings_admin.txt' 'oc get clusterrolebindings -o wide | Select-String -Pattern "cluster-admin"'
Save-Cmd '73_image_config.yaml'      'oc get image.config cluster -o yaml'
Save-Cmd '74_apiserver.yaml'         'oc get apiserver cluster -o yaml'
Save-Cmd '75_console.yaml'           'oc get console.config cluster -o yaml'
Save-Cmd '76_imagestreams_openshift.txt' 'oc get is -n openshift'

# --- API surface
Save-Cmd '80_api_versions.txt'       'oc api-versions'
Save-Cmd '81_api_resources.txt'      'oc api-resources -o wide'
Save-Cmd '82_crds.txt'               'oc get crd'
Save-Cmd '83_etcd_pods.txt'          'oc get pods -n openshift-etcd -o wide'

# --- Index
$readme = @("# Cluster snapshot $(Split-Path $OutDir -Leaf)", "", "Made by ``scripts/extract_cluster_info.ps1`` (read-only).", "",
            "| File | Command | Lines |", "|---|---|---|") + $index
Set-Content -Path (Join-Path $OutDir 'INDEX.md') -Value $readme -Encoding utf8
Write-Host "done -> $OutDir"
