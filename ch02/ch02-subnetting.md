# Chapter 2 — Subnetting

Notes from studying *TCP/IP Illustrated, Volume 1*, chapter 2.

## Key concepts

### An IP address has two parts
An IPv4 address is 32 bits (4 octets of 8 bits). It packs two pieces of information:

```
[ network bits ][ host bits ]
"which network"  "which device"
```

Like a phone number: the area code says the region, the rest says the specific phone.

### The prefix (/N) and the mask
- `/27` means the **first 27 bits are the network part**; the remaining 32 − 27 = 5 bits are the host part.
- The **mask** is the same thing written out: N ones followed by zeros.
  - `/27` → `11111111.11111111.11111111.11100000` → `255.255.255.224`
  - `/28` → `11111111.11111111.11111111.11110000` → `255.255.255.240`

### Why subnetting exists
In the old classful scheme a site got a big block (e.g. class B `128.32.0.0` → ~65k hosts on one flat network). Subnetting lets the site **borrow bits from the host part** to number its own internal networks (one per building/LAN). The outside world still sees one network; only the site's routers know the subnets.


### Network, broadcast, usable hosts
| | Host bits | Meaning |
|---|---|---|
| Network address | all 0 | identifies the network itself |
| Broadcast address | all 1 | "every device on this network" |
| Usable hosts | everything in between | assignable to devices |

- Total addresses = 2^(host bits)
- Usable hosts = 2^(host bits) − 2 (network and broadcast are reserved)

### "Is the destination on my network?"
This is what a host does every time it sends a packet:

```
if (my_ip AND mask) == (dest_ip AND mask):
    deliver directly on the LAN
else:
    send to the router
```

Addresses that *look* close can be on different networks (see exercise 2).

### Why AND with the mask?

**What AND does, bit by bit**

```
1 AND x = x   → a 1 in the mask keeps the IP's bit
0 AND x = 0   → a 0 in the mask wipes the IP's bit to 0
```

The mask is a template: **1s over the network part, 0s over the host part**. So ANDing an IP with the mask **keeps the network part and erases the host part**:

```
IP    10   = 0000 1010
mask  240  = 1111 0000
             ---------
AND        = 0000 0000 = 0     → 10.1.1.0
```

**Why you'd want to erase the host part**

An IP address has two parts in one number: *which network* and *which machine inside it*. ANDing with the mask throws away "which machine" and leaves only "which network". That's the network's ID.

This is useful because **every address in the same network gives the same result**:

| IP | last octet (binary) | AND 1111 0000 | network |
|---|---|---|---|
| 10.1.1.10 | 0000 1010 | 0000 0000 | 10.1.1.0 |
| 10.1.1.12 | 0000 1100 | 0000 0000 | 10.1.1.0 |
| 10.1.1.15 | 0000 1111 | 0000 0000 | 10.1.1.0 |
| 10.1.1.20 | 0001 0100 | 0001 0000 | **10.1.1.16** ← different network |

**How this connects to the routing table**

A route describes a **group** of addresses, not a single machine, so it's named after the group's ID (`.0`), not after host-a's own address (`.10`). When host-a wants to send a packet, it does the same AND on the destination IP:
- If the result is `10.1.1.0`, the destination matches the route, so host-a delivers it **directly** through eth0.
- If the result is anything else (like `.16`), there's no matching route. With no `default` line, the packet can't be sent.

This is the same calculation you used in Predict 1 to find the network address. The block method and the AND method are two ways of getting the same answer.

### Converting binary ↔ decimal
Bit values in an octet:

```
128  64  32  16   8   4   2   1
```

- Binary → decimal: add the values where the bit is 1. `11100000` = 128 + 64 + 32 = 224.
- Decimal → binary: from the left, subtract each value that fits (write 1), else write 0.
  200 → 200−128=72 (1), 72−64=8 (1), 32 no (0), 16 no (0), 8−8=0 (1), 0,0,0 → `11001000`.

---

## Exercise 1 — Network, broadcast and host range of `172.16.5.200/27`

1. **Mask in binary** — 27 ones: `11111111.11111111.11111111.11100000`
   (3 full octets = 24 bits, 3 ones left for the last octet)
2. **Mask in decimal** — `11100000` = 128 + 64 + 32 = 224 → `255.255.255.224`
3. **First three octets** — `172.16.5` AND `255.255.255` = `172.16.5` (unchanged)
4. **Last octet of the IP in binary** — 200 = `11001000`
5. **AND the last octet with the mask**
   ```
   200:   11001000
   mask:  11100000
   AND:   11000000  = 192
   ```
6. **Network address** — put the octets together: `172.16.5.192`
   - Check: `172.16.5.210/27` → 210 = `11010010` AND `11100000` = `11000000` = 192 → same network.
7. **Broadcast address** — keep the network bits (`110`), set the 5 host bits to 1:
   `110 11111` = 223 → `172.16.5.223`
   (Mistake to avoid: setting *all* 8 bits to 1 would change the network bits too.)
8. **Usable range and count**
   - First usable: network + 1 = `172.16.5.193`
   - Last usable: broadcast − 1 = `172.16.5.222`
   - 2⁵ = 32 addresses, 30 usable

| | Value |
|---|---|
| Mask | `255.255.255.224` |
| Network | `172.16.5.192` |
| Broadcast | `172.16.5.223` |
| Usable range | `.193` – `.222` |
| Usable hosts | 30 |

