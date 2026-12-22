# Chapter 3 — Tunneling basics (section 3.9)

Notes from studying *TCP/IP Illustrated, Volume 1*, section 3.9. IPv4 only. VXLAN and WireGuard are not in the book's section; they are here because cloud networks and modern VPNs use them.

## Questions

Try to answer these before looking at the answers below.

1. **Purpose:** what problem does a tunnel solve that ordinary routing doesn't?
2. **Encapsulation:** what does a tunneled packet look like on the wire, and how does this differ from normal layering?
3. **Inner and outer addresses:** which addresses do the routers in the middle look at, and who are the outer addresses?
4. **The tunnel as an interface:** how does a host decide which packets go into the tunnel?
5. **Tunnel types:** what is the difference between carrying IP packets (IP-in-IP, GRE) and carrying whole Ethernet frames (VXLAN)?
6. **MTU:** what does the extra header do to the packet size that fits?
7. **Security:** does putting a packet inside another packet make it private?
8. **PPTP, L2TP and unidirectional links:** what were they for?

## Answers

The examples use two offices connected only through the public Internet:

```
Office A                                            Office B
10.1.0.5 ── router A ──── router X ──── router B ── 10.2.0.7
         203.0.113.1     (Internet)     198.51.100.1
```

### 1. Purpose
`10.2.0.7` is a private address. Internet routers have no route for it, so they drop a plain packet sent to it. Thousands of networks reuse the same private ranges, so there couldn't be one correct route anyway.

A tunnel wraps the whole packet inside another one that the Internet *can* deliver. The two private networks then behave as if a direct link connected them.

**Where I got stuck:** I assumed the packet had a public IP as its destination. The packet from `10.1.0.5` to `10.2.0.7` doesn't contain router B's public address anywhere.

### 2. Encapsulation

```
[ 203.0.113.1 → 198.51.100.1 | protocol 4 ][ 10.1.0.5 → 10.2.0.7 | data ]
              outer header                         original packet
```

- **Normal layering:** each layer carries data from the layer above.
- **Tunneling:** a layer carries data from the **same layer** (IP in IP) or a **lower one** (Ethernet frames inside UDP).

The receiver knows what is inside from the IP header's Protocol field (demultiplexing, chapter 1):

| Layer | Field | Examples |
|---|---|---|
| Ethernet | EtherType | `0x0800` = IPv4, `0x0806` = ARP |
| IP | Protocol (8 bits) | 1 = ICMP, 4 = IP-in-IP, 6 = TCP, 17 = UDP, 47 = GRE |
| TCP/UDP | Destination port | 443 = HTTPS |

#### Does the router need to be configured, and who reads the payload?

Yes, **router B must be configured for the tunnel**, and so must router A. The routers in between need nothing. A tunnel endpoint doesn't have to be a router, either: with a VPN app, your laptop is one endpoint and the company's VPN server is the other.

You're also right that the computer `10.2.0.7` reads the payload. Router B only removes the outer header, because there are two different destinations:

- **Outer:** `198.51.100.1`, which is router B itself. The packet is addressed to it, so it opens it.
- **Inner:** `10.2.0.7`, the computer. Router B forwards this packet without reading its data.

"Hands the contents back to IP" means that router B's IP code runs **twice**:

1. **First pass, outer packet:** "The destination is me, and the protocol is 4, so there's an IP packet inside." It removes the outer header.
2. **Second pass, inner packet:** it treats this as if it had just arrived. "The destination is `10.2.0.7`. That's not me, but it's on my office network, so I forward it."

```
arrives at router B:  [ 203.0.113.1 → 198.51.100.1 ][ 10.1.0.5 → 10.2.0.7 | data ]
leaves router B:                                    [ 10.1.0.5 → 10.2.0.7 | data ]
```

The computer receives an ordinary packet and can't tell that there was a tunnel. If router B weren't configured for the tunnel, it would normally discard the packet at step 1.

### 3. Inner and outer addresses
The outer addresses are the two **tunnel endpoints**.

| Router | Uses the outer address | Uses the inner address |
|---|---|---|
| A (entrance) | writes it | yes, to choose the tunnel |
| X (middle) | yes, to forward | no |
| B (exit) | yes, sees it's the destination | yes, to deliver |

