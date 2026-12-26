# Chapter 5 — Attacks on IP (section 5.7)

Notes from studying *TCP/IP Illustrated, Volume 1*, section 5.7. IPv4 only. This section was a skim.

## Questions

Try to answer these before looking at the answers below.

1. **Spoofing:** why can a sender put any source IP in a packet, and what can't it do with a false one?
2. **Reflection and amplification:** why go through other servers instead of flooding the victim directly?
3. **Defence:** where in the network can a forged source be detected?
4. **Header tricks:** how have IP options and fragments been abused?

## Answers

### 1. Spoofing
The source IP is just a value the sender writes. Nothing in the IP header proves it is true. But the **replies go to that address**, not to the attacker.

To open a TCP connection, the client must confirm a random number that the server has just sent. With a forged source, that number goes to the victim, so the attacker can't confirm it. The victim never asked for the connection and rejects the reply.

So a forged source works for sending, but not for having a conversation. The exception is an attacker who can see the replies on their way, for example through ARP spoofing.

### 2. Reflection and amplification
The attacker sends requests to many servers with the victim's IP as the source. The servers send all their answers to the victim.

```
attacker ── 10 Mbit/s, source = victim ──> DNS servers ── 500 Mbit/s ──> victim
```

- **Amplification:** a 60-byte query with a 3,000-byte answer multiplies the traffic by 3,000 / 60 = 50.
- **Hiding:** the packets the victim receives come from the servers' real IPs. The attacker's address appears nowhere, and blocking the servers may block services the victim needs.

The attack needs a server that answers the first packet without checking the source (such as DNS over UDP) and an answer much bigger than the question.

**Where I got stuck:** I needed the calculation and the hiding part explained.

### 3. Defence
**Ingress filtering** (BCP 38): a provider drops packets from a customer's link if their source IP isn't in the network assigned to that customer.

- It works best close to the sender, where the valid addresses are known. In the middle of the Internet almost any source could be legitimate.
- **Reverse path filtering** automates it with the forwarding table: look up the packet's source, and drop the packet if the route back doesn't use the interface it arrived on. On Linux the setting is `rp_filter`.
- It protects other people's networks, not the provider's own, so some providers still don't do it.

The victim can't fix a flood well at their own end: by the time the traffic arrives, the link is already full.

### 4. Header tricks
**Options:** source routing let the sender list the routers a packet had to pass through, which helped attackers get around protections. Such packets are usually dropped today.

**Fragments:** only the first fragment has the TCP header, and so the ports. Take a firewall that looks at each packet on its own, with the rule "drop anything for port 23":

| Fragment | Port the firewall sees | Result |
|---|---|---|
| 1 | 23 | dropped |
| 2 | none | passes, because it doesn't match the rule |

The receiver can't rebuild the packet from fragment 2 alone, so it eventually throws it away.

**Where I got stuck:** I thought fragment 2 would be dropped because it has no ports. This rule drops only what matches it, and everything else passes.

## Exercises

The commands are for macOS. Predict first, then run.

### Exercise 1 — Does your Mac accept source routing?

```sh
sysctl net.inet.ip.sourceroute net.inet.ip.accept_sourceroute
```

- `sysctl` reads kernel settings.
- `net.inet.ip.sourceroute` controls forwarding source-routed packets.
- `net.inet.ip.accept_sourceroute` controls accepting them.
- In both, `0` is off and `1` is on.

<details>
<summary>Result</summary>

Not run yet.

</details>

### Exercise 2 — Measure DNS amplification

```sh
dig +dnssec DNSKEY . @1.1.1.1 | grep 'MSG SIZE'
```

- `dig` sends a DNS query.
- `+dnssec` also asks for the signatures, which make the answer bigger.
- `DNSKEY .` asks for the public keys of the DNS root (`.`).
- `@1.1.1.1` is the server to ask.
- `grep 'MSG SIZE'` keeps only the line with the size of the answer.

The query itself is about 28 bytes of DNS data. How many times bigger is the answer? Compare it with `dig example.com @1.1.1.1 | grep 'MSG SIZE'`.

<details>
<summary>Result</summary>

Not run yet.

</details>
