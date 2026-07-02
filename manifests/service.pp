# @summary Keeps the Pangolin docker-compose stack running.
#
# Uses the `docker_compose` resource type shipped by puppetlabs/docker,
# which shells out to `docker compose up -d` and reconciles against the
# rendered compose file on every run - so edits made via pangolin::config
# are picked up automatically without a separate exec/notify dance.
#
# @api private
class pangolin::service {
  assert_private()

  docker_compose { "${pangolin::install_dir}/docker-compose.yml":
    ensure  => present,
    require => [
      File["${pangolin::install_dir}/docker-compose.yml"],
      File["${pangolin::install_dir}/config/config.yml"],
      File["${pangolin::install_dir}/config/traefik/traefik_config.yml"],
      File["${pangolin::install_dir}/config/traefik/dynamic_config.yml"],
      File["${pangolin::install_dir}/config/letsencrypt/acme.json"],
    ],
  }
}
