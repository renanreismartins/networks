# Chapter 3 — Link-layer attacks (section 3.10)

Notes from studying *TCP/IP Illustrated, Volume 1*, section 3.10. IPv4 only. This section was a skim.

## Questions

Try to answer these before looking at the answers below.

1. **Sniffing and promiscuous mode:** which frames does a NIC normally keep, what does promiscuous mode change, and why does a switch limit what a sniffer sees?
2. **MAC flooding:** how can an attacker make a switch behave like a hub, and what stops it?
3. **STP attacks:** what happens if a host pretends to be a switch and claims to be the root bridge?
4. **Wi-Fi attacks:** if radio waves reach every antenna, why can't you read your neighbours' frames? What do WEP, WPA and WPA2 change?
5. **Tunnel and PPP attacks:** how does a tunnel get past a firewall, and what is wrong with sending a password over the link?

## Answers

### 1. Sniffing and promiscuous mode
In normal mode a NIC keeps a frame only if its destination MAC is:

- the NIC's own address,
- the broadcast address `ff:ff:ff:ff:ff:ff`, or
- a multicast group the host has joined (how mDNS/Bonjour frames arrive).

Everything else is dropped by the NIC before the OS sees it. **Promiscuous mode** turns that filter off, so the NIC hands up every frame that reaches it.

It can only hand up what physically arrives:

- **Hub:** every frame is repeated out of every port, so any host can sniff everyone.
- **Switch:** a unicast frame goes out of the destination's port only. A sniffer sees its own traffic plus broadcast and multicast.

The real defence is encryption above the link layer (TLS, SSH, a VPN). Then a captured frame is unreadable anyway.

**Where I got stuck:** I first said the NIC drops broadcast frames. It can't: an ARP request is sent to `ff:ff:ff:ff:ff:ff`, and if the router's NIC dropped it, nobody would ever get an ARP reply.

### 2. MAC flooding
What a switch does with one arriving frame (source `A`, destination `B`, in on port 1):

- **Learns the source:** "A is on port 1" goes in the table.
- **Forwards by destination:** if `B` is in the table, out of B's port only. If not, it **floods** the frame out of every port except the one it came in on.

A flooded frame is the original frame, still addressed to `B`. It is not a broadcast frame, and the switch does not send a question to "find" B (asking is what hosts do with ARP). While B is unknown, a sniffer on another port sees A's frames to B.

The attack keeps the switch in that state:

1. The MAC table has a fixed size (a few thousand entries on a small switch).
2. The attacker sends a stream of frames, each with a different made-up **source** MAC. The switch learns them all and the table fills up. `macof` is a classic tool for this.
3. Real entries expire (about 5 minutes) and cannot be learned again, because there is no room.
4. Every frame is now flooded. The switch behaves like a hub.

**Defence: port security.** Two forms, and both stop flooding:

- A maximum number of source MACs per port (often 1). "Sticky" learning remembers the first one seen.
- A specific allowed MAC per port.

On a violation the switch drops the frames or shuts the port.

**Its limit:** it stops flooding, not impersonation. A MAC is just a value the sender writes, so an attacker can set their NIC to the allowed address. To check identity, networks use **802.1X**: the device must authenticate before the port carries traffic.

**Where I got stuck:** I said the switch puts the unknown destination in its table. It learns from the **source** address only; one frame tells it nothing about where the destination is.

### 3. STP attacks
Each switch has a **bridge ID**: a priority (default 32768) followed by its MAC address. Switches announce their IDs in BPDUs, and the **lowest bridge ID becomes the root**. Priority is compared first; the MAC only breaks ties. Nobody checks who sends a BPDU.

So an attacker on an ordinary port announces a lower ID (for example priority 0) and becomes the root. The tree is rebuilt around them:

- **Connected to two switches:** traffic between those switches can flow through the attacker, who can read or change it.
- **Connected to one:** nothing can pass through, but each re-election stops ports forwarding while the tree settles. Repeating it causes outages (denial of service).

It is "more traffic bends toward the attacker", not "all traffic goes to the attacker".

**Defence:** refuse STP on ports meant for end hosts. *BPDU guard* shuts the port when a BPDU arrives; *root guard* ignores a claim to be root.

### 4. Wi-Fi attacks
Radio is a shared medium, like a hub: other devices' frames do reach your antenna. Two things stop you reading them.

1. **The card filters them.** A Wi-Fi NIC joined to a network (*managed* mode) keeps only its own frames plus broadcast and multicast from its access point. Promiscuous mode is mostly ignored by Wi-Fi drivers. To get everything on the channel you need **monitor mode**, which delivers raw 802.11 frames, and usually drops your own connection while it runs.
2. **The contents are encrypted.** In monitor mode you see MAC addresses and sizes, but the payload is ciphertext.

| | Do other hosts' frames reach you? | Can you read them? |
|---|---|---|
| Hub | Yes | Yes |
| Switch | No | n/a |
| Wi-Fi, open network | Yes (monitor mode) | Yes |
| Wi-Fi, WPA2/WPA3 | Yes (monitor mode) | No, encrypted per device |

How good the encryption has been:

- **WEP:** one static key for everybody; the password *is* the key. Anyone who knows it can decrypt everyone's traffic. It is also broken: flaws in how it uses RC4 (a short, repeating 24-bit counter) let an attacker recover the key from captured traffic in minutes.
- **WPA:** a stopgap for the same old hardware, with keys that change per packet.
- **WPA2:** AES, and a separate session key per device. The baseline today; WPA3 tightens it further.

**The shared password** (WPA2-Personal, or WPA2-PSK, "pre-shared key") is the password you type to join a home network. It never encrypts traffic directly. When a device joins, a 4-way handshake mixes the password with random numbers from both sides and both MAC addresses to make a session key for that device. So the TV and the phone share a password but not a key.

