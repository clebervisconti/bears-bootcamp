# How to publish Bears Bootcamp on Roblox

**For:** Cleber Visconti (experience owner)  
**With:** Lorenzo (Team Create + playtester)  
**As of:** December 2026 — Roblox rules change; re-check Creator Hub the week you publish  
**Also see:** [`STUDIO_SETUP.md`](STUDIO_SETUP.md) · [`FIRST_PLAYTEST.md`](FIRST_PLAYTEST.md)

---

## Critical clarification (read this first)

Roblox does **not** use a “mod store” for this project.

| What people sometimes mean | What Bears Bootcamp actually is |
| --- | --- |
| Steam Workshop / Minecraft mod store / Unity Asset Store | **Not applicable** |
| Open-source GitHub / Origin repo | Source code + docs only — **not** where kids play |
| Roblox hosting | You publish a **Roblox Experience** (a game) from **Roblox Studio** / **Creator Hub** |

**Players find it by:**

1. Searching / discovering it on Roblox (Kids / Select / main discovery) after All-ages eligibility, **or**
2. **Private server** invites / links / friends join, **or**
3. **Early Testers** invites (≤10) while still testing

Agents can prepare the Rojo place, docs, and checklists. **Only Cleber’s Roblox account** can finish account verification, age check, Studio publish, Team Create invites, Early Testers, private servers, and Kids/Select settings.

---

## What Cleber must do himself vs what agents can do

| Cleber (only he can) | Agents / Cursor (can prepare) |
| --- | --- |
| Create/own adult Roblox creator account | Rojo project, Luau, greybox, docs |
| Turn on **2FA**; complete **age check** / ID when prompted | Publish checklists and Creator Hub links |
| Install Studio; sign in as owner | Studio setup + first-playtest guides |
| **File → Publish** the experience/place | Keep `main` playable via Rojo |
| Enable **Team Create**; invite Lorenzo | Suggest collaborator roles |
| Invite **Early Testers**; enable **private servers** | Draft friend-invite wording |
| Parent-link kids; set parental controls | Safety design (no custom chat, Mild tone) |
| Pay fee / hold Premium if going **All ages** | Flag fee options + uncertainty |
| Content questionnaire / maturity rating | IP reminder (inspired branding only) |
| Approve public discovery when ready | Product roadmap for public matchmaking |

**When Cleber can start publishing:** as soon as the place plays in Studio (Rojo connected). He does **not** need All-ages on day one. Recommended path: **publish privately for Early Testers / free private servers first**, then All-ages when he wants schoolmates discovering it.

---

## Step 0 — Accounts and parent setup (do once)

1. **Cleber:** adult Roblox account (recommended as experience owner).  
2. Enable **2FA** on that account (required for All-ages; wise for Early Testers too).  
3. **Lorenzo + friends:** each kid uses their own account.  
4. Link **Parent Linked Accounts** (Cleber ↔ Lorenzo, and parents of friends where needed).  
5. In parental controls, set:
   - Experience chat / Direct chat as you want for ~age 11
   - Friends, private-server joining, screen time, spending
   - Use **Approved Experience** if a friend’s account can’t see the game otherwise

