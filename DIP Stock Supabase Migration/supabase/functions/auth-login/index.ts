import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.0";

const allowedOrigins = (Deno.env.get("ALLOWED_ORIGINS") ?? "").split(",").map((v) => v.trim()).filter(Boolean);
const corsHeaders = (origin: string | null) => ({
  "Access-Control-Allow-Origin": origin && allowedOrigins.includes(origin) ? origin : "null",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
  "Content-Type": "application/json",
});
const json = (body: unknown, status = 200, origin: string | null = null) =>
  new Response(JSON.stringify(body), { status, headers: corsHeaders(origin) });

const defaultKey = (jsonEnv: string | undefined, legacyEnv: string | undefined) => {
  if (legacyEnv) return legacyEnv;
  if (!jsonEnv) return undefined;
  try { return JSON.parse(jsonEnv)?.default as string | undefined; } catch { return undefined; }
};

const fingerprint = async (ip: string, secret: string) => {
  const bytes = new TextEncoder().encode(`${ip}:${secret}`);
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return Array.from(new Uint8Array(digest)).map((b) => b.toString(16).padStart(2, "0")).join("");
};

const normalize = (value: unknown, max: number) =>
  typeof value === "string" ? value.trim().slice(0, max) : "";

Deno.serve(async (req) => {
  const origin = req.headers.get("origin");
  if (origin && !allowedOrigins.includes(origin)) return json({ error: "ORIGIN_NOT_ALLOWED" }, 403, origin);
  if (!allowedOrigins.length) return json({ error: "SERVICE_NOT_CONFIGURED" }, 503, origin);
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders(origin) });
  if (req.method !== "POST") return json({ error: "METHOD_NOT_ALLOWED" }, 405, origin);

  try {
    const body = await req.json();
    const unitCode = normalize(body?.unitCode, 20).toUpperCase();
    const username = normalize(body?.username, 64).toLowerCase();
    const password = typeof body?.password === "string" ? body.password : "";

    if (!/^[A-Z0-9-]{3,20}$/.test(unitCode) ||
        !/^[a-z0-9._-]{3,64}$/.test(username) ||
        password.length < 1 || password.length > 128) {
      return json({ error: "INVALID_CREDENTIALS" }, 400, origin);
    }

    const url = Deno.env.get("SUPABASE_URL");
    const secretKey = defaultKey(Deno.env.get("SUPABASE_SECRET_KEYS"), Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"));
    const publishableKey = defaultKey(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS"), Deno.env.get("SUPABASE_ANON_KEY"));
    const rateSecret = Deno.env.get("LOGIN_RATE_LIMIT_SECRET");
    if (!url || !secretKey || !publishableKey || !rateSecret) {
      console.error("Auth configuration missing");
      return json({ error: "SERVICE_NOT_CONFIGURED" }, 503, origin);
    }
    const ip = req.headers.get("cf-connecting-ip") ?? req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown";
    const sourceFingerprint = await fingerprint(ip, rateSecret);

    const admin = createClient(url, secretKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });
    const { data: tenant, error: tenantError } = await admin
      .from("tenants").select("id,status").eq("unit_code", unitCode).maybeSingle();
    const tenantId = tenant?.id ?? null;
    const { data: limited, error: limitError } = await admin.rpc("login_source_is_limited", {
      p_tenant_id: tenantId, p_normalized_username: username, p_source_fingerprint: sourceFingerprint,
    });
    if (limitError) {
      console.error("Rate limit check failed");
      return json({ error: "SERVICE_NOT_READY" }, 503, origin);
    }
    if (limited) return json({ error: "TOO_MANY_ATTEMPTS" }, 429, origin);
    if (tenantError || !tenant || tenant.status !== "ACTIVE") {
      await admin.rpc("record_login_failure", {
        p_tenant_id: tenantId, p_normalized_username: username, p_source_fingerprint: sourceFingerprint,
      });
      return json({ error: "INVALID_CREDENTIALS" }, 401, origin);
    }

    const { data: membership, error: memberError } = await admin
      .from("tenant_memberships")
      .select("user_id,status")
      .eq("tenant_id", tenant.id)
      .eq("normalized_username", username)
      .maybeSingle();
    if (memberError || !membership || membership.status !== "ACTIVE") {
      await admin.rpc("record_login_failure", {
        p_tenant_id: tenant.id, p_normalized_username: username, p_source_fingerprint: sourceFingerprint,
      });
      return json({ error: "INVALID_CREDENTIALS" }, 401, origin);
    }

    const { data: profile, error: profileError } = await admin
      .from("user_profiles").select("status").eq("id", membership.user_id).maybeSingle();
    if (profileError || !profile || profile.status !== "ACTIVE") {
      await admin.rpc("record_login_failure", {
        p_tenant_id: tenant.id, p_normalized_username: username, p_source_fingerprint: sourceFingerprint,
      });
      return json({ error: "INVALID_CREDENTIALS" }, 401, origin);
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
      await admin.rpc("record_login_failure", {
        p_tenant_id: tenant.id, p_normalized_username: username, p_source_fingerprint: sourceFingerprint,
      });
      return json({ error: "INVALID_CREDENTIALS" }, 401, origin);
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
    }, 200, origin);
  } catch (error) {
    console.error("Login handler failure", error instanceof Error ? error.message : "unknown");
    return json({ error: "INTERNAL_ERROR" }, 500, req.headers.get("origin"));
  }
});
