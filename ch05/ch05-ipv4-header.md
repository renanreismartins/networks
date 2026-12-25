# Chapter 5 — The IPv4 header (section 5.2)

Notes from studying *TCP/IP Illustrated, Volume 1*, section 5.2. IPv4 only.

## Questions

Try to answer these before looking at the answers below.

1. **Purpose:** why does a packet need an IP header when the frame already has an Ethernet header? What does IP promise, and what does it not promise?
2. **Lengths:** why does the header carry both a header length (IHL) and a total length?
3. **TTL:** what problem does it solve, who changes it, and what happens when it runs out?
4. **Protocol:** how does the receiver know what is inside the packet?
5. **Header checksum:** what does it cover, what doesn't it cover, and why must routers keep updating it?
6. **DSCP and ECN:** how can a packet ask for different treatment, and how can a router signal congestion without dropping it?
7. **Fragmentation fields:** what are Identification, Flags and Fragment Offset for?
8. **Options:** why are they almost never seen today?
9. **Reading a real header:** how do you decode one from a hex dump?

## Answers

### 1. Purpose
The destination MAC only gets a frame across one link: when it reaches the router, it is the router's own MAC. It says nothing about the final destination. The **destination IP** does, and the router uses it to choose the next hop.

| Address | On the way to `1.1.1.1` |
|---|---|
| Destination MAC | changes on every link |
| Destination IP | stays the same (unless NAT rewrites it) |

IP is **best-effort** and **connectionless**: each packet is handled on its own. Packets can be lost or arrive out of order, and IP doesn't fix it. A layer above, such as TCP, has to.

**Where I got stuck:** I said the MAC doesn't help because it doesn't know the path. The IP header doesn't contain the path either, only the destination.

### 2. Lengths
- **IHL:** where the header ends and the payload starts. The header is 20 bytes, or more with options. IHL counts in **4-byte words**, so 20 bytes is IHL = 5.
- **Total Length:** header plus payload, in bytes. A header of 20 and a Total Length of 60 means 40 bytes of payload.

The frame size can't replace Total Length: Ethernet pads payloads shorter than 46 bytes, and the receiver would read the padding as data.

### 3. TTL
If router A sends a packet to B and B sends it back to A, it would loop forever, and such packets would pile up until the link is full.

The sender sets the TTL, commonly to 64. Each router subtracts 1, and the router that brings it to 0 drops the packet. It normally also sends an ICMP **Time Exceeded** message to the sender.

Sending packets with TTL = 1, 2, 3 and so on makes each router on the path reveal itself. That is how `traceroute` works.

**Where I got stuck:** I expected a plain timeout when the TTL ran out, but the router reported the drop. I also thought that a packet sent with TTL = 1 might be dropped by the second router. It never gets that far: the first router takes it from 1 to 0.

### 4. Protocol
It tells IP which code gets the payload (**demultiplexing**), as EtherType does one layer below.

| Value | Protocol |
|---|---|
| 1 | ICMP |
| 6 | TCP |
| 17 | UDP |

### 5. Header checksum
It covers **only the IP header**. A corrupted payload is caught by the checksum of the protocol above (TCP, UDP or ICMP), on the receiving host.

The Ethernet checksum can't catch corruption inside a router, because the router computes a new one for the next link.

Every router must update the IP checksum, because lowering the TTL changes the header.

### 6. DSCP and ECN
They share the byte that used to be called TOS.

- **DSCP** (6 bits) marks the treatment a packet would like. When a queue is full, voice should go before a backup, because late voice is useless.
- **ECN** (2 bits) lets a congested router **mark** a packet instead of dropping it. The receiver sees the mark, but the sender has to slow down, so the receiver tells it with a flag in the TCP header.

**Are they used today?** DSCP is common inside networks run by one organisation; on the public Internet it may be ignored or reset. ECN is used in data centers and supported by modern operating systems, but it needs both ends and the congested router to take part.

### 7. Fragmentation fields
A packet too big for a link's MTU can be cut into **fragments**. Each fragment is itself an IP packet, with its own header, and travels on its own. The destination rebuilds the original.

Packet X has a payload of 4440 bytes and the MTU is 1500:

| Fragment | Payload bytes | Identification | Offset | MF | Total Length |
|---|---|---|---|---|---|
| 1 | 0 to 1479 | X | 0 | 1 | 1500 |
| 2 | 1480 to 2959 | X | 1480 | 1 | 1500 |
| 3 | 2960 to 4439 | X | 2960 | 0 | 1500 |

