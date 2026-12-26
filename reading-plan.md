# Reading plan: TCP/IP Illustrated Vol. 1 (2nd ed.), practical track

**READ** = study closely · **SKIM** = one pass for the idea · **SKIP** = ignore · 🧪 = lab · ✅ = done

Section numbers and titles are from memory of the 2nd edition; check them against your table of contents.
Chapter introductions and summaries are left out: read them all, they are short.

## Part 1: Foundations

- **Chapter 1: Introduction**
  - 1.1 Architectural principles — READ — packet switching, end-to-end argument, fate sharing
  - 1.2 Design and implementation — READ — layering, encapsulation, demultiplexing
  - 1.3 Architecture and protocols of the TCP/IP suite — READ — the layers, ports, who talks to whom
  - 1.4 Internets, intranets, extranets — SKIM
  - 1.5 Designing applications — SKIM — client/server, sockets API
  - 1.6 Standardization process — SKIP
  - 1.7 Implementations and software distributions — SKIP
  - 1.8 Attacks — SKIM

- **Chapter 2: The Internet Address Architecture** ✅
  - 2.2 Expressing IP addresses — READ
  - 2.3 Basic IP address structure — READ — prefixes, masks, subnetting
  - 2.4 CIDR and aggregation — READ — route summarization
  - 2.5 Special-use addresses — READ — private ranges, loopback, link-local
  - 2.6 Allocation — SKIP
  - 2.7 Unicast address assignment — SKIM
  - 2.8 Attacks — SKIM

- **Chapter 3: Link Layer**
  - 3.2 Ethernet and the IEEE 802 standards — READ ✅ — frame format, MAC addresses, frame sizes — [notes and exercises](ch03/ch03-ethernet.md)
  - 3.3 Full duplex, power save, autonegotiation, flow control — SKIP
  - 3.4 Bridges and switches — READ ✅ — MAC learning, VLANs; spanning tree as an idea only — [notes and exercises](ch03/ch03-switches.md) (🧪 lab still to do)
  - 3.5 Wireless LANs (802.11) — SKIP
  - 3.6 Point-to-Point Protocol — SKIP
  - 3.7 Loopback — READ ✅ — [notes and exercises](ch03/ch03-loopback.md)
  - 3.8 MTU and path MTU — READ ✅ — [notes and exercises](ch03/ch03-mtu.md)
  - 3.9 Tunneling basics — READ ✅ — the basis of cloud overlays and VPNs — [notes and exercises](ch03/ch03-tunneling.md) (🧪 lab described there, still to do)
  - 3.10 Attacks — SKIM ✅ — [notes and exercises](ch03/ch03-attacks.md) (🧪 MAC flooding lab described there, still to do)
  - 🧪 Linux bridge, veth pairs and VLAN tags; a GRE or VXLAN tunnel between two namespaces

- **Chapter 4: ARP** ✅ — [notes and exercises](ch04/ch04-arp.md)
  - 4.2 An example — READ ✅
  - 4.3 ARP cache — READ ✅
  - 4.4 ARP frame format — READ ✅
  - 4.5 ARP examples — READ ✅
  - 4.6 ARP cache timeout — READ ✅
  - 4.7 Proxy ARP — SKIM ✅
  - 4.8 Gratuitous ARP and address conflict detection — READ ✅ — how failover IPs move
  - 4.9 The arp command — SKIM ✅
  - 4.10 Using ARP to set an embedded device's address — SKIP
  - 4.11 Attacks — SKIM ✅
  - 🧪 Watch ARP in tcpdump, flush and poison the cache, move an IP between hosts (lab described in the notes, still to do)

- **Chapter 5: The Internet Protocol**
  - 5.2 IPv4 and IPv6 headers — READ ✅ the IPv4 header (TTL, DSCP/ECN, checksum), SKIM IPv6 — [notes and exercises](ch05/ch05-ipv4-header.md)
  - 5.3 IPv6 extension headers — SKIP
  - 5.4 IP forwarding — READ ✅ — longest-prefix match, next hop, forwarding table — [notes and exercises](ch05/ch05-ip-forwarding.md) (🧪 lab described there, still to do)
  - 5.5 Mobile IP — SKIP
  - 5.6 Host processing of IP datagrams — READ ✅ — strong and weak host models — [notes and exercises](ch05/ch05-host-processing.md) (🧪 lab described there, still to do)
  - 5.7 Attacks — SKIM ✅ — [notes and exercises](ch05/ch05-attacks.md)
  - 🧪 Three-namespace router lab: static routes, `ip route get`, traceroute, a deliberate routing loop

