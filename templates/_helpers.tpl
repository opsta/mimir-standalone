{{- define "mimir-standalone.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "mimir-standalone.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "mimir-standalone.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "mimir-standalone.selectorLabels" -}}
app.kubernetes.io/name: {{ include "mimir-standalone.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{- define "mimir-standalone.labels" -}}
helm.sh/chart: {{ include "mimir-standalone.chart" . }}
{{ include "mimir-standalone.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{- define "mimir-standalone.serviceAccountName" -}}
{{- if .Values.serviceAccount.create -}}
{{- default (include "mimir-standalone.fullname" .) .Values.serviceAccount.name -}}
{{- else -}}
{{- default "default" .Values.serviceAccount.name -}}
{{- end -}}
{{- end -}}

{{- define "mimir-standalone.image" -}}
{{- $tag := default .Chart.AppVersion .Values.image.tag -}}
{{- printf "%s:%s" .Values.image.repository $tag -}}
{{- end -}}

{{/*
The rendered Mimir config: the chart's proven all-in-one defaults (filesystem,
-target=all, single-process) deep-merged with .Values.structuredConfig.
Used by both the ConfigMap and the Deployment's checksum annotation.
*/}}
{{- define "mimir-standalone.config" -}}
{{- $base := dict
  "multitenancy_enabled" .Values.multitenancy.enabled
  "activity_tracker" (dict "filepath" "/data/metrics-activity.log")
  "server" (dict "http_listen_port" (int .Values.service.port) "grpc_listen_port" (int .Values.service.grpcPort) "log_level" "warn")
  "common" (dict "storage" (dict "backend" "filesystem" "filesystem" (dict "dir" "/data/common")))
  "blocks_storage" (dict "backend" "filesystem" "filesystem" (dict "dir" "/data/blocks") "bucket_store" (dict "sync_dir" "/data/tsdb-sync") "tsdb" (dict "dir" "/data/tsdb"))
  "compactor" (dict "data_dir" "/data/compactor")
  "ruler" (dict "rule_path" "/data/ruler-tmp")
  "ruler_storage" (dict "backend" "filesystem" "filesystem" (dict "dir" "/data/ruler"))
  "ingester" (dict "ring" (dict "replication_factor" 1))
  "store_gateway" (dict "sharding_ring" (dict "replication_factor" 1))
  "limits" (dict "ingestion_rate" 100000 "ingestion_burst_size" 200000 "max_global_series_per_user" 0 "compactor_blocks_retention_period" .Values.retention)
-}}
{{- $cfg := mustMergeOverwrite (deepCopy $base) (deepCopy .Values.structuredConfig) -}}
{{- toYaml $cfg -}}
{{- end -}}
