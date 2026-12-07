#!/usr/bin/env bash

set -euo pipefail

scripts_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
project_dir="$(cd "${scripts_dir}/.." && pwd)"

create_known_hosts_file() {
  if (( $# < 2 )); then
    printf 'ERROR: Host key type and at least one known host are required\n' >&2
    return 1
  fi

  local host_key_type="$1"
  shift

  local hosts=("$@")

  local known_hosts
  known_hosts="$(mktemp)" || return 1

  local host
  local host_keys

  for host in "${hosts[@]}"; do
    host_keys="$(ssh-keyscan -t "$host_key_type" "$host" 2>/dev/null)"

    if [[ -z "$host_keys" ]]; then
      rm -f "$known_hosts"
      printf 'ERROR: Failed to retrieve SSH host key for %s\n' "$host" >&2
      return 1
    fi

    printf '%s\n' "$host_keys" >> "$known_hosts"
  done

  printf '%s\n' "$known_hosts"
}

create_secret() (
  local tenant="$1"
  local env="$2"
  local host_key_type="$3"
  shift 3

  local hosts=("$@")

  case "$host_key_type" in
    rsa|ecdsa|ed25519) ;;
    *)
      printf 'ERROR: Invalid host key type: %s\n' "$host_key_type" >&2
      return 1
      ;;
  esac

  if (( ${#hosts[@]} == 0 )); then
    printf 'ERROR: At least one known host must be provided\n' >&2
    return 1
  fi

  local secret_name="ssh-credentials"
  local secret_yaml="${project_dir}/${env}/sops-age/${secret_name}.yaml"

  local tenant_dir="${NGUILAND_CONFIG_DIR}/tenants/${tenant}"
  local private_key_file="${tenant_dir}/.ssh/id_${host_key_type}"

  if [[ ! -f "$private_key_file" ]]; then
    printf 'ERROR: Private key file does not exist: %s\n' "$private_key_file" >&2
    return 1
  fi

  local known_hosts
  known_hosts="$(create_known_hosts_file "$host_key_type" "${hosts[@]}")" || return 1

  trap 'rm -f "$known_hosts"' EXIT

  mkdir -p "${secret_yaml%/*}"

  # The identity key is required by Flux to authenticate towards a Git repository.
  kubectl create secret generic "$secret_name" \
    --from-file="id_${host_key_type}=$private_key_file" \
    --from-file="identity=$private_key_file" \
    --from-file="known_hosts=$known_hosts" \
    -o yaml \
    --namespace="$tenant" \
    --dry-run=client \
    | grep -v '\s*creationTimestamp:\s*null' > "$secret_yaml"

  sops -e -i "$secret_yaml"

  printf 'The %s secret was created in the %s file\.n' "$secret_name" "$secret_yaml"
)

main() {
  if (( $# < 1 )); then
    printf 'ERROR: Environment is required\n' >&2
    printf 'Usage: %s <env>\n' "$0" >&2
    exit 1
  fi

  local tenant="platform"
  local env="$1"
  local host_key_type="${2:-ed25519}"

  local hosts=(
    github.com
  )

  create_secret "$tenant" "$env" "$host_key_type" "${hosts[@]}"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
