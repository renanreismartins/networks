# Chapter 3 — Bridges and switches (section 3.4)

Notes from studying *TCP/IP Illustrated, Volume 1*, section 3.4. IPv4 only.

## Questions

Try to answer these before looking at the answers below.

1. **Bridge, switch, router:** what does a switch do with a frame, and how does that differ from a router?
2. **MAC learning:** how does a switch find out which device is on which port?
3. **Flooding:** when does a switch send a frame out of several ports? Can `ff:ff:ff:ff:ff:ff` get an entry in the table?
4. **Aging:** why do entries expire, and what happens when a device moves to another port?
5. **VLANs:** how does one switch keep networks separate, and which cables carry the tag?
6. **Between VLANs:** what do two hosts in different VLANs need to talk to each other?
7. **Loops and spanning tree:** why is a loop between switches so harmful, and what does STP do about it?
8. **STP details and MRP (skim):** what are they for?

## Answers

The examples use this network:

```
 A (MAC aa) ── port 1 ┐
 B (MAC dd) ── port 2 ├─ [ switch ]
 router (bb) ─ port 3 ┘
```

### 1. Bridge, switch, router
A bridge joins Ethernet segments. A switch is essentially a bridge with many ports.

| | Switch | Router |
|---|---|---|
| Reads | destination **MAC** | destination **IP** |
| Looks it up in | MAC table (MAC → port) | routing table (network → next hop) |
| The frame | forwarded unchanged | replaced by a new one, with new MACs |
| Job | moves frames **within** one network | moves packets **between** networks |

When A pings `1.1.1.1`, the frame between the switch and the router still has source `aa` and destination `bb`. The switch's own MAC appears nowhere, so A doesn't know the switch is there.

The router can't choose the next link from the destination MAC, because that MAC is its own. It has to read the destination IP.

A home "router" is usually a router, a small switch and Wi-Fi in one box.

**Where I got stuck:** the frame does not say which port to use. The frame holds the MACs; the **switch** holds the table that says which MAC is on which port.

### 2. MAC learning
The table starts empty. A frame from A comes in through port 1, so the switch writes `port 1 → aa`.

- **source MAC** → to **learn** (fill the table)
- **destination MAC** → to **forward** (look up the table)

### 3. Flooding
Flooding means sending a copy out of every port **except the one the frame came in through**. A switch does it in two cases:

- **Unknown destination:** the MAC is not in the table yet. The frame is unchanged; a device it isn't addressed to discards it. When the destination replies, the switch learns its port, and later frames go only there.
- **Broadcast:** the destination is `ff:ff:ff:ff:ff:ff`.

Broadcasts are always flooded, however full the table is. The broadcast address never gets an entry, because **the switch learns only from source MACs, and no device sends from the broadcast address**.

**Easy to mix up:** a *broadcast* is a frame addressed to everyone; *flooding* is something the switch does. And `ff:ff:ff:ff:ff:ff` is the broadcast address, not loopback (`127.0.0.1`).

### 4. Aging
A moves from port 1 to port 4, but the table still says `port 1 → aa`. Frames for A go out of port 1 and are lost, with no error. Two things correct the table:

- **A sends a frame:** the entry changes to port 4.
- **The entry expires:** each one has a timer, typically 5 minutes, which restarts whenever that MAC sends something. With no entry, frames for A are flooded, and A gets them.

**No entry is better than a wrong entry:** a missing one costs some extra copies, a wrong one loses the frame.

Many switches also delete a port's entries when its cable is unplugged. That doesn't help if A was connected through another switch on that port.

### 5. VLANs
Each port is assigned to a VLAN, and the switch floods only within it. One physical switch acts as several separate **switches** (not routers), and each VLAN is its own broadcast domain.

```
 A ──(1)── port 1 [Switch 1] port 8 ──(2)── port 8 [Switch 2] port 1 ──(3)── E
           access            trunk          trunk             access
```

| Port | Carries | Tag on the cable? |
|---|---|---|
| **Access** | one VLAN | no: the port already determines the VLAN |
| **Trunk** | several VLANs on one cable | yes: otherwise the other switch couldn't tell them apart |

Only cable 2 carries the 802.1Q tag. Switch 1 adds it and Switch 2 removes it, so A and E don't know VLANs exist.

### 6. Between VLANs
They need a **router**, even when both hosts are on the same physical switch:

```
 VLAN 10:  A  10.0.10.5          VLAN 20:  C  10.0.20.5

 A ── VLAN 10 ──> [ router ] ── VLAN 20 ──> C
      dst MAC: router           dst MAC: C
```

**Where I got stuck:** I thought A could send straight to C's MAC. But A would need an ARP broadcast to learn it, and that broadcast stays in VLAN 10. In practice A doesn't even try: its mask says C is in another subnet, so it sends the frame to its default gateway.

The router needs an interface in each VLAN. That can be one trunk cable to a router, or a **layer 3 switch**, which has the router built in.

### 7. Loops and spanning tree
Two cables between two switches form a loop:

```
        ┌──────── cable 1 ───────>┐
 [ Switch 1 ]                [ Switch 2 ]
        └<──────── cable 2 ───────┘
```