---

## Exercise 2 — Are `10.1.1.10/28` and `10.1.1.20/28` on the same network?

1. **Take the mask** — the IP is 32 bits (4 octets); the first 28 bits are for the network, the rest for the hosts:
   `11111111 11111111 11111111 11110000`
2. **Convert the last octet of the mask to decimal**
   ```
   128  64  32  16   8   4   2   1
     1   1   1   1   0   0   0   0   = 128 + 64 + 32 + 16 = 240
   ```
3. **Mask in decimal** — `255.255.255.240`
4. **Which octet matters** — the first three octets (`10.1.1`) pass through the AND unchanged, so only the last octet can differ.
5. **Convert the last octet of each IP to binary** (10 and 20)
   `00001010` and `00010100`
6. **AND each IP with the mask**
   ```
   10:    00001010        20:    00010100
   mask:  11110000        mask:  11110000
   AND:   00000000        AND:   00010000
   ```
7. **Compare**
   - `00000000` = 0 → network `10.1.1.0`
   - `00010000` = 16 → network `10.1.1.16`
   - `10.1.1.0` ≠ `10.1.1.16`

**Conclusion:** different networks, so `.10` cannot deliver to `.20` directly; it sends the packet to the **router**, which forwards it. The deciding bit was the one worth 16: it is a network bit under /28, and it is 1 in `20` but 0 in `10`.

---

## Exercise 3 — Split `192.168.1.0/24` into subnets of at least 25 hosts

**Prefix** = the `/N` part (prefix length): how many leading bits are the network part. `/27` and `255.255.255.224` say the same thing in two notations (the `/N` form is CIDR notation).

1. **Host bits available** — a /24 uses 24 of the 32 bits for the network, leaving **8 host bits**.
   As one network: 2⁸ = 256 addresses, 256 − 2 = **254 usable hosts**.
2. **Host bits needed for at least 25 hosts** — usable = 2^(host bits) − 2
   - 4 bits → 2⁴ − 2 = 14 usable ✗ (not enough)
   - 5 bits → 2⁵ − 2 = 30 usable ✓
   Each subnet needs to keep **5 host bits**.
3. **The prefix** — 32 − 5 host bits = 27 network bits → **/27**
4. **Borrowed bits and number of subnets** — from /24 to /27, **3 bits** moved from the host part to the network part.
   subnets = 2^(borrowed bits) = 2³ = **8 subnets**
   (Mistake to avoid: it's 2³, not 2⁸. The power is the number of *borrowed* bits.)

**Answer:** use /27, which gives 8 subnets of 30 usable hosts each.

```
[ s s s | h h h h h ]
 3 borrowed  5 host
 → 2³ = 8     → 2⁵ − 2 = 30
   subnets      usable hosts
```

### Why 8 subnets of 30 usable hosts?
The last octet is split into 3 borrowed (subnet) bits and 5 host bits:

```
[ s s s | h h h h h ]
 subnet    host
```

- The **s bits pick the piece**: 2³ = 8 combinations → 8 subnets.
- The **h bits run from all 0s to all 1s inside each piece**: 2⁵ = 32 addresses → 30 usable.

| Piece | s bits | Last octet (binary) from → to | Addresses |
|---|---|---|---|
| 1 | `000` | `000 00000` → `000 11111` | `.0` – `.31` |
| 2 | `001` | `001 00000` → `001 11111` | `.32` – `.63` |
| 3 | `010` | `010 00000` → `010 11111` | `.64` – `.95` |
| 4 | `011` | `011 00000` → `011 11111` | `.96` – `.127` |
| 5 | `100` | `100 00000` → `100 11111` | `.128` – `.159` |
| 6 | `101` | `101 00000` → `101 11111` | `.160` – `.191` |
| 7 | `110` | `110 00000` → `110 11111` | `.192` – `.223` (exercise 1's network) |
| 8 | `111` | `111 00000` → `111 11111` | `.224` – `.255` |

Sanity check: 8 pieces × 32 addresses = 256 = the whole /24.

### The prefix sets the size, the starting block sets the count
Think of cutting a cake into slices of a fixed size: the `/27` is the **slice size** (always 32 addresses, 30 usable); the number of slices depends on the **cake** you start with.

| Start | Cut into | Borrowed bits | Subnets | Usable hosts each |
|---|---|---|---|---|
| `192.168.1.0/24` | /27 | 3 | 2³ = 8 | 30 |
| `10.0.0.0/16` | /27 | 11 | 2¹¹ = 2,048 | 30 |

### Counting traps
- **Largest value ≠ count:** 4 bits hold 0–15; the largest value is 15, but the count is 16.
- **Distance ≠ count:** 223 − 192 = 31 is the distance; the count of addresses from .192 to .223 is 32.
  **count = last − first + 1** (e.g. .193 to .222 → 222 − 193 + 1 = 30 usable).

General formulas:
- subnets = 2^(borrowed bits)
- usable hosts per subnet = 2^(host bits) − 2

---

## Check answers on the Mac

```sh
ipconfig getifaddr en0              # your IP
ipconfig getoption en0 subnet_mask  # your mask
netstat -rn -f inet                 # routing table ("default" = your router)

python3 -c "
import ipaddress as ip
n = ip.ip_interface('172.16.5.200/27').network
print(n, n.broadcast_address, n.num_addresses - 2, 'usable hosts')
print(ip.ip_address('172.16.5.210') in n)"
```
