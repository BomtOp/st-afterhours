-- Nobody signed out may call our functions.
revoke execute on function public.check_in(uuid, text), public.has_waved(text, text, text), public.incoming_waves(text),
  public.is_mutual(text, text), public.is_squad_member(uuid), public.organiser_stats(text), public.social_edges(),
  public.demo_arrive(), public.demo_exchange_back(), public.demo_wave_back(), public.sync_checkin(), public.pass_scan_checkin()
  from public, anon;
-- Signed-in users keep the RPCs and helpers the app and RLS policies use.
grant execute on function public.check_in(uuid, text), public.has_waved(text, text, text), public.incoming_waves(text),
  public.is_mutual(text, text), public.is_squad_member(uuid), public.organiser_stats(text), public.social_edges()
  to authenticated;
-- Trigger functions run from triggers only.
revoke execute on function public.demo_arrive(), public.demo_exchange_back(), public.demo_wave_back(),
  public.sync_checkin(), public.pass_scan_checkin() from authenticated;
alter function public.uid() set search_path = '';
alter function public.seed_ts(int, int) set search_path = public;