## Part 2: Making a network usable

- **Chapter 6: System Configuration: DHCP and Autoconfiguration**
  - 6.2 DHCP — READ up to the message exchange and lease lifecycle (DORA, renew, relay), SKIP DHCPv6 detail
  - 6.3 Stateless address autoconfiguration — SKIM
  - 6.4 DHCP and DNS interaction — SKIP
  - 6.5 PPP over Ethernet — SKIP
  - 6.6 Attacks — SKIM
  - 🧪 Run dnsmasq as a DHCP server in the lab and capture a lease

- **Chapter 7: Firewalls and NAT**
  - 7.2 Firewalls — READ — stateless and stateful filtering, proxies
  - 7.3 Network address translation — READ — NAPT, connection tracking, hairpinning
  - 7.4 NAT traversal — SKIM — the idea of STUN, TURN and ICE
  - 7.5 Configuring packet-filtering firewalls and NATs — READ
  - 7.6 NAT for IPv4/IPv6 coexistence — SKIP
  - 7.7 Attacks — SKIM
  - 🧪 nftables: masquerade a private subnet, port-forward, inspect `conntrack -L` (maps to cloud NAT gateways and security groups)

- **Chapter 8: ICMPv4 and ICMPv6**
  - 8.2 ICMP messages — READ
  - 8.3 ICMP error messages — READ — destination unreachable, packet too big, time exceeded, redirect
  - 8.4 ICMP query and informational messages — READ — ping, and how traceroute uses ICMP
  - 8.5 Neighbor Discovery in IPv6 — SKIM
  - 8.6 Translating ICMPv4 and ICMPv6 — SKIP
  - 8.7 Attacks — SKIM
  - 🧪 Build traceroute by hand with TTLs; create a path-MTU black hole by dropping ICMP

- **Chapter 9: Broadcasting and Local Multicasting**
  - 9.2 Broadcasting — SKIM
  - 9.3 Multicasting — SKIP
  - 9.4 IGMP and MLD — SKIP
  - 9.5 Attacks — SKIP

- **Chapter 10: UDP and IP Fragmentation**
  - 10.2 UDP header — READ
  - 10.3 UDP checksum — READ
  - 10.4 Examples — READ
  - 10.5 UDP and IPv6 — SKIM
  - 10.6 UDP-Lite — SKIP
  - 10.7 IP fragmentation — READ
  - 10.8 Path MTU discovery with UDP — READ
  - 10.9 Interaction between fragmentation and ARP/ND — SKIP
  - 10.10 Maximum UDP datagram size — SKIM
  - 10.11 UDP server design — READ
  - 10.12 Translating UDP/IPv4 and UDP/IPv6 — SKIP
  - 10.13 UDP in the Internet — SKIM
  - 10.14 Attacks — SKIM
  - 🧪 Send oversized datagrams with `nc`, watch the fragments, set DF and observe the ICMP error

- **Chapter 11: Name Resolution and DNS**
  - 11.2 The DNS name space — READ
  - 11.3 Name servers and zones — READ — delegation, authoritative vs recursive
  - 11.4 Caching — READ — TTLs, negative caching
  - 11.5 The DNS protocol — READ — message format, record types, UDP vs TCP, zone transfers
  - 11.6 Sort lists, round-robin and split DNS — READ
  - 11.7 Open DNS servers and DynDNS — SKIM
  - 11.8 Transparency and extensibility — SKIP
  - 11.9 Translating DNS from IPv4 to IPv6 — SKIP
  - 11.10 LLMNR and mDNS — SKIP
  - 11.11 LDAP — SKIP
  - 11.12 Attacks — SKIM
  - 🧪 `dig +trace`; run an authoritative zone and a caching resolver; break a delegation and debug it

## Part 3: TCP (the core for distributed systems)

- **Chapter 12: TCP Preliminaries**
  - 12.1 Introduction — READ — ARQ, sliding windows, flow control
  - 12.2 Introduction to TCP — READ — byte stream, sequence and ack numbers
  - 12.3 TCP header and encapsulation — READ

- **Chapter 13: TCP Connection Management**
  - 13.2 Connection establishment and termination — READ — handshake, half-close, simultaneous open, timeouts
  - 13.3 TCP options — READ — MSS, window scale, SACK, timestamps
  - 13.4 Path MTU discovery with TCP — SKIM
  - 13.5 TCP state transitions — READ — the state machine, TIME_WAIT
  - 13.6 Reset segments — READ
  - 13.7 TCP server operation — READ — listen backlog, SYN queue
  - 13.8 Attacks — SKIM — SYN floods and SYN cookies
  - 🧪 Capture handshakes; trigger each kind of RST; fill a backlog; exhaust ephemeral ports with TIME_WAIT