Only the middle routers don't need to know that `10.2.0.7` exists. Router B does.

### 4. The tunnel as an interface
The tunnel is a virtual interface, and ordinary routes point at it. Router A's table:

| Destination | Send out of interface |
|---|---|
| `10.1.0.0/24` | `eth0` (office A network) |
| `10.2.0.0/24` | `tun0` (tunnel) |
| `0.0.0.0/0` | `eth1` (Internet) |

`10.2.0.7` matches the last two rows, and the longest prefix wins, so it goes into the tunnel. `8.8.8.8` matches only the default.

**Where I got stuck:** I expected a tunnel interface to have a MAC address, to find the final computer. It doesn't: the IP address does that job. A MAC only identifies a device to neighbours on the same local link, and a tunnel has exactly two ends, so there is no neighbour to choose.

```
packet → tun0 (adds outer IP header) → eth1 (adds Ethernet header) → cable
```

### 5. Tunnel types

| Type | Carries | Behaves like | Typical use |
|---|---|---|---|
| IP-in-IP | IPv4 packets only | a cable between two routers | simple site-to-site links |
| GRE | many protocols, because its header has a field for the type | usually the same | site-to-site, carrying routing protocols |
| VXLAN | whole Ethernet frames | a switch stretched across an IP network | cloud and Kubernetes overlays |

Two VMs in the same subnet on different servers need ARP to find each other. An ARP request has no IP header, so IP-in-IP can't carry it. VXLAN carries the whole frame:

```
[ outer IP ][ UDP ][ VXLAN ][ Ethernet: dst ff:ff:ff:ff:ff:ff ][ ARP ]
```

- **Different subnets:** route between them; carrying IP is enough.
- **Must look like the same subnet:** carry Ethernet frames.

### 6. MTU
The MTU is the largest packet an interface can send in one piece. It excludes only the **link-layer header**; the IP header and everything inside it count. The outer header is an IP header, so it uses up part of the 1500 bytes:

```
[ Ethernet 14 ][ outer IP 20 ][ inner IP 20 ][ TCP 20 ][ data 1440 ]
               |<-------------------- MTU: 1500 ------------------>|
                              |<------- tun0 MTU: 1480 ----------->|
```

- IP-in-IP adds 20 bytes → tunnel MTU 1480.
- VXLAN adds 50 bytes → tunnel MTU 1450.

**Where I got stuck:** a 1500-byte original packet does not fit. With the outer header it becomes 1520 bytes. The largest that fits is 1480.

**Oversized packet with DF set:** router A drops it and sends an ICMP "Fragmentation Needed" (type 3, code 4) with the MTU 1480, so the sender uses smaller packets.

**Path MTU black hole:** if a firewall blocks that ICMP error, small packets (the TCP handshake) get through but full-size ones are dropped. The site opens, then a large upload hangs.

**When debugging:** "ping and small requests work, large transfers hang" points to this. Allow the ICMP message, or lower the TCP MSS on the router (*MSS clamping*).

### 7. Security
No. Encapsulation only wraps the packet. Someone capturing on router X can read everything in a plain tunnel, including an HTTP password.

A **VPN is a tunnel plus encryption and authentication**:

- **Encryption:** router X sees only the endpoints' addresses, and how much traffic flows and when. The outer header stays readable, or router X couldn't forward the packet.
- **Authentication:** router B rejects packets that router A didn't produce. A plain tunnel can be tricked with a forged source address.

### 8. PPTP, L2TP and unidirectional links (skim)
- **PPTP:** an old remote-access VPN that carries PPP frames inside GRE. Its encryption is broken; don't use it.
- **L2TP:** also carries PPP frames, usually over UDP. It has no encryption, so it is combined with IPsec.
- **Unidirectional links:** some links carry data only one way, such as a receive-only satellite connection. The receiver sends its replies through a tunnel over a second, ordinary connection. ARP and TCP then see a normal two-way link.

```
satellite sender ────── satellite (one way) ─────► your computer
        ▲                                              │
        └──── tunnel over the phone line/Internet ─────┘
```

