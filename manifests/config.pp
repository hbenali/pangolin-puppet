# @summary Renders the docker-compose stack and Pangolin/Traefik config files.
# @api private
class pangolin::config {
  assert_private()

  file { "${pangolin::install_dir}/docker-compose.yml":
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0640',
    content => epp('pangolin/docker-compose.yml.epp', {
        'pangolin_version' => $pangolin::pangolin_version,
        'gerbil_version'   => $pangolin::gerbil_version,
        'traefik_version'  => $pangolin::traefik_version,
        'wireguard_port'   => $pangolin::wireguard_port,
    }),
    require => File[$pangolin::install_dir],
  }

  file { "${pangolin::install_dir}/config/config.yml":
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0640',
    content => epp('pangolin/config.yml.epp', {
        'dashboard_domain' => $pangolin::dashboard_domain,
        'base_domain'      => $pangolin::base_domain,
        'admin_email'      => $pangolin::admin_email,
        'server_secret'    => $pangolin::server_secret.unwrap,
        'wireguard_port'   => $pangolin::wireguard_port,
    }),
    require => File["${pangolin::install_dir}/config"],
  }

  file { "${pangolin::install_dir}/config/traefik/traefik_config.yml":
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0640',
    content => epp('pangolin/traefik_config.yml.epp', {
        'admin_email' => $pangolin::admin_email,
    }),
    require => File["${pangolin::install_dir}/config/traefik"],
  }

  file { "${pangolin::install_dir}/config/traefik/dynamic_config.yml":
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0640',
    content => epp('pangolin/dynamic_config.yml.epp', {}),
    require => File["${pangolin::install_dir}/config/traefik"],
  }
}
