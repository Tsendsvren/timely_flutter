-- =====================================================================
-- Timely — DEMO өгөгдөл (зөвхөн dev/demo орчинд ажиллуулна, production-д БИШ).
-- `supabase db reset` энэ файлыг автоматаар ажиллуулдаг.
-- Dashboard SQL Editor-т гараар ч ажиллуулж болно.
--
-- Үүсэх бүртгэл (README-ийн demo бүртгэлтэй ижил):
--   Оюутан: bolormaa@must.edu.mn / Secret123
--   Админ : admin@must.edu.mn    / Admin1234
--
-- АНХААР: auth.users руу шууд INSERT хийх нь GoTrue-ийн дотоод бүтэцтэй
-- холбоотой тул Supabase-ийн хувилбараас хамаарч алдаа өгч болно. Тэгвэл:
--   1) Dashboard → Authentication → Users → "Add user" (Auto Confirm ✔)
--   2) select public.seed_demo_data('<тэр хэрэглэгчийн uuid>');
--   3) update public.profiles set role = 'admin' where email = 'admin@must.edu.mn';
-- =====================================================================

-- ---------------------------------------------------------------------
-- seed_demo_data: нэг хэрэглэгчид lib/data/seed.dart-ийн өгөгдлийг (өнөөдрөөс
-- хамааруулан) үүсгэнэ. Давтан дуудахад хуучин demo өгөгдлийг цэвэрлэж дахин үүсгэнэ.
-- Зөвхөн postgres/service_role дуудна (API-аар хэрэглэгч дуудаж чадахгүй).
-- ---------------------------------------------------------------------
create or replace function public.seed_demo_data(p_user uuid)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  d0  date := current_date;
  t01 uuid := gen_random_uuid();
  t02 uuid := gen_random_uuid();
  t03 uuid := gen_random_uuid();
  t04 uuid := gen_random_uuid();
  s_yesterday uuid := gen_random_uuid();
  g1 uuid := gen_random_uuid();
  g2 uuid := gen_random_uuid();
  g3 uuid := gen_random_uuid();
