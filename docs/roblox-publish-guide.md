# How to publish Bears Bootcamp on Roblox

**For:** Cleber Visconti (experience owner)  
**With:** Lorenzo, age 11 (Studio playtest before any public release)  
**Updated:** 2026-12-12  
**Experience:** a public Roblox Experience (a game), not a Creator Store model or plugin  
**Code:** Origin `clebervisconti/bears-bootcamp` and GitHub [clebervisconti/bears-bootcamp](https://github.com/clebervisconti/bears-bootcamp) (Rojo / Luau)  
**Design this rating must match:** night zombie-defense for ages 9–14 (knife, hammer, baseball bat, pistol, pump shotgun). Portuguese and English. Campus look is inspired by a school, not an official Maple Bear product.

Roblox’s own pages change. The clicks below are from Creator Hub and Roblox Support as checked on 2026-12-12. The week he publishes, re-read the pay dialog and the audience screen on his account.

Companion: [`maple-bear-roblox-research.md`](maple-bear-roblox-research.md) · repo links: [`repo-links.md`](repo-links.md)  
Studio clicks also follow the 2026-12-12 practice notes: [`../internal/roblox-studio-practice.md`](../internal/roblox-studio-practice.md). Those notes do not replace the zombie-defense rules.

---

## What changed in this update

The older copy of this guide treated a Linux box as the publisher, told him to install Studio and run `rojo serve`, aimed the maturity notes at paintball / Minimal–Mild, and listed free private servers as the step before a public release. Those points are corrected below.

Aligned the same day with Cleber’s beginner Studio videos: **Save to File** is a local `.rbxl`. **File > Publish to Roblox** is the upload. Name, description, genre, privacy, and age are set on the **Creator Dashboard**. The game stays private until Cleber and Lorenzo have played. Public needs a verified account. Extra Places and Asset Manager wait until that upload exists. Studio on this Mac is already installed; this guide does not install anything.

---

## 1. There is no second publisher app

One Roblox account does both playing and creating. Sign up at [roblox.com](https://www.roblox.com/). Three different surfaces, and only one of them publishes:

| Surface | What it is | Publishes the Experience? |
| --- | --- | --- |
| **Roblox Studio** | Free desktop app. Windows and Mac only. Already installed on this Mac. This is where the place is built and playtested. | **Yes, one menu item.** **File > Publish to Roblox** uploads the Experience. **Save to File** only writes a local `.rbxl` on the Mac. |
| **Roblox Player** (the “Roblox” app / client) | The app that opens when a player presses the green Play button on the website, or on a phone, tablet, or console. | **No.** It only plays. It has no publish command. |
| **Creator Dashboard** (Creator Hub on the web) | [create.roblox.com/dashboard/creations](https://create.roblox.com/dashboard/creations), in a browser. **Name, description, genre, privacy, and age** live here, plus API keys and the private-server price. | It does not replace Publish to Roblox. It is where privacy stays **private** until the Lorenzo playtest, and where a **verified** account can later set the game public. It is not a second desktop app. |
| **Open Cloud** | HTTPS API. An API key stands in for the account on later place uploads. | It can upload a new version of a place that already exists. It does not replace the first Studio publish of this Rojo place. |

Cleber does not install a different Roblox application to publish. Studio publishes. The Player does not. Nothing named “Roblox Publisher” exists.

Official: [Studio setup](https://create.roblox.com/docs/studio/setup) · [Get started creating](https://create.roblox.com/docs/get-started/creating) · [Studio vs client](https://create.roblox.com/docs/education/resources/frequently-asked-questions-education) (Studio runs without the Player installed) · [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-games-and-places)

---

## 2. This Mac (TIGER) — inventory on 2026-12-12

TIGER is Cleber’s Mac, not a Linux server.

| Fact | Value |
| --- | --- |
| Machine | Mac, GUI session, account `clebervisconti` |
| macOS | 27.0.1 (arm64) |
| Roblox Studio | **Installed.** `/Applications/RobloxStudio.app` |
| Studio version | 0.750.0.7502041 (CFBundleVersion 7502041), `com.Roblox.RobloxStudio` |
| Roblox Player | **Not installed.** Leave it that way until someone wants the website Play button. Publishing does not need it. |
| Not installed | `rojo`, `rbxcloud`, `aftman`, `rokit`, `foreman`, `lune` |

Studio’s documented systems are Windows 10+ and macOS 10.14+ (Windows 11 and macOS 14+ recommended). This Mac is in that set. There is no Roblox Studio for a headless Linux server, and this guide does not ask anyone to pirate Studio or to skip login.

**Nothing else has to be installed on TIGER to publish.** Studio is already there. This update does not launch Studio and does not install the missing CLIs.

What that means in practice:

- **Cleber, on this Mac, in Studio,** can build, playtest with Lorenzo, and publish. He does not need a second computer.
- **TIGER cannot ship the Experience with nobody at the keyboard.** Signing in, File > Publish to Roblox, the Dashboard privacy and age settings, and 2-step verification are his actions. An agent must not launch Studio to do those for him, and must not type his password or a `.ROBLOSECURITY` cookie.
- **A later upload from a terminal** (this Mac or a Linux CI runner) is possible only after the Experience and Place already exist and an API key is in a secret store. The tools for that are not installed today. See section 8.

---

## 3. Cleber does this once — an agent does the rest later

### Cleber, once, on this Mac

He does these himself. Agents do not log into Roblox as him.

1. Adult Roblox account in good standing, signed into Studio on this Mac as the experience owner. Same account he already uses is enough; he does not create a second “publisher” account.
2. **2-step verification** on that account. Required before an all-ages / under-16 release. [Add 2-step verification](https://en.help.roblox.com/hc/en-us/articles/212459863-Add-2-Step-Verification-to-Your-Account).
3. **Age check** when Studio or the site asks: government ID if he is 18 or older, facial age estimation if the creator is under 18. [Age checks](https://about.roblox.com/age-estimation).
4. **Lorenzo’s account:** his own account, parent-linked to Cleber, both age-checked, and Roblox friends. A linked, age-checked parent and child who are friends are upgraded to **trusted friends** automatically. [Trusted friends](https://en.help.roblox.com/hc/en-us/articles/46158344285204-How-do-I-add-trusted-friends). Lorenzo is 11, so an 18+ owner cannot add him as an ordinary early tester (that list is 16+). Trusted friends is the path that lets him preview.
5. Parent controls for Lorenzo: **Preview games** set to trusted friends (he must be age-checked first; the control is not in every region), chat and spending where Cleber wants them. [Parental controls](https://en.help.roblox.com/hc/en-us/articles/30428310121620-Parental-Controls-Overview).
6. Open **Studio on this Mac** (already installed). **Save to File** while building so there is a local `.rbxl`. **Play** with Lorenzo in that session before anyone sets the game public.
7. **File > Publish to Roblox** uploads the place onto the account. That is not Save to File, and it is not the public switch. On the Creator Dashboard, set the name, the Portuguese and English description, and the genre, and leave **privacy private** until Cleber and Lorenzo have played.
8. Public comes later, and only on a **verified** account: the age check in section 3, then the full Content Ratings Questionnaire (section 7) and **Publish settings → Manage Audience**. Extra Places and Asset Manager become available only after step 7’s upload (section 5).
9. If a later agent or CI job should upload place versions: on the Creator Dashboard, create a **user-owned** API key (group keys cannot be given publish). Scope it to this Experience, operation **publish** (`universe:publish`). Optional: IP allowlist and an expiry. Put the key in a secret store he controls. **Never paste the key, a cookie, or a password into chat.** [API keys](https://create.roblox.com/docs/cloud/auth/api-keys).

### An agent, later, from this Mac or from CI

Safe without his password:

- Edit Luau and the Rojo project in Origin / GitHub. Keep `main` playable.
- After he has published once: read the Place ID and Universe ID from the Creator Dashboard URL, and keep them in the repo docs (they are public identifiers, not secrets).
- After the API key is already in the environment (not in chat): build a `.rbxl` / `.rbxlx` and upload it with the official Assets API (section 8).

Not possible for an agent today, and not something to install in order to “finish” this guide:

- `rojo` is not on this Mac, so `rojo serve` and `rojo build` cannot run until Cleber decides to install the toolchain.
- Launching Studio, clicking Publish, paying Robux, or submitting the questionnaire.

---

## 4. Order: Studio with Lorenzo, then a closed preview, then public

Do it in this order. Private VIP servers are **not** step 2. Creator Hub says a game must already be public before private servers can be turned on. [Private servers](https://create.roblox.com/docs/production/monetization/private-servers).

### Step A — Lorenzo plays in Studio (required before public)

On this Mac, in the Studio that is already installed, with the place open. **Save to File** as they go (local `.rbxl`). Leave the Dashboard privacy control on **private** until this playtest has happened.

1. **Play** is the Lorenzo check: he walks the place as a player. Same machine is enough. The Player app is not required. Confirm spawn, the night defense loop, weapons, and Portuguese and English UI text.
2. **Run** is server only, no character. Use it to watch physics.
3. **Server and Clients** puts several players in one Studio session. Use it for the 1–5 player waves.
4. Leave the **Output** window open. A red line is an error and names the script and the line.
5. Do not set the Dashboard to public until Cleber and Lorenzo have played.

**Team Create** is on the **View** tab. It is how friends edit the same place live. Roles are set on the website, not in that tab. Team Test needs Team Create. The first dad-and-son session uses Play, not Team Create. A collaborator still needs an age check. [Understanding age checks](https://en.help.roblox.com/hc/en-us/articles/39143693116052-Understanding-Age-Checks-on-Roblox).

### Step B — Closed online preview (still not public)

After **File > Publish to Roblox** has uploaded the Experience, default access is only the owner, people with **Edit**, and (for a group game) roles that allow it. Privacy stays on the Creator Dashboard. Leave it private.

Early testers, up to 10, can preview before the public release and before the full questionnaire. They see a watermark. Cleber must be age-checked. Who an **18+** owner may invite:

| Invite type | Who |
| --- | --- |
| Ordinary early testers | Friends **16+** |
| Trusted friends | Any age. Under 9 also needs a parent’s permission. Lorenzo at 11 fits here, not in the 16+ row. |

Path (the menu label moves; both are documented): **File → Invite early testers**, or **Collaborate → Early testers**. Support also lists them under Creator Hub → the game → Configure → Permissions → Collaborators. [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-games-and-places) · [How to publish (Support)](https://en.help.roblox.com/hc/en-us/articles/203313890-How-to-Publish-Games-on-Roblox).

Early testing is not offered in every region. If Lorenzo does not appear in the search, he still needs the age check, the parent link, and trusted friends. A game rated above what his parent allows, and any Restricted game, will not open for him.

### Step C — Public on the Dashboard, then (optionally) a free private server

Public is a Dashboard privacy change. It is not Save to File, and it is not the same click as File > Publish to Roblox. Do it only after the Lorenzo playtest, and only once the account is **verified** (age check; government ID when the creator is 18 or older).

1. Creator Hub also documents a Studio release prompt: **File > Publish to Roblox**, then **Continue** (Invite stays on the early-tester path). Skip that prompt until the playtest is done. The privacy and age controls he keeps using are on the Creator Dashboard.
2. Answer the questionnaire as in section 7. Answering only the first “age-restricted content?” question with **No**, and stopping, releases the game as **Content May Vary** to **age-checked 16+** players. Lorenzo at 11 does not get that by default.
3. Creator Dashboard → the game → **Publish settings → Manage Audience → Manage access**:
   - **Playtest:** early testers (always on) and, if enabled, people with Playtest access.
   - **Public → Friends on:** only his friends, plus the playtest list. This is the tight public switch.
   - **Public → Friends off:** anyone Roblox’s age and region rules allow.
4. Save.

Under-16 players still do not arrive on day one of a public release. The all-ages evaluation starts the game on age-checked **16+**, then looks for 100 highly engaged plays in 60 days, then a safety review, and only then Kids / Select. Track it at **Publish settings → Manage Audience**. [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select).

**Free private servers, after that public release:** Creator Dashboard → the game → **Audience → Advanced Settings → Allow private servers**. Turn **Requires Robux** off. Save. Players under 13 may still be blocked by their own privacy settings. This is for a friends night on an already released game, not for the pre-public playtest.

---

## 5. From the place file to one Experience

The Git repos are the source. Players never join GitHub or Origin. They join the Experience on Roblox.

Two different File-menu commands:

| Menu | What it does |
| --- | --- |
| **Save to File** | Writes a local `.rbxl` on this Mac. Backup and the file Lorenzo can Play before anything is public. It does not put the game on Roblox. |
| **File > Publish to Roblox** | Uploads the open place to Cleber’s account and creates the Experience if this is the first upload. It does not, by itself, set privacy or age. |

After the upload, set **name, description, genre, privacy, and age** on the Creator Dashboard. Name: **Bears Bootcamp**. Description in Portuguese and English. Say the campus is **inspired by** a school and is not an official Maple Bear game. No trademarked logos. Icon and thumbnail can wait. Leave privacy **private** until Cleber and Lorenzo have played. Note the experience URL. The Universe ID is on that game. The Place ID is in the place URL, for example `.../experiences/<universeId>/places/<placeId>/configure`.

**One Experience, several Places**, matching the campaign: school (the start place), church, parking lot, the later sites, and the mansion. **Asset Manager** and those extra Places need the Experience published first. Until File > Publish to Roblox has succeeded once, do not add them. After it has: **File > Publish As** → the Bears Bootcamp tile → **Add as a new place**. Publish to Roblox again after later edits. Version history is the backup. The public audience stays off until step C.

The Rojo CLIs are not on this Mac. This guide does not install them. When Cleber later chooses to sync the repo, the command is `rojo serve default.project.json`, then the Rojo plugin → **Connect** in the Studio that is already installed. A `.rbxl` from a future `rojo build`, or the live Studio session, is what Publish to Roblox uploads. The Git repo itself is not the upload.

---

## 6. Who can play

| Stage | Who gets in |
| --- | --- |
| Studio Play on this Mac, including a place that was only Save to File | Whoever is at that Studio session. No public listing. |
| After File > Publish to Roblox, Dashboard still private | Owner, Edit collaborators, allowed group roles. |
| Early testers | Up to 10 people who pass the age table in step B, watermarked. |
| Public, Friends on | His friends, plus playtest access. Still subject to age rating and region. |
| Public, Friends off | Anyone those age and region rules allow. New under-16 discovery waits on the Kids / Select evaluation. |
| Free private server | Only after the game is public. The owner invites friends. Under-13 join depends on parental privacy. |
| Restricted (18+) rating | Age-verified 18+ only. Wrong band for Lorenzo. Do not use it. |

---

## 7. Ages 9–14: the real labels, and what he clicks

Roblox does **not** have a “9–14”, “E10+”, or “Teen” label. Lorenzo’s band (9–14, he is 11) sits inside **Roblox Select**, whose documented age span is **9–15**. Under 9 is **Roblox Kids (5–8)**. The adult-only label is **Restricted (18+)**, not “17+”.

Labels that exist ([Content ratings](https://create.roblox.com/docs/production/promotion/content-ratings), [Support: content maturity](https://en.help.roblox.com/hc/en-us/articles/8862768451604-Content-Maturity-Ratings)):

| Roblox label | What Roblox says it may contain | Who gets it by default |
| --- | --- | --- |
| **Minimal** | Occasional mild violence, light unrealistic blood. | Kids (5–8) and Select (9–15), after all-ages evaluation. |
| **Mild** | Repeated mild violence, heavy unrealistic blood, mild fear, mild crude humor. | Kids (5–8) and Select (9–15), after evaluation. |
| **Moderate** | Moderate violence, light realistic blood, moderate fear, moderate crude humor, unplayable gambling. | **Select (9–15) and 16+.** Not Kids (5–8). |
| **Content May Vary** | He did not finish the questionnaire. | Age-checked **16+**. A parent of a 9–15 player can allow that one game. Not the 9–14 default. |
| **16+ Content** (named on the Support page) | Sensitive social, political, or religious themes, plus Moderate-type content. | Age-checked **16+**. |
| **Restricted** | Strong violence, heavy realistic blood, romance, alcohol, strong language, and related 18+ themes. | Age-verified **18+** only. |

He does not pick Moderate from a dropdown. He answers the questionnaire; Roblox assigns the label. An inaccurate questionnaire can get the game and the account moderated. If the honest result is Mild, Kids (5–8) can also reach it after evaluation. There is no separate “hide from under 9” switch. **Moderate** is the only non-Restricted label whose default audience is Select (9–15) and not Kids (5–8). Do not exaggerate answers to force it.

### What he clicks

1. Creator Dashboard → **Bears Bootcamp** → **Publish settings → Game details**. This is where name, description, and genre live. Portuguese and English description. Save. Leave privacy private until the Lorenzo playtest. Public needs the verified account from section 3.
2. **Publish settings → Content ratings → Get a rating** (later: **Get a new rating**).
3. App type: **Game**.
4. Age-restricted / 18+ content: **No.** This design is not a Restricted experience. Then continue the **whole** questionnaire. Stopping here is how the game becomes Content May Vary for 16+ only.
5. Preview, then **Send**.

Answer from the strongest thing a player can actually see. For the current design that is the night zombie defense, not a calm campus tour.

| Question (Creator Hub wording) | Honest direction for this design |
| --- | --- |
| Violence? | **Yes.** Waves of combat are intentional violence. |
| Against whom? | **Non-humans** if the zombies do not look like people (monsters). **Humans** if they look human. Roblox’s rule is about appearance. |
| Where? | **Realistic world** if the school, church, parking lot, and mansion mimic real places. Roblox’s own examples list schools as a realistic setting, even when a fantasy creature is also there. |
| Style of the violence? | **Animated** while the art stays Roblox / cartoon. **Realistic** only if the art mimics real injury. |
| How characters react? | **Unrealistic** if they vanish, ragdoll-cartoon, or respawn. **Realistic** if bodies show pain, wounds, and blood. |
| How is it shown? | Often. With the default Roblox camera, Roblox says to select both **Often and far away** and **Rarely and close up**. A locked first-person camera is **Often and close up**. |
| How players know? | **Direct violence** (they are hit or shot on screen). |
| Blood? | Disclose what is on screen. No blood, or light unrealistic blood, stays clear of Restricted. Do not answer “no blood” if blood is visible. Heavy realistic blood is a Restricted descriptor. |
| Fear? | **Scary**, not horrifying: non-realistic monsters, night, mild tension, ominous music. Horrifying means jumpscares, sustained psychological horror, missing flesh, realistic open wounds. Keep those out. |
| Sex, nudity, dating, drugs, tobacco, alcohol, gambling, strong language, real-world crime instructions? | **No.** |

### Content rules that follow from a 9–14 Select game

- [Community Standards](https://about.roblox.com/community-standards) and the [Age-Restricted Content Policy](https://en.help.roblox.com/hc/en-us/articles/15869919570708-Restricted-Content-Policy) still apply. Extreme gore, torture, and realistic extreme violence are not allowed at any rating.
- Uploaded images, meshes, and audio can be moderated for realistic violence even when the questionnaire is filled in.
- Use Roblox’s built-in filtered chat. No custom unfiltered chat box.
- No official Maple Bear name or logo on the public listing unless Cleber has written permission.
- If a later update changes any answer (more blood, a jumpscare, a human-looking zombie), resubmit the questionnaire before players see it.
- All-ages discovery for under-16 accounts is a second gate (section 9). The label alone does not put the game in front of 11-year-olds on day one.

---

## 8. Open Cloud later — official tool, and what is not installed

**Official tool:** the Open Cloud **Assets API**, called over HTTPS. No Roblox app on the machine that uploads. Documented request ([place publishing](https://create.roblox.com/docs/cloud/guides/usage-place-publishing)):

```bash
curl --location --request PATCH 'https://apis.roblox.com/assets/v1/assets/{placeId}' \
  --header 'x-api-key: <key-from-the-secret-store>' \
  --form 'request={"assetId": {placeId}, "assetType": "Place", "published": true}' \
  --form 'fileContent=@place.rbxl;type=application/octet-stream'
```

`published` must be `true` or Roblox only stores an unpublished version. The reply is an operation id. Poll `GET https://apis.roblox.com/assets/v1/operations/{operationId}` with the same header until `done` is true. A user-owned key needs `universe:publish` on that Experience. A save that is not published needs `universe-places:write` instead.

**Minimum install on a machine that only uploads:** `curl` (already on macOS and on typical Linux CI) plus the place file. No Studio, no Player, no rbxcloud.

**Limits, from that same page:**

- The call updates an **existing** place. It does not create Bears Bootcamp. The first place id still comes from **File > Publish to Roblox** in Studio on this Mac. Save to File does not create it.
- It does not update `EditableImage`, `EditableMesh`, `PartOperation`, `SurfaceAppearance`, or `BaseWrap`. After those change, publish from Studio.
- A different endpoint can create an empty universe by cloning a template place (`universe:write`). That clone is not this Rojo project. Do not use it as the bootcamp publish.

**Rojo’s own `rojo upload`:** released Rojo **7.7.1** (2 Oct 2026) does not include the Assets API switch. That change is commit `#1355` on Rojo master, dated 8 Dec 2026, still under **Unreleased** in the changelog on 12 Dec 2026. Until a release notes the new scopes, prefer the `curl` above. Do not pass `--cookie`.

**`rbxcloud`:** a community CLI (Stephen Leitnick), not a Roblox product, and not installed here. Not required.

**Still Cleber, once, in Studio on this Mac:** File > Publish to Roblox for the first place, Play with Lorenzo while the Dashboard stays private, add the other Places only after that upload, and publish from Studio again when the API’s exceptions apply. After that, an agent with the key already in the environment can upload later versions from this Mac or from CI without Studio running. Getting the `.rbxl` out of this repo needs a Rojo CLI, which is not installed today and is not installed by this guide.

---

## 9. Fees — only if he wants under-16 players to find it in discovery

Studio Play, Save to File, a private File > Publish to Roblox, and early testers do not need Robux. Turning privacy to public needs a verified account (the age check) and the questionnaire. The fee below is only the later Kids and Select gate, not the verification itself.

To go on through **Kids and Select** he also needs 2-step verification, ID (he is the adult owner), a finished questionnaire whose result is Minimal, Mild, or Moderate, the evaluation (100 highly engaged, age-checked plays in 60 days; the trial period is 16+ only), and **one** of:

- an active **Roblox Plus or Premium** subscription for 2 consecutive months, or
- a one-time refundable **1,000 Robux** publishing fee, or
- a one-time refundable **50,000 Robux** expedited review (timed launch; the game still has to meet the same safety bar).

Pay from Creator Dashboard → the game → **Audience → Reach**. The two Creator Hub pages do not describe the 1,000 Robux refund clock the same way (one says 25 highly engaged players for 60 days; the Kids and Select FAQ says 90 days after eligibility, or 90 days after payment if it never qualifies). Read the pay dialog. A permanent Community Standards removal forfeits the fee. Agents cannot spend the Robux.

Highly engaged, per the Kids and Select page: account tenure, time in this game, and a purchase somewhere on Roblox in the last 60 days (not necessarily in this game) plus time in this game in that window.

---

## 10. Links

| Topic | Link |
| --- | --- |
| Studio setup (Windows / Mac) | https://create.roblox.com/docs/studio/setup |
| Publish games and places | https://create.roblox.com/docs/production/publishing/publish-games-and-places |
| How to publish (Support) | https://en.help.roblox.com/hc/en-us/articles/203313890-How-to-Publish-Games-on-Roblox |
| Content ratings | https://create.roblox.com/docs/production/promotion/content-ratings |
| Content maturity (Support) | https://en.help.roblox.com/hc/en-us/articles/8862768451604-Content-Maturity-Ratings |
| Kids and Select | https://create.roblox.com/docs/production/publishing/kids-and-select |
| Place publishing API | https://create.roblox.com/docs/cloud/guides/usage-place-publishing |
| API keys | https://create.roblox.com/docs/cloud/auth/api-keys |
| Private servers | https://create.roblox.com/docs/production/monetization/private-servers |
| Trusted friends | https://en.help.roblox.com/hc/en-us/articles/46158344285204-How-do-I-add-trusted-friends |
| Parental controls | https://en.help.roblox.com/hc/en-us/articles/30428310121620-Parental-Controls-Overview |
| Repo Studio guide | `docs/STUDIO_SETUP.md` in bears-bootcamp |
| First playtest notes | `docs/FIRST_PLAYTEST.md` in bears-bootcamp |

---

## Bottom line

1. **No second app.** On this Mac, **Save to File** writes a local `.rbxl`. **File > Publish to Roblox** uploads. The Player is not installed and does not publish. Privacy and age live on the Creator Dashboard.
2. **TIGER is this Mac** (macOS 27.0.1, Studio 0.750.0.7502041 already in `/Applications`). Nothing further is installed for this guide. The Rojo CLIs stay absent until Cleber decides otherwise.
3. **Stay private until Lorenzo has played** (Play in Studio). Then a trusted-friend early-tester preview if they want him online. Public only after that, and only on a verified account. Extra Places (church, parking lot, later sites, mansion) and Asset Manager wait until the first Publish to Roblox. Free private servers only once the game is already public.
4. **Ages 9–14** use Roblox’s real maturity control on the Dashboard, not a made-up 9–14 label. He completes the full questionnaire, answers **No** to 18+ restricted content, and discloses the zombie combat honestly. **Moderate** is the existing label whose default audience is Select (9–15) and not Kids (5–8), if the honest answers land there. **Restricted** is 18+ and excludes Lorenzo. Roblox assigns the label.
5. **This Mac cannot ship the game unattended.** Cleber still uses the Studio already installed here. Later place uploads can be `curl` plus an API key that stays in a secret store, from this Mac or from CI, after that first Publish to Roblox.
