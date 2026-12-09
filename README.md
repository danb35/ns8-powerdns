# ns8-powerdns

An authoritative DNS server for [NethServer 8](https://github.com/NethServer/ns8-core), built on
[PowerDNS Authoritative](https://doc.powerdns.com/authoritative/). It hosts zones, signs them with
DNSSEC, and replicates them to secondary instances on other nodes of the cluster and, if you
choose, to secondary servers outside it, such as a provider's secondary DNS service.

It works on its own, with a basic Records page, and is designed to be driven by
[ns8-dnshelper](https://github.com/danb35/ns8-dnshelper) 0.5.0 or later, which adopts its zones
automatically.

**Administering it?** The [user guide](docs/USER-GUIDE.md) explains setting up the primary and its
secondaries, adding zones, and what to enter at your registrar: name servers, glue records and the
DS record, and in which order when moving a live domain.

The server is authoritative only. It never recurses or forwards, so it cannot be an open resolver;
LAN name resolution stays with dnsmasq or the Samba DC.

See [DESIGN.md](DESIGN.md) for the design and [docs/VERIFY.md](docs/VERIFY.md) for what was verified
and how, including where testing changed the design.

## Install

### From the Software center (recommended)

powerdns is published in [NethForge](https://github.com/NethServer/ns8-nethforge), the NethServer
community's software repository. Every NS8 cluster already has the repository, but it is disabled by
default, so enable it once:

1. In the cluster admin UI, open **Settings → Software repositories**, open the menu on the
   `nethforge` row and choose **Enable**.
2. Open the **Software center**, find **powerdns**, and click **Install**. It needs NS8 core
   3.18.0 or later. Install it on the node
   that will hold the primary, then again on each node that will hold a secondary.

Or enable the repository from a shell on the leader node:

    api-cli run alter-repository --data '{"name":"nethforge","status":true}'

With the repository enabled, new releases are offered as updates in the Software center like any
other app. NethForge rebuilds its index several times a day, so a release can take some hours to
appear.

[dnshelper](https://github.com/danb35/ns8-dnshelper), which adopts the zones, is in NethForge too:
install version 0.5.0 or later.

**If you installed from `danb35.github.io/ns8-repomd`:** powerdns is no longer listed there. Your
instances keep running and need no reinstall; enable NethForge as above and they are offered updates
again, because NS8 matches an installed module to a repository by its image
(`ghcr.io/danb35/powerdns`). Keep the old repository only if you use another module that is still
published there.

### From the command line

    add-module ghcr.io/danb35/powerdns:latest 1

The output names the instance, for example `powerdns1`. At most one instance runs per node, because
two would compete for port 53.

## Configure

Each instance is either the cluster's only **primary** or a **secondary** of it. The role cannot be
changed later: remove the instance and install it again.

`configure-module` takes:

- `role`: `primary` or `secondary`;
- `ns_name`: the public host name this instance answers as, such as `ns1.example.com`;
- `advertise`: whether to list this instance in the apex NS of every zone (default `true`);
- `listen_addresses`: node addresses to serve DNS on. The cluster VPN address is always added;
- `hostmaster`: the SOA contact, required on a primary;
- `soa_refresh`, `soa_retry`, `soa_expire`, `soa_minimum`: module-wide SOA timers, in seconds;
- `primary`: on a secondary, the module UUID of the primary (`get-configuration` lists it).

Install and configure the primary first:

    api-cli run module/powerdns1/get-configuration
    api-cli run module/powerdns1/configure-module --data '{"role":"primary","ns_name":"ns1.example.com","hostmaster":"hostmaster@example.com","listen_addresses":["192.0.2.1"]}'

`get-configuration` reports whether port 53 is free on each address. Samba DC, dnsmasq, Pi-hole and
AdGuard Home may already hold it. Zones are managed from the UI or with `add-zone`, `update-zone` and
`remove-zone`:

    api-cli run module/powerdns1/add-zone --data '{"zone":"example.com","dnssec":true}'
    api-cli run module/powerdns1/get-zone --data '{"zone":"example.com"}'

`get-zone` returns what the registrar needs: the name servers, which of them need glue records and
their addresses, and, for a signed zone, the DS and DNSKEY records. `add-zone` also lists the glue.
Once the registrar has them, `check-delegation` compares what the parent zone publishes with what the
zone needs:

    api-cli run module/powerdns1/check-delegation --data '{"zone":"example.com"}'

The [user guide](docs/USER-GUIDE.md#at-the-registrar) explains each entry.

## Replication

A new secondary registers with the primary and receives its own TSIG key. It learns the zones from a
catalog zone (RFC 9432), so new and removed zones reach it without any action. Transfers need that key,
and replication to secondaries in the cluster travels over the cluster VPN.

A record change reaches the secondaries within about ten seconds. A new zone takes up to a minute
more, because a timer on the secondary gives each new zone its transfer key.

If a secondary was removed while the primary was unreachable, remove its entry from the Replication
page.

Secondaries outside the cluster, such as a provider's secondary DNS service, are added by hand on the
Replication page, or with `add-external-secondary`. Each one is given all zones or a chosen list,
and transfers with a TSIG key, or by source address for providers that cannot use TSIG; those
addresses are the only ones allowed to transfer without a key. External secondaries never receive
the catalog. Their transfers cross the internet, unencrypted. The
[user guide](docs/USER-GUIDE.md#external-secondaries) explains the privacy and security trade-offs.

    api-cli run module/powerdns1/add-external-secondary --data '{"name":"Provider","notify":["203.0.113.53"],"ns_names":["ns1.provider.example"],"zones":["example.com"]}'

## Backup, clone and move

A primary's backup holds a consistent copy of the database, including the DNSSEC keys, so the DS at
the registrar stays valid after a restore. It also holds the external secondaries and their keys.
A secondary's backup holds its configuration only, and it transfers its zones again.

A clone or restore of a primary starts in **standby** while another primary exists: it serves its
zones but takes no changes. It takes over within a minute of the other primary being removed, which is
also how a move works. Secondaries and dnshelper then follow it by themselves.

## Internals

For support and maintenance. [DESIGN.md](DESIGN.md) gives the reasons behind each of these.

### Services

- `powerdns.service` runs the `pdns-auth-50` container with host networking. The container is
  rootless (it runs as the module's own Unix user), and it can bind port 53 because NS8 sets
  `ip_unprivileged_port_start=23`. Before each start, `render-config` writes `pdns.conf` and
  `init-db` creates or upgrades the database.
- `powerdns-reconcile.timer` runs `bin/reconcile` every minute. On a secondary it gives each new
  catalog zone its transfer key. On a primary copy in standby it takes over once no other primary
  is left. A primary with nothing to wait for stops this timer and uses
  `powerdns-reconcile-hourly.timer` instead, until `powerdns.service` next starts.

The PowerDNS HTTP API listens at the TCP port NS8 assigns (`TCP_PORT`) and needs the API key. On a
primary it listens on the cluster VPN address and accepts the cluster network, because dnshelper calls
it directly and may run on another node. `get-provider-config` gives the key to dnshelper instances
only; run with `api-cli` as root on a node it is refused, because that call carries no user name.
The key is in `state/passwords.env`. On a secondary the API listens on 127.0.0.1 only.

### Files in `state/`

| Path | Contents | Backed up |
|---|---|---|
| `environment` | Settings (below) | yes, by the core |
| `passwords.env` | The API key and, on a secondary, its TSIG key; mode 0600 | yes |
| `pdns/pdns.sqlite3` | The live database: zones, records, DNSSEC keys, TSIG keys | no; as `pdns.sqlite3.backup` |
| `pdns.sqlite3.backup` | A consistent copy, written by `module-dump-state` before each backup; empty on a secondary | yes |
| `peers.json` | On a primary, the registered and external secondaries | yes |
| `pdns.conf` | Rendered at each start | no |
| `standby` | Present while a primary copy waits for the other primary to go | no |
| `copy-pending` | Present after a clone or restore until it has checked for the original | no |
| `soa-edit-applied` | Marks that the SOA-EDIT fix has run, so a restore checks again | no |

There are no Podman volumes. Everything is under `state/`.

### Environment variables

Set with `configure-module` and kept in `state/environment`. None of them is secret.

| Variable | Meaning |
|---|---|
| `POWERDNS_ROLE` | `primary` or `secondary`; fixed after the first configuration |
| `NS_NAME` | The public host name this instance answers as |
| `ADVERTISE` | `true` to list this instance in the apex NS of every zone |
| `LISTEN_ADDRESSES` | Comma-separated node addresses to serve DNS on; the VPN address is added at each start, and addresses the node no longer has are skipped |
| `HOSTMASTER` | The SOA contact (primary) |
| `SOA_REFRESH`, `SOA_RETRY`, `SOA_EXPIRE`, `SOA_MINIMUM` | Module-wide SOA timers, in seconds |
| `PRIMARY_MODULE_UUID`, `PRIMARY_ADDRESS` | The primary a secondary follows, and its VPN address |
| `CATALOG_NAME` | The catalog zone that carries the zone list to secondaries |

### Maintenance

- Logs: the System logs card on the Status page, or `journalctl _UID=$(id -u powerdns1)` on the
  node.
- To query the server directly: `runagent -m powerdns1 podman exec powerdns pdnsutil list-all-zones`.
- Change records through the UI, the actions or dnshelper, not with `pdnsutil` on a secondary: a
  secondary's zones are overwritten by the next transfer.

## Uninstall

    remove-module --no-preserve powerdns1

Removing a primary leaves its secondaries serving the last copy of the zones.

## Development

Python unit and live tests, against real PowerDNS servers in Docker:

```bash
python3 -m unittest discover -s tests/unit -v
```

The end-to-end suite is in `tests/powerdns.robot`, with the NS8 standard
[testing infrastructure](https://github.com/NethServer/ns8-github-actions/blob/v1/README.md#running-tests-locally).
Its `ui`-tagged cases take screenshots of every page. They run when `ui/` or `build-images.sh` changes,
which includes Renovate's pull requests, or on demand with the `ui_tests` input of the "Test module"
workflow. On a pull request the images go to the `ci-screenshots` branch and are linked from a comment;
otherwise they are in the run's artifacts.

Releases: tags are plain semver without a `v`, annotated, on a commit whose checks all passed.
NethForge lists a new tag from `ghcr.io/danb35/powerdns` at its next scheduled build.

## UI translation

Edit only `ui/public/i18n/en/translation.json`. Other languages are translated with
[Weblate](https://hosted.weblate.org/projects/ns8/).

## Author

[Dan Brown](https://community.nethserver.org/u/dan)
