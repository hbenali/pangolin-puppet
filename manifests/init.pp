# @summary Deploys and manages a self-hosted Pangolin tunneled-reverse-proxy stack.
#
# Pangolin (fosrl/pangolin) is a self-hosted, ngrok-style tunneling platform:
# a web dashboard for identity/access control, WireGuard-based tunnels
# (Gerbil on the server, Newt on client machines), and Traefik for TLS
# termination and routing. This module installs Docker (optionally), lays
# down the docker-compose stack and config files, opens the required
# firewall ports, and keeps the stack running via the `docker_compose`
# resource type from puppetlabs/docker.
#
# Dev machines are NOT managed by this module - each developer installs
# the lightweight `newt` client themselves (see README) and self-serves
# Resources from the dashboard once the server side is up.
#
# @param dashboard_domain
#   FQDN for the Pangolin dashboard, e.g. 'pangolin.example.com'. Must
#   already resolve (A record) to this server's public IP before Traefik
#   can obtain a Let's Encrypt certificate.
#
# @param base_domain
#   Base domain used for auto-generated per-resource subdomains, e.g.
#   'dev.example.com'. A wildcard DNS record (*.dev.example.com) should
#   point at this server if you want subdomain-per-dev resources.
#
# @param admin_email
#   Email address used for Let's Encrypt registration and as the
#   no-reply sender address in Pangolin's config.
#
# @param server_secret
#   Sensitive[String] used to seed Pangolin's session/auth signing secret.
#   Generate once with `openssl rand -hex 32` and store via Hiera-eyaml
#   or another secrets backend - never commit it in plaintext. Required;
#   catalog compilation fails without it.
#
# @param install_dir
#   Root directory for the compose stack and persistent config/data.
#
# @param pangolin_version
#   Container image tag for the `fosrl/pangolin` image.
#
# @param gerbil_version
#   Container image tag for the `fosrl/gerbil` image.
#
# @param traefik_version
#   Container image tag for the `traefik` image. Pin this in production.
#
# @param wireguard_port
#   UDP port for the Gerbil/Newt WireGuard tunnel (server side).
#
# @param client_port
#   UDP port for Pangolin's optional desktop/mobile clients. Set to
#   undef to skip opening it if you don't need those clients yet.
#
# @param manage_docker
#   If true, installs Docker Engine + the Compose plugin via the
#   puppetlabs/docker module. Set to false if Docker is already managed
#   elsewhere in your profile/role classes (recommended if you already
#   have a docker profile, to avoid two classes fighting over the
#   docker daemon config).
#
# @param manage_firewall
#   If true, manages the required inbound rules via puppetlabs/firewall.
#   Set to false if you manage firewalling centrally elsewhere (e.g. your
#   existing HAProxy/OpenVox-fronted setup) and just want this module to
#   tell you which ports to open (see README).
#
# @example Minimal usage (secret from Hiera-eyaml)
#   class { 'pangolin':
#     dashboard_domain => 'pangolin.exo-platform.dev',
#     base_domain       => 'dev.exo-platform.dev',
#     admin_email        => 'devops@exo-platform.com',
#     server_secret       => Sensitive(lookup('pangolin::server_secret')),
#   }
#
class pangolin (
  String[1]              $dashboard_domain,
  String[1]              $base_domain,
  String[1]              $admin_email,
  Sensitive[String[32]]  $server_secret,
  Stdlib::Absolutepath   $install_dir        = '/opt/pangolin',
  String[1]              $pangolin_version   = 'latest',
  String[1]              $gerbil_version     = 'latest',
  String[1]              $traefik_version    = 'v3.3',
  Stdlib::Port           $wireguard_port     = 51820,
  Optional[Stdlib::Port] $client_port        = 21820,
  Boolean                $manage_docker      = true,
  Boolean                $manage_firewall    = true,
) {

  contain pangolin::install
  contain pangolin::config
  contain pangolin::service

  Class['pangolin::install']
  -> Class['pangolin::config']
  -> Class['pangolin::service']

  if $manage_firewall {
    contain pangolin::firewall
    Class['pangolin::install'] -> Class['pangolin::firewall'] -> Class['pangolin::service']
  }
}
