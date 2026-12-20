# St. AFTERHOURS

**Discover the night. Find your people. Leave with a squad.**

An AI-powered social event app for students, built for st. Events Challenge 03. The product equation is
DISCOVER → CONNECT → EXPERIENCE → RECONNECT, and the MVP centres on three things: the **Social Graph Engine**,
**Solo-to-Squad**, and **Collaborative Quests**.

## Run it

Needs Flutter 3.29 or newer (built and tested on 3.50.3).

```bash
cd app
flutter pub get
flutter run -d chrome          # or an Android/iOS device
flutter test                   # end-to-end demo test
cd ../packages/afterhours_engine && dart test   # engine tests
```

Web build for judges:

```bash
cd app
flutter build web --release --no-web-resources-cdn
# serve app/build/web with any static host (GitHub Pages, Netlify, Firebase Hosting)
```

Demo shortcuts on the web build: `?jump=squad`, `?jump=quest` or `?jump=end` opens the app part-way through
the story, for rehearsal or for recovering a live demo. The ↺ button on Discover restarts the demo.

## The killer demo (about 3 minutes)

| Beat | What the judges see | Where |
|---|---|---|
| 1. The problem | Maya wants to go to Neon Nights Fest; none of her friends can. She sets interests and *how* she likes to go out. | Splash → Profile |
| 2. Discovery | The festival is her top match (80%), with reasons: shared interests, 5 compatible solo attendees, a friend going, the vibe fits. | Discover |
| 3. The connection | Find My People ranks attendees by compatibility, anonymously. Waves reveal identities only when mutual. Vibe prediction shows the night's atmosphere. | Event page |
| 4. The squad | Solo to Squad: four compatible solo attendees walk in and lock into a squad ("SQUAD UP!", cohesion ring counts up). The copilot introduces everyone with icebreakers; the squad coordinates a meetup on the radar. | Forming → Squad |
| 5. The adventure | A 5-step collaborative quest. Progress is shared, two steps need someone new, one recruits a solo attendee outside the squad. "QUEST COMPLETE!" unlocks a shared achievement, a collectible and XP for everyone. | Quests |
| 6. The afterstory | Mutual-consent connection exchange (one person declines, which is shown as fine), a memory wall, a follow-up event the squad unlocked, and a passport stamp. The social graph lights up with the new ties. | Afterstory → Passport → Graph |

## What's built

| MVP row | Status | Where it lives |
|---|---|---|
| AI Social Matching | Built | `SocialEngine.compatibility`: interests, social energy, event fit, availability, campus distance and graph proximity, each with a readable reason |
| Solo-to-Squad | Built | `SocialEngine.formSquad`: greedy growth on mean pairwise compatibility plus a swap pass, so the squad fits *each other*, not just you |
| Social Graph | Built | `SocialGraph`: typed nodes and edges, shortest social paths ("You both know Riya"), friends-of-friends, interests via friends, ego network drawn with a force layout |
| AI Event Discovery | Built | `SocialEngine.recommendEvents`: interests, budget, schedule, predicted vibe vs. your energy, and social pull (compatible solos, friends going) |
| Live Collaborative Quests | Built | `QuestRun`: shared progress, "someone new" and "recruit a solo" steps, shared rewards, cross-event unlock |
| Squad Coordination | Built | Meetup point, arrivals, opt-in temporary location radar, squad chat |
| XP & Achievements | Built | `Progress`, `Levels`, `Achievements`: XP only for participation and helping others connect |
| Digital Event Passport | Built | Stamps with squad, people met, collectible and memories |
| AI Social Copilot | Demo | Icebreakers from shared interests and the event; intro messages in squad chat |
| Organiser Intelligence | Later | Not started |

Also in: anonymous interest signals (waves), vibe prediction, second-chance connections, memory wall,
post-event connection exchange, cross-event storylines.

## Honest limits

- **The "AI" is a deterministic, explainable scoring engine, not an LLM.** Every score shows its reasons, which
  suits a demo and is testable. The icebreakers and copilot lines are templates driven by shared interests.
  Swapping in an LLM for the copilot is the natural next step and needs a small backend to hold the API key.
- **Seeded world, no backend.** 13 students, 8 events and the quest are seeded in
  `packages/afterhours_engine/lib/src/seed.dart`. Other people's replies, arrivals and opt-ins are simulated
  with short timers. State resets on reload.
- No auth, real location, push notifications or photo upload yet.

## Layout

```
app/                         Flutter app (web, Android, iOS)
  lib/data/store.dart        App state: one ChangeNotifier over the engine
  lib/screens/               Onboarding, Discover, Event, Forming, Squad, Quests, Afterstory, Graph, Passport
  lib/widgets/common.dart    Shared widgets: avatars, story strip, reasons bubble, vibe bars, celebration overlay
  test/demo_flow_test.dart   Drives all six beats end to end
packages/afterhours_engine/  Pure Dart: graph, matching, squads, discovery, quests, progression, seed data
packages/afterhours_theme/   Comic design system (ink outlines, hard shadows, Bangers + Comic Neue, toy figures),
                             adapted from the supplied Wayv theme
```

Fonts (Bangers, Comic Neue, Inter, Space Grotesk) are Google Fonts under the OFL.
