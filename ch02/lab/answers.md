# Lab answers

## Stage 0 — Explore one host

### Predict 1: network and broadcast address of `10.1.1.10/28`

**1. Host bits:** 32 − 28 = **4 host bits**

**2. Subnet mask:**

```
11111111.11111111.11111111.11110000
= 255.255.255.240
```

**3. Block size:** 2^4 = **16 addresses** per subnet (16 − 2 = **14 usable hosts**, because the network and broadcast addresses are reserved)

**4. Find the block:** /28 subnets start at multiples of 16 in the last octet:

| Block | Last-octet range |
|---|---|
| 1st | 0 – 15 |
| 2nd | 16 – 31 |
| 3rd | 32 – 47 |
| … | … |

The last octet is 10, so the address is in the **0 – 15** block.

**5. Binary check:** set the host bits (the last 4) to all 0s for the network address and to all 1s for the broadcast address.

```
10            = 0000 1010
host bits → 0 = 0000 0000 = 0   → network
host bits → 1 = 0000 1111 = 15  → broadcast
```

**Result**

| | |
|---|---|
| Network | `10.1.1.0` |
| Broadcast | `10.1.1.15` |
| Usable hosts | `10.1.1.1` – `10.1.1.14` |

### Predict 2: what do you expect the routing table to say?

**One line:** destinations in `10.1.1.0/28` are reached **directly** through **`eth0`**.

- host-a learns this route from its own IP and mask: `10.1.1.10/28` → network `10.1.1.0/28`.
- **No default route:** Stage 0 has no router (the setup has only `net-a` and `host-a`).

**How to spot a router in the routing table**

```
default via 10.1.1.1 dev eth0      ← catch-all: send everything else to router 10.1.1.1
10.1.1.0/28 dev eth0               ← local network: deliver directly (no "via")
```

- `via <ip>` → the packet goes through a gateway (router).
- `default` → the rule for every destination that no other line matches.
- No `default` line → destinations outside `10.1.1.0/28` should fail ("Network unreachable").

### Run: output

```
$ ip -br addr
lo          UNKNOWN   127.0.0.1/8 ::1/128
eth0@if19   UP        10.1.1.10/28
(tunl0, gre0, sit0, … are unused kernel tunnel interfaces, all DOWN)

$ ip route
10.1.1.0/28 dev eth0 proto kernel scope link src 10.1.1.10
```

Prediction confirmed: one route, no `default`, no `via`.

| Part | Meaning |
|---|---|
| `10.1.1.0/28` | destination network |
| `dev eth0` | send out through eth0 |
| `proto kernel` | added automatically by the kernel when the IP was set |
| `scope link` | destination is on the local link → deliver directly |
| `src 10.1.1.10` | source IP to use |

### Explain

**1. Which part is the IP and which is the prefix?**
`10.1.1.10` is the IP. `/28` is the prefix length: the number of network bits (the same as mask `255.255.255.240`).

**2. Why does the route say `.0` and not `.10`?**
Because the route names the **network**, not the host. The network address comes from IP AND mask:

```
IP    10   = 0000 1010
mask  240  = 1111 0000
AND        = 0000 0000 = 0   → 10.1.1.0
```

Why AND? The mask is 1s over the network part and 0s over the host part. `1 AND x = x` keeps the network bits; `0 AND x = 0` erases the host bits. What's left is the network's ID.
Every address in the same network gives the same result (`.10`, `.12`, `.15` → `.0`; `.20` → `.16`, a different network). That's how one route covers the whole group, and it's the check host-a runs on a destination IP to decide whether to deliver directly.

**3. Which range of destination IPs does the route cover?**
`10.1.1.0` – `10.1.1.15`: all 16 addresses whose AND with the mask gives `10.1.1.0`.
Not to be confused with the usable host range (`.1` – `.14`): the route covers the whole block, including the network and broadcast addresses (a packet to `10.1.1.15` also goes out eth0, to everyone on the link).

### Practice (extra, not in lab.md)

- Network and broadcast address of `10.1.1.37/28`: _(to do)_

---

## Stage 1 — Two hosts, same network

### Predict 1: do `.10` and `.12` have the same network address?

First three octets (`10.1.1`) pass through the AND unchanged; only the last octet matters.

```
.10:  0000 1010          .12:  0000 1100
mask: 1111 0000          mask: 1111 0000
AND:  0000 0000 = 0      AND:  0000 0000 = 0
```

Both give `10.1.1.0` → **same network**. (The proof is that the two results match, not just that one of them is 0.)

### Predict 2: will the ping work?

**Yes, delivered directly** (no router).

- AND check: `.12` → `10.1.1.0`, the same as host-a → local.
- Route: `10.1.1.0/28 dev eth0` covers `.0 – .15` (Stage 0, Explain 3), so `.12` matches.

