locals {
  cluster_name                             = "${local.environment_short[var.environment]}-aks-${var.project_name}-${local.location_short[var.resource_group.location]}-${var.sequence_number}"
  cluster_worker_nodes_resource_group_name = "${local.cluster_name}-aksnodes-rg"
  user_managed_identity_name               = "${local.cluster_name}-umi"
  location_short = {
    westeurope  = "we"
    northeurope = "ne"
  }
  environment_short = {
    production    = "prd"
    nonproduction = "nonprd"
    acceptance    = "acc"
    integration   = "int"
    development   = "dev"
  }
  azuread_groups = distinct([for rbac in var.azuread_rbac : rbac.group])
  # monitor_workspace_id is disabled - monitoring with AMA/Prometheus is currently commented out
  # monitor_workspace_id = var.resource_group.location == "westeurope" ? data.azurerm_monitor_workspace.azurerm_monitor_aks_we[0].id : var.resource_group.location == "northeurope" ? data.azurerm_monitor_workspace.azurerm_monitor_aks_ne[0].id : null

  # [REFERENCE DOCS](https://github.com/Azure/prometheus-collector/blob/main/GeneratedMonitoringArtifacts/Default/recommendedMetricAlerts.json#L115)
  # -- Cluster Scoped Alert Rules --
  # Kept with the disabled monitoring configuration.
  # tflint-ignore: terraform_unused_declarations
  alert_rules_cluster = [
    {
      name            = "KubeCPUQuotaOvercommit"
      expression      = <<EOF
sum(min without(resource) (kube_resourcequota{job="kube-state-metrics", type="hard", resource=~"(cpu|requests.cpu)"}))  /sum(kube_node_status_allocatable{resource="cpu", job="kube-state-metrics"})  > 1.5
EOF
      "for"           = "PT5M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Cluster ${local.cluster_name} has overcommitted CPU resource requests for Namespaces. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/cluster-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeMemoryQuotaOvercommit"
      expression      = <<EOF
sum(min without(resource) (kube_resourcequota{job="kube-state-metrics", type="hard", resource=~"(memory|requests.memory)"}))  /sum(kube_node_status_allocatable{resource="memory", job="kube-state-metrics"})  > 1.5
EOF
      "for"           = "PT5M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Cluster ${local.cluster_name} has overcommitted memory resource requests for Namespaces. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/cluster-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeClientErrors"
      expression      = <<EOF
sum(min without(resource) (kube_resourcequota{job="kube-state-metrics", type="hard", resource=~"(memory|requests.memory)"}))  /sum(kube_node_status_allocatable{resource="memory", job="kube-state-metrics"})  > 1.5
EOF
      "for"           = "PT5M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Kubernetes API server client '{{ $labels.job }}/{{ $labels.instance }}' is experiencing {{ $value | humanizePercentage }} errors. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/cluster-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubePersistentVolumeFillingUp"
      expression      = <<EOF
sum(min without(resource) (kube_resourcequota{job="kube-state-metrics", type="hard", resource=~"(memory|requests.memory)"}))  /sum(kube_node_status_allocatable{resource="memory", job="kube-state-metrics"})  > 1.5
EOF
      "for"           = "PT60M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Based on recent sampling, the PersistentVolume claimed by {{ $labels.persistentvolumeclaim }} in Namespace {{ $labels.namespace }} is expected to fill up within four days. Currently {{ $value | humanizePercentage }} is available. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/cluster-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT15M"
    },
    {
      name            = "KubePersistentVolumeInodesFillingU"
      expression      = <<EOF
sum(min without(resource) (kube_resourcequota{job="kube-state-metrics", type="hard", resource=~"(memory|requests.memory)"}))  /sum(kube_node_status_allocatable{resource="memory", job="kube-state-metrics"})  > 1.5
EOF
      "for"           = "PT15M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
The PersistentVolume claimed by {{ $labels.persistentvolumeclaim }} in Namespace {{ $labels.namespace }} only has {{ $value | humanizePercentage }} free inodes. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/cluster-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubePersistentVolumeErrors"
      expression      = <<EOF
sum(min without(resource) (kube_resourcequota{job="kube-state-metrics", type="hard", resource=~"(memory|requests.memory)"}))  /sum(kube_node_status_allocatable{resource="memory", job="kube-state-metrics"})  > 1.5
EOF
      "for"           = "PT05M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
The persistent volume {{ $labels.persistentvolume }} has status {{ $labels.phase }}. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/cluster-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeContainerWaiting"
      expression      = <<EOF
sum by (namespace, pod, container, cluster) (kube_pod_container_status_waiting_reason{job="kube-state-metrics"}) > 0
EOF
      "for"           = "PT60M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
pod/{{ $labels.pod }} in namespace {{ $labels.namespace }} on container {{ $labels.container}} has been in waiting state for longer than 1 hour. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/cluster-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeDaemonSetNotScheduled"
      expression      = <<EOF
kube_daemonset_status_desired_number_scheduled{job="kube-state-metrics"} - kube_daemonset_status_current_number_scheduled{job="kube-state-metrics"} > 0
EOF
      "for"           = "PT15M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
{{ $value }} Pods of DaemonSet {{ $labels.namespace }}/{{ $labels.daemonset }} are not scheduled. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/cluster-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeDaemonSetMisScheduled"
      expression      = <<EOF
kube_daemonset_status_number_misscheduled{job="kube-state-metrics"} > 0
EOF
      "for"           = "PT15M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
{{ $value }} Pods of DaemonSet {{ $labels.namespace }}/{{ $labels.daemonset }} are running where they are not supposed to run. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/cluster-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeQuotaAlmostFull"
      expression      = <<EOF
kube_resourcequota{job="kube-state-metrics", type="used"}  / ignoring(instance, job, type)(kube_resourcequota{job="kube-state-metrics", type="hard"} > 0)  > 0.9 < 1
EOF
      "for"           = "PT15M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
{{ $value | humanizePercentage }} usage of {{ $labels.resource }} in namespace {{ $labels.namespace }} in {{ $labels.cluster}}. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/cluster-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    }
  ]


  # -- Node Scoped Alert Rules --
  # Kept with the disabled monitoring configuration.
  # tflint-ignore: terraform_unused_declarations
  alert_rules_node = [
    {
      name            = "KubeNodeUnreachable"
      expression      = <<EOF
(kube_node_spec_taint{job="kube-state-metrics",key="node.kubernetes.io/unreachable",effect="NoSchedule"} unless ignoring(key,value) kube_node_spec_taint{job="kube-state-metrics",key=~"ToBeDeletedByClusterAutoscaler|cloud.google.com/impending-node-termination|aws-node-termination-handler/spot-itn"}) == 1
EOF
      "for"           = "PT15M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
{{ $labels.node }} in {{ $labels.cluster}} is unreachable and some workloads may be rescheduled. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/node-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeNodeReadinessFlapping"
      expression      = <<EOF
sum(changes(kube_node_status_condition{status="true",condition="Ready"}[15m])) by (cluster, node) > 2
EOF
      "for"           = "PT15M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
The readiness status of node {{ $labels.node }} in {{ $labels.cluster}} has changed more than 2 times in the last 15 minutes. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/node-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
  ]


  # -- Pod Scoped Alert Rules --

  # Kept with the disabled monitoring configuration.
  # tflint-ignore: terraform_unused_declarations
  alert_rules_pod = [
    {
      name            = "KubePodCrashLooping"
      expression      = <<EOF
max_over_time(kube_pod_container_status_waiting_reason{reason="CrashLoopBackOff", job="kube-state-metrics"}[5m]) >= 1
EOF
      "for"           = "PT15M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
{{ $labels.namespace }}/{{ $labels.pod }} ({{ $labels.container }}) in {{ $labels.cluster }} is restarting {{ printf "%.2f" $value }} / second. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeJobStale"
      expression      = <<EOF
sum by(namespace,cluster)(kube_job_spec_completions{job="kube-state-metrics"}) - sum by(namespace,cluster)(kube_job_status_succeeded{job="kube-state-metrics"}) > 0
EOF
      "for"           = "PT360M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Number of stale jobs older than six hours is greater than 0. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT15M"
    },
    {
      name            = "KubePodContainerRestart"
      expression      = <<EOF
sum by (namespace, controller, container, cluster)(increase(kube_pod_container_status_restarts_total{job="kube-state-metrics"}[1h]) * on(namespace, pod, cluster) group_left(controller) label_replace(kube_pod_owner, "controller", "$1", "owner_name", "(.*)")) > 0
EOF
      "for"           = "PT15M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Pod container restarted in the last 1 hour. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubePodReadyStateLow"
      expression      = <<EOF
sum by (cluster,namespace,deployment)(kube_deployment_status_replicas_ready) / sum by (cluster,namespace,deployment)(kube_deployment_spec_replicas) < 0.8 or sum by (cluster,namespace,deployment)(kube_daemonset_status_number_ready) / sum by (cluster,namespace,deployment)(kube_daemonset_status_desired_number_scheduled) < 0.8
EOF
      "for"           = "PT5M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Ready state of pods is less than 80%. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT15M"
    },
    {
      name            = "KubePodFailedState"
      expression      = <<EOF
sum by (cluster, namespace, controller) (kube_pod_status_phase{phase="failed"} * on(namespace, pod, cluster) group_left(controller) label_replace(kube_pod_owner, "controller", "$1", "owner_name", "(.*)")) > 0
EOF
      "for"           = "PT5M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Number of pods in failed state are greater than 0. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT15M"
    },
    {
      name            = "KubePodNotReadyByController"
      expression      = <<EOF
sum by (namespace, controller, cluster) (max by(namespace, pod, cluster) (kube_pod_status_phase{job="kube-state-metrics", phase=~"Pending|Unknown"}) * on(namespace, pod, cluster) group_left(controller) label_replace(kube_pod_owner,"controller","$1","owner_name","(.*)")) > 0
EOF
      "for"           = "PT15M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
{{ $labels.namespace }}/{{ $labels.pod }} in {{ $labels.cluster }} by controller is not ready. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeStatefulSetGenerationMismatch"
      expression      = <<EOF
kube_statefulset_status_observed_generation{job="kube-state-metrics"} != kube_statefulset_metadata_generation{job="kube-state-metrics"}
EOF
      "for"           = "PT15M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
StatefulSet generation for {{ $labels.namespace }}/{{ $labels.statefulset }} does not match, this indicates that the StatefulSet has failed but has not been rolled back. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeJobFailed"
      expression      = <<EOF
kube_job_failed{job="kube-state-metrics"} > 0
EOF
      "for"           = "PT15M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Job {{ $labels.namespace }}/{{ $labels.job_name }} in {{ $labels.cluster }} failed to complete. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeContainerAverageCPUHigh"
      expression      = <<EOF
sum(rate(container_cpu_usage_seconds_total{image!="" , container!="POD"}[5m])) by (pod,cluster,container,namespace) / sum(container_spec_cpu_quota{image!="" , container!="POD"}/container_spec_cpu_period{image!="" , container!="POD"}) by (pod,cluster,container,namespace) > 0.95
EOF
      "for"           = "PT5M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Average CPU usage per container is greater than 95%. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT15M"
    },
    {
      name            = "KubeContainerAverageMemoryHigh"
      expression      = <<EOF
avg by (namespace, controller, container, cluster) (
  (container_memory_working_set_bytes{container!="" , image!="" , container!="POD"} / on(namespace, cluster, pod, container) group_left kube_pod_container_resource_limits{resource="memory", node!=""})
  * on(namespace, pod, cluster) group_left(controller) label_replace(kube_pod_owner, "controller", "$1", "owner_name", "(.*)")
) > 0.95
EOF
      "for"           = "PT10M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Average Memory usage per container is greater than 95%. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeletPodStartUpLatencyHigh"
      expression      = <<EOF
histogram_quantile(0.99, sum(rate(kubelet_pod_worker_duration_seconds_bucket{job="kubelet"}[5m])) by (cluster, instance, le))
  * on(cluster, instance) group_left(node) kubelet_node_name{job="kubelet"} > 60
EOF
      "for"           = "PT10M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Kubelet Pod startup latency is too high. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubePVUsageHigh"
      expression      = <<EOF
avg by (namespace, controller, container, cluster) (
  (kubelet_volume_stats_used_bytes{job="kubelet"} / on(namespace, cluster, pod, container) group_left kubelet_volume_stats_capacity_bytes{job="kubelet"})
  * on(namespace, pod, cluster) group_left(controller) label_replace(kube_pod_owner, "controller", "$1", "owner_name", "(.*)")
) > 0.8
EOF
      "for"           = "PT15M"
      severity        = 3
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Average PV usage on pod {{ $labels.pod }} in container {{ $labels.container }} is greater than 80%. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeDeploymentReplicasMismatch"
      expression      = <<EOF
(kube_deployment_spec_replicas{job="kube-state-metrics"} > kube_deployment_status_replicas_available{job="kube-state-metrics"})
  and (changes(kube_deployment_status_replicas_updated{job="kube-state-metrics"}[10m]) == 0)
EOF
      "for"           = "PT15M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Deployment {{ $labels.namespace }}/{{ $labels.deployment }} in {{ $labels.cluster }} replica mismatch. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT15M"
    },
    {
      name            = "KubeStatefulSetReplicasMismatch"
      expression      = <<EOF
(kube_statefulset_status_replicas_ready{job="kube-state-metrics"} != kube_statefulset_status_replicas{job="kube-state-metrics"})
  and (changes(kube_statefulset_status_replicas_updated{job="kube-state-metrics"}[10m]) == 0)
EOF
      "for"           = "PT15M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
StatefulSet {{ $labels.namespace }}/{{ $labels.statefulset }} in {{ $labels.cluster }} replica mismatch. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT10M"
    },
    {
      name            = "KubeHpaReplicasMismatch"
      expression      = <<EOF
(kube_horizontalpodautoscaler_status_desired_replicas{job="kube-state-metrics"} != kube_horizontalpodautoscaler_status_current_replicas{job="kube-state-metrics"})
  and (kube_horizontalpodautoscaler_status_current_replicas{job="kube-state-metrics"} > kube_horizontalpodautoscaler_spec_min_replicas{job="kube-state-metrics"})
  and (kube_horizontalpodautoscaler_status_current_replicas{job="kube-state-metrics"} < kube_horizontalpodautoscaler_spec_max_replicas{job="kube-state-metrics"})
  and changes(kube_horizontalpodautoscaler_status_current_replicas{job="kube-state-metrics"}[15m]) == 0
EOF
      "for"           = "PT15M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Horizontal Pod Autoscaler in {{ $labels.cluster }} has not matched the desired number of replicas for longer than 15 minutes. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT15M"
    },
    {
      name            = "KubeHpaMaxedOut"
      expression      = <<EOF
kube_horizontalpodautoscaler_status_current_replicas{job="kube-state-metrics"} == kube_horizontalpodautoscaler_spec_max_replicas{job="kube-state-metrics"}
EOF
      "for"           = "PT15M"
      severity        = 4
      action_group_id = var.action_group_id
      annotations = {
        description = <<EOF
Horizontal Pod Autoscaler in {{ $labels.cluster }} has been running at max replicas for longer than 15 minutes. For more information on this alert, please refer to this [link](https://aka.ms/aks-alerts/pod-level-recommended-alerts).
EOF
      }
      time_to_resolve = "PT15M"
    }
  ]
}
