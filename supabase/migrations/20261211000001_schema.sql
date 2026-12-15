-- =====================================================================
-- Timely — Supabase схем (1/3): хүснэгтүүд, индекс, trigger
-- Ажиллуулах: Supabase Dashboard → SQL Editor, эсвэл `supabase db push`.
-- Дараалал: 0001_schema → 0002_security → 0003_functions → seed (заавал биш)
-- =====================================================================

-- ---------------------------------------------------------------------
-- profiles: auth.users-тэй 1:1. Нэр, role, тохиргоо, GPA зорилго.
-- ---------------------------------------------------------------------
create table public.profiles (
  id               uuid primary key references auth.users (id) on delete cascade,
  name             text        not null default '' check (char_length(name) <= 200),
  email            text        not null,
  role             text        not null default 'member' check (role in ('member', 'admin')),
  dark_mode        boolean     not null default false,
  gpa_target       numeric(3,2) not null default 3.5 check (gpa_target between 0 and 4),
  target_credits   integer     not null default 130 check (target_credits between 1 and 300),
  target_semesters integer     not null default 9   check (target_semesters between 1 and 12),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
create unique index profiles_email_key on public.profiles (lower(email));

-- ---------------------------------------------------------------------
-- Хичээлийн хуваарь (lessons)
-- ---------------------------------------------------------------------
create table public.lessons (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles (id) on delete cascade,
  weekday    smallint not null check (weekday between 0 and 6),  -- Даваа = 0 … Ням = 6
  start_time time not null,
  end_time   time not null,
  title      text not null check (char_length(title) between 1 and 120),
  room       text not null default '',
  created_at timestamptz not null default now(),
  check (end_time > start_time)
);
create index lessons_user_idx on public.lessons (user_id, weekday);

-- ---------------------------------------------------------------------
-- Даалгавар (tasks)
-- ---------------------------------------------------------------------
create table public.tasks (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null references public.profiles (id) on delete cascade,
  title             text not null check (char_length(btrim(title)) between 1 and 120),
  course            text not null default '',
  kind              text not null default 'assignment'
                    check (kind in ('assignment', 'lab', 'quiz', 'exam')),
  deadline          date not null,
  priority          text not null check (priority in ('low', 'med', 'high')),
  status            text not null default 'pending'
                    check (status in ('pending', 'completed', 'rescheduled')),
  estimated_minutes integer not null check (estimated_minutes between 1 and 1440),
  actual_minutes    integer not null default 0 check (actual_minutes >= 0),
  notes             text not null default '',
  completed_at      date,
  points_rewarded   boolean not null default false,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);
create index tasks_user_deadline_idx on public.tasks (user_id, deadline);

-- ---------------------------------------------------------------------
-- Study block (blocks): даалгаварт зориулсан товлосон цаг
-- ---------------------------------------------------------------------
create table public.blocks (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references public.profiles (id) on delete cascade,
  task_id         uuid not null references public.tasks (id) on delete cascade, -- даалгавар устахад блок үлдэхгүй
  block_date      date not null,
  start_time      time not null,
  end_time        time not null,
  status          text not null default 'scheduled' check (status in ('scheduled', 'done', 'missed')),
  points_rewarded boolean not null default false,
  created_at      timestamptz not null default now(),
  check (end_time > start_time)
);
create index blocks_user_date_idx on public.blocks (user_id, block_date);
create index blocks_task_idx on public.blocks (task_id);

-- ---------------------------------------------------------------------
-- Гадуурх ачаалал (commitments): ажил, клуб, дадал
-- ---------------------------------------------------------------------
create table public.commitments (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles (id) on delete cascade,
  title      text not null check (char_length(btrim(title)) between 1 and 200),
  type       text not null check (type in ('job', 'club', 'habit')),
  days       smallint[] not null check (
               cardinality(days) between 1 and 7
               and days <@ array[0,1,2,3,4,5,6]::smallint[]
             ),
  start_time time not null,
  end_time   time not null,
  created_at timestamptz not null default now(),
  check (end_time > start_time)
);
create index commitments_user_idx on public.commitments (user_id);

-- ---------------------------------------------------------------------
-- Focus session
-- ---------------------------------------------------------------------
create table public.focus_sessions (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references public.profiles (id) on delete cascade,
  task_id         uuid references public.tasks (id) on delete set null,   -- түүх хадгалагдана
  block_id        uuid references public.blocks (id) on delete set null,
  session_date    date not null,
  started_at      timestamptz not null default now(),
  ended_at        timestamptz,
  planned_minutes integer not null default 0 check (planned_minutes between 0 and 480),
  minutes         integer not null default 0 check (minutes >= 0),
  points_earned   integer not null default 0 check (points_earned >= 0),
  status          text not null default 'stopped' check (status in ('running', 'stopped')),
  created_at      timestamptz not null default now()
);
create index focus_sessions_user_date_idx on public.focus_sessions (user_id, session_date);
-- Нэг хэрэглэгчид зэрэг зөвхөн нэг timer ажиллана.
create unique index focus_sessions_one_running_idx
  on public.focus_sessions (user_id) where status = 'running';

-- ---------------------------------------------------------------------
-- Дүн (grades) + задаргаа (grade_components)
-- ---------------------------------------------------------------------
create table public.grades (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references public.profiles (id) on delete cascade,
  course_name     text not null check (char_length(btrim(course_name)) between 1 and 200),
  credits         integer not null check (credits between 1 and 10),
  attendance      integer not null default 0 check (attendance >= 0),
  lab             integer not null default 0 check (lab >= 0),
  quiz            integer not null default 0 check (quiz >= 0),
  exam            integer check (exam is null or exam >= 0),
  exam_entered_at date,
  exam_name       text not null default 'Шалгалт',
  exam_max        integer not null default 30 check (exam_max > 0),
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);
create unique index grades_user_course_key on public.grades (user_id, lower(btrim(course_name)));

create table public.grade_components (
  id        uuid primary key default gen_random_uuid(),
  grade_id  uuid not null references public.grades (id) on delete cascade,
  user_id   uuid not null references public.profiles (id) on delete cascade,
  position  integer not null check (position >= 0),
  name      text not null check (char_length(btrim(name)) between 1 and 120),
  max_score integer not null check (max_score > 0),
  score     integer not null check (score >= 0),
  unique (grade_id, position)
);
create index grade_components_user_idx on public.grade_components (user_id);

-- ---------------------------------------------------------------------
-- Улирлын голч (GPA зорилгын хуудас)
-- ---------------------------------------------------------------------
create table public.semester_results (
  user_id  uuid not null references public.profiles (id) on delete cascade,
  semester smallint not null check (semester between 1 and 12),
  gpa      numeric(3,2) not null check (gpa between 0 and 4),
  credits  integer not null check (credits between 1 and 40),
  primary key (user_id, semester)
);

-- ---------------------------------------------------------------------
-- Дэлгүүр: каталог (бүгдэд нийтлэг) + хэрэглэгчийн авсан бараа
-- ---------------------------------------------------------------------
create table public.shop_items (
  id           uuid primary key default gen_random_uuid(),
  name         text not null check (char_length(btrim(name)) between 2 and 60),
  type         text not null check (type in ('clothes', 'color', 'accessory')),
  price_points integer not null check (price_points >= 1),
  is_active    boolean not null default true,   -- soft delete: авсан хүмүүсийн аватар эвдрэхгүй
  look_color   text check (look_color is null or look_color ~ '^#[0-9A-Fa-f]{6}$'),
  look_hat     text check (look_hat   is null or look_hat   ~ '^#[0-9A-Fa-f]{6}$'),
  look_glasses boolean not null default false,
  look_glasses_color text check (look_glasses_color is null or look_glasses_color ~ '^#[0-9A-Fa-f]{6}$'),
  look_crown   boolean not null default false,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
-- Идэвхтэй барааны нэр давхцахгүй (клиентийн шалгалттай адил).
create unique index shop_items_active_name_key
  on public.shop_items (lower(btrim(name))) where is_active;

create table public.user_items (
  user_id      uuid not null references public.profiles (id) on delete cascade,
  item_id      uuid not null references public.shop_items (id),
  equipped     boolean not null default false,
  purchased_at timestamptz not null default now(),
  primary key (user_id, item_id)
);
create index user_items_item_idx on public.user_items (item_id);

-- ---------------------------------------------------------------------
-- Онооны журнал (earn/spend). Өөрчлөгдөхгүй log; үлдэгдэл = Σearn − Σspend.
-- entry_key нь давхар оноо олгохоос хамгаална (жишээ: 'task:<id>').
-- ---------------------------------------------------------------------
create table public.point_entries (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles (id) on delete cascade,
  kind       text not null check (kind in ('earn', 'spend')),
  amount     integer not null check (amount > 0),
  reason     text not null default '',
  entry_key  text,
  source_id  text,
  entry_date date not null default current_date,
  created_at timestamptz not null default now()
);
create unique index point_entries_user_key_idx
  on public.point_entries (user_id, entry_key) where entry_key is not null;
create index point_entries_user_idx on public.point_entries (user_id, created_at);

-- ---------------------------------------------------------------------
-- updated_at автомат шинэчлэл
-- ---------------------------------------------------------------------
create or replace function public.touch_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at = now();
  return new;
end $$;

create trigger profiles_touch   before update on public.profiles   for each row execute function public.touch_updated_at();
create trigger tasks_touch      before update on public.tasks      for each row execute function public.touch_updated_at();
create trigger grades_touch     before update on public.grades     for each row execute function public.touch_updated_at();
create trigger shop_items_touch before update on public.shop_items for each row execute function public.touch_updated_at();

-- ---------------------------------------------------------------------
-- Шинэ auth хэрэглэгч → profiles мөр автоматаар үүснэ (role үргэлж 'member').
-- name-г signUp(data: {'name': ...})-аас авна.
-- ---------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, email, name)
  values (
    new.id,
    coalesce(new.email, ''),
    left(coalesce(new.raw_user_meta_data ->> 'name', ''), 200)
  );
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- auth дахь имэйл солигдвол profiles.email-г дагуулна.
create or replace function public.handle_user_email_change()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  update public.profiles set email = coalesce(new.email, '') where id = new.id;
  return new;
end $$;

create trigger on_auth_user_email_changed
  after update of email on auth.users
  for each row when (old.email is distinct from new.email)
  execute function public.handle_user_email_change();
