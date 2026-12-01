# Cluster snapshot 2026-12-01_baseline

Made by `scripts/extract_cluster_info.ps1` (read-only).

| File | Command | Lines |
|---|---|---|
| `00_crc_version.txt` | `crc version` | 4 |
| `01_crc_status.txt` | `crc status` | 7 |
| `02_crc_config.txt` | `crc config view` | 2 |
| `03_oc_version.txt` | `oc version` | 5 |
| `04_whoami.txt` | `oc whoami; oc whoami --show-server; oc whoami --show-console; oc config get-contexts` | 10 |
| `10_clusterversion.yaml` | `oc get clusterversion version -o yaml` | 150 |
| `11_infrastructure.yaml` | `oc get infrastructure cluster -o yaml` | 25 |
| `12_featuregate.yaml` | `oc get featuregate cluster -o yaml` | 144 |
| `13_capabilities.txt` | `oc get clusterversion version -o jsonpath="{.status.capabilities}"` | 2 |
| `14_cvo_overrides.txt` | `oc get clusterversion version -o jsonpath="{range .spec.overrides[*]}{.kind}/{.namespace}/{.name} unmanaged={.unmanaged}{\"\n\"}{end}"` | 2 |
| `20_nodes.txt` | `oc get nodes -o wide --show-labels` | 3 |
| `21_node_describe.txt` | `oc describe node crc` | 179 |
| `22_mcp.txt` | `oc get mcp` | 4 |
| `23_machineconfigs.txt` | `oc get machineconfig` | 26 |
| `24_kubeletconfig.txt` | `oc get kubeletconfig,containerruntimeconfig -A` | 2 |
| `30_clusteroperators.txt` | `oc get co` | 26 |
| `31_clusteroperators.yaml` | `oc get co -o yaml` | 2259 |
| `32_catalogsources.txt` | `oc get catalogsource -n openshift-marketplace -o wide` | 5 |
| `33_packagemanifests.txt` | `oc get packagemanifests -n openshift-marketplace` | 414 |
| `34_csv_all.txt` | `oc get csv -A` | 3 |
| `35_subscriptions.txt` | `oc get subscriptions -A` | 2 |
| `36_operatorhub.yaml` | `oc get operatorhub cluster -o yaml` | 33 |
| `40_namespaces.txt` | `oc get ns` | 67 |
| `41_projects.txt` | `oc get projects` | 67 |
| `42_pods_all.txt` | `oc get pods -A -o wide` | 70 |
| `43_deployments.txt` | `oc get deploy -A` | 45 |
| `44_daemonsets.txt` | `oc get ds -A` | 16 |
| `45_statefulsets.txt` | `oc get sts -A` | 2 |
| `46_pods_not_running.txt` | `oc get pods -A --field-selector=status.phase!=Running,status.phase!=Succeeded` | 4 |
| `47_events_warnings.txt` | `oc get events -A --field-selector type=Warning --sort-by=.lastTimestamp` | 1517 |
| `48_resource_requests.txt` | `oc describe node crc | Select-String -Pattern "Allocated resources" -Context 0,12` | 16 |
| `50_network_config.yaml` | `oc get network.config cluster -o yaml` | 37 |
| `51_network_operator.yaml` | `oc get network.operator cluster -o yaml` | 73 |
| `52_dns.yaml` | `oc get dns.config cluster -o yaml; oc get dns.operator default -o yaml` | 64 |
| `53_ingresscontroller.yaml` | `oc get ingresscontroller -n openshift-ingress-operator default -o yaml` | 117 |
| `54_routes.txt` | `oc get routes -A` | 7 |
| `55_services.txt` | `oc get svc -A` | 65 |
| `56_proxy.yaml` | `oc get proxy cluster -o yaml` | 13 |
| `60_storageclass.txt` | `oc get sc -o wide` | 3 |
| `61_pv_pvc.txt` | `oc get pv; oc get pvc -A` | 5 |
| `62_csidrivers.txt` | `oc get csidriver` | 3 |
| `70_oauth.yaml` | `oc get oauth cluster -o yaml` | 30 |
| `71_users_groups.txt` | `oc get users; oc get groups; oc get identities` | 7 |
| `72_clusterrolebindings_admin.txt` | `oc get clusterrolebindings -o wide | Select-String -Pattern "cluster-admin"` | 30 |
| `73_image_config.yaml` | `oc get image.config cluster -o yaml` | 26 |
| `74_apiserver.yaml` | `oc get apiserver cluster -o yaml` | 22 |
| `75_console.yaml` | `oc get console.config cluster -o yaml` | 21 |
| `76_imagestreams_openshift.txt` | `oc get is -n openshift` | 62 |
| `80_api_versions.txt` | `oc api-versions` | 71 |
| `81_api_resources.txt` | `oc api-resources -o wide` | 241 |
| `82_crds.txt` | `oc get crd` | 130 |
| `83_etcd_pods.txt` | `oc get pods -n openshift-etcd -o wide` | 3 |