How to verify in the lab:
```sh
docker exec host-a ip route get 10.1.1.12    # expect dev eth0, no "via"
```

`ip route get <ip>` asks the kernel which route it would use for that destination, without sending anything. It runs the same lookup a real packet would and prints the result: the interface (`dev`), the gateway (`via`, only if a router is needed) and the source IP (`src`). `ip route` lists every rule; `ip route get` tells you which rule wins for one specific IP. If no route matches, it fails with "Network unreachable".

### Run: output

```
$ ip neigh                       # before the ping
(empty)

$ ip neigh                       # after the ping
10.1.1.12 dev eth0 lladdr ce:87:b1:d3:c5:ba REACHABLE
```

- **Before:** empty. The ARP table holds IP → MAC pairs the host has *learned*; host-a hadn't talked to anyone yet.
- **After:** host-a learned `.12`'s MAC. It needed it before sending the first ping packet: direct delivery on the link puts the destination **MAC** in the frame, so the IP alone isn't enough.

| Part | Meaning |
|---|---|
| `10.1.1.12` | the IP host-a wanted to reach |
| `dev eth0` | learned on the local link |
| `lladdr ce:87:b1:d3:c5:ba` | the MAC that answered for that IP (link-layer address) |
| `REACHABLE` | fresh and confirmed; becomes `STALE` after a while without traffic, then is removed |

### Explain

**1. What appeared in the ARP table after the ping? Whose MAC is it?**
`10.1.1.12 → ce:87:b1:d3:c5:ba`. It is the same as host-a2's own MAC (`ip -br link show eth0`): **host-a2 answered for its own IP**. No router in between → direct delivery.

**2. Which routing table line made host-a decide to deliver directly?**

```
10.1.1.0/28 dev eth0 proto kernel scope link src 10.1.1.10
```

- It matches because `10.1.1.12` AND `255.255.255.240` = `10.1.1.0` (the route covers `.0 – .15`).
- **`scope link`** → destination is on the local link, deliver directly.
- **No `via`** → no router. (A route through a router names it: `via <router IP>`.)

Two tables, two steps: the **routing table** (`ip route`) decides *local or router?*; only then does the **ARP table** (`ip neigh`) answer *what's its MAC?*. ARP happens *because* the route said local.

**3. With tcpdump: what was the first thing host-a sent, before any ping packet? Why?**

With both ARP caches flushed (`ip neigh flush all` on each host):

```
ARP, Request who-has 10.1.1.12 tell 10.1.1.10
ARP, Reply 10.1.1.12 is-at ce:87:b1:d3:c5:ba
IP 10.1.1.10 > 10.1.1.12: ICMP echo request, seq 1
IP 10.1.1.12 > 10.1.1.10: ICMP echo reply, seq 1
...
```

**An ARP request**, because host-a needs the MAC address that goes with `10.1.1.12`: direct delivery puts the destination MAC in the frame, and the ARP table was empty.