Official: [Parental Controls](https://about.roblox.com/parental-controls) · [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select)

---

## Step 1 — Install Studio and open the Rojo place

1. Creator Hub → **Download Studio** (Windows 10+ / macOS 10.14+; 8 GB RAM recommended).  
2. Sign in as **Cleber** (owner).  
3. On the machine with the repo:

   ```bash
   rokit install   # or: aftman install
   rojo serve default.project.json
   ```

4. In Studio: Rojo plugin → **Connect** → Play once to confirm campus + HUD.  
5. Full Rojo / Team Create detail: [`STUDIO_SETUP.md`](STUDIO_SETUP.md).

---

## Step 2 — First publish from Studio (create the Experience)

This creates the **Experience** (universe) + **Place** on Roblox. It is **not** uploading to GitHub.

1. With the place open and Rojo synced, use **File → Publish to Roblox** (or **Publish as** if creating a new place).  
2. Name: **Bears Bootcamp** (or your final public title).  
3. Description: bilingual-friendly; say it is **inspired by** a school campus look — **not** an official Maple Bear product. No trademarked logos.  
4. Genre / thumbnail later is fine; get a published place ID first.  
5. After publish, note the experience URL from Creator Hub (you’ll share private links from there).

**Publish again** whenever Studio map or synced scripts change (version history is your backup).

---

## Step 3 — Team Create with Lorenzo

1. Studio → **Collaborate** / **Team Create** → enable.  
2. Invite **Lorenzo** with **Edit**.  
3. Simple rule:
   - Lorenzo: map / props / “does this feel like our school?”
   - Cleber (+ agents via Git/Rojo): Luau in `src/`
4. Publish place versions often after co-edit sessions.

---

## Step 4 — Early Testers (≤10) — fastest for Lorenzo + friends

Use this **before** (or instead of) full public Kids/Select discovery.

| Need | Why |
| --- | --- |
| Age check on Cleber’s account | Unlocks Early Testers path |
| Up to **10** invited testers | Enough for a small friend group |
| Watermarked preview | Normal for this tier |
| No full Kids/Select evaluation | Faster than All-ages |

**How (Studio / Creator Hub — labels move; look for Collaborate / Testing / Audience):**

1. Complete account **age check** when Studio prompts.  
2. Open publishing / collaboration settings for the experience.  
3. Add friends as **Early Testers** (eligible / age-checked invitees).  
4. Friends must be able to join per **their** parent settings (friends list + private join rules).

**Uncertainty:** Regional Early Tester availability and exact menu names vary — confirm in Cleber’s Studio UI the week you invite.

Official overview: [How to Publish Games](https://en.help.roblox.com/hc/en-us/articles/203313890-How-to-Publish-Games-on-Roblox) · [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select)

---

## Step 5 — Free private servers (ongoing “friends night”)

After the experience is published (even if discovery is limited):

1. Creator Hub → experience → **Monetization** / **Private Servers** (or Configure → Private Servers).  
2. **Enable** private servers.  
3. Set price to **0 Robux** (free).  
4. Cleber (or allowed friends) create a private server and invite by friends list / link.  
5. Under-13 join rules depend on parental privacy — usually kids should be **Roblox friends** first.

Docs: [Private servers](https://create.roblox.com/docs/production/monetization/private-servers) · [Private/VIP FAQ](https://en.help.roblox.com/hc/en-us/articles/205345050-Private-VIP-Servers-FAQ)

---

## Step 6 — All-ages / Kids + Select (public under-16 discovery)

Only when Cleber wants classmates / strangers finding Bears Bootcamp on Roblox Kids or Select.

### Requirements (as of Dec 2026 Support / Creator Hub — **re-verify**)

| Requirement | Notes |
| --- | --- |
| Age check | ID (18+) or facial age estimate (&lt;18) per Roblox flow |
| **2FA** | On the creator account |
| Maturity | **Minimal / Mild** (Moderate 9+ only if accurate) |
| Fee **or** subscription | See below — amounts can change |
| Evaluation | Starts on 16+; needs engaged plays + safety review before Kids/Select |

**Fee / subscription options reported Dec 2026 (flag as uncertain):**

- One-time refundable **~1,000 Robux** publishing fee per game, **or**
- One-time refundable **~50,000 Robux** expedited review, **or**
- Active **Roblox Plus or Premium for 2 consecutive months**

**Evaluation sketch:** experience may start limited (e.g. 16+); after enough **Highly Engaged** unique players in a window (~100 in 60 days — confirm in Hub), Roblox safety review can unlock Kids/Select. Track: Creator Hub → **Publish Settings** → **Manage Audience**.

**Content questionnaire:** answer honestly; kid-safe paintball + school missions → Mild/Minimal. No gore, realistic firearms, gambling, or custom unfiltered chat.

**IP for public listing:** fictionalize or “inspired by” campus look; no official Maple Bear name/logo unless Cleber has written permission.

---

## Step 7 — Parent controls checklist (Cleber + friends’ parents)

- [ ] Parent Linked Account for Lorenzo  
- [ ] Friends’ parents know this is a private/invite game until All-ages  
- [ ] Chat settings appropriate for ~11  
- [ ] Spending locked down if desired  
- [ ] Prefer **Roblox built-in filtered chat** (no custom free-type chat UIs)  
- [ ] Private server / Early Tester join path tested with **one** friend before a group night  

---

## Publishing tiers — which one when

| Goal | Use |
| --- | --- |
| Dad + son in Studio only | Team Create + Play |
| Lorenzo + up to ~10 friends online | **Early Testers** |
| Regular friends-only nights | Published + **free private servers** |
| Schoolmates discover on Kids/Select | **All ages** path (fee/sub + evaluation) |
| Open-source code sharing | GitHub / Origin — **separate** from Roblox |

---

## Short checklist — before Lorenzo plays online with friends

Do these **in order** the day of the first online friend session:

1. [ ] Cleber signed into Studio / Creator Hub as **owner**; 2FA on.  
2. [ ] Latest playable build published (Rojo sync → Play in Studio → **Publish**).  
3. [ ] Lorenzo invited to **Team Create** (if he will edit) **or** at least can join as a player.  
4. [ ] Parent link + chat/privacy settings OK for Lorenzo.  
5. [ ] Choose path: **Early Testers** invites **or** free **private server** link ready.  
6. [ ] Each friend: Roblox friend with Cleber/Lorenzo; their parent allows joining.  
7. [ ] Soft start: **one** friend joins first; confirm spawn, chat, CTF join.  
8. [ ] Then invite the rest (stay ≤10 on Early Testers).  
9. [ ] Agree house rules: kind play, no sharing real addresses/phone, leave if chat feels wrong.  
10. [ ] Cleber stays reachable during the session (can kick / shut private server if needed).

**Not required for that first friends night:** All-ages fee, Premium streak, Kids/Select evaluation, public matchmaking, monetization.

---

## Fees & Premium — uncertainty box

Treat all Robux amounts and “2 months Premium/Plus” rules as **as of Dec 2026**. Before paying:

1. Open Creator Hub → this experience → publishing / audience settings.  
2. Read the live fee / subscription options Roblox shows **for your account**.  
3. Prefer Support / Creator Hub over third-party blogs.

Agents cannot spend Robux or subscribe for Cleber.

---

## Quick link list

| Topic | Link |
| --- | --- |
| Studio setup | https://create.roblox.com/docs/studio/setup |
| Kids & Select | https://create.roblox.com/docs/production/publishing/kids-and-select |
| Publish games (Support) | https://en.help.roblox.com/hc/en-us/articles/203313890-How-to-Publish-Games-on-Roblox |
| Parental controls | https://about.roblox.com/parental-controls |
| Private servers | https://create.roblox.com/docs/production/monetization/private-servers |
| Repo Studio guide | [`STUDIO_SETUP.md`](STUDIO_SETUP.md) |
| First dad+son playtest | [`FIRST_PLAYTEST.md`](FIRST_PLAYTEST.md) |

---

## Bottom line for Cleber

1. **Start now:** creator account + Studio + publish place + Team Create with Lorenzo.  
2. **Friends soon:** Early Testers and/or free private servers — no “mod store,” no All-ages fee required.  
3. **Public discovery later:** All-ages / Kids+Select when you want strangers and classmates finding it.  
4. **GitHub stays code;** Roblox hosts the playable Experience.
