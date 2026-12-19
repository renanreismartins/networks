# Chapter 3 — Ethernet and the IEEE 802 standards (section 3.2)

Notes from studying *TCP/IP Illustrated, Volume 1*, section 3.2. IPv4 only.

## Questions

Try to answer these before looking at the answers below.

1. **Frame:** what does Ethernet add around an IP packet, and why isn't the IP header enough?
2. **MAC addresses:** how is one structured, who assigns it, and what does `ff:ff:ff:ff:ff:ff` mean?
3. **MAC vs IP across hops:** when a packet crosses a router, which addresses change and which stay the same?
4. **EtherType:** how does the receiver know whether a frame carries IPv4, ARP or something else?
5. **Frame sizes:** how big can a frame be if the MTU is 1500? Why is there also a minimum size?
6. **FCS:** how does a receiver detect a damaged frame, and what does it do with it? Why a CRC and not a sum?
7. **VLAN tag (802.1Q):** what does it add to the frame?
8. **The IEEE 802 family:** what do 802.3, 802.11 and 802.1 refer to?
9. **Shared Ethernet and CSMA/CD:** how did hosts share one cable, and why does this rarely matter now?

## Answers

### 1. Frame

```
[ dst MAC: 6 ][ src MAC: 6 ][ EtherType: 2 ][ payload: 46-1500 ][ FCS: 4 ]   (bytes)
```

The IP header only names the final destination (`1.1.1.1`). The packet has to reach the router first, and the router's address is not in the IP header. The frame carries the router's MAC, which gets the packet across this one link.

### 2. MAC addresses
A MAC has 6 pairs of hex digits. One hex **digit** is 4 bits, so a **pair** is 8 bits: 6 × 8 = **48 bits** (IPv4 has 32).

```
2c:96:82  :  xx:xx:xx
  OUI         device number
```

- The IEEE assigns the first half, the **OUI**, to a manufacturer. The manufacturer numbers its own devices with the second half, so two manufacturers never clash.
- Software can override the address. The second bit from the right in the first byte says which kind it is: 0 = assigned by the manufacturer, 1 = set locally.
- `ff:ff:ff:ff:ff:ff` (all ones) is **broadcast**: every device on the same local link processes it. Routers do not forward it.

### 3. MAC vs IP across hops

```
 Mac ────── link 1 ────── Router ────── link 2 ────── Server
 IP  192.168.1.85                                     IP  10.0.0.5
 MAC aa                 MAC bb | MAC cc               MAC dd
```

The same request on each link, ignoring NAT:

| | Source MAC | Destination MAC | Source IP | Destination IP |
|---|---|---|---|---|
| Link 1 | `aa` | `bb` | `192.168.1.85` | `10.0.0.5` |
| Link 2 | `cc` | `dd` | `192.168.1.85` | `10.0.0.5` |

The router takes the IP packet out of one frame and puts it into a new one. **The MACs change on every link; the IPs stay the same from end to end.** NAT is the exception: it rewrites IPs.

**Easy to mix up:** the IPs only swap in the *reply*. Link 2 of the request still has the original source and destination IPs.

### 4. EtherType
It tells the OS which code gets the payload.

| EtherType | Payload |
|---|---|
| `0x0800` | IPv4 |
| `0x0806` | ARP |
| `0x86DD` | IPv6 |
| `0x8100` | VLAN tag (802.1Q) |

TCP, UDP and ICMP are not in the list, because they travel inside IP. Each layer has its own field for this choice:

| Layer | Field | Chooses |
|---|---|---|
| Ethernet | EtherType | IPv4, ARP, ... |
| IP | Protocol | TCP, UDP, ICMP, ... |
| TCP/UDP | Destination port | the application |

### 5. Frame sizes
The MTU limits the **payload**, not the whole frame:

| | Header | Payload | FCS | Frame |
|---|---|---|---|---|
| Maximum | 14 | 1500 | 4 | **1518** |
| Minimum | 14 | 46 | 4 | **64** |

