# pangolin

Deploys and manages a self-hosted [Pangolin](https://github.com/fosrl/pangolin)
tunneled-reverse-proxy stack on a dedicated server via Docker Compose:
`pangolin` (control plane/dashboard) + `gerbil` (WireGuard coordinator) +
`traefik` (TLS termination/routing).

Dev machines are **not** managed by this module. Each developer runs the
lightweight `newt` client themselves and self-serves tunnels from the
dashboard once the server side is deployed (see "Post-deploy" below).

## Requirements

- `puppetlabs/stdlib`
- `puppetlabs/docker` (unless `manage_docker => false`)
- `puppetlabs/firewall` (unless `manage_firewall => false`)
- DNS: `dashboard_domain` A record, and ideally a wildcard record for
  `base_domain` (e.g. `*.dev.example.com`) pointing at this server's
  public IP, resolvable **before** the first apply so Let's Encrypt's
  HTTP-01 challenge succeeds.
- Ports 80/tcp, 443/tcp free on this host. If you're already running
  Apache2/nginx/HAProxy on this box for something else, put Pangolin on
  its own host/VM - Gerbil binds 80/443 directly (Traefik shares its
  network namespace).

## Usage

Generate the auth secret once, out of band:

```bash
openssl rand -hex 32
```

Store it via Hiera-eyaml (or your existing secrets backend) - do not
commit it in plaintext.

```yaml
# secret.eyaml (encrypted)
pangolin::server_secret: ENC[PKCS7,...]
```

```puppet
# profile::pangolin
class profile::pangolin {
  class { 'pangolin':
    dashboard_domain => 'pangolin.exo-platform.dev',
    base_domain       => 'dev.exo-platform.dev',
    admin_email        => 'devops@exo-platform.com',
    server_secret       => Sensitive(lookup('pangolin::server_secret')),
  }
}
```

Non-secret defaults (`install_dir`, image versions, ports,
`manage_docker`/`manage_firewall`) live in `data/common.yaml` and can be
overridden per-node in your own Hiera hierarchy as usual.

## What this module does

1. **`pangolin::install`** - installs Docker + Compose plugin (optional),
   creates `/opt/pangolin` and subdirectories, pre-creates
   `config/letsencrypt/acme.json` with `0600` perms (Traefik refuses to
   start otherwise).
2. **`pangolin::config`** - renders `docker-compose.yml`,
   `config/config.yml`, and the Traefik static/dynamic config from EPP
   templates.
3. **`pangolin::firewall`** (optional) - opens 80/tcp, 443/tcp, the
   WireGuard UDP port, and the optional client UDP port.
4. **`pangolin::service`** - runs and reconciles the stack via the
   `docker_compose` resource type from `puppetlabs/docker`, so future
   config changes made through Puppet are picked up on the next run.

## Post-deploy (manual, one-time)

Puppet gets the server stack running; the rest is dashboard work by
design (Pangolin doesn't currently expose org/site/resource creation via
a stable declarative API, so scripting this isn't attempted here):

1. Visit `https://<dashboard_domain>` and create the admin account.
2. Create an Organization for the team.
3. Set an org-wide access policy restricting resource creation to your
   company email domain (the `disable_signup_without_invite` and
   `disable_user_create_org` flags in `config.yml` are already set to
   sane defaults for this).
4. For OIDC against your existing Keycloak/LemonLDAP-NG, configure it
   from the dashboard's identity provider settings.
5. Each developer installs `newt` on their own machine and registers it
   as a Site from the dashboard:

   ```yaml
   # docker-compose.yml on the dev's machine
   services:
     newt:
       image: fosrl/newt:latest
       container_name: newt
       restart: unless-stopped
       network_mode: host
       environment:
         - PANGOLIN_ENDPOINT=https://<dashboard_domain>
         - NEWT_ID=xxxxx
         - NEWT_SECRET=yyyyy
   ```

6. Devs create Resources (HTTPS or Raw TCP/UDP) against their own Site
   from the dashboard - no further Puppet/server changes needed.

## Notes / caveats

- Pangolin's `config.yml` schema has changed across releases; the
  bundled `config.yml.epp` reflects a recent known-good layout, but
  diff it against the current `config.example.yaml` in the
  [fosrl/pangolin](https://github.com/fosrl/pangolin) repo (or the file
  the official installer generates) before your first production apply,
  and adjust the template if fields have moved.
- `image: latest` tags are the default for `pangolin`/`gerbil` to track
  upstream easily during initial rollout; pin exact versions once
  you're happy with a known-good release, same as your other
  Docker-based infra.
- Backups: `config/` under `install_dir` holds all state (DB, WireGuard
  keys, certs). Back it up like you would `config/` for your other
  Compose-based deployments (ADT, etc.).
