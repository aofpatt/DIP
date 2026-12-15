import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.0";
import { SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY } from "./config.js";

const supabase = createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, {
  auth: { storage: window.sessionStorage, persistSession: true, autoRefreshToken: true, detectSessionInUrl: false }
});
const $ = (id) => document.getElementById(id);
const authView = $("authView"), appView = $("appView");
let currentTenant = null, currentProfile = null;

function showMessage(id, text, good = false) {
  const el = $(id); el.textContent = text; el.style.color = good ? "#287b5c" : "#a23c35";
}
function showAuth() { appView.classList.add("hidden"); authView.classList.remove("hidden"); }
function showApp() { authView.classList.add("hidden"); appView.classList.remove("hidden"); }
function todayThai() { return new Intl.DateTimeFormat("th-TH",{dateStyle:"long"}).format(new Date()); }

$("loginForm").addEventListener("submit", async (event) => {
  event.preventDefault();
  const data = Object.fromEntries(new FormData(event.currentTarget));
  const button = event.currentTarget.querySelector("button[type=submit]");
  button.disabled = true; button.textContent = "กำลังตรวจสอบ...";
  showMessage("loginMessage", "");
  try {
    const response = await fetch(`${SUPABASE_URL}/functions/v1/auth-login`, {
      method:"POST", headers:{"Content-Type":"application/json","apikey":SUPABASE_PUBLISHABLE_KEY},
      body:JSON.stringify(data)
    });
    const result = await response.json();
    if (!response.ok) throw new Error(result.error === "TOO_MANY_ATTEMPTS" ? "ลองเข้าสู่ระบบใหม่ภายหลัง" : "รหัสหน่วยบริการ ชื่อผู้ใช้ หรือรหัสผ่านไม่ถูกต้อง");
    const { error } = await supabase.auth.setSession({
      access_token: result.session.access_token, refresh_token: result.session.refresh_token
    });
    if (error) throw error;
    await loadWorkspace();
  } catch (error) { showMessage("loginMessage", error.message || "ไม่สามารถเข้าสู่ระบบได้"); }
  finally { button.disabled = false; button.innerHTML = 'เข้าสู่ระบบ <span>→</span>'; }
});

$("showBootstrap").addEventListener("click", () => {
  $("loginForm").classList.add("hidden"); $("showBootstrap").classList.add("hidden");
  $("bootstrapForm").classList.remove("hidden"); $("authTitle").textContent = "ตั้งค่าระบบครั้งแรก";
  $("authSubtitle").textContent = "สร้างหน่วยบริการและบัญชีผู้ดูแลระบบหลัก";
});
$("cancelBootstrap").addEventListener("click", () => {
  $("bootstrapForm").classList.add("hidden"); $("loginForm").classList.remove("hidden");
  $("showBootstrap").classList.remove("hidden"); $("authTitle").textContent = "เข้าสู่ระบบ";
  $("authSubtitle").textContent = "กรอกรหัสหน่วยบริการ ชื่อผู้ใช้ และรหัสผ่าน";
});
$("bootstrapForm").addEventListener("submit", async (event) => {
  event.preventDefault();
  const data = Object.fromEntries(new FormData(event.currentTarget));
  const button = event.currentTarget.querySelector("button[type=submit]");
  button.disabled = true; button.textContent = "กำลังสร้างบัญชี...";
  showMessage("bootstrapMessage", "");
  try {
    const response = await fetch(`${SUPABASE_URL}/functions/v1/bootstrap-owner`, {
      method:"POST", headers:{"Content-Type":"application/json","apikey":SUPABASE_PUBLISHABLE_KEY},
      body:JSON.stringify(data)
    });
    const result = await response.json();
    if (!response.ok) throw new Error(result.error === "BOOTSTRAP_ALREADY_USED_OR_LOCKED" ? "ระบบถูกตั้งค่าเริ่มต้นไปแล้ว" : "ตั้งค่าครั้งแรกไม่สำเร็จ ตรวจสอบข้อมูลและรหัสตั้งค่า");
    showMessage("bootstrapMessage", "สร้างผู้ดูแลระบบแล้ว กลับไปเข้าสู่ระบบได้ทันที", true);
    event.currentTarget.reset();
  } catch (error) { showMessage("bootstrapMessage", error.message); }
  finally { button.disabled = false; button.textContent = "สร้างบัญชีผู้ดูแล"; }
});

async function loadWorkspace() {
  const { data:{session} } = await supabase.auth.getSession();
  if (!session) { showAuth(); return; }
  const { data:membership, error:membershipError } = await supabase.from("tenant_memberships")
    .select("tenant_id,username,role").eq("user_id",session.user.id).eq("status","ACTIVE").limit(1).maybeSingle();
  if (membershipError || !membership) { await supabase.auth.signOut(); showAuth(); showMessage("loginMessage","ไม่พบสิทธิ์หน่วยบริการ"); return; }
  const [{data:tenant},{data:profile}] = await Promise.all([
    supabase.from("tenants").select("id,name,unit_code").eq("id",membership.tenant_id).single(),
    supabase.from("user_profiles").select("full_name").eq("id",session.user.id).single()
  ]);
  currentTenant = tenant; currentProfile = profile; showApp();
  $("tenantName").textContent = tenant?.name || "-"; $("tenantCode").textContent = tenant?.unit_code || "-";
  $("userFullName").textContent = profile?.full_name || membership.username;
  $("userInitial").textContent = (profile?.full_name || membership.username).slice(0,1).toUpperCase();
  $("userRole").textContent = membership.role === "UNIT_ADMIN" ? "ผู้ดูแลหน่วยบริการ" : "เจ้าหน้าที่";
  $("rolePill").textContent = membership.role.replace("_"," ");
  $("todayLabel").textContent = todayThai();
  await renderOverview();
}

