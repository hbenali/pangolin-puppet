# @summary Installs Docker (optional) and creates the directory layout Pangolin expects.
# @api private
class pangolin::install {
  assert_private()

  if $pangolin::manage_docker {
    include docker
    include docker::compose
  }

  file { [
    $pangolin::install_dir,
    "${pangolin::install_dir}/config",
    "${pangolin::install_dir}/config/traefik",
    "${pangolin::install_dir}/config/letsencrypt",
  ]:
    ensure => directory,
    owner  => 'root',
    group  => 'root',
    mode   => '0750',
  }

  # Traefik's acme.json must exist with 0600 perms *before* Traefik starts,
  # or it will refuse to write the certificate storage file.
  file { "${pangolin::install_dir}/config/letsencrypt/acme.json":
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0600',
    replace => false, # never clobber existing certs on reconverge
    require => File["${pangolin::install_dir}/config/letsencrypt"],
  }
}
