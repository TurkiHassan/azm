// Azm: copies fixtures and live scores for the four leagues from ESPN's public scoreboard
// into `public.azm_matches`, with Arabic club names from `public.azm_team_names`.
//
//   POST /functions/v1/azm-sync-matches            yesterday and today, UTC (run every minute; a late
//                                                  match keeps updating after midnight UTC)
//   POST /functions/v1/azm-sync-matches?window=1   3 days back to 7 ahead (run every 30 minutes)
//   Both need the header `x-azm-sync: <token from public.azm_sync_secret>` (pg_cron sends it).
//
// ESPN's scoreboard is public and unofficial: no key, but no promise either. If it changes,
// only this file changes; the app keeps reading the same table.

import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const LEAGUES: Record<string, string> = {
  rsl: "ksa.1",
  epl: "eng.1",
  laliga: "esp.1",
  ucl: "uefa.champions",
};

type Row = {
  external_id: string;
  league: string;
  home_team: string;
  away_team: string;
  home_id: string;
  away_id: string;
  home_logo: string | null;
  away_logo: string | null;
  kickoff: string;
  status: string;
  home_score: number | null;
  away_score: number | null;
  minute: number | null;
  round: string | null;
  venue: string | null;
};

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

function ymd(d: Date): string {
  return d.toISOString().slice(0, 10).replaceAll("-", "");
}

function status(type: { name?: string; state?: string }): string {
  const name = type.name ?? "";
  if (name.includes("HALFTIME")) return "halftime";
  if (name.includes("POSTPONED") || name.includes("CANCELED") || name.includes("SUSPENDED")) return "postponed";
  if (type.state === "in") return "live";
  if (type.state === "post") return "finished";
  return "scheduled";
}

async function scoreboard(code: string, day: string): Promise<any[]> {
  const url = `https://site.api.espn.com/apis/site/v2/sports/soccer/${code}/scoreboard?dates=${day}`;
  const res = await fetch(url, {
    // One slow league must not hold the whole run past the scheduler's timeout.
    signal: AbortSignal.timeout(8000),
    headers: {
      accept: "application/json",
      // Name ourselves honestly; ESPN refuses Deno's default client string.
      "user-agent": "AzmMatchSync/1.0",
    },
  });
  if (!res.ok) throw new Error(`${code} ${day}: HTTP ${res.status}`);
  const body = await res.json();
  return body.events ?? [];
}

// Only the database's own scheduler may run a sync: it sends the token kept in
// `azm_sync_secret` (readable by the service role alone). The public key the app ships
// with is not enough, so nobody can make the function hammer ESPN or the shared project.
async function authorised(req: Request): Promise<boolean> {
  if (req.method !== "POST") return false;
  const sent = req.headers.get("x-azm-sync");
  if (!sent) return false;
  const { data, error } = await supabase.from("azm_sync_secret").select("token").limit(1).single();
  return !error && !!data && data.token === sent;
}

Deno.serve(async (req) => {
  if (!(await authorised(req))) return new Response("forbidden", { status: 403 });
  const window = new URL(req.url).searchParams.get("window") === "1";
  const today = new Date();
  const days: string[] = [];
  for (let i = window ? -3 : -1; i <= (window ? 7 : 0); i++) {
    days.push(ymd(new Date(today.getTime() + i * 86_400_000)));
  }

  const { data: names, error: namesError } = await supabase.from("azm_team_names").select("name_en,name_ar");
  // Without the translations every club would be written back in English: skip this run instead.
  if (namesError) return Response.json({ synced: 0, errors: [`names: ${namesError.message}`] }, { status: 502 });
  const arabic = new Map((names ?? []).map((n) => [n.name_en, n.name_ar as string | null]));
  const unseen = new Map<string, string>();
  const label = (en: string, league: string) => {
    if (!arabic.has(en)) unseen.set(en, league);
    return arabic.get(en) || en;
  };

  const rows: Row[] = [];
  const errors: string[] = [];
  for (const [league, code] of Object.entries(LEAGUES)) {
    for (const day of days) {
      try {
        for (const e of await scoreboard(code, day)) {
          const c = e.competitions?.[0];
          const home = c?.competitors?.find((x: any) => x.homeAway === "home");
          const away = c?.competitors?.find((x: any) => x.homeAway === "away");
          if (!home || !away) continue;
          const st = status(e.status?.type ?? {});
          const started = st !== "scheduled" && st !== "postponed";
          const clock = parseInt(String(e.status?.displayClock ?? "").replace(/\D.*$/, ""), 10);
          rows.push({
            external_id: `espn:${e.id}`,
            league,
            home_team: label(home.team.displayName, league),
            away_team: label(away.team.displayName, league),
            home_id: `espn:${home.team.id}`,
            away_id: `espn:${away.team.id}`,
            home_logo: home.team.logo ?? null,
            away_logo: away.team.logo ?? null,
            kickoff: e.date,
            status: st,
            home_score: started ? Number(home.score ?? 0) : null,
            away_score: started ? Number(away.score ?? 0) : null,
            minute: st === "live" && Number.isFinite(clock) ? clock : null,
            round: null,
            venue: c?.venue?.fullName ?? null,
          });
        }
      } catch (err) {
        errors.push(String(err));
      }
    }
  }

  // A match near midnight UTC can appear under two days; one upsert can't touch a row twice.
  const unique = [...new Map(rows.map((r) => [r.external_id, r])).values()];
  let written = 0;
  let writeFailed = false;
  if (unique.length) {
    const { error, count } = await supabase.from("azm_matches")
      .upsert(unique, { onConflict: "external_id", count: "exact" });
    if (error) { errors.push(`upsert: ${error.message}`); writeFailed = true; }
    else written = count ?? unique.length;
  }
  if (unseen.size) {
    await supabase.from("azm_team_names").upsert(
      [...unseen].map(([name_en, league]) => ({ name_en, league })),
      { onConflict: "name_en", ignoreDuplicates: true },
    );
  }

  // 502 when nothing reached the table (a failed write, or every feed failing);
  // 200 with `errors` listed when some leagues failed but the rest were written.
  const failed = writeFailed || (errors.length > 0 && written === 0 && unique.length === 0);
  return Response.json({ synced: written, fetched: unique.length, days: days.length, newTeams: [...unseen.keys()], errors },
    { status: failed ? 502 : 200 });
});
