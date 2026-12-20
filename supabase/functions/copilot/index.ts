// St. AFTERHOURS Social Copilot. Holds the Claude API key server-side and
// answers four things for signed-in users:
//   icebreakers  - three openers written from both people's profiles
//   ask          - "I'm at the Disco Tent alone, what should I do?"
//   squad_intro  - one-paragraph intro posted into the squad chat
//   demo_reply   - a seeded demo squadmate answers in character
// The deterministic scoring engine in the app still picks who matches and
// why; Claude only writes the words.
import Anthropic from "npm:@anthropic-ai/sdk@1.23.0";
import { createClient } from "npm:@supabase/supabase-js@2";

const MODEL = "claude-opus-5-5";
// The key lives in the function secrets as ANTHROPIC_API_KEY (or "Claude", as added in the dashboard).
const anthropic = new Anthropic({ apiKey: Deno.env.get("ANTHROPIC_API_KEY") ?? Deno.env.get("Claude") ?? Deno.env.get("CLAUDE") });

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

const SYSTEM = `You are the Social Copilot inside St. AFTERHOURS, an app that helps university students in India who go to campus events alone find a small squad and have a good night.
Voice: warm, quick, a little playful, like a friend who has been to every campus event. Plain words. No hashtags. At most one emoji, and only if it fits.
Safety: meetups stay in public, busy spots at the event. Never suggest leaving the venue with people just met, sharing personal contact details early, or anything involving alcohol pressure. Contact details are only shared when both people opt in, so never ask for them.
Keep to what the person asked. Use the profile, event and squad details you are given, and do not invent facts about people beyond them.`;

type Row = Record<string, any>;

async function claude(opts: {
  system?: string;
  prompt: string;
  effort: "low" | "medium";
  schema?: Row;
  maxTokens?: number;
}): Promise<string> {
  const res = await anthropic.beta.messages.create({
    model: MODEL,
    max_tokens: opts.maxTokens ?? 16000,
    betas: ["server-side-fallback-2026-07-01"],
    fallbacks: "default",
    system: opts.system ?? SYSTEM,
    output_config: {
      effort: opts.effort,
      ...(opts.schema ? { format: { type: "json_schema", schema: opts.schema } } : {}),
    },
    messages: [{ role: "user", content: opts.prompt }],
  });
  if (res.stop_reason === "refusal") throw new Error("refused");
  return res.content
    .filter((b: any) => b.type === "text")
    .map((b: any) => b.text)
    .join("")
    .trim();
}

function person(p: Row) {
  return {
    name: p.name,
    course: p.course,
    year: p.year,
    interests: p.interests,
    social_energy: p.energy,
  };
}