async function fetchMedicines() {
  const {data,error} = await supabase.from("tenant_medicines")
    .select("id,local_code,local_name,enabled,min_stock,current_average_cost,medicine_references(display_name,generic_name,base_unit_code)")
    .eq("tenant_id",currentTenant.id).order("local_name");
  if (error) throw error;
  return data || [];
}

async function renderOverview() {
  const rows = await fetchMedicines();
  $("medicineCount").textContent = rows.filter(x=>x.enabled).length.toLocaleString("th-TH");
  $("pageTitle").textContent = "ภาพรวม";
  $("content").innerHTML = `<div class="welcome-row"><div><h2>ยินดีต้อนรับ</h2><p class="muted">ระบบคลังยาและเวชภัณฑ์ของหน่วยบริการ</p></div><div class="role-pill" id="rolePill">${$("userRole").textContent==="ผู้ดูแลหน่วยบริการ"?"UNIT ADMIN":"STAFF"}</div></div>
  <div class="metric-grid"><article class="metric-card"><span>รายการยาในทะเบียน</span><strong>${rows.filter(x=>x.enabled).length.toLocaleString("th-TH")}</strong><small>รายการที่เปิดใช้งาน</small></article><article class="metric-card"><span>รายการใกล้หมด</span><strong>—</strong><small>รอเปิดใช้ระบบคลัง</small></article><article class="metric-card"><span>มูลค่าคงคลัง</span><strong>—</strong><small>คำนวณจากรายการรับ-จ่าย</small></article></div>
  <article class="panel-card"><div class="panel-heading"><h3>เริ่มต้นใช้งาน DIP Stock</h3><p class="muted">ฐานข้อมูลหน่วยบริการพร้อมแล้ว ขั้นต่อไปคือกำหนดทะเบียนยาและยอดตั้งต้น</p></div><div class="setup-steps"><div><b>01</b><span>ตรวจสอบบัญชีและสิทธิ์ผู้ใช้งาน</span><em>พร้อม</em></div><div><b>02</b><span>ตั้งค่าทะเบียนยาและบาร์โค้ด</span><em>กำลังพัฒนา</em></div><div><b>03</b><span>บันทึกยอดยกมาตั้งต้น</span><em>ลำดับถัดไป</em></div></div></article>`;
}

function renderMedicinePage(rows) {
  $("pageTitle").textContent = "ทะเบียนยา";
  const content = $("content");
  content.innerHTML = `<div class="welcome-row"><div><h2>ทะเบียนยาและเวชภัณฑ์</h2><p class="muted">ทะเบียนกลางและการตั้งค่าเฉพาะหน่วยบริการ</p></div></div><article class="panel-card"><div class="table-wrap"><table class="data-table"><thead><tr><th>รหัสท้องถิ่น</th><th>ชื่อรายการ</th><th>หน่วยนับ</th><th>ขั้นต่ำ</th><th>สถานะ</th></tr></thead><tbody id="medicineRows"></tbody></table></div><div id="medicineEmpty" class="empty-state hidden">ยังไม่มีรายการยาในทะเบียนของหน่วยบริการ<br>รอเพิ่มทะเบียนยากลางและผูกรายการเข้ากับหน่วยบริการ</div></article>`;
  const tbody=$("medicineRows");
  if(!rows.length){$("medicineEmpty").classList.remove("hidden");return;}
  tbody.innerHTML=rows.map(row=>`<tr><td>${escapeHtml(row.local_code||"-")}</td><td>${escapeHtml(row.local_name||row.medicine_references?.display_name||row.medicine_references?.generic_name||"-")}</td><td>${escapeHtml(row.medicine_references?.base_unit_code||"-")}</td><td>${Number(row.min_stock).toLocaleString("th-TH")}</td><td>${row.enabled?"ใช้งาน":"ปิดใช้งาน"}</td></tr>`).join("");
}
function escapeHtml(value){return String(value).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));}
document.querySelectorAll(".nav-item").forEach(btn=>btn.addEventListener("click",()=>{
  document.querySelectorAll(".nav-item").forEach(x=>x.classList.remove("active"));btn.classList.add("active");
  if(btn.dataset.page==="overview"){ renderOverview().catch(error=>console.error(error)); }
  else fetchMedicines().then(renderMedicinePage).catch(error=>console.error(error));
}));
$("logoutButton").addEventListener("click",async()=>{await supabase.auth.signOut({scope:"local"});currentTenant=null;showAuth();});
supabase.auth.onAuthStateChange((_event,session)=>{if(!session){showAuth();}});
loadWorkspace();
