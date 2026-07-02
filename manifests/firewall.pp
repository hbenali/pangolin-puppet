# @summary Opens the inbound firewall ports required by Pangolin/Gerbil/Traefik.
#
# Numbered 100-103 to slot cleanly ahead of any generic deny-all rule
# your base firewall profile applies at a higher number. Adjust the
# numbering to match your existing puppetlabs/firewall rule ordering
# scheme (you likely already have conventions for this from the
# HAProxy/OpenVox work).
#
# @api private
class pangolin::firewall {
  assert_private()

  firewall { '100 pangolin-allow-http':
    dport  => 80,
    proto  => 'tcp',
    action => 'accept',
  }

  firewall { '101 pangolin-allow-https':
    dport  => 443,
    proto  => 'tcp',
    action => 'accept',
  }

  firewall { '102 pangolin-allow-wireguard':
    dport  => $pangolin::wireguard_port,
    proto  => 'udp',
    action => 'accept',
  }

  if $pangolin::client_port {
    firewall { '103 pangolin-allow-client-port':
      dport  => $pangolin::client_port,
      proto  => 'udp',
      action => 'accept',
    }
  }
}