begin
  if not exists (select 1 from public.profiles where id = p_user) then
    raise exception 'profiles мөр олдсонгүй: %', p_user;
  end if;

  -- Цэвэрлэх (profiles-ийг үлдээнэ)
  delete from public.focus_sessions   where user_id = p_user;
  delete from public.blocks           where user_id = p_user;
  delete from public.tasks            where user_id = p_user;
  delete from public.lessons          where user_id = p_user;
  delete from public.commitments      where user_id = p_user;
  delete from public.grades           where user_id = p_user;   -- components cascade
  delete from public.semester_results where user_id = p_user;
  delete from public.user_items       where user_id = p_user;
  delete from public.point_entries    where user_id = p_user;

  update public.profiles
     set gpa_target = 3.6, target_credits = 130, target_semesters = 9
   where id = p_user;

  insert into public.lessons (user_id, weekday, start_time, end_time, title, room) values
    (p_user, 0, '09:00', '10:30', 'Дискрет математик', 'Б-203'),
    (p_user, 0, '14:00', '15:30', 'Өгөгдлийн сан',     'Б-105'),
    (p_user, 1, '08:30', '10:00', 'Алгоритм',          'А-301'),
    (p_user, 2, '09:00', '10:30', 'Дискрет математик', 'Б-203'),
    (p_user, 2, '14:00', '15:30', 'Өгөгдлийн сан',     'Б-105'),
    (p_user, 3, '08:30', '10:00', 'Алгоритм',          'А-301'),
    (p_user, 3, '13:00', '14:30', 'Вэб программчлал',  'Л-12'),
    (p_user, 4, '09:00', '10:30', 'Вэб программчлал',  'Л-12');

  insert into public.tasks
    (id, user_id, title, course, kind, deadline, priority, estimated_minutes, actual_minutes, status, completed_at, points_rewarded) values
    (t01, p_user, 'Өгөгдлийн сангийн лаб 3 — тайлан', 'Өгөгдлийн сан',   'lab',        d0 + 1, 'high', 90,  54,  'pending',   null,   false),
    (t02, p_user, 'Алгоритмын сорилын бэлтгэл',        'Алгоритм',        'quiz',       d0 + 4, 'med',  60,  45,  'pending',   null,   false),
    (t03, p_user, 'Дискрет математикийн бие даалт',    'Дискрет математик','assignment', d0 + 8, 'low',  120, 0,   'pending',   null,   false),
    (t04, p_user, 'Вэб төслийн ноорог',                'Вэб программчлал','assignment', d0 - 2, 'med',  180, 175, 'completed', d0 - 2, true);

  insert into public.blocks (user_id, task_id, block_date, start_time, end_time, status) values
    (p_user, t01, d0,     '11:00', '12:30', 'scheduled'),
    (p_user, t02, d0,     '19:30', '21:00', 'scheduled'),
    (p_user, t01, d0 - 1, '14:00', '15:30', 'missed'),
    (p_user, t03, d0 + 1, '11:00', '13:00', 'scheduled'),
    (p_user, t02, d0 - 1, '11:00', '12:00', 'done'),
    (p_user, t04, d0 - 1, '16:00', '18:00', 'done'),
    (p_user, t03, d0 - 1, '19:00', '20:30', 'done');

  insert into public.commitments (user_id, title, type, days, start_time, end_time) values
    (p_user, 'Part-time ажил — кофе шоп', 'job',   array[1]::smallint[],               '13:00', '17:00'),
    (p_user, 'Робот клубын уулзалт',      'club',  array[0,3]::smallint[],             '16:00', '18:00'),
    (p_user, 'Өглөөний гүйлт',            'habit', array[0,1,2,3,4,5,6]::smallint[],   '07:00', '07:30'),
    (p_user, 'Англи хэлний дадал',        'habit', array[5]::smallint[],               '10:00', '12:00');

  insert into public.focus_sessions
    (id, user_id, task_id, session_date, started_at, ended_at, minutes, points_earned, status)
  values
    (s_yesterday, p_user, t02, d0 - 1,
     (d0 - 1)::timestamp + time '10:00', (d0 - 1)::timestamp + time '12:22', 142, 85, 'stopped');

  insert into public.grades (id, user_id, course_name, credits, attendance, lab, quiz, exam) values
    (g1, p_user, 'Өгөгдлийн сан',    3, 10, 27, 25, null),
    (g2, p_user, 'Алгоритм',         3, 9,  24, 20, null),
    (g3, p_user, 'Вэб программчлал', 2, 10, 28, 26, 27);

  insert into public.semester_results (user_id, semester, gpa, credits) values
    (p_user, 1, 3.2, 15), (p_user, 2, 3.4, 16), (p_user, 3, 3.5, 16), (p_user, 4, 3.6, 15);

  -- Оноо: өмнөх focus 85 + үлдэгдэл = нийт 1250
  insert into public.point_entries (user_id, kind, amount, reason, entry_key, source_id, entry_date) values
    (p_user, 'earn', 85,   'Өмнөх focus session',     'legacy-session:' || s_yesterday::text, s_yesterday::text, d0 - 1),
    (p_user, 'earn', 1165, 'Өмнөх онооны үлдэгдэл',   'legacy-balance', null, d0);

  -- Авсан бараа: Улаан малгай (өмссөн), Нил ягаан өнгө
  insert into public.user_items (user_id, item_id, equipped) values
    (p_user, '5a000000-0000-4000-8000-000000000001', true),
    (p_user, '5a000000-0000-4000-8000-000000000002', false);
end $$;
revoke all on function public.seed_demo_data(uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------
-- Demo auth хэрэглэгчид (тогтмол UUID). Нууц үгийг bcrypt-ээр hash хийнэ.
-- ---------------------------------------------------------------------
create extension if not exists pgcrypto with schema extensions;

do $$
declare
  rec record;
begin
  for rec in
    select * from (values
      ('de000000-0000-4000-8000-000000000001'::uuid, 'bolormaa@must.edu.mn', 'Secret123',  'Болормаа Батаа'),
      ('de000000-0000-4000-8000-000000000099'::uuid, 'admin@must.edu.mn',    'Admin1234',  'Админ')
    ) as v(id, email, pw, name)
  loop
    if not exists (select 1 from auth.users where id = rec.id) then
      insert into auth.users (
        instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
        raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
        confirmation_token, recovery_token, email_change_token_new, email_change
      ) values (
        '00000000-0000-0000-0000-000000000000', rec.id, 'authenticated', 'authenticated',
        rec.email, extensions.crypt(rec.pw, extensions.gen_salt('bf')), now(),
        '{"provider":"email","providers":["email"]}'::jsonb,
        jsonb_build_object('name', rec.name),
        now(), now(), '', '', '', ''
      );
      insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
      values (
        gen_random_uuid(), rec.id, rec.id::text, 'email',
        jsonb_build_object('sub', rec.id::text, 'email', rec.email, 'email_verified', true),
        now(), now(), now()
      );
    end if;
  end loop;
end $$;

select public.seed_demo_data('de000000-0000-4000-8000-000000000001');
update public.profiles set role = 'admin' where id = 'de000000-0000-4000-8000-000000000099';