## Exercises

Predict first, then run.

### Exercise 1 — Tunnel interfaces on a Mac

```sh
ifconfig | grep -A 4 '^utun'
```

- `ifconfig`: with no arguments, shows all the network interfaces.
- `|`: sends that output to `grep`.
- `grep '^utun'`: keeps the lines that start with `utun`, the name macOS gives tunnel interfaces.
- `-A 4`: also shows the 4 lines after each match.

Does a `utun` interface have an `ether` line? Is any of them carrying an IPv4 VPN?

<details>
<summary>Result</summary>

```
utun0: flags=8051<UP,POINTOPOINT,RUNNING,MULTICAST> mtu 1500
    inet6 fe80::3f4d:b744:2b32:7d6b%utun0 prefixlen 64 scopeid 0x12
    nd6 options=201<PERFORMNUD,DAD>
utun1: flags=8051<UP,POINTOPOINT,RUNNING,MULTICAST> mtu 1380
    inet6 fe80::722d:a34e:a131:59a0%utun1 prefixlen 64 scopeid 0x13
    nd6 options=201<PERFORMNUD,DAD>
utun2: flags=8051<UP,POINTOPOINT,RUNNING,MULTICAST> mtu 2000
    inet6 fe80::284b:f6a4:e85f:6c5b%utun2 prefixlen 64 scopeid 0x14
    nd6 options=201<PERFORMNUD,DAD>
utun3: flags=8051<UP,POINTOPOINT,RUNNING,MULTICAST> mtu 1000
    inet6 fe80::ce81:b1c:bd2c:69e%utun3 prefixlen 64 scopeid 0x15
    nd6 options=201<PERFORMNUD,DAD>
nan0: flags=8822<BROADCAST,SMART,SIMPLEX,MULTICAST> mtu 1500
    options=6460<TSO4,TSO6,CHANNEL_IO,PARTIAL_CSUM,ZEROINVERT_CSUM>
```

- No `ether` line. `POINTOPOINT` says why: the link has exactly two ends.
- No `inet` line, so none of them carries an IPv4 VPN. macOS services probably created them.
- The MTUs differ (1500, 1380, 2000, 1000). Values below 1500 often leave room for tunnel headers.
- `nan0` is not a tunnel. `-A 4` printed it because it follows the last match.

</details>

### Exercise 2 — Work out the sizes

The link's MTU is 1500 and there are no IP or TCP options. For IP-in-IP (adds 20 bytes) and VXLAN (adds 50 bytes), what is the tunnel's MTU, and how much TCP data fits in one packet?

<details>
<summary>Result</summary>

Not run yet. Expected:

| Tunnel | MTU | TCP data (MTU − 20 IP − 20 TCP) |
|---|---|---|
| none | 1500 | 1460 |
| IP-in-IP | 1480 | 1440 |
| VXLAN | 1450 | 1410 |

</details>

## Lab idea: tunnels between two offices

**Not built yet.** This describes a Docker lab to build in `ch03/lab/` later, following `ch02/lab/`.

Five containers:

```
host A ── router A ── router X ── router B ── host B
```

- **Host A, host B:** ordinary computers in two private networks. They know nothing about the tunnel.
- **Router A, router B:** the tunnel endpoints.
- **Router X:** the Internet in the middle. It has no routes to the private networks, and it is where to capture traffic.

| Stage | What to do | What it shows |
|---|---|---|
| 1. No tunnel | Ping host B from host A | Router X has no route to the private address, so the packet fails |
| 2. IP-in-IP | Create the tunnel, ping again, capture on router X | Both IP headers, and protocol 4 in the outer one |
| 3. MTU | Send oversized packets with DF set, then block ICMP | The "Fragmentation Needed" error, then a path MTU black hole: small packets work, large transfers hang |
| 4. VXLAN | Replace the tunnel with VXLAN and put both hosts in one subnet | An ARP request crossing an IP network |
| 5. WireGuard | Replace the tunnel with a VPN and capture the same ping on router X | Only the outer addresses are readable; the rest is encrypted |

Stage 5 needs WireGuard support in Docker's Linux kernel. Check that first when building the lab.
