#!/usr/bin/env bash

set -euo pipefail

script_dir=$(realpath "$(dirname $0)")
project_dir=$(cd "${script_dir}/.." && pwd)

create_secret() {
  local tenant="$1"
  local env="$2"

  local secret_name="keycloak-admin"
  local secret_yaml="${project_dir}/${env}/sops-age/${secret_name}.yaml"

  local env_dir="${NGUILAND_CONFIG_DIR}/tenants/${tenant}/environments/${env}"
  local console_dir="${env_dir}/keycloak/console"

  local username=$(cat "${console_dir}/username")
  local password=$(cat "${console_dir}/password")

  mkdir -p "${secret_yaml%/*}"

  kubectl create secret generic "$secret_name" \
    --from-literal="username=$username" \
    --from-literal="password=$password" \
    -o yaml \
    --namespace="$tenant" \
    --dry-run=client \
    | grep -v "\s*creationTimestamp:\s*null" > "$secret_yaml"

  cd "$project_dir"

  sops -e -i "$secret_yaml"

  printf "The %s secret was created in the %s file.\n" "$secret_name" "$secret_yaml"
}

main() {
  local expected_arg_count=1

  if [ "$#" -lt "${expected_arg_count}" ]; then
    printf "Error: Not enough arguments provided.\n"
    printf "Usage: $0 <env>\n"
    exit 1
  fi

  local tenant="platform"
  local env="$1"

  create_secret "$tenant" "$env"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
