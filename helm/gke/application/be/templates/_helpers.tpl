{{/*
Expand the name of the chart.
*/}}
{{- define "be.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "be.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "be.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "be.labels" -}}
helm.sh/chart: {{ include "be.chart" . }}
{{ include "be.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "be.selectorLabels" -}}
app.kubernetes.io/name: {{ include "be.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "be.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "be.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Validate replicas vs autoscaling configuration
Usage: {{ include "be.validateReplicasConfig" . }}
*/}}
{{- define "be.validateReplicasConfig" -}}
{{- range .Values.backends }}
{{- if and .replicas .autoscaling }}
{{- fail (printf "ERROR: Service '%s' has both 'replicas' (%d) AND 'autoscaling' configured. This causes conflict between ArgoCD sync and HPA. Please choose ONE: (1) Use 'replicas' for ArgoCD static replicas, OR (2) Use 'autoscaling' for HPA." .name .replicas) }}
{{- end }}
{{- end }}
{{- end }}
