#!/usr/bin/env bash

set -euo pipefail

script_dir=$(realpath "$(dirname $0)")
project_dir=$(cd "${script_dir}/.." && pwd)

create_secret() {
  local tenant="$1"
  local env="$2"
  local database_type="$3"

  local env_dir="${NGUILAND_CONFIG_DIR}/tenants/${tenant}/environments/${env}"
  local database_dir="${env_dir}/keycloak/${database_type}"

  local secret_name="keycloak-${database_type}"
  local secret_yaml="${project_dir}/${env}/sops-age/${secret_name}.yaml"

  local username=$(cat "${database_dir}/username")
  local password=$(cat "${database_dir}/password")
  local database=$(cat "${database_dir}/database")
  local host=$(cat "${database_dir}/host")

  mkdir -p "${secret_yaml%/*}"

  kubectl create secret generic "$secret_name" \
    --from-literal="username=$username" \
    --from-literal="password=$password" \
    --from-literal="database=$database" \
    --from-literal="host=$host" \
    --from-literal="type=$database_type" \
    --namespace="$tenant" \
    --dry-run=client \
    -o yaml \
    | kubectl label --local -f - \
      ${database_type}-provisioner.io/managed=true \
      ${database_type}-provisioner.io/instance=main \
      -o yaml \
    | sed '/^[[:space:]]*creationTimestamp: null$/d' \
    > "$secret_yaml"

  cd "$project_dir"

  sops -e -i "$secret_yaml"

  printf "The %s secret was created in the %s file.\n" "$secret_name" "$secret_yaml"
}

main() {
  local expected_arg_count=2

  if [ "$#" -lt "${expected_arg_count}" ]; then
    printf "Error: Not enough arguments provided.\n"
    printf "Usage: $0 <env> <database_type>\n"
    exit 1
  fi

  local tenant="platform"
  local env="$1"
  local database_type="${2:-postgres}"

  create_secret "$tenant" "$env" "$database_type"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi