import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.0";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: cors });

const normalize = (value: unknown, max: number) =>
  typeof value === "string" ? value.trim().slice(0, max) : "";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "METHOD_NOT_ALLOWED" }, 405);

  try {
    const body = await req.json();
    const unitCode = normalize(body?.unitCode, 20).toUpperCase();
    const username = normalize(body?.username, 64).toLowerCase();
    const password = typeof body?.password === "string" ? body.password : "";

    if (!/^[A-Z0-9-]{3,20}$/.test(unitCode) ||
        !/^[a-z0-9._-]{3,64}$/.test(username) ||
        password.length < 1 || password.length > 128) {
      return json({ error: "INVALID_CREDENTIALS" }, 400);
    }

    const url = Deno.env.get("SUPABASE_URL");
    const secretKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const publishableKey = Deno.env.get("SUPABASE_ANON_KEY");
    if (!url || !secretKey || !publishableKey) {
      console.error("Auth configuration missing");
      return json({ error: "SERVICE_NOT_CONFIGURED" }, 503);
    }

    const admin = createClient(url, secretKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });
    const { data: tenant, error: tenantError } = await admin
      .from("tenants").select("id,status").eq("unit_code", unitCode).maybeSingle();
    if (tenantError || !tenant || tenant.status !== "ACTIVE") {
      await admin.from("auth_security_events").insert({
        event_code: "LOGIN_REJECTED",
        normalized_username: username,
      });
      return json({ error: "INVALID_CREDENTIALS" }, 401);
    }

    const { data: membership, error: memberError } = await admin
      .from("tenant_memberships")
      .select("user_id,status")
      .eq("tenant_id", tenant.id)
      .eq("normalized_username", username)
      .maybeSingle();
    if (memberError || !membership || membership.status !== "ACTIVE") {
      await admin.from("auth_security_events").insert({
        tenant_id: tenant.id,
        normalized_username: username,
        event_code: "LOGIN_REJECTED",
      });
      return json({ error: "INVALID_CREDENTIALS" }, 401);
    }

    const { data: profile, error: profileError } = await admin
      .from("user_profiles").select("status").eq("id", membership.user_id).maybeSingle();
    if (profileError || !profile || profile.status !== "ACTIVE") {
      return json({ error: "INVALID_CREDENTIALS" }, 401);
    }

    // Internal Auth email is deterministic and never shown to users.
    // The password is stored and verified only by Supabase Auth.
    const internalEmail = `u_${membership.user_id.replaceAll("-", "")}@login.dipstock.invalid`;
    const publicAuth = createClient(url, publishableKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });
    const { data: sessionData, error: signInError } = await publicAuth.auth.signInWithPassword({
      email: internalEmail,
      password,
    });

    if (signInError || !sessionData.session || !sessionData.user) {
      await admin.from("auth_security_events").insert({
        tenant_id: tenant.id,
        normalized_username: username,
        event_code: "LOGIN_REJECTED",
      });
      return json({ error: "INVALID_CREDENTIALS" }, 401);
    }

    await admin.from("user_profiles").update({ last_login_at: new Date().toISOString() })
      .eq("id", membership.user_id);

    return json({
      session: sessionData.session,
      user: {
        id: membership.user_id,
        tenantId: tenant.id,
        username,
        role: (await admin.from("tenant_memberships").select("role")
          .eq("tenant_id", tenant.id).eq("user_id", membership.user_id).single()).data?.role ?? null,
      },
    });
  } catch (error) {
    console.error("Login handler failure", error instanceof Error ? error.message : "unknown");
    return json({ error: "INTERNAL_ERROR" }, 500);
  }
});
