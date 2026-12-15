import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.0";

const allowedOrigins = ["https://dip-stock.pages.dev", "https://1e449221.dip-stock.pages.dev"];
const corsFor = (origin: string | null) => ({
  "Access-Control-Allow-Origin": origin && allowedOrigins.includes(origin) ? origin : "null",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
  "Content-Type": "application/json",
});

const defaultKey = (jsonEnv: string | undefined, legacyEnv: string | undefined) => {
  if (legacyEnv) return legacyEnv;
  if (!jsonEnv) return undefined;
  try { return JSON.parse(jsonEnv)?.default as string | undefined; } catch { return undefined; }
};

const safeEqual = (a: string, b: string) => {
  const aa = new TextEncoder().encode(a);
  const bb = new TextEncoder().encode(b);
  if (aa.length !== bb.length) return false;
  let diff = 0;
  for (let i = 0; i < aa.length; i++) diff |= aa[i] ^ bb[i];
  return diff === 0;
};

Deno.serve(async (req) => {
  const origin = req.headers.get("origin");
  const cors = corsFor(origin);
  if (origin && !allowedOrigins.includes(origin)) return Response.json({ error: "ORIGIN_NOT_ALLOWED" }, { status: 403, headers: cors });
  if (!allowedOrigins.length) return Response.json({ error: "SERVICE_NOT_CONFIGURED" }, { status: 503, headers: cors });
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return Response.json({ error: "METHOD_NOT_ALLOWED" }, { status: 405, headers: cors });

  let admin: ReturnType<typeof createClient> | null = null;
  let claimed = false;
  let createdUserId: string | null = null;

  try {
    const body = await req.json();
    const bootstrapSecret = Deno.env.get("BOOTSTRAP_SECRET") ?? "";
    const suppliedSecret = typeof body?.bootstrapSecret === "string" ? body.bootstrapSecret : "";
    if (!bootstrapSecret || !safeEqual(bootstrapSecret, suppliedSecret)) {
      return Response.json({ error: "NOT_AUTHORIZED" }, { status: 401, headers: cors });
    }

    const unitCode = typeof body?.unitCode === "string" ? body.unitCode.trim().toUpperCase() : "";
    const tenantName = typeof body?.tenantName === "string" ? body.tenantName.trim() : "";
    const username = typeof body?.username === "string" ? body.username.trim() : "";
    const fullName = typeof body?.fullName === "string" ? body.fullName.trim() : "";
    const password = typeof body?.password === "string" ? body.password : "";
    if (!/^[A-Z0-9-]{3,20}$/.test(unitCode) ||
        tenantName.length < 2 || tenantName.length > 160 ||
        !/^[a-zA-Z0-9._-]{3,64}$/.test(username) ||
        fullName.length < 2 || fullName.length > 160 ||
        password.length < 12 || password.length > 128) {
      return Response.json({ error: "INVALID_INPUT" }, { status: 400, headers: cors });
    }

    const url = Deno.env.get("SUPABASE_URL");
    const secretKey = defaultKey(Deno.env.get("SUPABASE_SECRET_KEYS"), Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"));
    if (!url || !secretKey) return Response.json({ error: "SERVICE_NOT_CONFIGURED" }, { status: 503, headers: cors });

    admin = createClient(url, secretKey, { auth: { autoRefreshToken: false, persistSession: false } });
    const { data: secretValid, error: secretError } = await admin.rpc("verify_initial_bootstrap_secret", { p_secret: suppliedSecret });\n    if (secretError || secretValid !== true) return Response.json({ error: "NOT_AUTHORIZED" }, { status: 401, headers: cors });\n\n    const { data: claimedData, error: claimError } = await admin.rpc("claim_initial_bootstrap");
    if (claimError || claimedData !== true) {
      return Response.json({ error: "BOOTSTRAP_ALREADY_USED_OR_LOCKED" }, { status: 409, headers: cors });
    }
    claimed = true;

    const internalEmail = `u_${crypto.randomUUID().replaceAll("-", "")}@login.dipstock.invalid`;
    const { data: created, error: createError } = await admin.auth.admin.createUser({
      email: internalEmail,
      password,
      email_confirm: true,
      user_metadata: {},
      app_metadata: {},
    });
    if (createError || !created.user) throw new Error("AUTH_USER_CREATE_FAILED");
    createdUserId = created.user.id;

    const { data: tenantId, error: finishError } = await admin.rpc("complete_initial_bootstrap", {
      p_unit_code: unitCode,
      p_tenant_name: tenantName,
      p_user_id: createdUserId,
      p_username: username,
      p_full_name: fullName,
      p_auth_email: internalEmail,
    });
    if (finishError || !tenantId) throw new Error("BOOTSTRAP_DATABASE_FAILED");

    return Response.json({ ok: true, tenantId, username, role: "UNIT_ADMIN" }, { headers: cors });
  } catch (error) {
    if (admin && createdUserId) {
      await admin.auth.admin.deleteUser(createdUserId);
    }
    if (admin && claimed) await admin.rpc("release_initial_bootstrap");
    console.error("Bootstrap failed", error instanceof Error ? error.message : "unknown");
    return Response.json({ error: "BOOTSTRAP_FAILED" }, { status: 500, headers: cors });
  }
});