function eventInfo(e: Row | null) {
  if (!e) return null;
  return {
    title: e.title,
    venue: e.venue,
    starts_at: e.starts_at,
    description: e.description,
    activities: e.activities,
  };
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "POST only" }, 405);

  const url = Deno.env.get("SUPABASE_URL")!;
  const authHeader = req.headers.get("Authorization") ?? "";
  const asUser = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: authHeader } },
  });
  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

  const { data: auth } = await asUser.auth.getUser();
  const uid = auth?.user?.id;
  if (!uid) return json({ error: "sign in first" }, 401);

  let body: Row;
  try {
    body = await req.json();
  } catch {
    return json({ error: "bad json" }, 400);
  }

  const profile = async (id: string) => (await admin.from("profiles").select("*").eq("id", id).maybeSingle()).data;
  const event = async (id?: string) =>
    id ? (await admin.from("events").select("*").eq("id", id).maybeSingle()).data : null;
  const isMember = async (squadId: string, who: string) =>
    !!(await admin.from("squad_members").select("user_id").eq("squad_id", squadId).eq("user_id", who).maybeSingle())
      .data;

  async function squadContext(squadId: string) {
    const { data: squad } = await admin.from("squads").select("*").eq("id", squadId).maybeSingle();
    if (!squad) return null;
    const { data: members } = await admin
      .from("squad_members")
      .select("user_id, arrived_at, profiles(*)")
      .eq("squad_id", squadId);
    const { data: quest } = await admin.from("quests").select("*").eq("event_id", squad.event_id).maybeSingle();
    const { data: done } = await admin.from("quest_progress").select("step_id").eq("squad_id", squadId);
    return { squad, members: members ?? [], quest, done: (done ?? []).map((d: Row) => d.step_id) };
  }

  try {
    switch (body.action) {
      case "icebreakers": {
        const [me, other, ev] = await Promise.all([profile(uid), profile(body.other_id), event(body.event_id)]);
        if (!me || !other) return json({ error: "unknown person" }, 404);
        const text = await claude({
          effort: "low",
          maxTokens: 4000,
          schema: {
            type: "object",
            additionalProperties: false,
            required: ["icebreakers"],
            properties: {
              icebreakers: {
                type: "array",
                items: {
                  type: "object",
                  additionalProperties: false,
                  required: ["context", "ask"],
                  properties: {
                    context: { type: "string", description: "One short line on what they have in common." },
                    ask: { type: "string", description: "The exact question to ask, in quotes-ready form." },
                  },
                },
              },
            },
          },
          prompt: `Write three icebreakers that ${me.name.split(" ")[0]} could use with ${other.name.split(" ")[0]}.
Each has a short "context" line about what they share and an "ask": a natural, specific question to say out loud at the event. Tie at least one to the event itself. Keep each ask under 20 words.

Me: ${JSON.stringify(person(me))}
Them: ${JSON.stringify(person(other))}
Engine's reasons they match: ${JSON.stringify(body.reasons ?? [])}
Event: ${JSON.stringify(eventInfo(ev))}`,
        });
        const parsed = JSON.parse(text);
        return json({ icebreakers: (parsed.icebreakers ?? []).slice(0, 3), model: MODEL });
      }

      case "ask": {
        const question = String(body.question ?? "").slice(0, 600);
        if (!question.trim()) return json({ error: "empty question" }, 400);
        const me = await profile(uid);
        const ctx = body.squad_id && (await isMember(body.squad_id, uid)) ? await squadContext(body.squad_id) : null;
        const ev = await event(body.event_id ?? ctx?.squad?.event_id);
        const history = Array.isArray(body.history) ? body.history.slice(-8) : [];
        const answer = await claude({
          effort: "low",
          maxTokens: 4000,
          prompt: `Answer ${me?.name?.split(" ")[0] ?? "the student"}'s question in 2-4 short sentences with one concrete next step. Use the event's real activity areas and the squad's quest when they help.

Now: ${new Date().toISOString()}
Me: ${JSON.stringify(me ? person(me) : null)}
Event: ${JSON.stringify(eventInfo(ev))}
Squad: ${ctx ? JSON.stringify({
            name: ctx.squad.name,
            meetup_point: ctx.squad.meetup_point,
            members: ctx.members.map((m: Row) => ({ ...person(m.profiles), arrived: !!m.arrived_at })),
            quest: ctx.quest ? { title: ctx.quest.title, steps: ctx.quest.steps, done: ctx.done } : null,
          }) : "not in a squad yet"}
Earlier in this chat: ${JSON.stringify(history)}

Question: ${question}`,
        });
        return json({ answer, model: MODEL });
      }

      case "squad_intro": {
        if (!(await isMember(body.squad_id, uid))) return json({ error: "not in this squad" }, 403);
        const ctx = await squadContext(body.squad_id);
        if (!ctx) return json({ error: "no squad" }, 404);
        const { count } = await admin
          .from("messages")
          .select("id", { count: "exact", head: true })
          .eq("squad_id", body.squad_id)
          .eq("kind", "copilot");
        if ((count ?? 0) > 0) return json({ skipped: true });
        const ev = await event(ctx.squad.event_id);
        const intro = await claude({
          effort: "low",
          maxTokens: 4000,
          prompt: `Write the one-paragraph welcome (60-90 words) posted into this new squad's chat. Introduce each member by first name with one hook from their interests, say what they share, name the meetup point, and end with a light first step. Everyone came solo; make that feel like a strength.

Squad: ${JSON.stringify({ name: ctx.squad.name, shared: ctx.squad.shared, meetup_point: ctx.squad.meetup_point })}
Members: ${JSON.stringify(ctx.members.map((m: Row) => person(m.profiles)))}
Event: ${JSON.stringify(eventInfo(ev))}`,
        });
        await admin.from("messages").insert({ squad_id: body.squad_id, sender_id: null, kind: "copilot", text: intro });
        return json({ text: intro, model: MODEL });
      }

      case "demo_reply": {
        if (!(await isMember(body.squad_id, uid))) return json({ error: "not in this squad" }, 403);
        const ctx = await squadContext(body.squad_id);
        if (!ctx) return json({ error: "no squad" }, 404);
        const demos = ctx.members.filter((m: Row) => m.profiles?.is_demo);
        if (demos.length === 0) return json({ skipped: true });
        const { data: recent } = await admin
          .from("messages")
          .select("sender_id, kind, text, created_at")
          .eq("squad_id", body.squad_id)
          .order("created_at", { ascending: false })
          .limit(12);
        const lines = (recent ?? []).reverse();
        const last = lines[lines.length - 1];
        // Only answer a real person, so demo members never talk in circles.
        if (!last || last.kind !== "user" || demos.some((d: Row) => d.user_id === last.sender_id)) {
          return json({ skipped: true });
        }
        const names = new Map(ctx.members.map((m: Row) => [m.user_id, m.profiles?.name?.split(" ")[0] ?? "someone"]));
        // Rotate speakers: whoever of the demo members spoke least recently.
        const spoke = lines.map((l: Row) => l.sender_id);
        const speaker: Row = [...demos].sort((a: Row, b: Row) => spoke.lastIndexOf(a.user_id) - spoke.lastIndexOf(b.user_id))[0];
        const ev = await event(ctx.squad.event_id);
        const reply = await claude({
          effort: "low",
          maxTokens: 2000,
          system: `${SYSTEM}\nYou are now writing one chat message as ${speaker.profiles.name}, a real-feeling student in this squad, not as the copilot.`,
          prompt: `Reply in the squad chat as ${speaker.profiles.name.split(" ")[0]} (${JSON.stringify(person(speaker.profiles))}). One or two casual sentences, texting style, reacting to the latest message. Stay in character. Output only the message text.

Event: ${JSON.stringify(eventInfo(ev))}
Meetup point: ${ctx.squad.meetup_point}
Chat so far:
${lines.map((l: Row) => `${l.kind === "copilot" ? "Copilot" : names.get(l.sender_id)}: ${l.text}`).join("\n")}`,
        });
        await admin
          .from("messages")
          .insert({ squad_id: body.squad_id, sender_id: speaker.user_id, kind: "user", text: reply.replace(/^"|"$/g, "") });
        return json({ from: speaker.user_id, model: MODEL });
      }

      default:
        return json({ error: "unknown action" }, 400);
    }
  } catch (e) {
    const msg = e instanceof Error ? e.message : String(e);
    console.error(body?.action, msg);
    return json({ error: msg === "refused" ? "The copilot can't help with that one." : "copilot unavailable" }, 502);
  }
});