A smaller payload is padded with zeros. An ARP message is 28 bytes, so it needs 46 − 28 = 18 bytes of padding. The reason for the minimum is in answer 9.

**Jumbo frames** raise the MTU to about 9000. Every device on the link has to support them.

### 6. FCS
The sender runs a calculation (a **CRC**) over the frame and puts the result in the last 4 bytes. The receiver repeats the calculation and compares.

The same idea with a simple sum:

```
sent:      5   3   2   | 10
received:  5   7   2   | 10      5 + 7 + 2 = 14, not 10 → damaged
```

**Why a CRC and not a sum?** With a sum, two changes can cancel out:

```
sent:      5   3   2   | 10
received:  6   2   2   | 10      6 + 2 + 2 = 10 → looks fine, but it is damaged
```

A CRC catches far more errors than a sum, including this kind.

A damaged frame is **silently dropped**. Ethernet does not repair it or tell the sender. With TCP, the original TCP sender gets no acknowledgment and sends the data again. With UDP, nobody retries unless the application does.

### 7. VLAN tag (802.1Q)
A VLAN lets one switch act as several separate networks. A 4-byte tag, like a sticker on a parcel, says which one the frame belongs to:

```
[ dst MAC: 6 ][ src MAC: 6 ][ tag: 4 ][ EtherType: 2 ][ payload ][ FCS: 4 ]

tag = [ 0x8100: 16 bits ][ priority and a flag: 4 bits ][ VLAN number: 12 bits ]
```

- The MTU is still 1500, so the largest frame becomes 1518 + 4 = **1522** bytes.
- 12 bits give 2^12 = 4096 numbers. Two are reserved, which leaves **4094** VLANs.

### 8. The IEEE 802 family

| Standard | Covers |
|---|---|
| 802.3 | wired Ethernet |
| 802.11 | Wi-Fi |
| 802.1 | shared features, such as bridging and VLANs (802.1Q) |

### 9. Shared Ethernet and CSMA/CD
All hosts were on one cable, and only one could transmit successfully at a time:

1. **Listen** first, and send only when the cable is quiet (CSMA).
2. Two hosts can still start at the same moment. They keep listening while sending, notice the **collision** and stop (CD).
3. Each waits a **random** time before retrying. With the same fixed wait they would collide again. The random range doubles after each new collision (exponential backoff).

**Why frames have a minimum size:** a host only notices a collision while it is still sending. 64 bytes keeps it sending long enough for the collision signal to come back from the far end of the cable.

**Today:** each host has its own cable to a switch, with separate paths for sending and receiving (full duplex), so there are no collisions. Wi-Fi still shares the air and uses a variant, CSMA/CA.

## Exercises

The commands are for macOS. Predict first, then run. The results are from my home network; the second half of each MAC is replaced with `xx`.

### Exercise 1 — See the MACs in a ping

```sh
ifconfig en0 | grep ether      # your Mac
arp -n 192.168.1.1             # your router
sudo -v
sudo tcpdump -eni en0 -c 2 icmp and host 1.1.1.1 & sleep 2; ping -c 1 1.1.1.1; wait
```

| Command | What it does |
|---|---|
| `ifconfig en0` | shows the settings of the interface `en0`; `grep ether` keeps only the line with the MAC |
| `arp -n 192.168.1.1` | shows the MAC the Mac has stored for that IP; `-n` = numbers only, no name lookup |
| `sudo -v` | asks for your password now, so the background command doesn't have to |
| `tcpdump` | prints frames as they pass through an interface |
| `ping -c 1 1.1.1.1` | sends one echo request; `-c 1` = stop after 1 |

The `tcpdump` parameters (`-eni en0` is `-e -n -i en0` written together):

| Parameter | Meaning |
|---|---|
| `-e` | show the Ethernet header (MACs and EtherType) |
| `-n` | show numbers, without looking up names |
| `-i en0` | capture on the interface `en0` |
| `-c 2` | stop after 2 frames |
| `icmp and host 1.1.1.1` | filter: only ICMP packets to or from this IP |

