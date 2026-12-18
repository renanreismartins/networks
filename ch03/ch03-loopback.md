# Chapter 3 — Loopback (section 3.7)

Notes from studying *TCP/IP Illustrated, Volume 1*, section 3.7. IPv4 only.

## Questions

Try to answer these before looking at the answers below.

1. **Purpose:** why would a host need to send IP traffic to itself?
2. **A virtual interface:** what does `lo0` have in common with `en0`, and what is it missing?
3. **Addresses:** which IPv4 addresses are reserved for loopback, and how many are there? What does the name `localhost` add?
4. **Path through the stack:** how far down does a loopback packet go before it turns around, and which layers still do their work?
5. **Scope:** what should happen if a packet with a `127.x.x.x` address shows up on a real network?
6. **Your own non-loopback IP:** if your machine is `192.168.1.85` and you ping `192.168.1.85`, which interface carries the packet?
7. **Binding:** what is the difference between a server listening on `127.0.0.1` and one listening on `0.0.0.0`?
8. **MTU:** why can loopback's MTU be so much larger than Ethernet's, and what is the benefit?

## Answers

### 1. Purpose
Programs on the same machine can talk using the same TCP/IP code they would use across a network. Only the address changes.

Local programs can also exchange data through files or pipes (`ls | grep txt` uses a pipe, not TCP/IP), but then an app would need one version of its code for local and another for remote.

### 2. A virtual interface
Both have IP addresses (`inet`). `lo0` has no MAC address (`ether`), because there is no hardware and no neighbour that needs to find it.

A MAC only identifies a device to others on the **same local link**, not across networks.

Names are just labels: `en0` is the first Ethernet-style interface (often Wi-Fi on a Mac), `lo0` is the first loopback. Linux calls loopback `lo`.

### 3. Addresses
The whole `127.0.0.0/8` block is reserved:

- The mask `0xff000000` is hex for `255.0.0.0`, which is `/8`. Each pair of hex digits is one octet.
- The first octet (`127`) is fixed and the other three vary.
- Range: `127.0.0.0` to `127.255.255.255`
- 32 − 8 = 24 free bits → 2^24 = 16,777,216 addresses

`localhost` is a name that `/etc/hosts` maps to `127.0.0.1`, so no DNS server has to be asked.

The IPv6 loopback address is `::1`.

### 4. Path through the stack
IP hands the packet to the loopback driver, which sits where the link layer would be. The driver passes it straight back up to IP.

| Still happens | Does not happen |
|---|---|
| TCP three-way handshake | ARP (there is no MAC to look up) |
| IP header | Electrical or radio signals |

### 5. Scope
It should be discarded. `127.0.0.1` always means "this machine" to whoever reads it, and a genuine loopback packet never travels over a cable. One that arrives from the network is a mistake or forged.

Forged ones matter because programs often trust traffic from `127.0.0.1` as local.

### 6. Your own non-loopback IP
Loopback (`lo0`), not `en0`. The OS sees that the destination is one of its own addresses and delivers the packet locally.

**When debugging:** capture traffic from a machine to itself on loopback, even when it uses the "real" IP.

### 7. Binding
- `127.0.0.1`: accepts only requests sent to that address, so only from the same machine.
- `0.0.0.0`: a wildcard meaning "all of this machine's IPv4 addresses", on any interface. Other machines can connect, unless a firewall blocks them.

The OS matches the packet's **destination address** against the address the server is bound to. Arriving through `lo0` is not enough.

### 8. MTU
The 1500-byte limit belongs to Ethernet. Loopback packets never become Ethernet frames, they are only copied in memory, so the OS can choose a bigger size (16384 on macOS).

Bigger packets mean fewer packets, and so less CPU work, because each one needs its own headers and its own trip through the stack.

## Exercises

The commands are for macOS. Predict first, then run.

### Exercise 1 — Compare the interfaces

```sh
ifconfig lo0; ifconfig en0
```

What do both have? What does only `en0` have, and why?

<details>
<summary>Result</summary>

Both have `inet`. Only `en0` has `ether` (a MAC address), because other devices on the link need it to find this machine. `lo0` only talks to itself.

</details>

### Exercise 2 — Read the netmask

`lo0` shows `inet 127.0.0.1 netmask 0xff000000`. What is the mask in dotted decimal, what is the prefix length, and what range does it cover?

<details>
<summary>Result</summary>

`ff.00.00.00` = `255.0.0.0` = `/8`. The full block is `127.0.0.0` to `127.255.255.255`.

</details>

### Exercise 3 — Where `localhost` comes from

```sh
grep localhost /etc/hosts
```

Does `ping localhost` need a DNS server?

<details>
<summary>Result</summary>

No. The hosts file already maps `localhost` to `127.0.0.1`.

</details>

### Exercise 4 — Ping your own IP

Find your address, then capture on loopback in one terminal and ping from another:

```sh
ipconfig getifaddr en0
sudo tcpdump -ni lo0 icmp
ping -c 3 <your address>
```

Repeat the ping while capturing on `en0`:

```sh
sudo tcpdump -ni en0 icmp and host <your address>
```

Which capture shows the packets?

<details>
<summary>Result</summary>

Only the `lo0` capture:

```
IP 192.168.1.85 > 192.168.1.85: ICMP echo request, id 4964, seq 0, length 64
IP 192.168.1.85 > 192.168.1.85: ICMP echo reply, id 4964, seq 0, length 64
```

The `en0` capture stays empty. tcpdump does not print the interface here; you know it from `-i`.

</details>

### Exercise 5 — Bind a server

Use an empty folder, so the server shares nothing:

```sh
mkdir -p /tmp/bindtest && cd /tmp/bindtest
python3 -m http.server 8000 --bind 127.0.0.1
```

Which of these work?

- a) `curl http://127.0.0.1:8000` from the Mac
- b) `curl http://<your address>:8000` from the Mac
- c) `http://<your address>:8000` from a phone on the same Wi-Fi

Stop the server (Ctrl+C), start it with `--bind 0.0.0.0` and try again. Stop it when you are done.

<details>
<summary>Result</summary>

| Bound to | a) | b) | c) |
|---|---|---|---|
| `127.0.0.1` | works | refused | fails |
| `0.0.0.0` | works | works | works |

</details>

### Exercise 6 — Compare the MTUs

```sh
ifconfig lo0 | grep mtu
ifconfig en0 | grep mtu
```

Ignoring headers, how many packets does it take to send 16,000 bytes on each interface?

<details>
<summary>Result</summary>

`packets = total bytes ÷ MTU, rounded up`

- `en0` (1500): 16,000 ÷ 1500 = 10.67 → **11 packets**
- `lo0` (16384): **1 packet**

</details>
