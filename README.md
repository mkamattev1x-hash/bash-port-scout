# bash-port-scout

`bash-port-scout` is a tiny Bash CLI for checking a short list of TCP ports on
localhost or another host. It uses Bash's `/dev/tcp` redirection when scanning
for real, and includes a demo mode for deterministic output without touching the
network.

## Usage

```sh
./port_scout.sh --demo
./port_scout.sh --ports 22,80,443,8000
./port_scout.sh --host 127.0.0.1 --ports "3000 5000 8080" --timeout 2
./port_scout.sh --demo --quiet --ports 22,80,8000
```

Default ports:

```text
22,80,443,3000,5000,8000,8080
```

Example demo output:

```text
Port Scout 0.1.0
Target: 127.0.0.1
PORT     STATUS    NOTE
----     ------    ----
22       open      accepting TCP connections
80       closed    no listener responded
443      closed    no listener responded
3000     closed    no listener responded
5000     closed    no listener responded
8000     open      accepting TCP connections
8080     closed    no listener responded
```

## Notes

- Real scans require Bash with `/dev/tcp` support.
- If `timeout` is installed, each port probe is bounded by `--timeout`.
- Without `timeout`, closed or filtered ports may wait on the shell's TCP
  connect behavior.
- The tool is intended for small, known port lists, not wide network scans.
