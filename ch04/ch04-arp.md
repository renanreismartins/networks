# Chapter 4 — ARP

Notes from studying *TCP/IP Illustrated, Volume 1*, chapter 4 (4.10 skipped). IPv4 only.

## Questions

Try to answer these before looking at the answers below.

1. **Purpose:** what problem does ARP solve, and why isn't the IP address enough?
2. **Direct or via router:** whose MAC does a host ask for when the destination is on another network?
3. **The exchange:** who receives the request, who answers, and how is each frame addressed?
4. **Cache:** what does each host remember after an exchange?
5. **Frame format:** what is in the ARP message, and why does it repeat MACs that are already in the Ethernet header?
6. **No answer:** what do you see when nobody owns the IP?
7. **Timeout:** why do entries expire, and what goes wrong if they live too long or too briefly?
8. **Gratuitous ARP and conflict detection:** why would a host ask about its own IP?
9. **Proxy ARP:** why would a machine answer for an IP that isn't its own?
10. **The `arp` command:** how do you list, delete and add entries?
11. **Attacks:** what in ARP's design makes it easy to abuse?

## Answers

### 1. Purpose
On a local link, frames are delivered by MAC address: switches forward by MAC, and network cards filter by MAC. A host that only knows the destination's IP can't fill in the destination MAC. ARP finds the MAC for an IPv4 address on the local link.

### 2. Direct or via router
The host applies its mask (a **bitwise AND**) to its own IP and to the destination:

| Address | AND `255.255.255.0` | ARP request asks for |
|---|---|---|
| `192.168.1.85` (this host) | `192.168.1.0` | |
| `192.168.1.20` | `192.168.1.0` → on-link | `192.168.1.20` itself |
| `1.1.1.1` | `1.1.1.0` → off-link | the gateway, `192.168.1.1` |

In a real OS this is part of the routing table lookup.

### 3. The exchange

| Frame | Ethernet destination | Why |
|---|---|---|
| Request | `ff:ff:ff:ff:ff:ff` | the sender doesn't know which device owns the IP |
| Reply | the requester's MAC | the request already said who was asking |

### 4. Cache
Starting from empty caches, after the Mac asks for the printer:

- **Mac:** stores the printer, once the reply arrives.
- **Printer:** stores the Mac, learned from the request.
- **A laptop that only heard the broadcast:** stores nothing new. If it already had an entry for the Mac, it updates it.

If every device stored every sender it heard, caches would fill with hosts they never talk to.

**Where I got stuck:** I expected all three to have the Mac and the router. The router took no part in this exchange, so nobody learned its MAC from it. I also called the cache the "routing table": that one maps networks to next hops, while the ARP cache maps local IPs to MACs.

### 5. Frame format
The message is 28 bytes: a few type and length fields, the operation (1 = request, 2 = reply) and four addresses.

| Field | Request | Reply |
|---|---|---|
| Sender MAC | Mac's | printer's |
| Sender IP | `192.168.1.85` | `192.168.1.20` |
| Target MAC | `00:00:00:00:00:00` (unknown) | Mac's |
| Target IP | `192.168.1.20` | `192.168.1.85` |

The Ethernet header is stripped before the ARP code gets the message, so ARP carries the MACs it needs in its own payload. Nothing in ARP checks that the two copies match.

**Who strips the header?** The kernel. The network card first checks the checksum and drops frames that aren't for this host. The kernel then reads the EtherType, picks ARP or IP, and passes on the payload. The header usually isn't erased, only skipped. `tcpdump -e` can show it because it gets its copy earlier.

**Where I got stuck:** I first put the router's MAC in the request's target MAC. The target MAC is what the request is trying to find out, and the router isn't involved when the destination is on-link.

### 6. No answer
The host repeats the request, then gives up. The ping never leaves, because without a destination MAC there is no frame to send.

- The cache shows `(incomplete)`: asked, but got no answer.
- Programs first see timeouts, then `No route to host` or `Host is down`. The route can be fine: it is ARP that failed.
- With a firewall that blocks ping, ARP still succeeds, so the cache has a MAC but there are no ping replies.

**Where I got stuck:** I thought the ping could be sent because the address was on the same network. That only decides whom to ask for. I also asked why there would be ICMP packets at all: ping itself is ICMP (echo request and echo reply).

### 7. Timeout
- **Too long:** if a device is replaced and keeps its IP, frames keep going to the old MAC and nobody accepts them. ARP reports no error, because an entry exists.
- **Too short:** constant broadcasts that every device must process, and packets waiting for ARP replies.

