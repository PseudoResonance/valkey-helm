{{/*
Expand the name of the chart.
*/}}
{{- define "valkey.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "valkey.fullname" -}}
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
{{- define "valkey.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "valkey.labels" -}}
helm.sh/chart: {{ include "valkey.chart" . }}
{{ include "valkey.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "valkey.selectorLabels" -}}
app.kubernetes.io/name: {{ include "valkey.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "valkey.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "valkey.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Get the container image
*/}}
{{- define "valkey.image" }}
  {{- if .Values.image.digest }}
    {{- .Values.image.repository }}@{{ .Values.image.digest }}
  {{- else }}
    {{- if .Values.image.tag }}
      {{- .Values.image.repository }}:{{ .Values.image.tag }}
    {{- else }}
      {{- .Values.image.repository }}:{{ .Chart.AppVersion }}-{{ .Values.image.variant | default "alpine" }}
    {{- end }}
  {{- end }}
{{- end -}}

{{/*
Get the container init image
*/}}
{{- define "valkey.imageInit" }}
  {{- if .Values.imageInit.digest }}
    {{- .Values.imageInit.repository }}@{{ .Values.imageInit.digest }}
  {{- else }}
    {{- .Values.imageInit.repository }}:{{ .Values.imageInit.tag }}
  {{- end }}
{{- end -}}


{{/*
Check if a pregenerated secret already exists
*/}}
{{- define "valkey.secretName" }}
{{- include "valkey.fullname" . }}-creds
{{- end -}}

{{/*
Check if a pregenerated secret already exists
*/}}
{{- define "valkey.remoteSecret" }}
  {{- if and .Values.security.enabled (not .Values.security.existingSecret) (not .Values.security.password) }}
    {{- $secretObj := (lookup "v1" "Secret" .Release.Namespace (include "valkey.secretName" .)) | default dict }}
    {{- $secretData := (get $secretObj "data") | default dict }}
    {{- (get $secretData "password") | default (randAlphaNum 64 | b64enc) }}
  {{- end }}
{{- end -}}

{{/*
Create the healthcheck probe command
*/}}
{{- define "valkey.probeCommand" -}}
- "redis-cli"
{{- if .Values.tls.enabled }}
- "--tls"
- "--cacert"
- "/cert/ca.crt"
{{- end }}
- "ping"
{{- end -}}

{{/*
Setup healthcheck probes
*/}}
{{- define "valkey.livenessProbe" }}
{{- if .Values.livenessProbe.override }}
{{- with .Values.livenessProbe.override -}}
{{ toYaml . }}
{{- end }}
{{- else -}}
exec:
  command:
    {{- include "valkey.probeCommand" . | nindent 4 -}}
{{- with .Values.livenessProbe.options }}
{{ toYaml . }}
{{- end }}
{{- end }}
{{- end -}}

{{- define "valkey.readinessProbe" }}
{{- if .Values.readinessProbe.override }}
{{- with .Values.readinessProbe.override -}}
{{ toYaml . }}
{{- end }}
{{- else -}}
exec:
  command:
    {{- include "valkey.probeCommand" . | nindent 4 -}}
{{- with .Values.readinessProbe.options }}
{{ toYaml . }}
{{- end }}
{{- end }}
{{- end -}}

{{- define "valkey.startupProbe" }}
{{- if .Values.startupProbe.override }}
{{- with .Values.startupProbe.override -}}
{{ toYaml . }}
{{- end }}
{{- else -}}
exec:
  command:
    {{- include "valkey.probeCommand" . | nindent 4 -}}
{{- with .Values.startupProbe.options }}
{{ toYaml . }}
{{- end }}
{{- end }}
{{- end -}}
