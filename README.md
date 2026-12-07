# Introduction

This is a Secret as Code project. Its purpose is to manage secrets in a simple but secure way. By so doing, secrets can be kept encrypted in the Git repository and their life cycles managed via pull requests. With this approach, we can take advantage of GitOps tools such as [Flux](https://fluxcd.io/flux/) which will decrypt the secrets and apply the decrypted secrets to a Kubernetes cluster for example.

# Secret Creation
Forjejo secrets can be created using commands similar to the below:
```
scripts/create-forgejo-admin-secret.sh <env>
# database_type is optional and defaults to postgres
scripts/create-forgejo-database-secret.sh <env> <database_type>
```

Keycloak secrets can be created using commands similar to the below:
```
scripts/create-keycloak-admin-secret.sh <env>
# database_type is optional and defaults to postgres
scripts/create-keycloak-database-secret.sh <env> <database_type>
```

Postgres secrets can be created using a command similar to the below:
```
scripts/create-postgres-secret.sh <env>
```

SSH secrets can be created using a command similar to the below:
```
# host_key_type is optional and defaults to ed25519
scripts/create-ssh-secret.sh <env> <host_key_type>
```
