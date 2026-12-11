-- =====================================================================
-- Timely — Supabase схем (2/3): Row Level Security
-- Зарчим: хэрэглэгч зөвхөн өөрийн мөрийг харна/засна. Админ нь бусдын
-- өгөгдлийг шууд уншихгүй (зөвхөн admin_stats() нэгтгэсэн тоо).
-- =====================================================================

-- Админ эсэхийг шалгах (RLS policy дотроос recursion үүсгэхгүйн тулд definer).
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(
    (select p.role = 'admin' from public.profiles p where p.id = (select auth.uid())),
    false
  );
$$;
revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

-- profiles.role / email / id-г API-аар (authenticated/anon) өөрчилж болохгүй.
-- Role-г зөвхөн SQL Editor / service_role-оор солино.
create or replace function public.protect_profile_columns()
returns trigger language plpgsql set search_path = '' as $$
begin
  if current_user in ('authenticated', 'anon') then
    if new.id is distinct from old.id
       or new.role is distinct from old.role
       or new.email is distinct from old.email then
      raise exception 'role, email болон id-г өөрчилж болохгүй' using errcode = '42501';
    end if;
  end if;
  return new;
end $$;

create trigger profiles_protect
  before update on public.profiles
  for each row execute function public.protect_profile_columns();

-- ---------------------------------------------------------------------
-- RLS идэвхжүүлэх
-- ---------------------------------------------------------------------
alter table public.profiles         enable row level security;
alter table public.lessons          enable row level security;
alter table public.tasks            enable row level security;
alter table public.blocks           enable row level security;
alter table public.commitments      enable row level security;
alter table public.focus_sessions   enable row level security;
alter table public.grades           enable row level security;
alter table public.grade_components enable row level security;
alter table public.semester_results enable row level security;
alter table public.shop_items       enable row level security;
alter table public.user_items       enable row level security;
alter table public.point_entries    enable row level security;

-- ---------------------------------------------------------------------
-- Эрх (grants). Supabase default-оор олгодог боловч тодорхой бичсэн нь аюулгүй.
-- ---------------------------------------------------------------------
grant usage on schema public to anon, authenticated;
revoke all on all tables in schema public from anon;

grant select, update on public.profiles to authenticated;           -- insert/delete байхгүй
grant select, insert, update, delete on
  public.lessons, public.tasks, public.blocks, public.commitments,
  public.focus_sessions, public.grades, public.grade_components,
  public.semester_results to authenticated;
grant select, insert, update on public.shop_items to authenticated;   -- устгахгүй, зөвхөн is_active=false
grant select on public.user_items to authenticated;                   -- худалдан авалт/өмсөлт RPC-ээр
grant select, insert on public.point_entries to authenticated;        -- журнал өөрчлөгдөхгүй

-- ---------------------------------------------------------------------
-- profiles
-- ---------------------------------------------------------------------
create policy profiles_select_own on public.profiles
  for select to authenticated using (id = (select auth.uid()));
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- ---------------------------------------------------------------------
-- Хэрэглэгчийн өөрийн хүснэгтүүд: user_id = auth.uid()
-- ---------------------------------------------------------------------
create policy lessons_own on public.lessons
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy tasks_own on public.tasks
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Блок нь зөвхөн өөрийн даалгаварт хамаарна.
create policy blocks_own on public.blocks
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.tasks t where t.id = task_id and t.user_id = (select auth.uid()))
  );

create policy commitments_own on public.commitments
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy focus_sessions_own on public.focus_sessions
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and (task_id is null or exists (select 1 from public.tasks t where t.id = task_id and t.user_id = (select auth.uid())))
    and (block_id is null or exists (select 1 from public.blocks b where b.id = block_id and b.user_id = (select auth.uid())))
  );

create policy grades_own on public.grades
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy grade_components_own on public.grade_components
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.grades g where g.id = grade_id and g.user_id = (select auth.uid()))
  );

create policy semester_results_own on public.semester_results
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- ---------------------------------------------------------------------
-- Дэлгүүр
-- ---------------------------------------------------------------------
create policy shop_items_read on public.shop_items
  for select to authenticated using (true);
create policy shop_items_admin_insert on public.shop_items
  for insert to authenticated with check (public.is_admin());
create policy shop_items_admin_update on public.shop_items
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

create policy user_items_select_own on public.user_items
  for select to authenticated using (user_id = (select auth.uid()));

-- ---------------------------------------------------------------------
-- Онооны журнал: зөвхөн өөрийн 'earn' мөр нэмнэ. 'spend' мөрийг зөвхөн
-- buy_item() RPC (security definer) үүсгэнэ → оноог хуурч зарцуулах боломжгүй.
-- Нэг мөрийн дээд хэмжээ 500 (focus/даалгавар/streak бүгд үүнээс бага).
-- ---------------------------------------------------------------------
create policy point_entries_select_own on public.point_entries
  for select to authenticated using (user_id = (select auth.uid()));
create policy point_entries_insert_earn on public.point_entries
  for insert to authenticated
  with check (user_id = (select auth.uid()) and kind = 'earn' and amount <= 500);