1. A sends a broadcast, and Switch 1 floods it over cable 1.
2. Switch 2 floods it out of its other ports, including cable 2.
3. Switch 1 gets it back through cable 2 and floods it over cable 1 again.

An IP packet in a loop dies when its TTL reaches 0. An Ethernet frame has no such field, and the switch keeps no record of frames it has forwarded, so the frame circles **forever**. More broadcasts join it until the network is unusable: a **broadcast storm**. The MAC table also breaks, because `aa` keeps arriving through different ports.

**STP** blocks just enough ports to leave one active path between any two points. A blocked cable stays connected as a backup, and is unblocked if the active one breaks.

### 8. STP details and MRP (skim)
- **BPDUs:** the messages switches exchange to find loops. They elect a **root** switch, and each of the others keeps its best path to it.
- **RSTP:** the modern version. It recovers in about a second or less in good conditions; the original STP takes 30 to 50 seconds.
- **MRP (802.1ak):** lets switches tell each other which VLANs they need, instead of configuring trunks by hand.

## Exercises

These are worked out on paper. The commands are in the lab below.

### Exercise 1 — Fill the table

The table is empty. A is on port 1, B on port 2, the router on port 3. Which ports does each frame go out of, and what does the switch learn?

1. A → router
2. router → A
3. A → `ff:ff:ff:ff:ff:ff`

<details>
<summary>Result</summary>

| Frame | Goes out of | Learns |
|---|---|---|
| 1. A → router | ports 2 and 3 (unknown destination) | `port 1 → aa` |
| 2. router → A | port 1 only | `port 3 → bb` |
| 3. A → broadcast | ports 2 and 3 (always flooded) | nothing new |

</details>

### Exercise 2 — Follow the tag

Switch 1 has A (VLAN 10) and C (VLAN 20). Switch 2 has E (VLAN 10) and F (VLAN 20). A trunk joins them. A sends a broadcast. Who receives it, and where is it tagged?

<details>
<summary>Result</summary>

Only E. The frame is tagged on the trunk and nowhere else.

</details>

## Lab to do later

**Not built and not run yet.** To come back to it, start Docker Desktop and say: *"create the 3.4 switches lab"*. It goes in `ch03/lab/`.

**First check:** Docker's Linux kernel must support VLAN filtering on bridges. This was not tested, because Docker wasn't running.

```
 A ── port 1 ┐
 B ── port 2 ┤
             ├─ [ Linux bridge = the switch ] ── trunk ── router
 C ── port 3 ┤
 D ── port 4 ┘
```

The bridge is built inside a container rather than with `docker network`, so every port can be seen and controlled. The cables are *veth pairs*: virtual cables with two ends.

### Stage 1 — Learning, flooding and aging

All four hosts are in one subnet, with no VLANs.

| Do | Predict, then observe |
|---|---|
| Show the MAC table before any traffic | Is it empty? |
| A pings C, then show the table again | Which MACs are there, and on which ports? |
| Capture on B while A pings C | Does B see the ARP request? The ARP reply? The pings? |
| Clear the table, then A pings C once, still capturing on B | Does B see the echo request now? And the reply? |
| Set a short aging time, stop all traffic and wait | When do the entries disappear? |

### Stage 2 — VLANs

A and B go in VLAN 10, C and D in VLAN 20. Keep all four in the **same subnet**, so that only the VLAN separates them.

| Do | Predict, then observe |
|---|---|
| A pings B | Does it work? |
| A pings C, capturing on B, C and D | Who sees the ARP request? What error does A get? |
| Show the MAC table | What is new in each entry? |

### Stage 3 — Trunk and router

Each VLAN gets its own subnet, and the router has an interface in both.

| Do | Predict, then observe |
|---|---|
| A pings C before the router is connected | Does it fail, and why? |
| Connect the router, and A pings C again | Does it work? Which destination MAC does A use? |
| Capture on the trunk | Each ping packet appears twice. Which VLAN number does each copy have? What happens to the MACs, the IPs and the TTL? |
| Capture on A's port at the same time | Is there a tag? |

### Stage 4 — Spanning tree (optional)

Two bridges joined by two cables, with **STP turned on before the second cable is connected**. Never connect it with STP off: the broadcast storm could overload the Mac.

| Do | Predict, then observe |
|---|---|
| Show the state of each port | Which port is blocked? |
| Take down the active cable during a continuous ping | How long until the ping recovers? |

### Useful commands

They run inside the containers, which are Linux. `br0` is the bridge and `<port>` an interface name.

| Command | What it does |
|---|---|
| `bridge fdb show br br0` | shows the MAC table (*fdb* = forwarding database); `br br0` = only this bridge. Ignore the `permanent` lines: they are the bridge's own addresses |
| `bridge fdb flush dev br0` | clears the learned entries; needs a recent kernel and iproute2 |
| `ip link set br0 type bridge ageing_time 1000` | sets the aging time in hundredths of a second: 1000 = 10 seconds |
| `bridge vlan show` | shows which VLANs each port belongs to; `PVID` is the VLAN given to untagged frames, `Egress Untagged` means the tag is removed on the way out |
| `bridge link show` | shows each port and its spanning tree state, such as `forwarding` or `blocking` |
| `tcpdump -e -n -i <port>` | captures frames; `-e` = show MACs and VLAN tags, `-n` = no name lookups, `-i` = which interface |