- The request goes to the **broadcast MAC `ff:ff:ff:ff:ff:ff`** (host-a doesn't know the MAC yet), so every machine on the link receives it. Only the owner of `.12` replies, **unicast**, straight to host-a.
- The request carries the sender's IP and MAC, so host-a2 learns host-a's MAC at the same time.
- If the cache already has the entry, there's no ARP before the ping (first capture). The ARP pair a few seconds *after* the pings is Linux re-confirming a cached entry, not discovery.

---

## Stage 2 — Two hosts, different networks, no router

### Predict 1: why does net-b's network address end in `.16`?

Because `.20` falls in the **second /28 block**, and that block starts at 16. /28 blocks are 16 addresses long: `0–15`, **`16–31`**, `32–47`, …

Same result with AND:

```
20   = 0001 0100
240  = 1111 0000
AND  = 0001 0000 = 16   → 10.1.1.16
```

The bit worth 16 is a **network bit** under /28 and it's 1 in `20`, so it survives the AND.

### Predict 2: what will happen when host-a pings `10.1.1.20`?

**An error.** host-a ANDs `.20` with its mask and gets `10.1.1.16`, which is different from its own network (`10.1.1.0`). Its routing table has only `10.1.1.0/28` (`.0 – .15`) and **no `default` route**, so there is no route to `.20`.

- It fails **inside host-a**, before anything is sent: no ARP, nothing on eth0.
- Expected error: **"Network unreachable"**, immediately (not a timeout).
  - *Network unreachable* = the host has no way to send the packet, so nothing is sent.
  - *Timeout* = the packet was sent, but no reply came back.

### Run: output

```
$ ip route
10.1.1.0/28 dev eth0 proto kernel scope link src 10.1.1.10

$ ping -c 3 10.1.1.20
ping: connect: Network unreachable
```

Prediction confirmed: **Network unreachable**, immediately.

- Same routing table as Stage 0: one line, no `default`.
- No `PING ...` header, no replies, no statistics: ping failed at `connect:`, the step where it asks the kernel for a route. Nothing was sent.

### Explain

**1. What error did you get? Did the ping even leave host-a?**
`Network unreachable`. No: nothing in the routing table points to `.20`, so the packet never left host-a.

**2. Is there any line in host-a's routing table that covers `10.1.1.20`?**
No. The only line, `10.1.1.0/28`, covers `.0 – .15`, and there is no `default` line.

**3. `my_ip AND mask` vs `dest_ip AND mask`: what did host-a conclude, and what was missing?**
`10.1.1.0` ≠ `10.1.1.16` → `.20` is **not on host-a's network**, so it needs a **gateway** (router). Two things were missing, and both are needed:

1. **A router**: a machine on both networks that forwards packets between them.
2. **A route pointing to it** in host-a's table, e.g. `default via <router IP>` or `10.1.1.16/28 via <router IP>`. Without that line, host-a still says "Network unreachable" even if a router exists.

---

## Stage 3 — Add a router

### Predict: will the ping from Stage 2 work now, just because the router exists?

My prediction: **yes**. Result: **no**, it failed with the same `Network unreachable` (see Explain 1).

### Run, part 1: output

- host-a's routing table is unchanged: still only `10.1.1.0/28 dev eth0 ...`, no `default`, no `via`.
- `ping 10.1.1.20` → `Network unreachable`, the same as Stage 2.

### Explain

**1. Why did the first ping still fail, even with the router running?**
Because host-a doesn't know `10.1.1.2` is a router. A router existing on the network isn't enough: host-a needs a **route that points to it** (the second missing piece from Stage 2, Explain 3). Its routing table didn't change, so it still had no route to `.20`.

Hosts don't discover routers on their own; the gateway has to be **configured**:
- by hand: `ip route add ... via <router>` (Run, part 2)
- by DHCP: it hands out IP, mask **and default gateway** (how a laptop on Wi-Fi learns its router)
- in this lab, Docker adds a default route but `up.sh` deletes it on purpose

**2. Read the route on host-a out loud. Why `10.1.1.2` and not `10.1.1.18`?**

```
ip route add  10.1.1.16/28   via  10.1.1.2
              └── to reach ──┘    └ send to ┘
```

"To reach the network `10.1.1.16/28` (net-b), send to `10.1.1.2` (the router)."

`.2` is directly reachable from host-a (`.2` AND 240 = `.0`, host-a's own network); `.18` is on net-b (`.18` AND 240 = `.16`), which only the router can reach. host-a hands the packet to the router by **direct delivery** (ARP + the router's MAC, like Stage 1), so the next hop must be on host-a's own network.

**Rule: the next hop must be on a directly connected network.** Linux enforces it: `via 10.1.1.18` on host-a is refused with `Nexthop has invalid gateway`. Same logic for host-b: `via 10.1.1.18`, the router's leg in net-b.

**3. Why did host-b also need a route? (Think about the reply.)**
Tried it: with the route only on host-a, the ping got **100% packet loss** (timeout).

1. host-a → router: `10.1.1.16/28 via 10.1.1.2` ✅
2. router → host-b: `.20` is on the router's net-b link, delivered directly ✅
3. host-b → reply to `10.1.1.10`: `.10` AND mask = `10.1.1.0` ≠ `10.1.1.16`, no route, no `default` → **reply can't be sent** ❌

Different symptom from Stage 2: there, *Network unreachable* immediately (host-a couldn't send). Here, a *timeout* (host-a's packets left, no reply came back). The failure moved to host-b, but host-a only sees silence.

**Routing has to work in both directions**: every hop needs a route there *and* back.

**4. In host-a's ARP table, whose MAC is there? Why can't host-a ARP for host-b directly?**
The **router's** MAC (its `.2` leg in net-a), not host-b's. host-b is on a different network.

- ARP requests are **broadcasts** (`ff:ff:ff:ff:ff:ff`), and broadcasts stay on the local link: **routers don't forward them**. host-b never hears the question.
- So host-a only ARPs for the **next hop** (`.2`), which is on its own link.

| | Destination address | Changes at each hop? |
|---|---|---|
| **IP** | `10.1.1.20` (host-b) | No, the same from end to end |
| **MAC** | the router's `.2` leg | Yes, rewritten at every hop |

IP = the final destination; MAC = the next machine on this link. The router ARPs for `.20` itself on net-b and puts host-b's MAC on the frame. (Compare Stage 1: the MAC was host-a2's own, because there was no router.)

**5. Compare the `ttl=` value with Stage 1. What changed, and what does it tell you?**
Stage 1: `ttl=64`. Stage 3 (host-a → host-b): `ttl=63`.

