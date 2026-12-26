# Chapter 5 — Host processing of IP datagrams (section 5.6)

Notes from studying *TCP/IP Illustrated, Volume 1*, section 5.6. IPv4 only.

## Questions

Try to answer these before looking at the answers below.

1. **Is this packet for me?** Which destination IPs does a host accept as its own?
2. **The "wrong" interface:** what if a packet arrives on one interface but is addressed to the IP of another?
3. **Strong and weak host models:** what does each one allow, when receiving and when sending?
4. **Why it matters:** what can go wrong with each model?
5. **Source IP:** if a host has several addresses, which one goes in the packet, and who decides?
6. **Destination IP:** if a name resolves to several addresses, which one is tried first?

## Answers

### 1. Is this packet for me?
With forwarding off, `192.168.1.85/24` does this with packets that reach `en0`:

| Destination IP | Result |
|---|---|
| `192.168.1.85` | accepted: its own address |
| `192.168.1.255` | accepted: the broadcast address of its network |
| `192.168.1.20` | dropped: someone else's address |

It also accepts `255.255.255.255`, the multicast groups it has joined, and its loopback addresses.

### 2. The "wrong" interface
A host has `en0` with `192.168.1.85` and `en1` with `10.0.0.5`. A packet for `10.0.0.5` arrives on `en0`. There are two legitimate policies:

- Accept it only if the destination IP belongs to **the interface it arrived on**. This packet is dropped.
- Accept it if the destination IP belongs to **the host**, on any interface. This packet is accepted.

What counts is the arrival interface, not the network the packet came from. A packet from `192.168.1.20` that goes through a router and arrives on `en1` is perfectly normal.

**Where I got stuck:** I said the packet is dropped because forwarding is off. Forwarding is about packets for *other* machines, and `10.0.0.5` is the host's own address, so there is nothing to forward.

### 3. Strong and weak host models
| | Receiving: checks the destination IP | Sending: checks the source IP |
|---|---|---|
| **Strong** | must belong to the arrival interface | must belong to the outgoing interface |
| **Weak** | any address of the host | any address of the host |

In the strong model an address belongs to one interface. In the weak model it belongs to the whole host.

Linux is weak by default. Windows has been strong since Vista. macOS is a **hybrid** when receiving (exercise 1).

### 4. Why it matters
**The weak model costs security.** On café Wi-Fi with a VPN connected, a Mac has `192.168.1.85` on `en0` and `10.8.0.2` on `utun4`. A file server listens only on `10.8.0.2`:

```
colleague ── VPN server (checks identity) ── tunnel ── utun4 ─┐
                                                              ├─ file server on 10.8.0.2
stranger ─────────── café Wi-Fi ───────────── en0 ────────────┘
```

The stranger sends a frame to the MAC of `en0` with the destination IP `10.8.0.2`. Under the weak model it is accepted, so the stranger reaches the server without going through the VPN. Under the strong or hybrid model it is dropped.

Listening on an address limits which *destination address* the server answers to, not which *interface* or *people* can reach it. Under the weak model that needs a firewall rule.

**The strong model costs connectivity.** Behind a load balancer, a server often has the service address on `lo` while the packets arrive on `eth0`. The strong model drops them; the weak model accepts them.

**Where I got stuck:** I thought the problem in the café was a forged source IP. The packet can have an honest source and still be a problem. The host models check an arriving packet's destination, not its source.

### 5. Source IP
By default the kernel chooses it, after the route:

1. Look up the destination in the forwarding table.
2. The entry gives the outgoing interface.
3. Use that interface's address as the source.

A program can choose the source itself by **binding** to an address, but it has to be one that works for that destination.

**Where I got stuck:** I thought a reply to `127.0.0.1` would be lost because a router wouldn't know where to send it. It wouldn't get as far as a router: `127.0.0.1` always means "this machine", so the server would send the reply to itself.

### 6. Destination IP
If a name resolves to `203.0.113.7` and `192.168.1.20`, the host `192.168.1.85/24` should prefer `192.168.1.20`: it is on the same network, so the delivery is direct. If it doesn't answer, the program should try the next address.

The book's detailed rules are mostly about IPv6, so I skimmed them.

## Exercises

The commands are for macOS. Predict first, then run.

### Exercise 1 — Which model does the Mac use for receiving?

```sh
sysctl net.inet.ip.check_interface
```

- `sysctl` reads kernel settings.
- `net.inet.ip.check_interface` controls whether an arriving packet's destination IP is checked against the interface it arrived on.

