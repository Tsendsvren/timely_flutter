-- =====================================================================
-- Timely — Supabase схем (3/3): RPC функцүүд (атомик үйлдлүүд)
-- Бүгд security definer + search_path='' ; зөвхөн authenticated дуудна.
-- Алдааг `raise exception ... using errcode, hint` хэлбэрээр буцаана:
--   hint = 'item_not_found' | 'already_owned' | 'insufficient_points' | ...
-- =====================================================================

-- Үлдэгдэл оноо = Σearn − Σspend
create or replace function public.point_balance(p_user uuid)
returns integer language sql stable security definer set search_path = '' as $$
  select coalesce(sum(case when kind = 'earn' then amount else -amount end), 0)::integer
  from public.point_entries where user_id = p_user;
$$;
revoke all on function public.point_balance(uuid) from public, anon, authenticated;

-- Өөрийн үлдэгдэл (клиент шалгахад)
create or replace function public.my_point_balance()
returns integer language sql stable security definer set search_path = '' as $$
  select public.point_balance((select auth.uid()));
$$;
revoke all on function public.my_point_balance() from public, anon;
grant execute on function public.my_point_balance() to authenticated;

-- ---------------------------------------------------------------------
-- Бараа худалдан авах: баланс шалгах + spend мөр + user_items — нэг transaction.
-- ---------------------------------------------------------------------
create or replace function public.buy_item(p_item uuid)
returns integer  -- шинэ үлдэгдэл
language plpgsql security definer set search_path = '' as $$
declare
  v_uid  uuid := (select auth.uid());
  v_item public.shop_items%rowtype;
  v_bal  integer;
begin
  if v_uid is null then
    raise exception 'Нэвтрэх шаардлагатай' using errcode = '42501', hint = 'unauthenticated';
  end if;

  -- Нэг хэрэглэгчийн зэрэгцээ худалдан авалтыг дараалалд оруулна.
  perform pg_advisory_xact_lock(hashtextextended(v_uid::text, 0));

  select * into v_item from public.shop_items where id = p_item and is_active;
  if not found then
    raise exception 'Бараа олдсонгүй' using errcode = 'P0002', hint = 'item_not_found';
  end if;

  if exists (select 1 from public.user_items where user_id = v_uid and item_id = p_item) then
    raise exception 'Энэ бараа аль хэдийн авсан байна' using errcode = '23505', hint = 'already_owned';
  end if;

  v_bal := public.point_balance(v_uid);
  if v_bal < v_item.price_points then
    raise exception 'Оноо хүрэхгүй байна' using errcode = 'P0001', hint = 'insufficient_points';
  end if;

  insert into public.point_entries (user_id, kind, amount, reason, entry_key, source_id)
  values (v_uid, 'spend', v_item.price_points, 'Дэлгүүрээс авсан: ' || v_item.name,
          'purchase:' || p_item::text, p_item::text);
  insert into public.user_items (user_id, item_id) values (v_uid, p_item);

  return v_bal - v_item.price_points;
end $$;
revoke all on function public.buy_item(uuid) from public, anon;
grant execute on function public.buy_item(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- Өмсөх / тайлах. Нэг төрөлд нэг бараа өмсөнө. Буцаах: одоо өмссөн эсэх.
-- ---------------------------------------------------------------------
create or replace function public.toggle_equip(p_item uuid)
returns boolean
language plpgsql security definer set search_path = '' as $$
declare
  v_uid  uuid := (select auth.uid());
  v_type text;
  v_on   boolean;
begin
  if v_uid is null then
    raise exception 'Нэвтрэх шаардлагатай' using errcode = '42501', hint = 'unauthenticated';
  end if;

  select s.type, ui.equipped into v_type, v_on
  from public.user_items ui join public.shop_items s on s.id = ui.item_id
  where ui.user_id = v_uid and ui.item_id = p_item;
  if not found then
    raise exception 'Энэ бараа танд байхгүй' using errcode = '42501', hint = 'not_owned';
  end if;

  if v_on then
    update public.user_items set equipped = false where user_id = v_uid and item_id = p_item;
    return false;
  end if;

  update public.user_items ui set equipped = false
  from public.shop_items s
  where ui.user_id = v_uid and ui.item_id = s.id and s.type = v_type and ui.equipped;
  update public.user_items set equipped = true where user_id = v_uid and item_id = p_item;
  return true;
end $$;
revoke all on function public.toggle_equip(uuid) from public, anon;
grant execute on function public.toggle_equip(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- Дүнгийн задаргааг бүтнээр нь солих (атомик).
-- p_components: [{"name": "...", "max_score": 30, "score": 25}, ...] — дараалал хадгалагдана.
-- ---------------------------------------------------------------------
create or replace function public.replace_grade_components(p_grade uuid, p_components jsonb)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'Нэвтрэх шаардлагатай' using errcode = '42501', hint = 'unauthenticated';
  end if;
  if not exists (select 1 from public.grades where id = p_grade and user_id = v_uid) then
    raise exception 'Хичээл олдсонгүй' using errcode = 'P0002', hint = 'grade_not_found';
  end if;

  delete from public.grade_components where grade_id = p_grade;
  insert into public.grade_components (grade_id, user_id, position, name, max_score, score)
  select p_grade, v_uid, (t.ord - 1)::integer, t.c ->> 'name',
         (t.c ->> 'max_score')::integer, (t.c ->> 'score')::integer
  from jsonb_array_elements(coalesce(p_components, '[]'::jsonb)) with ordinality as t(c, ord);
end $$;
revoke all on function public.replace_grade_components(uuid, jsonb) from public, anon;
grant execute on function public.replace_grade_components(uuid, jsonb) to authenticated;

-- ---------------------------------------------------------------------
-- GPA зорилго + улирлуудыг нэг дор хадгалах (атомик).
-- p_semesters: [{"semester":1,"gpa":3.2,"credits":15}, ...] (хоосон улирлыг оруулахгүй)
-- ---------------------------------------------------------------------
create or replace function public.save_gpa_goal(
  p_semesters jsonb, p_target numeric, p_target_credits integer, p_target_semesters integer
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'Нэвтрэх шаардлагатай' using errcode = '42501', hint = 'unauthenticated';
  end if;

  update public.profiles
     set gpa_target = p_target, target_credits = p_target_credits, target_semesters = p_target_semesters
   where id = v_uid;

  delete from public.semester_results where user_id = v_uid;
  insert into public.semester_results (user_id, semester, gpa, credits)
  select v_uid, (c ->> 'semester')::smallint, (c ->> 'gpa')::numeric, (c ->> 'credits')::integer
  from jsonb_array_elements(coalesce(p_semesters, '[]'::jsonb)) as c;
end $$;
revoke all on function public.save_gpa_goal(jsonb, numeric, integer, integer) from public, anon;
grant execute on function public.save_gpa_goal(jsonb, numeric, integer, integer) to authenticated;

-- ---------------------------------------------------------------------
-- Админ самбарын нэгтгэсэн тоо (бусдын өгөгдлийг задлахгүй).
-- ---------------------------------------------------------------------
create or replace function public.admin_stats()
returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_admin() then
    raise exception 'Админ эрх шаардлагатай' using errcode = '42501', hint = 'forbidden';
  end if;
  return jsonb_build_object(
    'users',     (select count(*) from public.profiles),
    'members',   (select count(*) from public.profiles where role = 'member'),
    'purchases', (select count(*) from public.user_items)
  );
end $$;
revoke all on function public.admin_stats() from public, anon;
grant execute on function public.admin_stats() to authenticated;
