# Chapter 5 — IP forwarding (section 5.4)

Notes from studying *TCP/IP Illustrated, Volume 1*, section 5.4. IPv4 only.

## Questions

Try to answer these before looking at the answers below.

1. **The decision:** when a host has a packet to send, what are its two basic choices?
2. **The forwarding table:** what does each entry contain, and where do the entries come from?
3. **Longest-prefix match:** if several entries match a destination, which one wins, and why?
4. **Default route:** how does one entry cover the whole Internet?
5. **Direct and indirect delivery:** at each hop, which addresses change and which stay the same?
6. **Host or router:** what does a machine do with a packet that isn't addressed to it?
7. **Reading a real table:** how do you predict your Mac's choice, then check it?
8. **No match:** what happens when no entry fits?
9. **Scale:** why don't Internet routers need an entry for every host?

## Answers

### 1. The decision
Deliver directly, or hand the packet to a router. From `192.168.1.85/24`:

| Packet to | Destination MAC in the frame |
|---|---|
| `192.168.1.20` (same network) | that machine's |
| `1.1.1.1` (another network) | the router's; the destination IP stays `1.1.1.1` |

The destination IP and the mask decide which one it is.

### 2. The forwarding table
Both choices come from entries in one table, checked for every packet:

| Destination | Mask | Gateway | Interface |
|---|---|---|---|
| `127.0.0.0` | `/8` | none, direct | `lo0` |
| `192.168.1.0` | `/24` | none, direct | `en0` |
| `0.0.0.0` | `/0` | `192.168.1.1` | `en0` |

Destination and mask say whether the entry applies. Gateway and interface say what to do with the packet. An entry holds only the **next hop**, never the full path.

Entries come from:

- the interface's own address and mask
- DHCP, which supplies the default gateway
- static routes, added by hand or by software such as a VPN client
- routing protocols (OSPF, BGP), on routers

Building the table is **routing**; using it for each packet is **forwarding**.

### 3. Longest-prefix match
1. Keep only the entries that **match completely**: the destination IP with the entry's mask applied equals the entry's destination.
2. Among those, use the one with the **longest mask**, because it is the most specific.

The order of the entries doesn't matter. For a packet to `10.20.5.9`:

| Destination | Gateway | Matches? |
|---|---|---|
| `0.0.0.0/0` | `192.168.1.1` | yes |
| `10.0.0.0/8` | `10.8.0.1` | yes |
| `10.20.0.0/16` | `10.8.0.2` | **yes, and the longest** |
| `10.20.4.0/24` | `10.8.0.3` | no: the mask gives `10.20.5.0` |

**Where I got stuck:**
- I thought `0.0.0.0/0` was only tried when the other entries failed. It always matches; it just loses to anything longer.
- I thought "longest" meant the most leading bits in common with the destination. `10.20.4.0/24` has 23 bits in common with `10.20.5.9`, but it doesn't match, so they count for nothing.
- I made the same mistake with my real table, choosing `192.168.1.1/32` for `192.168.1.20`. A `/32` matches one address only.

### 4. Default route
`0.0.0.0/0` checks no bits, so it matches every address. It is the shortest prefix possible, so it is used only when nothing longer matches.

### 5. Direct and indirect delivery
```
Mac ──link 1── Router 1 ──link 2── Router 2 ──link 3── Server S
```

| | Link 1 | Link 2 | Link 3 |
|---|---|---|---|
| Source MAC | Mac | Router 1 | Router 2 |
| Destination MAC | Router 1 | Router 2 | S |
| Source IP | Mac | Mac | Mac |
| Destination IP | S | S | S |
| Delivery | indirect | indirect | direct |

The MACs change on every link and the IPs stay the same (without NAT). A router has a different MAC on each interface.

**Where I got stuck:** I said the mask tells Router 2 that the delivery is direct. Every entry has a mask. What shows it is that the entry has **no gateway**, so Router 2 uses ARP for S itself.

### 6. Host or router
A packet arrives with the machine's own MAC but someone else's IP:

- A **host** drops it.
- A **router** lowers the TTL, looks up the destination, updates the header checksum and sends the packet in a new frame to the next hop.

The difference is one setting, **IP forwarding**.

This happens when the sender believes the machine is its next hop: a wrong gateway setting, ARP spoofing (the attacker turns forwarding on so nobody notices), or Internet Sharing.

### 7. Reading a real table
See exercises 2 and 3. In macOS's `netstat -rn`:

- `default` is `0.0.0.0/0`, and `192.168.1` is `192.168.1.0/24`.
- `link#14` as the gateway means no router: the network is directly on that interface.
- Flags: `U` is up, `G` goes through a gateway, `H` matches a single host.
- ARP results are stored in the same table, so some gateways are MAC addresses.

A packet to the Mac's own address uses `lo0`, not `en0`: it never goes onto the link.

### 8. No match
| Where the route is missing | What you see |
|---|---|
| On your own machine | an immediate local error; nothing is sent |
| On a router along the path | an ICMP Destination Unreachable from that router, or a timeout if it doesn't send one |

### 9. Scale
Networks that share a next hop can be **aggregated** into one entry. These four, all through the same router:

| Network | Third number |
|---|---|
| `10.1.0.0/24` | `00000000` |
| `10.1.1.0/24` | `00000001` |
| `10.1.2.0/24` | `00000010` |
| `10.1.3.0/24` | `00000011` |

have the first 6 bits of the third number in common. 8 + 8 + 6 = 22, so `10.1.0.0/22` replaces them.