<details>
<summary>Result</summary>

```
net.inet.ip.check_interface: 1
```

I predicted `1`, meaning strong. It is actually a hybrid. From Apple's kernel source (`bsd/netinet/ip_input.c`):

| Value | Model | Drops a packet that arrives on the wrong interface |
|---|---|---|
| `0` | weak | never |
| `1` | hybrid (default) | only if its destination IP belongs to a VPN tunnel interface (`utun` or `ipsec`) |
| `2` | strong | always |

The check applies only when forwarding is off.

</details>

### Exercise 2 — Which source IP does the kernel choose?

```sh
curl -s -o /dev/null -w '%{local_ip}\n' http://1.1.1.1
```

- `-s` hides the progress output.
- `-o /dev/null` throws away the page.
- `-w '%{local_ip}\n'` prints the source IP the connection used.

<details>
<summary>Result</summary>

```
192.168.1.85
```

`1.1.1.1` matches only the default route, which leaves through `en0`, so the source is the address of `en0`.

</details>

### Exercise 3 — Choose a source IP that can't work

```sh
curl -sS -m 5 -o /dev/null -w '%{local_ip}\n' --interface 127.0.0.1 http://1.1.1.1
```

- `-sS` hides the progress output but still shows errors.
- `-m 5` gives up after 5 seconds.
- `--interface 127.0.0.1` binds to that source address.

<details>
<summary>Result</summary>

```
curl: (7) Failed to connect to 1.1.1.1 port 80 after 1 ms: Couldn't connect to server
```

It failed after 1 ms, not after the 5-second limit. The Mac refused the connection locally instead of waiting for a reply that couldn't come.

</details>

### Exercise 4 — The source IP with a VPN

Connect a VPN and run the command from exercise 2 again. Which interface and which source IP do you expect? Check the interface with `route -n get 1.1.1.1`.

<details>
<summary>Result</summary>

Not run yet.

</details>

## Lab idea: reaching a "private" address from the wrong side

**Not built yet.** This describes a Docker lab to build in `ch05/lab/` later, following `ch02/lab/`. The routing lab described in [the IP forwarding notes](ch05-ip-forwarding.md) belongs in the same folder, so the two can share one `up.sh`.

Three containers on two networks:

```
stranger ── "café" 192.168.50.0/24 ── host ── "VPN" 10.8.0.0/24 ── colleague
```

| Container | Café address | VPN address |
|---|---|---|
| `stranger` | `192.168.50.20` | none |
| `host` | `192.168.50.85` | `10.8.0.2` |
| `colleague` | none | `10.8.0.3` |

The "VPN" is a plain second network. There is no real tunnel, but the host models only care about which interface a packet arrives on.

| Stage | What to do | What it shows |
|---|---|---|
| 1. Normal access | On `host`, start a web server listening only on `10.8.0.2`. Fetch a page from `colleague`, then from `stranger` | The colleague gets it. The stranger gets a local error, because it has no route to `10.8.0.0/24` |
| 2. The wrong side | On `stranger`, add a route to `10.8.0.2` through `192.168.50.85`, then fetch the page again | It works, with forwarding off on `host`: Linux uses the weak model, so the address belongs to the whole host |
| 3. Watch the packets | Repeat stage 2 while capturing on `host`'s café interface (`tcpdump -e -n`) | The request has `host`'s café MAC but the destination IP `10.8.0.2`. The reply leaves through the café interface with the source IP `10.8.0.2`, which is the weak model when sending |
| 4. Act like the strong model | On `host`, add a firewall rule that drops packets for `10.8.0.2` unless they arrive on the VPN interface or `lo`. Fetch from both sides again | The stranger times out and the colleague still gets the page |

Points to check when building the lab:

- Set `net.ipv4.ip_forward=0` explicitly on `host`. Otherwise stage 2 doesn't prove that the packet was accepted rather than forwarded.
- Remove Docker's own default routes, as `ch02/lab/up.sh` does, or `stranger` won't fail locally in stage 1.
- Docker decides which interface is `eth0` and which is `eth1`, so find them with `ip addr` instead of assuming.
- `host` and `stranger` need the `NET_ADMIN` capability, for the firewall rule and the route.
- The firewall rule must allow `lo`, or `host` can't reach its own server at `10.8.0.2`.
- If a real VPN on the Mac uses `10.8.0.0/24`, choose another network.
- The image needs `nft`, `curl` and a small web server, as well as `ip` and `tcpdump`.