The weak spot: everything in that recipe except the password travels in the clear. Someone who records the handshake can try passwords offline (so use a long passphrase), and someone who already knows the password can compute your session key. **WPA2-Enterprise** avoids this: each person logs in individually (802.1X) and keys come from that login.

MAC address filtering on Wi-Fi is not security. MACs are readable in the air even when the payload is encrypted, and easy to copy.

### 5. Tunnel and PPP attacks
A tunnel wraps a whole packet inside another one. A firewall looking at the outer packet sees only the two tunnel endpoints' IPs and, for GRE, protocol 47.

Take the rule "drop packets to TCP port 445" (file sharing):

- **Plain tunnel:** the rule does not match, because the outer header says GRE, not TCP. A smarter firewall could unwrap it and inspect the inner packet, since it is readable.
- **Encrypted tunnel:** no firewall can look inside. It can only allow or block the whole tunnel.

A tunnel is two-way, so the outside end gets a path *into* the network that skips the firewall. A tunnel endpoint is a second front door and needs guarding like one (which is why cloud VPN gateways have their own security rules).

**Blocking by port is weak anyway.** A port number is a convention; if you control both ends you can run the protocol on another port. Port rules work for inbound protection, where your own servers use the standard ports, and poorly against an insider. Stronger approaches are default deny (allow a short list, drop the rest) and recognising a protocol from its content.

**PPP authentication:**

- **PAP** sends the username and password as plain text. Anyone who can sniff the link gets them.
- **CHAP** never sends the password. The server sends a random number, the client replies with a hash of that number and the password, and the server compares. A sniffer gets a hash that is useless next time, because the challenge changes. The WPA2 handshake uses the same idea: prove you know the secret without sending it.

### The common thread
Each mechanism trusts what it is told: source MACs, BPDUs, port numbers. The attacks follow the rules and lie.

## Exercises

The commands are for macOS. Predict first, then run.

### Exercise 1 — What promiscuous mode shows on your network

Capture only the frames a normal NIC would have dropped. Use your phone while it runs, and press Ctrl-C after about 20 seconds.

```sh
sudo tcpdump -i en0 -n -e -c 5 "not ether host $(ifconfig en0 | awk '/ether/{print $2}') and not ether broadcast and not ether multicast"
```

- `sudo`: capturing needs root.
- `tcpdump`: the sniffer. It puts the interface in promiscuous mode by default.
- `-i en0`: capture on `en0` (usually Wi-Fi on a Mac).
- `-n`: do not resolve addresses to names.
- `-e`: print the Ethernet header, with source and destination MACs.
- `-c 5`: stop after 5 frames.
- `$(ifconfig en0 | awk '/ether/{print $2}')`: puts your own MAC into the filter.
- The filter keeps frames that are not to or from your MAC, not broadcast and not multicast: other hosts' unicast traffic.

How many frames do you expect, with a TV and a phone active on the same network?

<details>
<summary>Result</summary>

Nothing was captured.

The filter already removes my own traffic, so the test is whether the TV's and phone's frames reach my NIC. They do not get delivered, so there is nothing for promiscuous mode to keep.

My first reasoning was wrong: I said "the router is not sending anything to my MAC". The router sends my Mac plenty, but the filter excludes those frames.

On Wi-Fi the reason is not switch forwarding. The radio signal does arrive; the card in managed mode filters it out (answer 4).

</details>

### Exercise 2 — Root bridge election

Three switches announce:

- S1: priority 32768, MAC `…:aa`
- S2: priority 32768, MAC `…:bb`
- S3: priority 4096, MAC `…:cc`

Which becomes the root? What would an attacker announce to take over?

<details>
<summary>Result</summary>

S3: the lowest bridge ID wins, and priority is compared before the MAC. An attacker announces a lower priority still, such as 0.

</details>

### Exercise 3 — Monitor mode

Capture raw 802.11 frames from the air. Your Wi-Fi may disconnect while this runs.

```sh
sudo tcpdump -I -i en0 -n -e -c 20
```

- `-I`: monitor mode. The card delivers every 802.11 frame on the channel, from any device or network.
- `-i en0`, `-n`, `-e`: as in exercise 1; here `-e` prints the 802.11 header and its MAC addresses.
- `-c 20`: stop after 20 frames.

Do you expect to see MAC addresses that are not yours? Can you read the payload of data frames?

<details>
<summary>Result</summary>

Not run yet.

</details>

## Lab idea: MAC flooding

**Not built yet.** This describes a Docker lab to build in `ch03/lab/` later, following `ch02/lab/`.

Three containers on one Linux bridge whose MAC table is made deliberately tiny:

```
host A ──┐
host B ──┼── bridge (small MAC table)
host C ──┘   (attacker, runs the sniffer)
```

| Stage | What to do | What it shows |
|---|---|---|
| 1. Normal switching | Ping B from A, capture on C | C sees the ARP broadcast but none of the pings |
| 2. Read the table | Print the bridge's MAC table (`bridge fdb show`) | One learned entry per host, each on its own port |
| 3. Flood | From C, send frames with thousands of random source MACs (`macof` or a short scapy script); print the table again | The table is full of fake addresses |
| 4. Sniff | Wait for B's entry to expire (or shorten the ageing time), ping B from A again, capture on C | A's pings to B now appear on C: the bridge floods like a hub |
| 5. Defend | Limit learning on C's port (or turn learning off there), repeat the flood | The fake MACs are not learned and C sees nothing again |

A Linux bridge's table is large by default, so the attack only works if the lab caps it (`fdb_max_learned` on the bridge, which needs a recent kernel). Check that Docker's Linux kernel supports it first when building the lab.
