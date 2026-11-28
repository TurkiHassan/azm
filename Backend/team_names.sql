-- Short Arabic names for clubs (short enough for one line at 320 pt) as ESPN spells them. The sync function writes `name_ar` when it has
-- one and falls back to ESPN's English name; a club it hasn't seen is added with name_ar empty,
-- so you can fill it in from the dashboard and the next sync picks it up.

create table if not exists public.azm_team_names (
  name_en text primary key,
  name_ar text,
  league  text
);

alter table public.azm_team_names enable row level security;
-- No public policy or grant: only the sync function (service role) reads and writes this table.
revoke all on public.azm_team_names from anon, authenticated;

insert into public.azm_team_names (name_en, name_ar, league) values
  -- دوري روشن
  ('Abha','أبها','rsl'), ('Al Ahli','الأهلي','rsl'), ('Al Diriyah','الدرعية','rsl'),
  ('Al Ettifaq','الاتفاق','rsl'), ('Al Faisaly','الفيصلي','rsl'), ('Al Fateh','الفتح','rsl'),
  ('Al Fayha','الفيحاء','rsl'), ('Al Hazem','الحزم','rsl'), ('Al Hilal','الهلال','rsl'),
  ('Al Ittihad','الاتحاد','rsl'), ('Al Khaleej','الخليج','rsl'), ('Al Kholood','الخلود','rsl'),
  ('Al Nassr','النصر','rsl'), ('Al Qadsiah','القادسية','rsl'), ('Al Riyadh','الرياض','rsl'),
  ('Al Shabab','الشباب','rsl'), ('Al Taawoun','التعاون','rsl'), ('Neom SC','نيوم','rsl'),
  -- الدوري الإنجليزي
  ('AFC Bournemouth','بورنموث','epl'), ('Arsenal','أرسنال','epl'), ('Aston Villa','أستون فيلا','epl'),
  ('Brentford','برينتفورد','epl'), ('Brighton & Hove Albion','برايتون','epl'), ('Chelsea','تشيلسي','epl'),
  ('Coventry City','كوفنتري','epl'), ('Crystal Palace','كريستال بالاس','epl'), ('Everton','إيفرتون','epl'),
  ('Fulham','فولهام','epl'), ('Hull City','هال سيتي','epl'), ('Ipswich Town','إبسويتش','epl'),
  ('Leeds United','ليدز','epl'), ('Liverpool','ليفربول','epl'), ('Manchester City','مان سيتي','epl'),
  ('Manchester United','مان يونايتد','epl'), ('Newcastle United','نيوكاسل','epl'),
  ('Nottingham Forest','نوتينغهام','epl'), ('Sunderland','سندرلاند','epl'), ('Tottenham Hotspur','توتنهام','epl'),
  -- الدوري الإسباني
  ('Alavés','ألافيس','laliga'), ('Athletic Club','أتلتيك بلباو','laliga'), ('Atlético Madrid','أتلتيكو مدريد','laliga'),
  ('Barcelona','برشلونة','laliga'), ('Celta Vigo','سيلتا فيغو','laliga'), ('Deportivo','ديبورتيفو','laliga'),
  ('Elche','إلتشي','laliga'), ('Espanyol','إسبانيول','laliga'), ('Getafe','خيتافي','laliga'),
  ('Levante','ليفانتي','laliga'), ('Málaga','مالقا','laliga'), ('Osasuna','أوساسونا','laliga'),
  ('Racing Santander','راسينغ','laliga'), ('Rayo Vallecano','رايو فاييكانو','laliga'),
  ('Real Betis','ريال بيتيس','laliga'), ('Real Madrid','ريال مدريد','laliga'), ('Real Sociedad','ريال سوسيداد','laliga'),
  ('Sevilla','إشبيلية','laliga'), ('Valencia','فالنسيا','laliga'), ('Villarreal','فياريال','laliga'),
  -- أندية تتكرر في دوري الأبطال
  ('Bayern Munich','بايرن ميونخ','ucl'), ('Paris Saint-Germain','باريس سان جيرمان','ucl'), ('Internazionale','إنتر','ucl'),
  ('AC Milan','ميلان','ucl'), ('Juventus','يوفنتوس','ucl'), ('Napoli','نابولي','ucl'), ('Atalanta','أتالانتا','ucl'),
  ('Borussia Dortmund','دورتموند','ucl'), ('Bayer Leverkusen','ليفركوزن','ucl'),
  ('RB Leipzig','لايبزيغ','ucl'), ('Eintracht Frankfurt','فرانكفورت','ucl'), ('Benfica','بنفيكا','ucl'),
  ('Sporting CP','سبورتينغ','ucl'), ('FC Porto','بورتو','ucl'), ('PSV Eindhoven','آيندهوفن','ucl'),
  ('Ajax Amsterdam','أياكس','ucl'), ('Feyenoord Rotterdam','فينورد','ucl'), ('Club Brugge','كلوب بروج','ucl'),
  ('Celtic','سلتيك','ucl'), ('Galatasaray','غلطة سراي','ucl'), ('Monaco','موناكو','ucl'), ('Marseille','مرسيليا','ucl'),
  ('Sabah FK','صباح','ucl'), ('Viking FK','فايكنغ','ucl'), ('VfB Stuttgart','شتوتغارت','ucl'),
  ('Lille','ليل','ucl'), ('AS Roma','روما','ucl'), ('Shakhtar Donetsk','شاختار','ucl'), ('Fenerbahce','فنربخشة','ucl'),
  ('Olympiacos','أولمبياكوس','ucl'), ('Slavia Prague','سلافيا براغ','ucl'), ('Copenhagen','كوبنهاغن','ucl')
on conflict (name_en) do update set name_ar = excluded.name_ar, league = excluded.league;
