# Actual Budget — Multi-User Self-Hosted

A self-hosted [Actual Budget](https://actualbudget.org/) server with dynamic multi-user provisioning. Each user gets their own isolated Docker container, private subdomain, and encrypted budget — all on a single Oracle Cloud free-tier VM.

## Architecture

```
                        Cloudflare (SSL + DNS)
                              │
                        Cloudflare Tunnel
                              │
                        ┌─────┴─────┐
                        │   Caddy    │  ← reverse proxy (10 MB)
                        │  :80 :2019 │
                        └─────┬─────┘
                              │
              ┌───────────────┼───────────────┐
              │               │               │
        actual-alice   actual-bob     actual-carol
        (64 MB RAM)    (64 MB RAM)    (64 MB RAM)
```

Each user instance is a fully isolated `actual-server` Docker container with its own SQLite database. Budget files are encrypted with the user's password. The admin cannot read user data.

## Tech Stack

| Component | Purpose |
|---|---|
| **Oracle Cloud** (Always Free) | VM host — 4 OCPUs / 24 GB RAM across A1.Flex instances |
| **Terraform** | VM provisioning (VCN, subnet, NSG, compute) |
| **Cloudflare Tunnel** | Secure inbound traffic — no open ports on the VM |
| **Caddy** | Reverse proxy with live API-based route management |
| **Docker** | Per-user container isolation (64 MB memory limit each) |
| **Actual Budget** | Open-source envelope budgeting ([docs](https://actualbudget.org/docs/)) |
| **SimpleFIN Bridge** | Optional bank sync ($1.50/mo, North American banks) |

## Prerequisites

1. **Oracle Cloud account** — [Always Free Tier](https://www.oracle.com/cloud/free/)
2. **Cloudflare account** with a domain (e.g., `yourdomain.xyz`)
3. **Terraform** ≥ 1.5 installed locally
4. **Google Cloud Console** project (for OAuth multi-user login)

## Setup

### 1. Clone

```bash
git clone https://github.com/pitaleabhishek/actual-budget.git
cd actual-budget
```

### 2. Provision the Oracle VM

```bash
cd oracle-actual-budget
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your OCI credentials
terraform init
terraform plan
terraform apply
```

After apply, note the `instance_public_ip` output. SSH is restricted to your `admin_ingress_cidr`.

### 3. Deploy the multi-user stack

```bash
cd vm-files-multi

# Create Cloudflare tunnel
cloudflared tunnel login
cloudflared tunnel create actual-budget

# Copy credentials
cp ~/.cloudflared/<tunnel-id>.json cloudflared-credentials.json

# Build the cloudflared config (edit tunnel ID)
# Build the Caddyfile (generate password hash)
# caddy hash-password --plaintext your-shared-password

# Edit scripts/provision.sh:
#   - Set CF_API_TOKEN to your Cloudflare API token
#   - Set CF_ACCOUNT to your Cloudflare account ID
#   - Set CF_TUNNEL to your tunnel ID

# Upload files to VM
scp -r ./* actual-budget@<vm-ip>:/opt/actual-budget/

# SSH into VM and start
ssh actual-budget@<vm-ip>
cd /opt/actual-budget
docker compose up -d
```

### 4. Set up DNS

```bash
cloudflared tunnel route dns actual-budget budget.yourdomain.xyz
cloudflared tunnel route dns actual-budget '*.yourdomain.xyz'
```

### 5. Configure the Cloudflare tunnel ingress

Using the Cloudflare API:
```json
{
  "config": {
    "ingress": [
      {"hostname": "budget.yourdomain.xyz", "service": "http://caddy:80"},
      {"service": "http_status:404"}
    ]
  }
}
```

User hostnames and Caddy routes are added automatically via the provisioning API.

## Usage

### Signup

1. Visit `https://budget.yourdomain.xyz`
2. Enter the shared password (HTTP Basic Auth)
3. Type your name → click **Get Started**
4. Progress steps appear in real-time
5. Get your URL (e.g., `alice-smith-budget.yourdomain.xyz`)

### Deprovision a user

```bash
./deprovision.sh alice-smith
```

Or on the VM:
```bash
/opt/actual-budget/scripts/deprovision.sh alice-smith
```

### List users

```bash
ssh actual-budget@<vm-ip> /opt/actual-budget/scripts/list-users.sh
```

## Files

| Directory | Purpose |
|---|---|
| `vm-files-multi/` | Multi-user stack (Caddy, provision API, landing page, scripts) |
| `oracle-actual-budget/` | Terraform for the Oracle VM |
| `oracle-api-node/` | Reference Terraform from an earlier project |
| `vm-files/` | Old single-user setup (reference only) |
| `scripts/` | OpenSSL cert generator |
| `deprovision.sh` | Local script to remove a user |

## Privacy

- Each user's budget is encrypted with their password — admin **cannot** read it
- SimpleFIN tokens are stored unencrypted (required by Actual Budget's architecture)
- SimpleFIN tokens are **read-only** — cannot initiate transfers
- The admin can see: user names, container uptime, RAM usage

## License

All code in this repository is MIT. Actual Budget itself is licensed under MIT.
