# Chapter 2 lab — Subnetting with Docker

Build real networks with the subnets from `ch02-subnetting.md` and watch the rules work.

## Progress

- ✅ Stage 0 — Explore one host
- ✅ Stage 1 — Two hosts, same network
- ✅ Stage 2 — Two hosts, different networks, no router
- ✅ Stage 3 — Add a router
- ✅ Stage 4 — Change the mask

## How to work through it

Each stage follows the same loop:

1. **Predict** — answer the prediction question *before* running anything. Write it down.
2. **Run** — set up the stage and type the commands yourself.
3. **Observe** — compare what happened with your prediction.
4. **Explain** — answer the questions. Bring your answers to Claude to check them, Socratic style.

No answers are written here on purpose.

### Setup and cleanup
Docker Desktop must be running. All commands are run from this folder (`ch02/lab`).

```sh
./up.sh <stage>   # builds a clean setup for that stage (removes the previous one)
./down.sh         # removes all lab containers and networks
```

Every command in the lab runs **inside** a container with `docker exec <container> <command>`. Your Mac itself is not part of these networks.

### Commands you will use
| Command | What it shows |
|---|---|
| `ip -br addr` | the container's interfaces, IPs and prefixes |
| `ip route` | the routing table: where packets for each destination go |
| `ip neigh` | the ARP table: IP → MAC addresses this host has learned |
| `ip -br link` | interfaces and their MAC addresses |
| `ping -c 3 <ip>` | send 3 test packets |
| `tracepath -n <ip>` | the hops a packet takes |

---

## Stage 0 — Explore one host

**Setup:** `net-a` = `10.1.1.0/28`, `host-a` = `10.1.1.10`

**Predict**
- On paper: what are the network address and the broadcast address of `10.1.1.10/28`?
- What do you expect the routing table to say?

**Run**
```sh
./up.sh 0
docker exec host-a ip -br addr
docker exec host-a ip route
```

**Explain**
1. Find `10.1.1.10/28` in the `ip -br addr` output. Which part is the IP and which is the prefix?
2. The routing table has a line starting with `10.1.1.0/28`. Why does it say `.0` and not `.10`? Which calculation from exercise 1 produces that number?
3. That route means "destinations in this network are reached directly through `eth0`". Which range of destination IPs does it cover?

---

## Stage 1 — Two hosts, same network

**Setup:** `host-a` = `10.1.1.10`, `host-a2` = `10.1.1.12`, both in `net-a` (`/28`)

**Predict**
- Do `.10` and `.12` have the same network address? Prove it with the AND method.
- Will the ping work?

**Run**
```sh
./up.sh 1
docker exec host-a ip neigh                 # ARP table before
docker exec host-a ping -c 3 10.1.1.12
docker exec host-a ip neigh                 # ARP table after
docker exec host-a2 ip -br link show eth0   # host-a2's own MAC
```

**Optional: watch ARP happen.** Open a second terminal and run:
```sh
docker exec host-a2 tcpdump -n -i eth0 arp or icmp
```
Then repeat the ping in the first terminal. Stop tcpdump with Ctrl+C.

**Explain**
1. What appeared in the ARP table after the ping? Whose MAC address is it? Compare it with host-a2's own MAC.
2. Which routing table line made host-a decide to deliver directly?
3. With tcpdump: what was the first thing host-a sent, before any ping packet? Why?

---

## Stage 2 — Two hosts, different networks, no router

**Setup:** `net-a` = `10.1.1.0/28` with `host-a` = `10.1.1.10`; `net-b` = `10.1.1.16/28` with `host-b` = `10.1.1.20`

**Predict**
- Why does net-b's network address end in `.16`? (Hint: exercise 2.)
- What will happen when host-a pings `10.1.1.20`?

**Run**
```sh
./up.sh 2
docker exec host-a ip route
docker exec host-a ping -c 3 10.1.1.20
```

**Explain**
1. What error did you get? Did the ping even leave host-a?
2. Look at host-a's routing table. Is there any line that covers `10.1.1.20`?
3. Connect it to the rule: `my_ip AND mask` vs `dest_ip AND mask`. What did host-a conclude about `.20`, and what was missing for it to send the packet anyway?

---

## Stage 3 — Add a router

**Setup:** same as stage 2, plus `router` with one leg in each network:
`10.1.1.2` (net-a) and `10.1.1.18` (net-b), with forwarding turned on.

**Predict**
- Will the ping from stage 2 work now, just because the router exists?

**Run, part 1**
```sh
./up.sh 3
docker exec router ip -br addr
docker exec host-a ping -c 3 10.1.1.20
```

**Run, part 2: tell the hosts about the router.** You add the routes yourself:
```sh
docker exec host-a ip route add 10.1.1.16/28 via 10.1.1.2
docker exec host-b ip route add 10.1.1.0/28 via 10.1.1.18
docker exec host-a ip route
docker exec host-a ping -c 3 10.1.1.20
docker exec host-a ip neigh
docker exec router ip -br link
docker exec host-a tracepath -n 10.1.1.20
```

**Explain**
1. Why did the first ping still fail, even with the router running?
2. Read the route you added on host-a out loud: "to reach ___, send to ___". Why `10.1.1.2` and not `10.1.1.18`?
3. Why did host-b also need a route? (Think about the reply.)
4. In host-a's ARP table, whose MAC is there: host-b's or the router's? Why can't host-a ARP for host-b directly?
5. Compare the `ttl=` value in this ping with the one in stage 1. What changed, and what does that tell you?
6. How many hops does `tracepath` show?

---

## Stage 4 — Change the mask

**Setup:** one network `net-ab` = `10.1.1.0/27`, `host-a` = `10.1.1.10`, `host-b` = `10.1.1.20`, **no router**

**Predict**
- With a /27 mask, AND `.10` and `.20` with the mask. Same network or not?
- Will the ping work without a router?

**Run**
```sh
./up.sh 4
docker exec host-a ip route
docker exec host-a ping -c 3 10.1.1.20
docker exec host-a ip neigh
```

**Explain**
1. The two IPs are exactly the same as in stage 2. What changed, and why does that change the result?
2. What's the network and broadcast address of `net-ab`? Does the routing table agree?
3. Whose MAC is in the ARP table now?

---

When you're done: `./down.sh`