macOS keeps an entry for up to 1200 seconds (20 minutes). Linux rechecks after about 30 seconds, often with a unicast request.

**Flooding is not broadcasting:** a switch that doesn't know a destination MAC sends the frame out of every port except the one it came in on, within the VLAN. The destination MAC stays the same, so only that device accepts it.

### 8. Gratuitous ARP and conflict detection

A **gratuitous ARP** is an ARP message nobody asked for, in which a host announces its own IP and MAC. It is broadcast, and it works because hosts that already have an entry for the sender IP update it.

**Use 1: moving an IP (failover).** Server B takes over `192.168.1.50` from server A, which crashed. Clients still have A's MAC cached, for up to 20 minutes on macOS. B broadcasts sender IP `192.168.1.50` with its own MAC, and the clients switch right away.

| Form | Sender IP | Target IP |
|---|---|---|
| Request (more common) | `192.168.1.50` | `192.168.1.50` |
| Reply | `192.168.1.50` | `192.168.1.50` |

**Use 2: conflict detection.** Before using an address, a host broadcasts an ARP request for it, called an **ARP probe**. The sender IP is `0.0.0.0`, so the probe doesn't change anyone's cache while the address is still in doubt.

- **No reply** after several tries: the address is assumed free, and the host starts using it.
- **A reply:** someone already uses it, so the host must not. If DHCP assigned the address, the host declines it and asks for another. If it was typed in by hand, the user gets a warning.

**What if two hosts use the same IP anyway?** The router keeps only one MAC per IP, so its entry flips back and forth and points to whichever host announced last. Both users see connections that hang, break and come back at random.

**Where I got stuck:** I thought the network cards would drop the misdirected packets. They don't: the router puts the winner's MAC on the frame, so the winner's card accepts it, and the IP matches too. The problem is higher up. The packet belongs to the other host's connection, which the winner doesn't recognise, so it typically answers with a TCP reset.

### 9. Proxy ARP
A router answers an ARP request for a host on another network, giving **its own MAC**. Example: a laptop at `192.168.1.30` with the wrong mask `/16` thinks `192.168.2.40` is on-link and asks for it directly. The server never hears the broadcast, because routers don't forward it.

```
1. Laptop broadcasts:  who has 192.168.2.40?
2. Router replies:     192.168.2.40 is at <router's MAC>
3. Laptop → router     Ethernet dst: router's MAC    IP dst: 192.168.2.40
4. Router → server     Ethernet dst: server's MAC    IP dst: 192.168.2.40
```

It is mostly an old workaround and can hide a wrong mask. One clue is several IPs with the same MAC in the cache.

**Where I got stuck:** I thought the laptop got the server's MAC, which it couldn't reach. It gets the router's MAC, which it can.

### 10. The `arp` command

| Command | What it does |
|---|---|
| `arp -an` | `-a` lists all entries, `-n` prints numbers only |
| `sudo arp -d <ip>` | deletes an entry |
| `sudo arp -s <ip> <mac>` | adds a static entry |

A static entry never expires. If the device is replaced, the host keeps using the dead MAC until the entry is deleted or the machine reboots.

### 11. Attacks
Hosts believe the sender fields of ARP messages, and nothing checks them. In **ARP poisoning**, an attacker on the same link sends two false pairs:

| Sent to | False pair | Captures |
|---|---|---|
| The Mac | router's IP → attacker's MAC | Mac → router |
| The router | Mac's IP → attacker's MAC | router → Mac |

The attacker forwards every packet, so the connection keeps working and nobody notices: a **man-in-the-middle** attack.

Defences: encryption such as TLS (the attacker can still capture, but not read the content), switches that check ARP messages (Dynamic ARP Inspection), and static entries for a few important hosts.

## Exercises

The commands are for macOS. Predict first, then run.

### Exercise 1 — Read your ARP cache

```sh
ping -c 1 1.1.1.1; arp -an
```

- `ping -c 1` sends one ping.
- `arp -an` lists all entries, numbers only.

Which devices do you expect? Will `1.1.1.1` be there?

<details>
<summary>Result</summary>

```
? (192.168.1.1) at 2c:96:82:xx:xx:xx on en0 ifscope [ethernet]
? (192.168.1.85) at 9a:5a:b6:xx:xx:xx on en0 ifscope permanent [ethernet]
? (192.168.1.255) at ff:ff:ff:ff:ff:ff on en0 ifscope [ethernet]
? (224.0.0.251) at 1:0:5e:0:0:fb on en0 ifscope permanent [ethernet]
? (239.255.255.250) at 1:0:5e:7f:ff:fa on en0 ifscope permanent [ethernet]
```

