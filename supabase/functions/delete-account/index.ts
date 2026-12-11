import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function respond(status: number, body: Record<string, string>) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return respond(405, { error: "Method not allowed" });
  }

  const authorization = request.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return respond(401, { error: "Unauthorized" });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return respond(500, { error: "Account deletion is not configured" });
  }

  const userClient = createClient(supabaseUrl, anonKey);
  const { data: { user }, error: authError } =
    await userClient.auth.getUser(authorization.slice("Bearer ".length));
  if (authError || !user) {
    return respond(401, { error: "Invalid or expired session" });
  }

  let password: unknown;
  try {
    ({ password } = await request.json());
  } catch {
    return respond(400, { error: "Password confirmation is required" });
  }
  if (typeof password !== "string" || password.length === 0 || !user.email) {
    return respond(400, { error: "Password confirmation is required" });
  }

  const verificationClient = createClient(supabaseUrl, anonKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data: verified, error: verificationError } =
    await verificationClient.auth.signInWithPassword({
      email: user.email,
      password,
    });
  if (verificationError || verified.user?.id !== user.id) {
    return respond(401, { error: "Current password is incorrect" });
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { error: deleteError } =
    await adminClient.auth.admin.deleteUser(user.id);
  if (deleteError) {
    return respond(500, { error: "Could not delete the account" });
  }

  return respond(200, { message: "Account deleted" });
});