- **Chapter 14: TCP Timeout and Retransmission**
  - 14.2 Simple timeout and retransmission example — READ
  - 14.3 Setting the retransmission timeout — READ — RTT estimation, backoff
  - 14.4 Timer-based retransmission — READ
  - 14.5 Fast retransmit — READ
  - 14.6 Retransmission with selective acknowledgments — READ
  - 14.7 Spurious timeouts and retransmissions — SKIM
  - 14.8 Packet reordering and duplication — SKIM
  - 14.9 Destination metrics — SKIP
  - 14.10 Repacketization — SKIP
  - 14.11 Attacks — SKIM
  - 🧪 `tc netem` loss and delay; watch retransmits and RTO with `ss -ti`

- **Chapter 15: TCP Data Flow and Window Management**
  - 15.2 Interactive communication — READ
  - 15.3 Delayed acknowledgments — READ
  - 15.4 Nagle algorithm — READ — and its bad interaction with delayed ACKs
  - 15.5 Flow control and window management — READ — zero window, window probes, silly window syndrome
  - 15.6 Urgent mechanism — SKIP
  - 15.7 Attacks — SKIM
  - 🧪 Slow reader that produces a zero window; toggle TCP_NODELAY and measure latency

- **Chapter 16: TCP Congestion Control**
  - 16.2 The classic algorithms — READ — slow start, congestion avoidance, cwnd and ssthresh
  - 16.3 Evolution of the standard algorithms — READ — NewReno, SACK recovery
  - 16.4 Handling spurious RTOs (Eifel) — SKIP
  - 16.5 An extended example — SKIM
  - 16.6 Sharing congestion state — SKIP
  - 16.7 TCP friendliness — SKIM
  - 16.8 TCP in high-speed environments — READ CUBIC only, SKIP the other variants
  - 16.9 Delay-based congestion control — SKIM
  - 16.10 Buffer bloat — READ
  - 16.11 Active queue management and ECN — READ
  - 16.12 Attacks — SKIP
  - 🧪 iperf3 through a `tc` rate limit; plot cwnd; compare reno, cubic and bbr

- **Chapter 17: TCP Keepalive**
  - 17.2 Description — READ — why idle connections die behind NATs and load balancers
  - 17.3 Attacks — SKIP
  - 🧪 Idle a connection past a conntrack timeout, then fix it with keepalives

## Part 4: Security

- **Chapter 18: Security: EAP, IPsec, TLS, DNSSEC and DKIM**
  - 18.2 Basic principles of information security — SKIM
  - 18.3 Threats to network communication — SKIM
  - 18.4 Basic cryptography and security mechanisms — READ
  - 18.5 Certificates, certificate authorities and PKI — READ
  - 18.6 TCP/IP security protocols and layering — SKIM
  - 18.7 Network access control: 802.1X and EAP — SKIP
  - 18.8 IPsec — SKIM — tunnel vs transport mode, the idea behind site-to-site VPNs
  - 18.9 TLS and DTLS — READ — the book covers TLS 1.2; read a TLS 1.3 summary after
  - 18.10 DNSSEC — SKIP
  - 18.11 DKIM — SKIP
  - 18.12 Attacks — SKIM
  - 🧪 Make your own CA, issue a certificate, inspect a handshake with `openssl s_client` and Wireshark

## Appendix: not in the book, needed for your goals

- **Routing protocols**
  - BGP and OSPF basics — enough to read a cloud route table and understand peering
- **Cloud networking**
  - VPC, subnets, route tables, security groups vs NACLs, NAT and internet gateways, peering, private endpoints
  - 🧪 Build a small VPC with Terraform after Part 2
- **Linux plumbing**
  - Network namespaces, veth, bridges, overlays — how containers and Kubernetes network
  - 🧪 Container networking from scratch after Part 1
- **Application layer**
  - HTTP/1.1, HTTP/2, QUIC and HTTP/3, L4 vs L7 load balancing, connection pools, timeouts and retries
- **Debugging toolkit, practised throughout**
  - tcpdump, Wireshark, `ss`, `ip`, `dig`, `mtr`, `curl -v`, `tc`
- **Capstone after Part 3**
  - 🧪 Debug pre-broken labs: bad route, MTU black hole, NAT timeout, DNS misdelegation, full backlog
