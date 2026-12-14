# net

HTTPS downloads, IP addresses, DNS, routes, connectivity checks, and SSH.

## Overview

Static addresses are written to the Netplan configuration of Ubuntu; SSH keys and host entries live in the user's ~/.ssh directory.

## Index

* [net.curl.install](#netcurlinstall)
* [net.curl.download](#netcurldownload)
* [net.wget.install](#netwgetinstall)
* [net.ip.set-static](#netipset-static)
* [net.interface.default](#netinterfacedefault)
* [net.gateway.default](#netgatewaydefault)
* [net.ip.private-v4](#netipprivate-v4)
* [net.ip.private-v6](#netipprivate-v6)
* [net.ip.public](#netippublic)
* [net.dns.test](#netdnstest)
* [net.ping](#netping)
* [net.tcp.test](#nettcptest)
* [net.capture-host](#netcapture-host)
* [net.unused-port](#netunused-port)
* [net.dns.servers](#netdnsservers)
* [net.dns.manager](#netdnsmanager)
* [net.dns.use-systemd-resolved](#netdnsuse-systemd-resolved)
* [net.dns.use-network-manager](#netdnsuse-network-manager)
* [net.dns.use-google](#netdnsuse-google)
* [net.ssh.setup-directory](#netsshsetup-directory)
* [net.ssh.config.update](#netsshconfigupdate)
* [net.ssh.config.set](#netsshconfigset)
* [net.ssh.config.enable-auto-add-keys](#netsshconfigenable-auto-add-keys)
* [net.ssh.config.disable-host-key-checking](#netsshconfigdisable-host-key-checking)
* [net.ssh.key.private-files](#netsshkeyprivate-files)
* [net.ssh.key.add](#netsshkeyadd)
* [net.ssh.key.add-all](#netsshkeyadd-all)
* [net.ssh.key.add-all-private-keys](#netsshkeyadd-all-private-keys)
* [net.ssh.key.generate-rsa4096](#netsshkeygenerate-rsa4096)
* [net.ssh.key.generate-ed25519](#netsshkeygenerate-ed25519)
* [net.ssh.kill-all](#netsshkill-all)
* [net.ssh.server.versions](#netsshserverversions)
* [net.ssh.server.install](#netsshserverinstall)

### net.curl.install

Install curl when the command is missing.

macOS includes curl. If it is unavailable, Homebrew provides it; Ubuntu
and Fedora use the curl package. An existing system curl or curl-minimal
can be used as-is.

#### Example

```bash
net.curl.install
```

_Function has no arguments._

#### Exit codes

* **0**: The curl command is already available or its package was installed.
* **64**: An argument was given.
* **69**: The platform or package manager is unsupported.
* other The status of the package manager.

### net.curl.download

Download an HTTPS URL to a file, resuming interrupted transfers.

Retry up to three times. Continue from the first missing byte when the server
supports ranges and supplies a validator. Start again if the file changes or
a range cannot be used. Publish the destination only after the download is
complete. The existing destination is kept if the download fails.

#### Example

```bash
net.curl.download https://example.org/archive.tar.gz ./archive.tar.gz
```

#### Arguments

* **$1** (string): HTTPS URL.
* **$2** (string): Destination file in an existing directory.

#### Exit codes

* **0**: The file was saved.
* **64**: The argument count, URL scheme or destination is invalid.
* **69**: A required command is unavailable.
* **74**: The download or file write failed.

### net.wget.install

Install wget when the command is missing.

Homebrew, APT, or DNF installs the wget package for the current platform.

#### Example

```bash
net.wget.install
```

_Function has no arguments._

#### Exit codes

* **0**: The wget command is already available or its package was installed.
* **64**: An argument was given.
* **69**: The platform or package manager is unsupported.
* other The status of the package manager.

### net.ip.set-static

Replace one Ubuntu Netplan file with a static IPv4 configuration.

Values that are not given come from the current configuration. The new file
is generated and checked in a temporary root before it replaces the old one,
and the host name is set as well. When Netplan rejects or cannot apply the new
file, the previous file is restored and applied again.

#### Example

```bash
net.ip.set-static --interface eth0 --address 192.168.1.20 --prefix-length 24 \
  --gateway 192.168.1.1 --dns 192.168.1.1,1.1.1.1
```

#### Options

* **--interface \<INTERFACE\>**

  Network interface. Defaults to the first default route.

* **--address \<ADDRESS\>**

  IPv4 address. Defaults to the interface's primary address.

* **--prefix-length \<PREFIX_LENGTH\>**

  IPv4 prefix length. Defaults to the current value.

* **--gateway \<GATEWAY\>**

  IPv4 gateway. Defaults to the first default route.

* **--dns \<DNS_SERVERS\>**

  Comma-separated IPv4 DNS servers. Defaults to 1.1.1.1,8.8.8.8.

* **--host-name \<HOST_NAME\>**

  Host name. Defaults to the current host name.

* **--file \<FILE\>**

  Netplan file. Defaults to the only /etc/netplan YAML file; pass it when NetworkManager has written its own files there.

* **--renderer \<RENDERER\>**

  networkd or NetworkManager. Defaults to Netplan's selection.

#### Exit codes

* **0**: The configuration was applied.
* **64**: An option or value is invalid.
* **65**: Netplan rejected the generated configuration.
* **69**: The system is not Ubuntu, a required command is missing, or a default cannot be found, such as the Netplan file when /etc/netplan holds several.
* **74**: A temporary file or the Netplan file could not be written.
* **75**: Netplan could not apply the configuration, so the previous file was restored, or the host name could not be set.
* **77**: sudo is unavailable or refused the credentials.

### net.interface.default

Write the first default-route interface.

#### Example

```bash
net.ip.private-v4 "$(net.interface.default)"
```

_Function has no arguments._

#### Exit codes

* **0**: The name was written.
* **64**: An argument was given.
* **69**: No default route exists, or the routing tool is unavailable.

#### Output on stdout

* The interface name, such as eth0 or en0.

### net.gateway.default

Write the first default-route gateway.

#### Example

```bash
net.ping "$(net.gateway.default)"
```

_Function has no arguments._

#### Exit codes

* **0**: The address was written.
* **64**: An argument was given.
* **69**: No default route exists, or the routing tool is unavailable.

#### Output on stdout

* The gateway address.

### net.ip.private-v4

Write the primary RFC 1918 IPv4 address of an interface.

#### Example

```bash
net.ip.private-v4 eth0
```

#### Arguments

* **$1** (string): INTERFACE Interface name. Defaults to the interface of the default route.

#### Exit codes

* **0**: The address was written.
* **1**: The interface has no private IPv4 address.
* **64**: More than one argument was given.
* **69**: No interface was given and there is no default route, or the address tool is unavailable.

#### Output on stdout

* The address without a prefix length, such as 192.168.1.20.

### net.ip.private-v6

Write the primary unique local IPv6 address of an interface.

Only addresses in fc00::/7 are considered, in the order the operating
system lists them, after removing the excluded prefixes.

#### Example

```bash
net.ip.private-v6 en0 fe80
```

#### Arguments

* **$1** (string): INTERFACE Interface name. Defaults to the interface of the default route.
* **$2** (string): EXCLUDED_PREFIXES Comma-separated address prefixes to skip. Defaults to fe80,fda6: link-local addresses and the auxiliary ULA of the reference network.

#### Exit codes

* **0**: The address was written.
* **1**: No address remains after the exclusions.
* **64**: More than two arguments were given.
* **69**: No interface was given and there is no default route, or the address tool is unavailable.

#### Output on stdout

* The address without a prefix length.

### net.ip.public

Write the public IP address reported by ifconfig.me.

curl is preferred and wget is used when curl is missing. The response
must be one IPv4 or IPv6 address; anything else returns 74.

#### Example

```bash
net.ip.public
```

_Function has no arguments._

#### Exit codes

* **0**: The address was written.
* **64**: An argument was given.
* **69**: Neither curl nor wget is available.
* **74**: The request failed or the response is not an address.

#### Output on stdout

* One IPv4 or IPv6 address.

#### Output on stderr

* A message when neither curl nor wget is available.

### net.dns.test

Test whether a DNS name resolves.

#### Example

```bash
net.dns.test github.com || net.dns.use-google
```

#### Arguments

* **$1** (string): Host name to resolve.

#### Exit codes

* **0**: The name resolves.
* **1**: The name does not resolve.
* **64**: The name is empty, or the argument count is not one.
* **69**: Neither getent nor dscacheutil is available.

### net.ping

Send ICMP echo requests to a host.

#### Example

```bash
net.ping 192.168.1.1 1 2
```

#### Arguments

* **$1** (string): Optional host name or address. Defaults to google.com.
* **$2** (integer): Optional number of requests. Defaults to 3.
* **$3** (integer): Optional seconds to wait for each reply. Defaults to 5.

#### Exit codes

* **0**: A reply was received.
* **64**: The arguments are invalid.
* **69**: ping is unavailable or the operating system is unsupported.
* other The status of ping.

#### Output on stdout

* The output of ping.

### net.tcp.test

Test whether a TCP connection to HOST and PORT succeeds, without output.

#### Example

```bash
  net.tcp.test github.com 22 5 && git.fetch
shellcheck disable=SC2329
```

#### Arguments

* **$1** (string): Host name or address.
* **$2** (integer): TCP port.
* **$3** (integer): Optional connection timeout in seconds. Defaults to 10.

#### Exit codes

* **0**: The connection succeeded.
* **1**: The connection failed.
* **64**: The arguments are invalid.
* **69**: nc is unavailable.

### net.capture-host

Capture packets addressed to a host.

tcpdump is retried through sudo when it fails without administrator rights.

#### Example

```bash
net.capture-host 192.168.1.20 eth0
```

#### Arguments

* **$1** (string): Host name or address.
* **$2** (string): Optional interface. Defaults to any.

#### Exit codes

* **0**: The capture ended successfully.
* **64**: The argument count is not one or two.
* **69**: The capture failed and sudo is unavailable.
* **77**: sudo authentication failed.
* other The status of tcpdump.

#### Output on stdout

* The packets that tcpdump captures.

### net.unused-port

Write a TCP port number the operating system reports as unused.

A socket is bound to port 0 on the loopback address, and the port the
system assigned is written before the socket closes.

#### Example

```bash
port="$(net.unused-port)" && python3 -m http.server "${port}"
```

_Function has no arguments._

#### Exit codes

* **0**: The port was written.
* **64**: An argument was given.
* **69**: Python 3 is unavailable or the socket could not be bound.

#### Output on stdout

* The port number.

### net.dns.servers

Write the configured IPv4 and IPv6 DNS servers, one per line.

Linux uses the servers of systemd-resolved when resolvectl (systemd-resolve on
systemd 237) answers, and otherwise the nameserver lines of /etc/resolv.conf.
macOS uses scutil --dns.

#### Example

```bash
net.dns.servers
```

_Function has no arguments._

#### Exit codes

* **0**: The servers were written.
* **64**: An argument was given.
* **66**: /etc/resolv.conf cannot be read.
* **69**: The operating system is unsupported or scutil is unavailable.
* **74**: scutil failed.

#### Output on stdout

* One server address per line without duplicates.

### net.dns.manager

Write the current DNS manager: systemd-resolved, network-manager, or unknown.

#### Example

```bash
[[ "$(net.dns.manager)" == systemd-resolved ]] && resolvectl status
```

_Function has no arguments._

#### Exit codes

* **0**: The manager was written.
* **64**: An argument was given.

#### Output on stdout

* systemd-resolved, network-manager, or unknown.

### net.dns.use-systemd-resolved

Make systemd-resolved manage DNS and /etc/resolv.conf.

The previous /etc/resolv.conf is kept as a backup.

#### Example

```bash
net.dns.use-systemd-resolved
```

_Function has no arguments._

#### Exit codes

* **0**: systemd-resolved manages DNS.
* **64**: An argument was given.
* **74**: /etc/resolv.conf could not be linked.
* other The status of the service, backup, or verification step that failed.

### net.dns.use-network-manager

Make NetworkManager manage DNS and /etc/resolv.conf directly.

The previous /etc/resolv.conf is kept as a backup.

#### Example

```bash
net.dns.use-network-manager
```

_Function has no arguments._

#### Exit codes

* **0**: NetworkManager manages DNS.
* **64**: An argument was given.
* **69**: NetworkManager is unavailable.
* **74**: The configuration or link could not be written.
* other The status of the restart, backup, or verification step that failed.

### net.dns.use-google

Configure Google Public DNS while keeping the current DNS manager.

systemd-resolved receives a drop-in file, and NetworkManager receives the servers on every active connection. IPv6 servers are added only to connections with IPv6 configured.

#### Example

```bash
net.dns.use-google && net.dns.servers
```

_Function has no arguments._

#### Exit codes

* **0**: Google Public DNS is in use.
* **64**: An argument was given.
* **69**: The DNS manager is unknown or NetworkManager has no active connection.
* **74**: A configuration could not be written.
* **75**: A connection could not be reactivated.
* other The status of the restart or verification step that failed.

#### Output on stderr

* A message when the DNS manager is unknown.

### net.ssh.setup-directory

Create $HOME/.ssh and give it and its files the modes SSH expects.

Entries owned by another user are first given back to the current user
through administrator execution. Directories become 700 and files 644,
except private keys, config, and authorized_keys, which become 600. A
private key is recognized by its PEM or OpenSSH header, so no passphrase
is ever requested.

#### Example

```bash
net.ssh.setup-directory
```

_Function has no arguments._

#### Exit codes

* **0**: The directory and its files have the expected modes.
* **64**: An argument was given.
* **74**: A mode or owner could not be changed.

### net.ssh.config.update

Update one key in a marker-managed SSH Host block.

The Host block is created when missing. Only blocks written by BashStock are changed.

#### Example

```bash
net.ssh.config.update "${HOME}/.ssh/config" github.com IdentityFile '~/.ssh/github'
```

#### Arguments

* **$1** (string): SSH configuration file.
* **$2** (string): Host pattern.
* **$3** (string): Key, such as IdentityFile.
* **$4** (string): Value on one line.

#### Exit codes

* **0**: The key was written.
* **64**: The arguments are invalid.
* **65**: The file has a begin marker without an end marker, or ssh rejected the result; the file is unchanged.
* other The status of the file update.

### net.ssh.config.set

Create an SSH configuration file when necessary and update one key.

#### Example

```bash
net.ssh.config.set "${HOME}/.ssh/config" 'build-*' User builder
```

#### Arguments

* **$1** (string): SSH configuration file. It and its directory are created when missing.
* **$2** (string): Host pattern.
* **$3** (string): Key, such as User.
* **$4** (string): Value on one line.

#### Exit codes

* **0**: The key was written.
* **64**: The arguments are invalid or the file is a symbolic link.
* **66**: The path exists but is not a regular file.
* **74**: The file could not be created.
* other The status of net.ssh.config.update.

### net.ssh.config.enable-auto-add-keys

Enable AddKeysToAgent for an optional SSH Host pattern.

#### Example

```bash
net.ssh.config.enable-auto-add-keys
```

#### Arguments

* **$1** (string): Optional SSH configuration file. Defaults to $HOME/.ssh/config.
* **$2** (string): Optional Host pattern. Defaults to *.

#### Exit codes

* **0**: AddKeysToAgent is enabled.
* **64**: More than two arguments were given.
* other The status of net.ssh.config.set.

### net.ssh.config.disable-host-key-checking

Disable SSH host-key checks for an optional Host pattern.

Normal use should register the correct host key in known_hosts instead.

#### Example

```bash
net.ssh.config.disable-host-key-checking "${HOME}/.ssh/config" '192.168.56.*'
```

#### Arguments

* **$1** (string): Optional SSH configuration file. Defaults to $HOME/.ssh/config.
* **$2** (string): Optional Host pattern. Defaults to *.

#### Exit codes

* **0**: Host-key checks are disabled for the pattern.
* **64**: More than two arguments were given or the file is a symbolic link.
* **66**: The path exists but is not a regular file.
* **74**: The file could not be created.
* other The status of the file update.

### net.ssh.key.private-files

List regular files that ssh-keygen can read as private keys.

#### Example

```bash
net.ssh.key.private-files
```

#### Arguments

* **$1** (string): Optional directory. Defaults to $HOME/.ssh.

#### Exit codes

* **0**: The paths were written; none may match.
* **64**: More than one argument was given.
* **66**: The directory does not exist or is a symbolic link.
* **69**: ssh-keygen is unavailable.

#### Output on stdout

* One private key path per line.

### net.ssh.key.add

Add one private key to ssh-agent.

#### Example

```bash
net.ssh.key.add "${HOME}/.ssh/id_ed25519"
```

#### Arguments

* **$1** (string): Private key file.

#### Exit codes

* **0**: The key was added.
* **64**: The argument is not one regular file.
* **69**: ssh-add is unavailable.
* other The status of ssh-add.

### net.ssh.key.add-all

Add every detected private key in a directory to ssh-agent.

#### Example

```bash
net.ssh.key.add-all
```

#### Arguments

* **$1** (string): Optional directory. Defaults to $HOME/.ssh.

#### Exit codes

* **0**: Every key was added.
* **64**: More than one argument was given.
* **66**: The directory does not exist or is a symbolic link.
* **69**: ssh-add or ssh-keygen is unavailable.
* other The status of the last ssh-add that failed.

### net.ssh.key.add-all-private-keys

Add every detected private key in a directory to ssh-agent.

This is an alias of net.ssh.key.add-all.

#### Example

```bash
net.ssh.key.add-all-private-keys
```

#### Arguments

* **$1** (string): Optional directory. Defaults to $HOME/.ssh.

#### Exit codes

* **0**: Every key was added.
* other The status of net.ssh.key.add-all.

### net.ssh.key.generate-rsa4096

Generate a 4096-bit RSA SSH key and write its public key.

An existing key is replaced only after confirmation on the controlling
terminal; without a terminal it is kept and 73 is returned. The old key
stays in place until the new key has been generated.

#### Example

```bash
net.ssh.key.generate-rsa4096 --comment 'build server' --output "${HOME}/.ssh/build_rsa"
```

#### Options

* **--comment \<COMMENT\>**

  Key comment. Defaults to an empty comment.

* **--output \<FILE\>**

  Private key path. Defaults to $HOME/.ssh/id_rsa.

* **--passphrase-fd \<FD\>**

  File descriptor to read the passphrase from. Defaults to no passphrase.

#### Exit codes

* **0**: The key was generated.
* **64**: An option is unknown or has an invalid value.
* **66**: The passphrase could not be read.
* **69**: ssh-keygen is unavailable.
* **73**: The key exists and was kept.
* **74**: The directory or the temporary key could not be created, or the new key could not replace the old one.
* other The status of ssh-keygen.

#### Output on stdout

* The public key.

### net.ssh.key.generate-ed25519

Generate an Ed25519 SSH key and write its public key.

An existing key is replaced only after confirmation on the controlling
terminal; without a terminal it is kept and 73 is returned. The old key
stays in place until the new key has been generated.

#### Example

```bash
net.ssh.key.generate-ed25519 --comment "$(id -un)@$(hostname)" --passphrase-fd 3 3<passphrase.txt
```

#### Options

* **--comment \<COMMENT\>**

  Key comment. Defaults to an empty comment.

* **--output \<FILE\>**

  Private key path. Defaults to $HOME/.ssh/id_ed25519.

* **--passphrase-fd \<FD\>**

  File descriptor to read the passphrase from. Defaults to no passphrase.

#### Exit codes

* **0**: The key was generated.
* **64**: An option is unknown or has an invalid value.
* **66**: The passphrase could not be read.
* **69**: ssh-keygen is unavailable.
* **73**: The key exists and was kept.
* **74**: The directory or the temporary key could not be created, or the new key could not replace the old one.
* other The status of ssh-keygen.

#### Output on stdout

* The public key.

### net.ssh.kill-all

End every SSH process of the current user.

#### Example

```bash
net.ssh.kill-all
```

_Function has no arguments._

#### Exit codes

* **0**: At least one SSH process was signaled.
* **1**: No SSH process was running.
* **64**: An argument was given.
* **69**: pkill is unavailable.

### net.ssh.server.versions

Write OpenSSH server versions available to the current platform.

#### Example

```bash
net.ssh.server.versions
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **64**: An argument was given.
* **69**: The platform is unsupported.

#### Output on stdout

* OpenSSH server package versions, one per line.

### net.ssh.server.install

Install the OpenSSH server, enable it at boot, and start it.

#### Example

```bash
net.ssh.server.install
```

#### Arguments

* **$1** (string): Optional version from net.ssh.server.versions. Defaults to the newest one.

#### Exit codes

* **0**: The server is installed, enabled at boot, and running.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager or systemctl.

