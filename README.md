# Toniebox: Unlocked

Make a [Toniebox](https://tonies.com) play **any** story — real Tonie audio or your own
recordings — using **cheap blank NFC tags**, with no monthly fees and no dependence on the
official cloud.

![demo](media/demo.gif)

🎬 **[Watch the 3¾-minute film explaining how it works](https://github.com/Jacobalicious/toniebox-unlocked/releases/download/film-v1/toniebox-unlocked-film.mp4)**

> ▶ **[Watch the full 90-second walkthrough](media/toniebox-unlocked.mp4)** — the whole thing,
> from the box blowing apart to the tags playing.

This guide is the **short working recipe**: the stuff that actually worked, with the dead ends
cut out. It stands on the shoulders of [TeddyCloud](https://github.com/toniebox-reverse-engineering/teddycloud)
and the wider Toniebox reverse-engineering community — see [Credits](#credits).

---

## The idea in one breath

**The box isn't cracked.** A Tonie figure is just a sticker-sized NFC tag in its base. The
"secret" on it is literally **32 bytes of memory** that the box reads and sends as a key. There
is no box secret to recover.

So you don't attack the box — you **point it at your own server** instead of the Tonies cloud.
That server ([TeddyCloud](https://github.com/toniebox-reverse-engineering/teddycloud)) then
serves whatever audio you want, for whatever tag you tap.

The painful parts — the ones this repo exists to save you from — are:
1. **Which tags actually work** (most cheap ones don't — [see below](#4-get-tags-that-work-the-painful-part)).
2. A tiny **firmware patch** so ordinary cheap SLIX tags work, not just the pricey SLIX-L ones.
3. **Assigning stories** to tags without fighting the UI ([`tools/`](tools)).

---

## What you need

| Thing | Notes |
|---|---|
| A **flashable Toniebox** | Must be an **ESP32** box (newer TB2s, and TB1 "model 10003"). The old **CC3200** boxes are different and this guide does **not** cover them. |
| A small **always-on computer** with Docker | Runs TeddyCloud. A Raspberry Pi, old laptop, or home server is plenty. |
| **Genuine NXP SLIX / SLIX-L** NFC tags | ~$0.50 each in bulk. **Clones do not work** — [see below](#4-get-tags-that-work-the-painful-part). |
| A **USB cable** + [`esptool`](https://github.com/espressif/esptool) | For the one-time flash. |

---

## Steps

### 1. Run TeddyCloud

Follow the official [TeddyCloud setup](https://github.com/toniebox-reverse-engineering/teddycloud)
(Docker is easiest). Once it's up, open its web UI and **disable cloud claim** (Settings →
Cloud). With that off, TeddyCloud accepts any genuine tag the box reads and lets *you* decide
what it plays.

### 2. Flash your box to talk to TeddyCloud

This is the one scary step, and TeddyCloud already documents it well:
[**ESP32 box flashing / host-patch guide**](https://github.com/toniebox-reverse-engineering/teddycloud/wiki).

In short: put the box in download mode over USB and reflash it so its server address points at
your TeddyCloud instead of `prod.de.tbs.toys`.

> **Back up first.** Read your box's full flash and your OTA partition *before* writing anything,
> and make sure you can get back into download mode to recover. See the backup commands in
> [`slix-patch/README.md`](slix-patch/README.md#backup-before-modifying-anything).

Test with a **real Tonie** first — it should still play. Now the box is yours.

### 3. Fill your library with stories

You have three sources:

- **Figures you own:** tap them on the box. TeddyCloud caches the audio automatically.
- **Your own audio:** encode any MP3/folder into a Tonie file (TAF) with
  `teddycloud --encode`, drop it in the library, done. (This is how you put a custom bedtime
  story, an audiobook, or a podcast on a tag.)
- **The public Flipper dumps:** the community
  [flipper-zero-tonies](https://github.com/nortakales/flipper-zero-tonies) repo lists each
  figure's UID **and** its 32-byte auth. [`tools/parse_nfc_dumps.py`](tools/parse_nfc_dumps.py)
  turns a folder of those `.nfc` files into a list, and
  [`tools/download_tonies.sh`](tools/download_tonies.sh) fetches the matching audio into your
  library. *(This downloads copyrighted audio — only do it for content you're entitled to, and
  respect the rights holders.)*

### 4. Get tags that work (the painful part)

This is where money gets wasted. What we confirmed, first-hand, on real hardware:

| Tag type | Works? | Notes |
|---|---|---|
| **Genuine NXP SLIX-L** (`E00403…`) | ✅ **Yes, out of the box** | What the real figures use. ~$0.52 each in 100-packs. |
| **Genuine NXP SLIX** (`E00401…`) | ✅ **Yes, with the patch** | Cheaper/more common. Needs the small firmware patch in [`slix-patch/`](slix-patch). |
| **"Magic" / clone / rewritable** tags from AliExpress | ❌ **No** | They **cannot** do the SLIX privacy-password handshake the box performs on **every tap**. The firmware patch does **not** fix this. Don't buy them for this. |

**Buy genuine NXP silicon.** Search for *"NXP ICODE SLIX / SLIX-L NFC tag"* (ISO-15693). The
clones are a dead end — we proved it so you don't have to.

If you're using ordinary **SLIX** (not SLIX-L), apply the firmware patch:
**[`slix-patch/`](slix-patch)** — a reproducible patcher (not a redistributed firmware) that
makes v5.237.0 accept `E00401` tags while keeping real Tonies working.

### 5. Enrol and assign a tag

1. **Tap a fresh tag** on the box. With cloud-claim disabled, TeddyCloud now knows that tag's
   rUID (the box flashes to acknowledge it).
2. **Point it at a story** — either from the TeddyCloud web UI (Content → pick the tag → set
   source), or with the scripts here:

   ```sh
   # one tag -> one story
   TC=http://your-teddycloud sh tools/assign.sh <ruid16> <libAudioId>
   ```

   To do a whole stack of tags hands-free, use
   [`tools/auto_assign.sh`](tools/auto_assign.sh): give it a
   [picks file](tools/fun_picks.example.txt) and tap tags one by one — each new tag gets the
   next story automatically.

3. **Tap again** → it plays. 🎵

> **Finding a tag's rUID:** it's the tag's UID with the bytes reversed, written as 16 hex chars.
> The easiest way is to just tap the tag and read it off the TeddyCloud log / Content page — it
> shows the rUID of whatever was last tapped.

---

## The tools

| File | What it does |
|---|---|
| [`tools/parse_nfc_dumps.py`](tools/parse_nfc_dumps.py) | Extract `UID + 32-byte auth` from a folder of Flipper `.nfc` dumps. Run with `python -I` (untrusted data). |
| [`tools/download_tonies.sh`](tools/download_tonies.sh) | Batch-download Tonie audio into the library using each dump's auth (needs your box client cert; runs inside the container). |
| [`tools/assign.sh`](tools/assign.sh) | Point one tag at one library story over the TeddyCloud API. |
| [`tools/auto_assign.sh`](tools/auto_assign.sh) | Watch the log and auto-assign the next story to each newly-tapped tag. |
| [`slix-patch/`](slix-patch) | Firmware patcher so ordinary NXP SLIX tags work. |

---

## Where does the audio come from? (FAQ)

**Does this repo include the stories?** No — and it never will. Tonie content is copyrighted
children's audiobooks; redistributing it would be piracy (and would get this repo taken down).
What you *can* legally find is **keys, not audio**: the public
[flipper-zero-tonies](https://github.com/nortakales/flipper-zero-tonies) dumps list each figure's
UID and its 32-byte auth. An auth is not the audio — it's the ticket that lets a real box fetch
the audio.

**Does TeddyCloud get the audio for me?** Yes, three ways, and it handles all of them:
- **Figures you own** — just tap them. TeddyCloud transparently downloads and caches the audio.
  Nothing to configure.
- **Your own recordings / MP3s / audiobooks** — `teddycloud --encode`. No cloud, no keys.
- **Public-dump figures** — [`download_tonies.sh`](tools/download_tonies.sh) fetches them in bulk
  using the dumps' auths.

**Do I have to pull a key off my box?** For *playing your own figures and your own audio* — no.
For *downloading from Boxine's servers* (the figure-you-own auto-download, or the bulk
public-dump download) — yes, you use **your own box's client certificate**, which you already
have because flashing the box (step 2) gives it to you. TeddyCloud uses it for you; you rarely
touch it directly.

**Can I just use *your* key?** No, and you don't need to:
- The **box certificate** is tied to one specific box — ours. Sharing it could get our box
  banned and lets people impersonate it. You get your own when you flash, so there's no reason
  to want ours.
- The **tag auths** (the per-figure keys) are already public in the dumps linked above, so
  there's nothing for us to hand over.

In short: **keys are public or your own; audio is yours to source.** We ship neither.

---

## How the key actually works (for the curious)

On every tap the box:
1. Connects over HTTPS using its **box client certificate**.
2. Wakes the tag, takes it out of privacy mode with the well-known password `7F FD 6E 5B`, and
   reads blocks 0–7 — **32 bytes of tag memory**.
3. Does `GET /v2/content/<rUID>` with header `Authorization: BD <those 32 bytes>`.

The server picks *which* story by the rUID and authorises by those 32 bytes. That's it — the key
lives **on the tag**, not in the box, which is why cloning a bare UID (leaving memory blank)
never worked, and why there's nothing in the box firmware to brute-force.

---

## Credits

This is a community effort and we're standing on a lot of shoulders:

- [**TeddyCloud**](https://github.com/toniebox-reverse-engineering/teddycloud) — the self-hosted
  server that makes all of this possible.
- The **Toniebox reverse-engineering** community and the RevvoX protocol notes.
- [**flipper-zero-tonies**](https://github.com/nortakales/flipper-zero-tonies) — the public tag
  dumps.
- The SLIX firmware patch was developed through independent reverse engineering and hardware
  testing (details and disclaimers in [`slix-patch/README.md`](slix-patch/README.md)).

**Not affiliated with Boxine GmbH, tonies®, TeddyCloud, or RevvoX.** "Toniebox" and "tonies" are
trademarks of their owners. This repo distributes **no** firmware, keys, certificates, or
copyrighted audio — only original scripts, documentation, and a binary *patcher* you run on your
own firmware. Use on hardware you own, for personal use, at your own risk.

## License

Original code and docs in this repo are [MIT](LICENSE). Third-party software and trademarks
remain their owners'.
