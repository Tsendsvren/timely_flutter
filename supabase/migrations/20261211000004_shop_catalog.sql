-- =====================================================================
-- Timely — дэлгүүрийн анхны каталог (бүх орчинд хэрэгтэй, demo биш).
-- Тогтмол UUID ашигласан тул давтан ажиллуулахад аюулгүй.
-- =====================================================================
insert into public.shop_items (id, name, type, price_points, look_color, look_hat, look_glasses, look_glasses_color, look_crown) values
  ('5a000000-0000-4000-8000-000000000001', 'Улаан малгай',    'clothes',   200, null,      '#EF4444', false, null,      false),
  ('5a000000-0000-4000-8000-000000000002', 'Нил ягаан өнгө',  'color',     150, '#8B5CF6', null,      false, null,      false),
  ('5a000000-0000-4000-8000-000000000003', 'Нарны шил',       'accessory', 300, null,      null,      true,  '#1B1B2F', false),
  ('5a000000-0000-4000-8000-000000000004', 'Ягаан өнгө',      'color',     150, '#EC4899', null,      false, null,      false),
  ('5a000000-0000-4000-8000-000000000005', 'Оюутны титэм',    'accessory', 1200, null,     null,      false, null,      true),
  ('5a000000-0000-4000-8000-000000000006', 'Ногоон өнгө',     'color',     150, '#22C55E', null,      false, null,      false),
  ('5a000000-0000-4000-8000-000000000007', 'Цэнхэр малгай',   'clothes',   250, null,      '#3B82F6', false, null,      false),
  ('5a000000-0000-4000-8000-000000000008', 'Алтан малгай',    'clothes',   500, null,      '#F5A524', false, null,      false)
on conflict (id) do nothing;
