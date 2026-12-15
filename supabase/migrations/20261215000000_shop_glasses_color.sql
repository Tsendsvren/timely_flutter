alter table public.shop_items
  add column if not exists look_glasses_color text;

alter table public.shop_items
  drop constraint if exists shop_items_look_glasses_color_check;

alter table public.shop_items
  add constraint shop_items_look_glasses_color_check
  check (
    look_glasses_color is null
    or look_glasses_color ~ '^#[0-9A-Fa-f]{6}$'
  );
