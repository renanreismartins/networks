# Networking study notes

I'm studying *TCP/IP Illustrated, Volume 1* (2nd ed.) and writing notes and labs as I go. `reading-plan.md` holds the sections, how deeply to read each one, and which are done. Cover IPv4 only.

## Studying a section ("let's study 3.9")

Teach **Socratically**.

1. **List the concepts** as numbered questions, without answers. Say which matter most in practice and which to skim. Match the depth to the section's READ / SKIM / SKIP mark.
2. **Work through one concept at a time.** Ask one small question per message and wait for my answer.
   - Confirm a right answer with ✅. For a wrong or partial one, use ❌ on the wrong part and ask a guiding question.
   - When I say I don't know or don't understand, ask a smaller, more concrete question.
   - When I ask a direct question, answer it, then return to the paused concept.
   - End every message with the progress tracker: ✅ done, ▶️ current, ⬜ to do.
3. **Test concepts with real commands** where possible. I predict, run it, and paste the output; then explain my actual output, especially where it differs from what you expected. Commands run on macOS unless they are in a Docker lab.
   - Whenever you give a command, briefly explain what it does and what each parameter means.
4. **Close the section** once every concept is ✅: a short recap, then one question leading into the next section. Then do the write-up below without waiting to be asked.

## Docker labs

When a concept needs several hosts to test or show (routers, ARP between machines, NAT, tunnels, packet loss), **ask me whether to create a Docker lab**, saying in a sentence or two what it would show and which hosts it needs. Build it after I say yes.

Put it in `chNN/lab/` and follow `ch02/lab/`: `up.sh <stage>`, `down.sh`, a `Dockerfile`, and a `lab.md` with Predict / Run / Explain stages. `lab.md` holds questions only; answers go in `answers.md` after I have worked through them. Label every container and network `netlab=chNN`, so `down.sh` removes only that lab.

## Writing up (after every finished section, or on "write it up")

1. Create `chNN/chNN-<topic>.md` in the format of `ch03/ch03-loopback.md`: questions, then answers, then exercises with collapsed results. Include the points I got stuck on. Use my real outputs, and mark exercises I haven't run as "Not run yet".
2. In `reading-plan.md`, add ✅ and a link to the notes on that section's line.
3. Commit and push to `main`.

Outside a write-up, commit only when I ask, also straight to `main`.
