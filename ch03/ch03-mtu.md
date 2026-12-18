# Chapter 3 — MTU and path MTU (section 3.8)

Notes from studying *TCP/IP Illustrated, Volume 1*, section 3.8. IPv4 only.

## Questions

Try to answer these before looking at the answers below.

1. **MTU:** what does the MTU limit, and are headers included?
2. **Too big for a link:** your machine sends a 1500-byte packet, but a link halfway only carries 1400. What are the two possible outcomes?
3. **Path MTU:** what is the largest packet that can cross a whole route without being split or dropped?
4. **Discovery:** your machine only knows the MTU of its own link. How can it find out the path MTU?
5. **Black hole:** what happens if a firewall blocks all ICMP? Why does the connection open but a big upload hang?

## Answers

### 1. MTU
The largest IP packet a link carries in one piece, **headers included**. Ethernet's is 1500 bytes.

```
[ IP header: 20 ][ ICMP header: 8 ][ data: 1472 ]  =  1500 bytes
```

### 2. Too big for a link
It depends on the **DF** ("Don't Fragment") flag in the IPv4 header:

- **DF not set:** the router can split the packet (fragmentation), and the destination puts the pieces back together.
- **DF set:** the router drops the packet and sends back an ICMP error, "fragmentation needed", with the MTU of the link that was too small. Most TCP traffic today sets DF.

### 3. Path MTU
The smallest MTU of any link along the route. Here it is 1400:

```
you --1500-- R1 --9000-- R2 --1400-- R3 --1500-- server
```

It belongs to the route, not to the machine: it can change if the route changes, and can differ in each direction.

### 4. Path MTU Discovery (PMTUD)
1. Send packets at the MTU of your own link (1500) with DF set.
2. The router before the small link drops one and replies "fragmentation needed, MTU 1400".
3. Remember 1400 for that destination and resend in smaller packets.
4. If an even smaller link comes later, the same thing happens again.

### 5. PMTU black hole
```
you --1500-- [firewall] -- R1 -- R2 --1400-- R3 -- server
              blocks ICMP
```

1. The 1500-byte packet is dropped at R2.
2. The ICMP error is lost at the firewall, so the sender only sees packet loss.
3. TCP resends the same 1500 bytes, which are dropped again, until it gives up.

Small packets still get through, so the TCP handshake and typed `ssh` commands can work while an `scp` upload hangs. (`ssh` can also hang while connecting, because its key exchange sometimes uses big packets.)

**Symptom to remember:** it connects fine, but hangs when sending a lot of data.

**Fixes:** let "fragmentation needed" errors through the firewall, or lower the packet size.

## Exercises

The commands are for macOS. Predict first, then run. The results are from my home network, so the numbers may differ on another one.

### Exercise 1 — Hit the limit with ping

`-D` sets DF, and `-s` sets the number of **data** bytes, without headers.

```sh
ping -D -c 3 -s 1472 1.1.1.1
ping -D -c 3 -s 1473 1.1.1.1
```

Who rejects each packet?

<details>
<summary>Result</summary>

| Data | Whole packet | Rejected by | Message |
|---|---|---|---|
| 1472 | 1500 | the router (`192.168.1.1`) | `frag needed and DF set (MTU 1480)` |
| 1473 | 1501 | the Mac itself, before sending | `sendto: Message too long` |

</details>

### Exercise 2 — Read the error

```
556 bytes from 192.168.1.1: frag needed and DF set (MTU 1480)
```

What does each part mean?

<details>
<summary>Result</summary>

| Part | Meaning |
|---|---|
| `556 bytes` | size of the error message itself, not of the ping |
| `from 192.168.1.1` | the router sent the error, not `1.1.1.1` |
| `frag needed` | the packet is too big for the next link |
| `and DF set` | the router was not allowed to split it, so it dropped it |
| `(MTU 1480)` | the next link accepts at most 1480 bytes |

</details>

### Exercise 3 — Measure the path MTU

Find the largest `-s` value that gets a reply, and check that one more fails:

```sh
ping -D -c 3 -s <size> 1.1.1.1
```

<details>
<summary>Result</summary>

1452 works and 1453 fails.

`path MTU = largest working -s + 28` → 1452 + 28 = **1480**

</details>

### Exercise 4 — Change the Mac's MTU

Not run yet.

```sh
networksetup -getMTU en0
sudo ifconfig en0 mtu 1480        # temporary
ping -D -c 3 -s 1472 1.1.1.1
sudo ifconfig en0 mtu 1500        # put it back
```

Who rejects the packet this time, and with which message?

<details>
<summary>Expected result</summary>

The Mac itself, with `Message too long`: the packet is 1500 bytes and its own link now accepts only 1480, so it never reaches the router.

</details>