**Where I got stuck:** I first answered `/16`. It covers the four, but also 252 other `/24` networks that the router may not be able to reach.

## Exercises

The commands are for macOS. Predict first, then run.

### Exercise 1 — Is the Mac a host or a router?

```sh
sysctl net.inet.ip.forwarding
```

- `sysctl` reads kernel settings.
- `net.inet.ip.forwarding` is the setting for IPv4 forwarding: `0` is off, `1` is on.

<details>
<summary>Result</summary>

```
net.inet.ip.forwarding: 0
```

Forwarding is off, so the Mac is a host.

</details>

### Exercise 2 — Read the forwarding table

```sh
netstat -rn -f inet
```

- `-r` prints the routing table.
- `-n` shows numbers instead of names.
- `-f inet` limits it to IPv4.

What are the gateway and interface of the `default` entry? Which entries go through a router?

<details>
<summary>Result</summary>

```
Destination        Gateway            Flags               Netif Expire
default            192.168.1.1        UGScg                 en0
127                127.0.0.1          UCS                   lo0
127.0.0.1          127.0.0.1          UH                    lo0
169.254            link#14            UCS                   en0      !
192.168.1          link#14            UCS                   en0      !
192.168.1.1/32     link#14            UCS                   en0      !
192.168.1.1        2c:96:82:8c:c3:d0  UHLWIir               en0   1160
192.168.1.85/32    link#14            UCS                   en0      !
192.168.1.85       9a:5a:b6:ed:87:9d  UHLWI                 lo0
192.168.1.255      ff:ff:ff:ff:ff:ff  UHLWbI                en0      !
224.0.0/4          link#14            UmCS                  en0      !
224.0.0.251        1:0:5e:0:0:fb      UHmLWI                en0
239.255.255.250    1:0:5e:7f:ff:fa    UHmLWI                en0
255.255.255.255/32 link#14            UCS                   en0      !
```

`default` goes to `192.168.1.1` through `en0`. It is the only entry with the `G` flag, so the only one that uses a router.

</details>

### Exercise 3 — Predict the route, then ask the system

Use the table above to predict the entry and interface for each address.

```sh
for ip in 1.1.1.1 192.168.1.20 192.168.1.85; do route -n get $ip; done
```

- `for ... do ... done` runs the command once for each address.
- `route get` shows the route the system would choose, without sending anything.
- `-n` shows numbers instead of names.

<details>
<summary>Result</summary>

```
   route to: 1.1.1.1
destination: default
       mask: default
    gateway: 192.168.1.1
  interface: en0
      flags: <UP,GATEWAY,DONE,STATIC,PRCLONING,GLOBAL>

   route to: 192.168.1.20
destination: 192.168.1.0
       mask: 255.255.255.0
  interface: en0
      flags: <UP,DONE,CLONING,STATIC>

   route to: 192.168.1.85
destination: 192.168.1.85
  interface: lo0
      flags: <UP,HOST,DONE,LLINFO,WASCLONED,LOCAL,IFSCOPE,IFREF>
```

(The lines with the MTU and other counters are left out.)

- `1.1.1.1` matches only `default`.
- `192.168.1.20` matches `default` and `192.168.1.0/24`; the `/24` wins. There is no gateway, so the delivery is direct.
- `192.168.1.85` is the Mac itself, so it uses `lo0`. The MTU there was 16384, against 1500 on `en0`.

</details>

### Exercise 4 — Aggregate another set

Which single entry covers exactly `10.1.4.0/24`, `10.1.5.0/24`, `10.1.6.0/24` and `10.1.7.0/24`? What if `10.1.7.0/24` moves to a different router?

<details>
<summary>Result</summary>

Not run yet.

</details>

## Lab idea: static routes and a routing loop

**Not built yet.** This describes a Docker lab to build in `ch05/lab/` later, following `ch02/lab/`.

Four containers on three networks:

```
client ── router 1 ── router 2 ── server
```

Stage 3 of the `ch02` lab already has a single router. This one needs two, so that a next hop can be another router and a loop can form between them.

| Stage | What to do | What it shows |
|---|---|---|
| 1. No routes | Ping the server from the client | An immediate local error: the client has no matching entry |
| 2. Static routes | Add routes one machine at a time (`ip route add`), checking each with `ip route get` and pinging after each one | Every machine on the path needs a matching entry, and the server needs one for the way back |
| 3. Follow the packet | Capture the same ping on all three links (`tcpdump -e`), then run `traceroute` | The MACs change on each link, the IPs don't, and the TTL drops by 1 at each router |
| 4. Forwarding off | Turn IP forwarding off on router 1 and ping again | The routes are correct, but the packet arrives at router 1 and goes no further |
| 5. Longest prefix | On router 1, add a `/32` route for the server with a next hop that doesn't exist | The wrong but more specific entry beats the correct `/24` |
| 6. Loop | Make each router the other's default gateway, then ping an address that doesn't exist | The same packet bounces between them until the TTL reaches 0, and the client gets Time Exceeded |

Points to check when building the lab:

- Set `net.ipv4.ip_forward` explicitly on every container instead of relying on Docker's default.
- `/proc/sys` is normally read-only inside a container, so stage 4 may need router 1 to be created again with `--sysctl net.ipv4.ip_forward=0`.
- Reverse path filtering (`rp_filter`) can drop the looping packets in stage 6, because they come back through an unexpected interface. Turn it off on both routers.
- Remove Docker's own default routes, as `ch02/lab/up.sh` does, or stage 1 won't fail locally.
- The image needs `traceroute` as well as `ip`, `ping` and `tcpdump`.