**TTL (Time To Live)** is a counter in the IP header. The sender sets it (Linux: 64), and **every router that forwards the packet subtracts 1**; at 0 the packet is dropped (stops endless loops). ping shows the TTL of the **reply** as it arrived.

- 64 − 63 = **1 router** between host-a and host-b. It's the router that decrements, each time it forwards a packet to another network.
- Pinging the router itself (`.2`) gives 64: the router *answers*, it doesn't *forward*, so nothing decrements.

**6. How many hops does `tracepath` show?**
**2 hops**: `10.1.1.2` (the router) → `10.1.1.20` (host-b, the destination). This matches the TTL: 1 router + the destination.

How tracepath finds them: it sends a packet with **TTL = 1**; the first router decrements it to 0, drops it, and replies *"time exceeded"*, which reveals its IP. Then TTL = 2 gets one hop further, and so on until the destination answers. Each TTL value uncovers one hop.
The first hop shows `.2`, not `.18`: the router replies from its leg on host-a's side.

```
 1?: [LOCALHOST]                      pmtu 1500
 1:  10.1.1.2                                              0.114ms
 1:  10.1.1.2                                              0.023ms
 2:  10.1.1.20                                             0.058ms reached
     Resume: pmtu 1500 hops 2 back 2
```

- `.2` appears twice, but both lines say `1:`: the **same hop** answering two probes (tracepath sends more than one per TTL, and probes hop 1 again while measuring the path MTU). Distinct hops: still 2.
- `pmtu 1500`: **path MTU**, the largest packet that fits the whole path without being split (1500 = standard Ethernet).
- `hops 2 back 2`: 2 hops there, 2 hops back (estimated from the replies' TTL). The replies also go through the router, thanks to host-b's route.

---

## Stage 4 — Change the mask

### Predict 1: with a /27 mask, are `.10` and `.20` on the same network?

**Yes.**

```
mask /27  = 1110 0000 = 224   (5 host bits)

.10 = 0000 1010   AND 1110 0000 = 0000 0000 = 0   → 10.1.1.0
.20 = 0001 0100   AND 1110 0000 = 0000 0000 = 0   → 10.1.1.0
```

Under /28 (`1111 0000`) the bit worth 16 was a **network bit**: 1 in `20`, 0 in `10` → different networks (`.0` vs `.16`, Stage 2). Under /27 it becomes a **host bit**, so the AND erases it → both give `10.1.1.0`.

### Predict 2: will the ping work without a router?

**Yes, delivered directly.**

```
$ ip route
10.1.1.0/27 dev eth0 proto kernel scope link src 10.1.1.10
```

- `10.1.1.0/27` covers `.0 – .31` (32 addresses), so `.20` matches.
- `scope link`, no `via` → direct delivery, no router needed.
- The only difference from Stage 2's table: `/28` → `/27`.

### Run: output

- `ping -c 3 10.1.1.20` → works, **`ttl=64`**: no router forwarded the reply (Stage 3, same IPs through a router: 63).

### Explain

**1. The IPs are the same as in Stage 2. What changed, and why does that change the result?**
The **mask** changed: /28 → /27, so there is **one more host bit**. That bit is the one worth **16**, the one that separated `.10` from `.20`. Now the AND erases it, both IPs give `10.1.1.0`, and the block grows from 16 to **32** addresses (`.0 – .31`). Same network → the `scope link` route covers `.20` → direct delivery, no router needed.

**2. Network and broadcast address of `net-ab`? Does the routing table agree?**

| | |
|---|---|
| Network | `10.1.1.0` |
| Broadcast | `10.1.1.31` |
| Usable hosts | `10.1.1.1` – `10.1.1.30` (30) |

- Blocks: 5 host bits → 2^5 = 32 addresses per block (`0–31`, `32–63`, …) → the `0–31` block.
- AND: mask `1110 0000` = 224 (`255.255.255.224`); host bits all 0 → `.0`, all 1 → `0001 1111` = `.31`.
- **The routing table agrees**: `10.1.1.0/27 dev eth0 ...`. The kernel ANDed host-a's own IP (`.10`) with the mask and named the route after the network address, as in Stage 0.

**3. Whose MAC is in the ARP table now?**
```
10.1.1.20 dev eth0 lladdr 66:74:4e:87:3d:37 REACHABLE
```
**host-b's own MAC** (matches `ip -br link show eth0` on host-b). host-a ARPed for `.20` directly, as in Stage 1. In Stage 3, with the same IPs, it was the **router's** MAC.

Same two IPs, different mask → different results:

| | Stage 2 (/28, no router) | Stage 3 (/28 + router) | Stage 4 (/27, no router) |
|---|---|---|---|
| Same network? | No | No | **Yes** |
| Ping | Network unreachable | Works | **Works** |
| MAC in ARP table | — | router's | **host-b's** |
| TTL | — | 63 | **64** |