`1.1.1.1` is off-link, so there is no ARP request for it. The router is the only entry learned through ARP. The others are the Mac itself, the subnet broadcast address and two multicast groups, whose MACs are calculated from the IP. `permanent` means the entry doesn't expire.

</details>

### Exercise 2 — Ping an address nobody uses

Terminal 1:

```sh
sudo tcpdump -eni en0 arp and host 192.168.1.250
```

- `-e` shows the Ethernet header, `-n` shows numbers only, `-i en0` picks the interface.
- `arp and host 192.168.1.250` keeps only ARP frames that involve that IP.

Terminal 2:

```sh
ping -c 8 192.168.1.250; arp -an | grep 250
```

- `-c 8` sends 8 pings; `grep 250` keeps only the lines containing `250`.

What will tcpdump show? Does any ping leave the Mac?

<details>
<summary>Result</summary>

Five requests, about one second apart, and no reply:

```
01:03:36.419983 9a:5a:b6:xx:xx:xx > ff:ff:ff:ff:ff:ff, ethertype ARP (0x0806), length 42: Request who-has 192.168.1.250 tell 192.168.1.85, length 28
...
01:03:40.435904 9a:5a:b6:xx:xx:xx > ff:ff:ff:ff:ff:ff, ethertype ARP (0x0806), length 42: Request who-has 192.168.1.250 tell 192.168.1.85, length 28
```

```
Request timeout for icmp_seq 3
ping: sendto: No route to host
Request timeout for icmp_seq 4
ping: sendto: Host is down
...
8 packets transmitted, 0 packets received, 100.0% packet loss
? (192.168.1.250) at (incomplete) on en0 ifscope [ethernet]
```

No ping leaves: there is no destination MAC. `8 packets transmitted` counts what ping tried to send. This capture can't prove it, because its filter hides ICMP; exercise 4 uses a wider filter.

</details>

### Exercise 3 — Find the cache timeout

```sh
sysctl net.link.ether.inet.max_age
```

- `sysctl` reads kernel settings; this one is the maximum lifetime of an ARP entry, in seconds.

<details>
<summary>Result</summary>

`net.link.ether.inet.max_age: 1200`, which is 20 minutes.

</details>

### Exercise 4 — Give a missing host a MAC

Terminal 1:

```sh
sudo tcpdump -eni en0 host 192.168.1.250
```

- Same options as exercise 2, but without `arp`, so ICMP is shown too.

Terminal 2:

```sh
ping -c 2 192.168.1.250
sudo arp -s 192.168.1.250 aa:aa:aa:aa:aa:aa
ping -c 2 192.168.1.250
sudo arp -d 192.168.1.250
```

- `arp -s` adds a static entry with a made-up MAC; `arp -d` deletes it again.

What changes in the capture after the static entry is added? Does the ping succeed?

<details>
<summary>Result</summary>

Not run yet.

</details>

## Lab idea: moving an IP between hosts

**Not built yet.** This describes a Docker lab to build in `ch04/lab/` later, following `ch02/lab/`.

Three containers on one network:

```
client ───┐
server A ─┼── one network, shared IP moves from A to B
server B ─┘
```

Each container has its own fixed address. The shared IP is an extra address that starts on server A.

| Stage | What to do | What it shows |
|---|---|---|
| 1. Normal | Ping the shared IP from the client, then print its cache (`ip neigh`) | The shared IP maps to A's MAC |
| 2. Silent move | Remove the shared IP from A and add it to B, with no announcement; ping again straight away and capture on A and B | The client still sends to A's MAC, so the pings fail although B is ready |
| 3. Announce | Repeat the move, then send a gratuitous ARP from B (`arping -U`) | The client's entry changes to B's MAC and the pings work |
| 4. Conflict | Give the shared IP to A and B at the same time; probe it from the client (`arping -D`) | Replies from two different MACs for one IP |
| 5. Poison | From B, claim an IP that belongs to A, without owning it | The client believes it: ARP doesn't check who is telling the truth |

Points to check when building the lab:

- Linux rechecks an entry soon after about 30 seconds, so in stage 2 the client can recover by itself. Raise `base_reachable_time_ms` on the client to keep the old entry long enough to see the problem.
- IP forwarding must be off on A, or it may pass the client's packets on to B in stage 2.
- The image needs `arping` as well as the tools in the `ch02/lab/` Dockerfile.