The rest runs both from one terminal: `&` puts tcpdump in the background, `sleep 2` gives it time to start, and `wait` waits for it to finish.

In the echo **reply**, whose MAC and whose IP are the source?

<details>
<summary>Result</summary>

The router's MAC, but `1.1.1.1`'s IP:

```
9a:5a:b6:xx:xx:xx > 2c:96:82:xx:xx:xx, ethertype IPv4 (0x0800), length 98: 192.168.1.85 > 1.1.1.1: ICMP echo request, id 6229, seq 0, length 64
2c:96:82:xx:xx:xx > 9a:5a:b6:xx:xx:xx, ethertype IPv4 (0x0800), length 98: 1.1.1.1 > 192.168.1.85: ICMP echo reply, id 6229, seq 0, length 64
```

The router's own IP, `192.168.1.1`, appears nowhere.

</details>

### Exercise 2 — Manufacturer or software?

The first byte of the router's MAC is `2c`, and the Mac's is `9a`. Write both in binary. Which address was set by software?

<details>
<summary>Result</summary>

- `2c` = `0010 1100` → the second bit from the right is 0: assigned by the manufacturer
- `9a` = `1001 1010` → it is 1: set by software, probably the macOS Private Wi-Fi Address feature

</details>

### Exercise 3 — Hardware address vs address in use

Not run yet.

```sh
networksetup -getmacaddress en0    # the hardware address
ifconfig en0 | grep ether          # the address in use
```

`networksetup` reads and changes macOS network settings; `-getmacaddress en0` prints the hardware MAC of `en0`. `ifconfig` shows the one the interface is using now.

Are they the same?

<details>
<summary>Expected result</summary>

Different, if Private Wi-Fi Address is on for this network.

</details>

### Exercise 4 — Capture an ARP exchange

This makes the Mac forget the router's MAC, so it has to ask again:

```sh
sudo -v
sudo tcpdump -eni en0 -c 2 arp and host 192.168.1.1 & sleep 2; sudo arp -d 192.168.1.1; ping -c 1 1.1.1.1; wait
```

- `arp -d 192.168.1.1` deletes the stored MAC for that IP. It is safe: the Mac asks again as soon as it needs it.
- `arp and host 192.168.1.1` is the tcpdump filter: only ARP frames that involve this IP.
- `ping` gives the Mac something to send, which triggers the ARP request.

The other parameters are explained in exercise 1.

What are the EtherType and the destination MAC of the request and of the reply?

<details>
<summary>Result</summary>

```
9a:5a:b6:xx:xx:xx > ff:ff:ff:ff:ff:ff, ethertype ARP (0x0806), length 42: Request who-has 192.168.1.1 tell 192.168.1.85, length 28
2c:96:82:xx:xx:xx > 9a:5a:b6:xx:xx:xx, ethertype ARP (0x0806), length 42: Reply 192.168.1.1 is-at 2c:96:82:xx:xx:xx, length 28
```

The request is broadcast, because the Mac does not know the router's MAC yet. The reply goes only to the Mac (unicast), because the request said who was asking.

</details>

### Exercise 5 — Explain the lengths

The ping frame has `length 98` with 56 data bytes, and the ARP frame has `length 42` with a 28-byte message. How big is the Ethernet header? Why is the ARP frame smaller than 64 bytes?

<details>
<summary>Result</summary>

```
ping:  [ Ethernet: 14 ][ IP: 20 ][ ICMP: 8 ][ data: 56 ]  =  98
ARP:   [ Ethernet: 14 ][ ARP message: 28 ]                =  42
```

The header is 14 bytes: 6 + 6 + 2. tcpdump normally does not show the 4-byte FCS.

There is no padding in the capture either. tcpdump sees the request before any padding is added, and the reply probably has none because `en0` is Wi-Fi, which has no 64-byte minimum. On a cable, received ARP replies often show `length 60`.

</details>