- **Identification:** which packet the fragment belongs to.
- **Fragment Offset:** its position in the original payload. The header stores it in units of 8 bytes, so 1480 is stored as 185.
- **MF** (More Fragments, in Flags): 1 on every fragment except the last.
- **DF** (Don't Fragment, in Flags): used by path MTU discovery.

**Where I got stuck:**
- I mixed up packets and fragments. The packet is what the host wanted to send; the fragments are the pieces that travel, and the destination never sees the original.
- I thought Total Length would reveal that another fragment was coming. It is the size of that one fragment only. Without MF, fragment 2 of a three-fragment packet looks the same as fragment 2 of a two-fragment packet.

### 8. Options
Options such as Record Route and Source Routing come after the first 20 bytes. Routers usually forward plain headers in fast hardware and handle options on a slow CPU, so an attacker could overload a router with a modest number of packets. Source Routing also lets a sender steer packets around the intended path. Many networks therefore drop packets with options.

### 9. Reading a real header
One hex digit is 4 bits. To convert two digits, multiply the first by 16 and add the second: `0x54` = 5 × 16 + 4 = 84.

| Hex | Field | Value |
|---|---|---|
| `45` | Version, IHL | IPv4, 5 × 4 = 20 bytes |
| `00` | DSCP, ECN | 0 |
| `0054` | Total Length | 84 |
| `a3e0` | Identification | |
| `0000` | Flags, Fragment Offset | not a fragment |
| `40` | TTL | 64 |
| `01` | Protocol | ICMP |
| `12ca` | Header checksum | |
| `c0a8 0155` | Source IP | `192.168.1.85` |
| `0101 0101` | Destination IP | `1.1.1.1` |

## Exercises

The commands are for macOS. Predict first, then run.

### Exercise 1 — Let the TTL run out

```sh
ping -c 1 -m 1 1.1.1.1
```

- `-c 1` sends one packet.
- `-m 1` sets its TTL to 1 (on Linux the flag is `-t`).

Which device drops the packet? Will the Mac be told?

<details>
<summary>Result</summary>

```
PING 1.1.1.1 (1.1.1.1): 56 data bytes
92 bytes from 192.168.1.1: Time to live exceeded
Vr HL TOS  Len   ID Flg  off TTL Pro  cks      Src      Dst
 4  5  00 5400 ee76   0 0000  01  01 0734 192.168.1.85  1.1.1.1

1 packets transmitted, 0 packets received, 100.0% packet loss
```

The home router (`192.168.1.1`) dropped it and said so. The table is the header of the dropped packet, returned inside the error. `0 packets received` counts only echo replies.

`Len` shows `5400` instead of `0054` (84): this output has its two bytes swapped.

</details>

### Exercise 2 — Decode an echo request

Terminal 1:

```sh
sudo tcpdump -i en0 -n -x -c 2 'icmp and host 1.1.1.1'
```

- `-i en0` picks the interface, `-n` shows numbers only.
- `-x` prints each packet in hex, starting at the IP header.
- `-c 2` stops after two packets.
- `'icmp and host 1.1.1.1'` keeps only ICMP to or from that address.

Terminal 2:

```sh
ping -c 1 1.1.1.1
```

What is the first byte? What are the Total Length, TTL and Protocol?

<details>
<summary>Result</summary>

```
16:07:02.078294 IP 192.168.1.85 > 1.1.1.1: ICMP echo request, id 17424, seq 0, length 64
    0x0000:  4500 0054 a3e0 0000 4001 12ca c0a8 0155
    0x0010:  0101 0101 0800 6dc5 ...
```

- First byte `45`: version 4, header of 20 bytes.
- Total Length `0054` = 84. Without the 20-byte header, 64 bytes remain, which matches `length 64`: 8 of ICMP header and 56 of data.
- TTL `40` = 64, Protocol `01` = ICMP.
- The ICMP message starts at `0800`.

</details>

### Exercise 3 — Estimate the hops from the reply

Use the reply from the same capture. What is its TTL, and how many routers did it probably cross?

<details>
<summary>Result</summary>

```
16:07:02.089257 IP 1.1.1.1 > 192.168.1.85: ICMP echo reply, id 17424, seq 0, length 64
    0x0000:  4520 0054 735d 0000 3a01 492d 0101 0101
    0x0010:  c0a8 0155 0000 75c5 ...
```

TTL `3a` = 58. If it started at 64, it crossed 64 − 58 = **6 routers**.

The header doesn't carry the starting value, so this is an estimate. The other common values, 128 and 255, would mean 70 and 197 routers, which is not realistic. The request may have crossed a different number, because each direction is routed separately.

The second byte is `20` instead of `00`: DSCP 8, ECN 0. The reply arrived with a marking that the request didn't have when it left.

</details>

### Exercise 4 — Compare with traceroute

```sh
traceroute -n 1.1.1.1
```

- `traceroute` sends packets with TTL 1, 2, 3 and so on, and prints who answers.
- `-n` shows numbers only.

How many routers appear before `1.1.1.1`? Is it the same as the estimate from exercise 3, and must it be?

<details>
<summary>Result</summary>

Not run yet.

</details>
