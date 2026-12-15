import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.0";
import * as XLSX from "https://esm.sh/xlsx@0.18.5";
import { SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY } from "./config.js";

const supabase=createClient(SUPABASE_URL,SUPABASE_PUBLISHABLE_KEY,{auth:{storage:window.sessionStorage,persistSession:true,autoRefreshToken:true,detectSessionInUrl:false}});
const $=id=>document.getElementById(id);
const state={tenant:null,profile:null,membership:null,platformAdmin:false,medicines:[],page:"dashboard",report:"",reportRows:[],reportTitle:"",dateFrom:"",dateTo:""};
const reports=[
["register","ทะเบียนรับ-จ่ายเวชภัณฑ์","ความเคลื่อนไหวทั้งหมดตามช่วงวันที่","เอกสารและทะเบียน"],
["issueslip","ใบเบิกเวชภัณฑ์","ค้นหาและพิมพ์ใบเบิกตามเลขที่เอกสาร","เอกสารและทะเบียน"],
["recvslip","ใบรับเวชภัณฑ์","ค้นหาและพิมพ์ใบรับตามเลขที่เอกสาร","เอกสารและทะเบียน"],
["hospitalreq","ใบเบิกจากโรงพยาบาล","สร้างและติดตามคำขอรับยา/เวชภัณฑ์","เอกสารและทะเบียน"],
["stockcard","สต๊อกการ์ด","บัญชีคุมรายตัวยา ยอดยกมา-คงเหลือ","เอกสารและทะเบียน"],
["expiry","บัญชีคุมหมดอายุ","รายการหมดอายุและใกล้หมดอายุ","คงคลังและวันหมดอายุ"],
["plan","แผนจัดหาเวชภัณฑ์","ประมาณการความต้องการปีงบประมาณ","วิเคราะห์สต๊อกและแผนจัดหา"],
["ratio","อัตราคงคลัง (Stock Ratio)","เดือนคงคลังเทียบอัตราใช้เฉลี่ย","วิเคราะห์สต๊อกและแผนจัดหา"],
["consume","สรุปการบริโภค","ปริมาณการใช้รายเดือน","วิเคราะห์สต๊อกและแผนจัดหา"],
["safety","Safety Stock & จุดสั่งซื้อ","คำนวณจุดสั่งซื้อจากอัตราใช้","วิเคราะห์สต๊อกและแผนจัดหา"],
["fiscal","สรุปปีงบประมาณ","ยกมา-รับ-จ่าย-คงเหลือ รายไตรมาส","สรุปและเปรียบเทียบปีงบประมาณ"],
["fycmp","เทียบปีงบประมาณ","เปรียบเทียบการรับ-จ่ายสองปี","สรุปและเปรียบเทียบปีงบประมาณ"]
];
const isAdmin=()=>state.membership?.role==="UNIT_ADMIN";
const esc=v=>String(v??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const num=v=>Number(v||0).toLocaleString("th-TH",{maximumFractionDigits:3});
const baht=v=>"฿"+Number(v||0).toLocaleString("th-TH",{minimumFractionDigits:2,maximumFractionDigits:2});
const today=()=>new Date().toISOString().slice(0,10);
const thaiDate=v=>v?new Intl.DateTimeFormat("th-TH",{dateStyle:"medium"}).format(new Date(v+"T00:00:00")):"-";
const reqId=()=>crypto.randomUUID();
const notify=(msg,ok=false)=>{let el=$("toast");if(!el){el=document.createElement("div");el.id="toast";document.body.appendChild(el)}el.textContent=msg;el.className="toast "+(ok?"ok":"");el.classList.add("show");setTimeout(()=>el.classList.remove("show"),3200)};
const setBusy=(btn,busy,label)=>{if(!btn)return;btn.disabled=busy;if(busy){btn.dataset.old=btn.textContent;btn.textContent=label||"กำลังบันทึก..."}else btn.textContent=btn.dataset.old||btn.textContent};
const api=async(path,body)=>{const {data:{session}}=await supabase.auth.getSession();const r=await fetch(SUPABASE_URL+"/functions/v1/"+path,{method:"POST",headers:{"Content-Type":"application/json","apikey":SUPABASE_PUBLISHABLE_KEY,"Authorization":session?"Bearer "+session.access_token:""},body:JSON.stringify(body)});const j=await r.json();if(!r.ok)throw new Error(j.error||"ดำเนินการไม่สำเร็จ");return j};
const tenantQuery=(table,select="*")=>supabase.from(table).select(select).eq("tenant_id",state.tenant.id);
function pageShell(title,sub,body){$("pageTitle").textContent=title;$("content").innerHTML='<div class="page-intro"><div><h2>'+esc(title)+'</h2><p>'+esc(sub||"")+'</p></div></div>'+body}
function button(label,act,cls="primary-button"){return '<button type="button" class="'+cls+'" data-action="'+act+'">'+label+'</button>'}
function field(label,name,type="text",value="",required=false,extra=""){return '<label class="field">'+label+'<input name="'+name+'" type="'+type+'" value="'+esc(value)+'" '+(required?"required":"")+' '+extra+'></label>'}
function selectField(label,name,options,required=true){return '<label class="field">'+label+'<select name="'+name+'" '+(required?"required":"")+'>'+options.map(o=>'<option value="'+esc(o.value)+'">'+esc(o.label)+'</option>').join("")+'</select></label>'}
function table(headers,rows,empty="ยังไม่มีข้อมูล"){return '<div class="table-wrap"><table class="data-table"><thead><tr>'+headers.map(h=>'<th>'+h+'</th>').join("")+'</tr></thead><tbody>'+(rows.length?rows.join(""):'<tr><td colspan="'+headers.length+'" class="empty-state">'+empty+'</td></tr>')+'</tbody></table></div>'}
function metric(label,value,detail){return '<article class="metric-card"><span>'+label+'</span><strong>'+value+'</strong><small>'+detail+'</small></article>'}
function navTo(page){state.page=page;document.querySelectorAll(".nav-item").forEach(b=>b.classList.toggle("active",b.dataset.page===page));renderPage(page)}
async function loadWorkspace(){
 const {data:{session}}=await supabase.auth.getSession();if(!session){showAuth();return}
 const {data:membership,error}=await supabase.from("tenant_memberships").select("tenant_id,username,role,status").eq("user_id",session.user.id).eq("status","ACTIVE").limit(1).maybeSingle();
 if(error||!membership){await supabase.auth.signOut({scope:"local"});showAuth();return}
 const [{data:tenant},{data:profile},{data:platformGrant}]=await Promise.all([
  supabase.from("tenants").select("id,name,unit_code,address").eq("id",membership.tenant_id).single(),
  supabase.from("user_profiles").select("full_name,position,must_change_password").eq("id",session.user.id).single(),
  supabase.from("platform_grants").select("grant_code").eq("user_id",session.user.id).eq("grant_code","PLATFORM_ADMIN").maybeSingle()
 ]);
 if(!tenant){showAuth();return}state.tenant=tenant;state.membership=membership;state.profile=profile;state.platformAdmin=!!platformGrant;
 $("tenantName").textContent=tenant.name;$("tenantCode").textContent=tenant.unit_code;$("userFullName").textContent=profile?.full_name||membership.username;$("userInitial").textContent=(profile?.full_name||membership.username).slice(0,1).toUpperCase();$("userRole").textContent=isAdmin()?"ผู้ดูแลหน่วยบริการ":"เจ้าหน้าที่";$("todayLabel").textContent=new Intl.DateTimeFormat("th-TH",{dateStyle:"long"}).format(new Date());
 document.querySelectorAll(".admin-only").forEach(el=>el.classList.toggle("hidden",!isAdmin()));
 showApp();await loadMedicines();await renderPage(state.page);
}
async function loadMedicines(){
 const {data,error}=await tenantQuery("tenant_medicines","id,tenant_id,medicine_reference_id,local_code,local_name,enabled,min_stock,max_stock,reorder_level,allow_fractional,current_average_cost,valuation_quantity,medicine_references(display_name,generic_name,base_unit_code,dosage_form,strength),medicine_barcodes(barcode,is_primary,is_active)");
 if(error)throw error;state.medicines=data||[];
}
async function renderPage(page){
 try{
  if(page==="dashboard")return await renderDashboard();
  if(page==="medicines")return await renderMedicines();
  if(page==="receive")return renderReceive();
  if(page==="issue")return renderIssue();
  if(page==="stock")return renderStock();
  if(page==="expiry")return renderExpiry();
  if(page==="count")return renderCount();
  if(page==="reports")return renderReports();
  if(page==="users")return renderUsers();
  if(page==="settings")return renderSettings();
  if(page==="auditlog")return renderAudit();
  if(page==="guide")return renderGuide();
 }catch(e){pageShell("เกิดข้อผิดพลาด","ระบบไม่สามารถโหลดข้อมูลได้",'<div class="panel-card error-text">'+esc(e.message||e)+'</div>')}
}
async function renderDashboard(){
 const [{data:stock},{data:lots},{data:pending},{data:recent}]=await Promise.all([
  supabase.from("v_stock_on_hand").select("*").eq("tenant_id",state.tenant.id),
  tenantQuery("stock_lots","id,on_hand_quantity,expiry_date").gt("on_hand_quantity",0),
  tenantQuery("stock_approval_requests","id,status,request_no,request_type,created_at").eq("status","PENDING"),
  tenantQuery("stock_documents","id,document_no,document_type,document_date,created_at").order("created_at",{ascending:false}).limit(8)
 ]);
 const rows=stock||[],totalValue=rows.reduce((a,r)=>a+Number(r.stock_value||0),0),low=rows.filter(r=>Number(r.min_stock)>0&&Number(r.on_hand_quantity)<=Number(r.min_stock)).length;
 const near=(lots||[]).filter(l=>l.expiry_date&&l.expiry_date>=today()&&l.expiry_date<=new Date(Date.now()+90*86400000).toISOString().slice(0,10)).length;
 const expired=(lots||[]).filter(l=>l.expiry_date&&l.expiry_date<today()).length;
 pageShell("ภาพรวม","สถานะคลังเวชภัณฑ์ ณ ปัจจุบัน",'<div class="metric-grid">'+metric("รายการยาในทะเบียน",num(rows.length),"รายการที่ผูกกับหน่วยบริการ")+metric("รายการต่ำกว่าขั้นต่ำ",num(low),"ต้องพิจารณาเบิกเติม")+metric("Lot ใกล้หมดอายุ",num(near),"ภายใน 90 วัน")+metric("Lot หมดอายุ",num(expired),"ต้องตรวจสอบและดำเนินการ")+metric("มูลค่าคงคลัง",baht(totalValue),"Moving Weighted Average")+metric("รออนุมัติ",num((pending||[]).length),"รายการปรับยอด")+'</div><div class="two-col"><section class="panel-card"><div class="panel-heading"><h3>ทำรายการด่วน</h3><p>เลือกงานที่ต้องการทำ</p></div><div class="quick-grid">'+button("＋ รับเข้าคลัง","go-receive")+button("− เบิกจ่าย","go-issue","secondary-button")+button("▣ ดูคงคลัง","go-stock","secondary-button")+button("รายงานทั้งหมด","go-reports","secondary-button")+'</div></section><section class="panel-card"><div class="panel-heading"><h3>เอกสารล่าสุด</h3><p>รายการที่บันทึกในหน่วยบริการ</p></div>'+table(["เลขที่เอกสาร","ประเภท","วันที่"],(recent||[]).map(r=>'<tr><td>'+esc(r.document_no)+'</td><td>'+docType(r.document_type)+'</td><td>'+thaiDate(r.document_date)+'</td></tr>'),"ยังไม่มีเอกสาร")+'</section></div>');
}
function docType(t){return ({RECEIVE:"รับเข้า",ISSUE:"เบิกจ่าย",OPENING:"ยอดยกมา",ADJUSTMENT:"ปรับยอด",EXPIRE:"ตัดหมดอายุ",HOSPITAL_REQUEST:"ใบเบิกโรงพยาบาล"})[t]||t}
async function renderMedicines(){
 await loadMedicines();
 const rows=state.medicines.map(m=>'<tr><td>'+esc(m.local_code||"-")+'</td><td><strong>'+esc(m.local_name||m.medicine_references?.display_name||m.medicine_references?.generic_name)+'</strong><div class="subtext">'+esc(m.medicine_references?.strength||"")+' '+esc(m.medicine_references?.dosage_form||"")+'</div></td><td>'+esc(m.medicine_references?.base_unit_code||"-")+'</td><td>'+num(m.min_stock)+'</td><td>'+num(m.valuation_quantity)+'</td><td>'+ (m.enabled?'<span class="state-good">ใช้งาน</span>':'ปิดใช้งาน')+'</td></tr>');
 let add="";
 if(isAdmin()){
  const {data:refs}=await supabase.from("medicine_references").select("id,reference_code,display_name,generic_name,base_unit_code").eq("is_active",true).order("display_name").limit(1000);
  add='<form id="addMedicineForm" class="inline-form"><h3>เพิ่มรายการจากทะเบียนยากลาง</h3><div class="form-grid"><label class="field">เลือกรายการยา<select name="referenceId" required><option value="">เลือกรายการ</option>'+(refs||[]).map(r=>'<option value="'+r.id+'">'+esc(r.display_name)+' ('+esc(r.reference_code)+')</option>').join("")+'</select></label>'+field("รหัสท้องถิ่น","localCode")+field("ชื่อเรียกในหน่วยบริการ","localName")+field("สต๊อกขั้นต่ำ","minStock","number","0",false,'min="0" step="0.001"')+field("สต๊อกสูงสุด","maxStock","number","",false,'min="0" step="0.001"')+'</div><button class="primary-button" type="submit">เพิ่มเข้าทะเบียนของหน่วยบริการ</button><p class="subtext">รายการยาต้องมีอยู่ในทะเบียนยากลางก่อน หากไม่พบรายการจะเพิ่มได้เมื่อผู้ดูแลระบบกลางอนุมัติ</p></form>';
 }
 if(state.platformAdmin){
  add+='<form id="newReferenceForm" class="inline-form"><h3>เพิ่มรายการใหม่ในทะเบียนยากลาง</h3><div class="form-grid">'+field("รหัสทะเบียนกลาง","referenceCode","text","",true)+field("ชื่อสามัญ","genericName","text","",true)+field("ชื่อแสดงผล","displayName","text","",true)+field("รูปแบบยา","dosageForm")+field("ความแรง","strength")+field("หน่วยนับหลัก","baseUnit","text","หน่วย",true)+field("หมวดหมู่","categoryCode")+field("รหัสท้องถิ่น","localCode")+field("ชื่อเรียกของหน่วยบริการ","localName")+field("สต๊อกขั้นต่ำ","minStock","number","0",false,'min="0" step="0.001"')+'</div><button class="secondary-button" type="submit">เพิ่มทะเบียนกลางและผูกกับหน่วยบริการ</button></form>';
 }
 pageShell("ทะเบียนเวชภัณฑ์","ค้นหาและจัดการรายการยาที่หน่วยบริการใช้งาน",'<div class="panel-card"><div class="toolbar"><input id="medicineSearch" placeholder="ค้นหาชื่อยา รหัส หรือบาร์โค้ด"><span class="subtext">'+state.medicines.length+' รายการ</span></div><div id="medicineTable">'+table(["รหัส","รายการเวชภัณฑ์","หน่วย","ขั้นต่ำ","คงเหลือ","สถานะ"],rows)+'</div></div>'+add);
}
function stockLineRow(type){
 const meds=state.medicines.filter(m=>m.enabled);
 return '<div class="stock-line"><label class="field">รายการยา<select name="medicineId" required><option value="">เลือกรายการยา</option>'+meds.map(m=>'<option value="'+m.id+'">'+esc(m.local_name||m.medicine_references?.display_name||m.medicine_references?.generic_name)+(type==="issue"?" · คงเหลือ "+num(m.valuation_quantity):"")+'</option>').join("")+'</select></label>'+(type==="receive"?field("Lot / Batch","lotNumber")+field("วันหมดอายุ","expiryDate","date"):"") +field("จำนวน","quantity","number","1",true,'min="0.001" step="0.001"')+(type==="receive"?field("ราคาต่อหน่วย","unitCost","number","0",true,'min="0" step="0.0001"'):"")+'<button type="button" class="small-button danger remove-line" data-action="remove-stock-line">ลบรายการ</button></div>';
}
function lineForm(type){
 return '<form id="'+type+'Form" class="panel-card"><div class="form-grid">'+field(type==="receive"?"วันที่รับ":"วันที่เบิก","documentDate","date",today(),true)+(type==="receive"?field("รับจาก / แหล่งที่มา","sourceName"):field("ผู้รับ / หน่วยงาน","destinationName"))+(type==="receive"?field("ผู้รับเข้า","receiverName"):field("ผู้เบิก","requesterName"))+(type==="issue"?field("แผนก / หน่วยงาน","department"):"")+(type==="issue"?field("วัตถุประสงค์","purpose"):"")+'</div><div class="section-row"><h3>รายการเวชภัณฑ์</h3><button type="button" class="secondary-button" data-action="add-stock-line">＋ เพิ่มรายการ</button></div><div id="stockLines">'+stockLineRow(type)+'</div><div class="form-grid">'+field("หมายเหตุ","notes")+'</div><div class="action-row"><button class="primary-button" type="submit">'+(type==="receive"?"บันทึกรับเข้าคลัง":"บันทึกเบิกจ่าย")+'</button>'+(type==="receive"&&isAdmin()?'<button type="button" class="secondary-button" data-action="opening-stock">บันทึกยอดยกมา</button>':"")+'<span class="subtext">ระบบตรวจสอบยอดและออกเลขที่เอกสารอัตโนมัติ</span></div></form>';
}
function renderReceive(){pageShell("รับเข้าคลัง","บันทึกรับยาและเวชภัณฑ์ พร้อม Lot วันหมดอายุ และต้นทุนจริง",state.medicines.length?lineForm("receive"):'<div class="panel-card empty-state">ยังไม่มีทะเบียนยา กรุณาเพิ่มรายการยาก่อนเริ่มรับเข้า</div>')}
function renderIssue(){pageShell("เบิกจ่าย","ระบบจัดสรร Lot ตาม FEFO (หมดอายุก่อน จ่ายก่อน)",state.medicines.length?lineForm("issue"):'<div class="panel-card empty-state">ยังไม่มีทะเบียนยา กรุณาเพิ่มรายการยาก่อนเริ่มเบิกจ่าย</div>')}
async function submitStock(type,form){
 const data=Object.fromEntries(new FormData(form));const lineEls=[...form.querySelectorAll(".stock-line")];
 if(!lineEls.length)throw new Error("กรุณาเพิ่มรายการเวชภัณฑ์");
 const lines=lineEls.map(el=>{
  const d=Object.fromEntries(new FormDataLine(el));const med=state.medicines.find(m=>m.id===d.medicineId);
  if(!med)throw new Error("กรุณาเลือกรายการยาให้ครบทุกแถว");
  const line={medicine_id:med.id,lot_number:d.lotNumber||"NO-LOT",expiry_date:d.expiryDate||null,quantity:Number(d.quantity),unit_code:med.medicine_references?.base_unit_code||"UNIT"};
  if(type==="receive")line.unit_cost=Number(d.unitCost||0);
  if(!Number.isFinite(line.quantity)||line.quantity<=0)throw new Error("จำนวนต้องมากกว่า 0");
  return line;
 });
 const requestId=form.dataset.requestId||(form.dataset.requestId=reqId());
 const payload={tenant_id:state.tenant.id,document_date:data.documentDate,lines,notes:data.notes||""};
 if(type==="receive"){payload.source_name=data.sourceName||"";payload.receiver_name=data.receiverName||""}
 else{payload.destination_name=data.destinationName||"";payload.requester_name=data.requesterName||"";payload.department=data.department||"";payload.purpose=data.purpose||""}
 const {data:result,error}=await supabase.rpc(type==="receive"?"post_stock_receipt":"post_stock_issue",type==="receive"?{p_payload:payload,p_request_id:requestId,p_opening:form.dataset.opening==="true"}:{p_payload:payload,p_request_id:requestId});
 if(error)throw error;notify((form.dataset.opening==="true"?"บันทึกยอดยกมาแล้ว ":"บันทึกสำเร็จ เลขที่เอกสาร ")+result.document_no,true);await loadMedicines();await renderPage(type==="receive"?"receive":"issue");
}
function FormDataLine(el){return [...el.querySelectorAll("input,select")].reduce((o,x)=>(o[x.name]=x.value,o),{})}
async function renderStock(){
 const {data,error}=await supabase.from("v_stock_on_hand").select("*").eq("tenant_id",state.tenant.id).order("medicine_name");if(error)throw error;
 const rows=(data||[]).map(r=>'<tr><td>'+esc(r.local_code||"-")+'</td><td><strong>'+esc(r.medicine_name)+'</strong></td><td>'+esc(r.base_unit_code)+'</td><td>'+num(r.on_hand_quantity)+'</td><td>'+baht(r.current_average_cost)+'</td><td>'+baht(r.stock_value)+'</td><td>'+num(r.active_lots)+'</td><td>'+thaiDate(r.nearest_expiry)+'</td></tr>');
 pageShell("คงคลัง","ยอดคงเหลือและมูลค่าตามวิธี Moving Weighted Average",'<div class="panel-card"><div class="toolbar"><input id="stockSearch" placeholder="ค้นหาชื่อยา"><button class="secondary-button" data-action="export-table">ส่งออก Excel / CSV</button></div><div id="stockTable">'+table(["รหัส","รายการ","หน่วย","คงเหลือ","ต้นทุนเฉลี่ย","มูลค่า","Lot","หมดอายุใกล้สุด"],rows)+'</div></div>');
}
async function renderExpiry(){
 const {data,error}=await tenantQuery("stock_lots","id,tenant_medicine_id,lot_number,expiry_date,on_hand_quantity,actual_unit_cost,status,stock_locations(name)").gt("on_hand_quantity",0).order("expiry_date",{ascending:true,nullsFirst:false});if(error)throw error;
 const rows=(data||[]).map(l=>{const m=state.medicines.find(x=>x.id===l.tenant_medicine_id);const d=l.expiry_date?Math.ceil((new Date(l.expiry_date+"T00:00:00")-new Date(today()+"T00:00:00"))/86400000):null;return '<tr><td>'+esc(m?.local_name||m?.medicine_references?.display_name||"-")+'</td><td>'+esc(l.lot_number)+'</td><td>'+thaiDate(l.expiry_date)+'</td><td>'+num(l.on_hand_quantity)+'</td><td>'+esc(l.stock_locations?.name||"คลังหลัก")+'</td><td>'+(d===null?"ไม่ระบุ":d<0?'<span class="state-danger">หมดอายุ '+Math.abs(d)+' วัน</span>':d<=90?'<span class="state-warn">อีก '+d+' วัน</span>':'ปกติ')+'</td><td>'+(d!==null&&d<0?'<button class="small-button danger" data-action="request-expiry-writeoff" data-id="'+l.id+'">ขอตัดหมดอายุ</button>':'-')+'</td></tr>'});
 pageShell("Lot และวันหมดอายุ","ตรวจสอบล็อตสินค้าและจัดการความเสี่ยงก่อนหมดอายุ",'<div class="panel-card"><div class="toolbar"><input id="expirySearch" placeholder="ค้นหายา / Lot"><span class="subtext">'+(data||[]).length+' Lot</span></div><div id="expiryTable">'+table(["รายการ","Lot","วันหมดอายุ","คงเหลือ","คลัง","สถานะ","ดำเนินการ"],rows)+'</div></div>');
}
async function renderCount(){
 const [{data:pending},{data:lots}]=await Promise.all([tenantQuery("stock_approval_requests","id,request_no,reason,status,requested_by,created_at").eq("status","PENDING").order("created_at",{ascending:false}),tenantQuery("stock_lots","id,tenant_medicine_id,lot_number,on_hand_quantity,expiry_date").gt("on_hand_quantity",0)]);
 const options=(lots||[]).map(l=>{const m=state.medicines.find(x=>x.id===l.tenant_medicine_id);return {value:l.id,label:(m?.local_name||m?.medicine_references?.display_name||"ยา")+" · "+l.lot_number+" · คงเหลือ "+num(l.on_hand_quantity)}})
 let body='<div class="panel-card"><h3>ส่งคำขอปรับยอด / ผลตรวจนับ</h3><p class="subtext">เจ้าหน้าที่ส่งคำขอได้ ผู้ดูแลหน่วยบริการเป็นผู้อนุมัติ และผู้ส่งคำขออนุมัติเองไม่ได้</p><form id="adjustForm" class="form-grid">'+selectField("เลือก Lot","lotId",options)+field("จำนวนที่ตรวจนับได้","countedQuantity","number","0",true,'min="0" step="0.001"')+field("เหตุผล","reason","text","",true)+'</form><button class="primary-button" data-action="submit-adjustment">ส่งคำขออนุมัติ</button></div>';
 body+='<div class="panel-card"><h3>คำขอรออนุมัติ</h3>'+table(["เลขที่","เหตุผล","สถานะ","วันที่","ดำเนินการ"],(pending||[]).map(r=>'<tr><td>'+esc(r.request_no)+'</td><td>'+esc(r.reason)+'</td><td>รออนุมัติ</td><td>'+thaiDate(r.created_at.slice(0,10))+'</td><td>'+(isAdmin()?'<button class="small-button" data-action="approve-adjustment" data-id="'+r.id+'">ตรวจและอนุมัติ</button>':'-')+'</td></tr>'))+'</div>';
 pageShell("ตรวจนับ / ปรับยอด","ตรวจนับสต๊อกและควบคุมการอนุมัติ",body);
}
async function submitAdjustment(){
 const f=$("adjustForm"),d=Object.fromEntries(new FormData(f)),lot=await supabase.from("stock_lots").select("tenant_medicine_id,on_hand_quantity").eq("id",d.lotId).single();
 if(lot.error)throw lot.error;const med=state.medicines.find(m=>m.id===lot.data.tenant_medicine_id);
 const payload={tenant_id:state.tenant.id,reason:d.reason,lines:[{medicine_id:lot.data.tenant_medicine_id,lot_id:d.lotId,counted_quantity:Number(d.countedQuantity),unit_code:med?.medicine_references?.base_unit_code||"UNIT"}]};
 const {data,error}=await supabase.rpc("submit_stock_adjustment",{p_payload:payload,p_request_id:reqId()});if(error)throw error;notify("ส่งคำขอแล้ว "+data.request_no,true);await renderCount();
}
async function submitExpiryWriteoff(lotId){
 const {data:lot,error}=await supabase.from("stock_lots").select("id,tenant_medicine_id,lot_number,expiry_date,on_hand_quantity").eq("id",lotId).single();
 if(error)throw error;if(!lot.expiry_date||lot.expiry_date>=today())throw new Error("Lot นี้ยังไม่หมดอายุ");
 if(!confirm("ยืนยันส่งคำขอตัดจำหน่าย Lot "+lot.lot_number+" จำนวน "+num(lot.on_hand_quantity)+" หน่วย เพื่อรอผู้ดูแลอนุมัติ?"))return;
 const med=state.medicines.find(m=>m.id===lot.tenant_medicine_id);
 const payload={tenant_id:state.tenant.id,reason:"ตัดจำหน่ายเวชภัณฑ์หมดอายุ Lot "+lot.lot_number,lines:[{lot_id:lot.id,quantity:Number(lot.on_hand_quantity),unit_code:med?.medicine_references?.base_unit_code||"UNIT"}]};
 const {data,error:rpcError}=await supabase.rpc("submit_stock_expiry",{p_payload:payload,p_request_id:reqId()});if(rpcError)throw rpcError;
 notify("ส่งคำขอตัดหมดอายุแล้ว "+data.request_no,true);await renderExpiry();
}
async function approveAdjustment(id){
 const {data,error}=await supabase.rpc("approve_stock_adjustment",{p_request_id:id,p_approve:true,p_note:"ตรวจสอบยอดแล้ว"});if(error)throw error;notify("อนุมัติและปรับยอดแล้ว "+data.document_no,true);await renderCount();
}
function renderReports(){
 const cards=reports.map(r=>'<button class="report-card" data-action="open-report" data-id="'+r[0]+'"><span class="report-icon">'+reportIcon(r[0])+'</span><strong>'+r[1]+'</strong><small>'+r[2]+'</small><em>'+r[3]+'</em></button>');
 pageShell("รายงานทั้งหมด","รายงานคลังยาและเวชภัณฑ์ พร้อมพิมพ์และส่งออก",'<div class="report-grid">'+cards.join("")+'</div>');
}
function reportIcon(k){return ({register:"▤",issueslip:"↗",recvslip:"↙",hospitalreq:"⌂",stockcard:"▣",expiry:"⌛",plan:"▦",ratio:"◔",consume:"▥",safety:"◇",fiscal:"▧",fycmp:"⇄"})[k]||"▤"}
async function openReport(key){
 state.report=key;const r=reports.find(x=>x[0]===key);state.reportTitle=r?.[1]||"รายงาน";
 const from=state.dateFrom||new Date(Date.now()-180*86400000).toISOString().slice(0,10),to=state.dateTo||today();
 pageShell(state.reportTitle,"เลือกช่วงวันที่หรือเงื่อนไข แล้วพิมพ์หรือส่งออก",'<div class="panel-card"><div class="toolbar"><label class="field">ตั้งแต่<input type="date" id="reportFrom" value="'+from+'"></label><label class="field">ถึง<input type="date" id="reportTo" value="'+to+'"></label><button class="primary-button" data-action="run-report">แสดงรายงาน</button><button class="secondary-button" data-action="print-report">พิมพ์ / PDF</button><button class="secondary-button" data-action="export-report">Excel / CSV</button></div><div id="reportResult" class="report-result">กำลังโหลดรายงาน…</div></div><button class="text-button" data-action="back-reports">← กลับรายงานทั้งหมด</button>');
 await runReport();
}
async function runReport(){
 const from=$("reportFrom")?.value||"",to=$("reportTo")?.value||"",key=state.report;let rows=[];
 if(["register","issueslip","recvslip","stockcard","fiscal","fycmp","consume","ratio","safety"].includes(key)){
  let q=tenantQuery("stock_movements","id,tenant_medicine_id,lot_id,document_id,movement_type,quantity_in,quantity_out,unit_cost,movement_value,balance_after,created_at,stock_documents!inner(document_no,document_type,document_date,source_name,destination_name,requester_name,receiver_name,department,purpose),stock_lots(lot_number,expiry_date)");
  if(!["stockcard","fiscal","fycmp"].includes(key)){if(from)q=q.gte("stock_documents.document_date",from);if(to)q=q.lte("stock_documents.document_date",to);}
  const {data,error}=await q.order("created_at");if(error)throw error;rows=data||[];
 }
 if(key==="expiry")return await renderExpiryReport();
 if(key==="hospitalreq")return await renderHospitalReqReport();
 if(key==="plan")return await renderPlanReport();
 if(key==="stockcard")return renderStockCardReport(rows);
 if(key==="issueslip"||key==="recvslip")rows=rows.filter(x=>x.stock_documents?.document_type===(key==="issueslip"?"ISSUE":"RECEIVE"));
 if(key==="register")return renderMovementReport(rows);
 if(key==="issueslip"||key==="recvslip")return renderSlipReport(rows);
 if(key==="consume"||key==="ratio"||key==="safety")return renderConsumptionReport(rows,key);
 if(key==="fiscal"||key==="fycmp")return renderFiscalReport(rows,key);
}
function medName(id){const m=state.medicines.find(x=>x.id===id);return m?.local_name||m?.medicine_references?.display_name||m?.medicine_references?.generic_name||"-"}
function renderMovementReport(rows){
 const data=rows.map(r=>'<tr><td>'+thaiDate(r.stock_documents?.document_date||r.created_at.slice(0,10))+'</td><td>'+esc(r.stock_documents?.document_no||"-")+'</td><td>'+docType(r.stock_documents?.document_type||r.movement_type)+'</td><td>'+esc(medName(r.tenant_medicine_id))+'</td><td>'+esc(r.stock_lots?.lot_number||"-")+'</td><td class="num">'+num(r.quantity_in)+'</td><td class="num">'+num(r.quantity_out)+'</td><td class="num">'+baht(r.movement_value)+'</td><td>'+esc(r.stock_documents?.requester_name||r.stock_documents?.receiver_name||"-")+'</td></tr>');
 $("reportResult").innerHTML='<div class="report-meta">จำนวน '+rows.length+' รายการ</div>'+table(["วันที่","เลขที่เอกสาร","ประเภท","เวชภัณฑ์","Lot","รับ","จ่าย","มูลค่า","ผู้ทำรายการ"],data);
 state.reportRows=rows;
}
function renderStockCardReport(rows){
 const opts=state.medicines.map(m=>'<option value="'+m.id+'">'+esc(m.local_name||m.medicine_references?.display_name)+'</option>').join("");
 $("reportResult").innerHTML='<label class="field">เลือกเวชภัณฑ์<select id="cardMedicine">'+opts+'</select></label><div id="cardRows"></div>';
 drawStockCard(rows);
 $("cardMedicine").addEventListener("change",()=>drawStockCard(rows));
}
function drawStockCard(rows){
 const id=$("cardMedicine")?.value,from=$("reportFrom")?.value||"",to=$("reportTo")?.value||"";
 let bal=0;const selected=rows.filter(r=>r.tenant_medicine_id===id).sort((a,b)=>String(a.stock_documents?.document_date||a.created_at).localeCompare(String(b.stock_documents?.document_date||b.created_at)));
 const visible=selected.filter(r=>{const d=r.stock_documents?.document_date||r.created_at.slice(0,10);if(from&&d<from)return (bal+=Number(r.quantity_in)-Number(r.quantity_out)),false;return !to||d<=to});
 const opening=bal;
 const out=visible.map(r=>{bal+=Number(r.quantity_in)-Number(r.quantity_out);return '<tr><td>'+thaiDate(r.stock_documents?.document_date||r.created_at.slice(0,10))+'</td><td>'+esc(r.stock_documents?.document_no||"-")+'</td><td>'+esc(r.stock_lots?.lot_number||"-")+'</td><td>'+num(r.quantity_in)+'</td><td>'+num(r.quantity_out)+'</td><td><b>'+num(bal)+'</b></td></tr>'});
 if(from)out.unshift('<tr><td colspan="5" class="num"><b>ยอดยกมา ณ ก่อนวันที่ '+thaiDate(from)+'</b></td><td><b>'+num(opening)+'</b></td></tr>');
 $("cardRows").innerHTML=table(["วันที่","เลขที่เอกสาร","Lot","รับ","จ่าย","คงเหลือ"],out);
}
function renderSlipReport(rows){
 const docs={};rows.forEach(r=>{const d=r.stock_documents||{};if(!docs[d.document_no])docs[d.document_no]={doc:d,lines:[]};docs[d.document_no].lines.push(r)});
 const data=Object.values(docs).map(x=>'<tr><td>'+esc(x.doc.document_no)+'</td><td>'+thaiDate(x.doc.document_date)+'</td><td>'+esc(x.doc.requester_name||x.doc.receiver_name||"-")+'</td><td>'+x.lines.length+' รายการ</td><td><button class="small-button" data-action="print-doc" data-doc="'+esc(x.doc.document_no)+'">พิมพ์</button></td></tr>');
 $("reportResult").innerHTML=table(["เลขที่เอกสาร","วันที่","ผู้ทำรายการ","จำนวนรายการ","เอกสาร"],data);state.reportRows=rows;
}
async function renderExpiryReport(){
 const {data,error}=await tenantQuery("stock_lots","id,tenant_medicine_id,lot_number,expiry_date,on_hand_quantity,actual_unit_cost").gt("on_hand_quantity",0).order("expiry_date",{ascending:true,nullsFirst:false});if(error)throw error;
 const rows=(data||[]).map(l=>'<tr><td>'+esc(medName(l.tenant_medicine_id))+'</td><td>'+esc(l.lot_number)+'</td><td>'+thaiDate(l.expiry_date)+'</td><td>'+num(l.on_hand_quantity)+'</td><td>'+ (l.expiry_date&&l.expiry_date<today()?"หมดอายุ":l.expiry_date&&l.expiry_date<=new Date(Date.now()+90*86400000).toISOString().slice(0,10)?"ใกล้หมดอายุ":"ปกติ")+'</td></tr>');
 $("reportResult").innerHTML=table(["เวชภัณฑ์","Lot","วันหมดอายุ","คงเหลือ","สถานะ"],rows);state.reportRows=data||[];
}
async function renderHospitalReqReport(){
 const {data,error}=await tenantQuery("hospital_requisitions","id,request_no,request_date,source_name,status,hospital_requisition_lines(requested_quantity,approved_quantity,received_quantity,tenant_medicine_id)").order("request_date",{ascending:false});if(error)throw error;
 const rows=(data||[]).map(r=>'<tr><td>'+esc(r.request_no)+'</td><td>'+thaiDate(r.request_date)+'</td><td>'+esc(r.source_name)+'</td><td>'+num((r.hospital_requisition_lines||[]).length)+'</td><td>'+esc(r.status)+'</td></tr>');
 const meds=state.medicines.filter(m=>m.enabled);
 const form='<form id="hospitalReqForm" class="inline-form"><h3>สร้างใบเบิกจากโรงพยาบาล / คลังแม่ข่าย</h3><div class="form-grid">'+field("วันที่ขอเบิก","requestDate","date",today(),true)+field("โรงพยาบาล / แหล่งจ่าย","sourceName","text","",true)+field("ผู้ขอเบิก","requesterName")+field("ผู้อนุมัติ","approverName")+field("ประเภท / หมวด","category")+field("หมายเหตุ","notes")+'</div><div class="section-row"><h3>รายการที่ต้องการเบิก</h3><button type="button" class="secondary-button" data-action="add-requisition-line">＋ เพิ่มรายการ</button></div><div id="requisitionLines">'+requisitionLineRow(meds)+'</div><button class="primary-button" type="submit">ส่งใบเบิก</button></form>';
 $("reportResult").innerHTML=form+'<div class="panel-card">'+table(["เลขที่คำขอ","วันที่","แหล่งจ่าย","จำนวนรายการ","สถานะ"],rows)+'</div>';state.reportRows=data||[];
}
function requisitionLineRow(meds){
 return '<div class="stock-line requisition-line"><label class="field">เวชภัณฑ์<select name="medicineId" required><option value="">เลือกรายการ</option>'+meds.map(m=>'<option value="'+m.id+'">'+esc(m.local_name||m.medicine_references?.display_name||m.medicine_references?.generic_name)+'</option>').join("")+'</select></label>'+field("จำนวนที่ขอ","requestedQuantity","number","1",true,'min="0.001" step="0.001"')+field("ราคากลาง/หน่วย","catalogUnitCost","number","0",false,'min="0" step="0.0001"')+field("ราคา รพ./หน่วย","hospitalUnitCost","number","0",false,'min="0" step="0.0001"')+'<button type="button" class="small-button danger" data-action="remove-requisition-line">ลบ</button></div>';
}
async function renderPlanReport(){
 const fy=new Date().getMonth()>=9?new Date().getFullYear()+544:new Date().getFullYear()+543;
 const {data,error}=await tenantQuery("procurement_plans","id,fiscal_year,tenant_medicine_id,average_monthly_consumption,current_stock,safety_stock,suggested_quantity,planned_quantity,unit_cost,status").eq("fiscal_year",fy);if(error)throw error;
 const rows=(data||[]).map(r=>'<tr><td>'+esc(medName(r.tenant_medicine_id))+'</td><td>'+num(r.average_monthly_consumption)+'</td><td>'+num(r.current_stock)+'</td><td>'+num(r.suggested_quantity)+'</td><td>'+num(r.planned_quantity)+'</td><td>'+baht(r.planned_quantity*r.unit_cost)+'</td></tr>');
 const meds=state.medicines.filter(m=>m.enabled);
 const form=isAdmin()?'<form id="procurementPlanForm" class="inline-form"><h3>จัดทำ / ปรับแผนจัดหา ปีงบประมาณ '+fy+'</h3><div class="form-grid">'+selectField("เวชภัณฑ์","medicineId",meds.map(m=>({value:m.id,label:medName(m.id)})))+field("ใช้เฉลี่ยต่อเดือน","averageMonthly","number","0",true,'min="0" step="0.001"')+field("Safety Stock","safetyStock","number","0",true,'min="0" step="0.001"')+field("จำนวนที่แนะนำ","suggestedQuantity","number","0",true,'min="0" step="0.001"')+field("จำนวนตามแผน","plannedQuantity","number","0",true,'min="0" step="0.001"')+field("ต้นทุนต่อหน่วย","unitCost","number","0",true,'min="0" step="0.0001"')+'</div><button class="primary-button" type="submit">บันทึกแผนจัดหา</button></form>':"";
 $("reportResult").innerHTML='<div class="report-meta">ปีงบประมาณ '+fy+'</div>'+form+table(["เวชภัณฑ์","ใช้เฉลี่ย/เดือน","คงเหลือ","แนะนำ","แผนจัดหา","มูลค่า"],rows);state.reportRows=data||[];
}
function monthlyUsage(rows){
 const map={};rows.filter(r=>r.movement_type==="ISSUE").forEach(r=>{const m=(r.stock_documents?.document_date||r.created_at.slice(0,10)).slice(0,7);const k=r.tenant_medicine_id+"|"+m;map[k]=(map[k]||0)+Number(r.quantity_out)});
 return map;
}
function renderConsumptionReport(rows,key){
 const map=monthlyUsage(rows),months=Array.from(new Set(Object.keys(map).map(k=>k.split("|")[1]))).sort(),byMed={};
 Object.keys(map).forEach(k=>{const a=k.split("|");(byMed[a[0]]??={})[a[1]]=map[k]});
 if(key==="consume"){
  const head=["เวชภัณฑ์",...months,"รวม"];const trs=Object.keys(byMed).map(id=>{const vals=months.map(m=>byMed[id][m]||0),total=vals.reduce((a,b)=>a+b,0);return '<tr><td>'+esc(medName(id))+'</td>'+vals.map(v=>'<td>'+num(v||"-")+'</td>').join("")+'<td><b>'+num(total)+'</b></td></tr>'});
  $("reportResult").innerHTML=table(head,trs);state.reportRows=rows;return;
 }
 const {data:stock}=await supabase.from("v_stock_on_hand").select("medicine_id,on_hand_quantity").eq("tenant_id",state.tenant.id);
 const avgMonths=months.slice(-6),out=(stock||[]).map(s=>{const avg=avgMonths.length?avgMonths.reduce((a,m)=>a+(byMed[s.medicine_id]?.[m]||0),0)/avgMonths.length:0;const mos=avg?s.on_hand_quantity/avg:99;const safety=Math.ceil(avg*.5),rop=Math.ceil(avg+safety),need=Math.max(0,Math.ceil(avg*3+safety-s.on_hand_quantity));return {id:s.medicine_id,qty:s.on_hand_quantity,avg,mos,safety,rop,need}});
 const headers=key==="ratio"?["เวชภัณฑ์","คงเหลือ","ใช้เฉลี่ย/เดือน","เดือนคงคลัง","ผลประเมิน"]:["เวชภัณฑ์","คงเหลือ","ใช้เฉลี่ย/เดือน","Safety Stock","จุดสั่งซื้อ","ควรสั่งเพิ่ม"];
 const trs=out.map(r=>key==="ratio"?'<tr><td>'+esc(medName(r.id))+'</td><td>'+num(r.qty)+'</td><td>'+num(r.avg)+'</td><td>'+ (r.avg?num(r.mos):"∞")+'</td><td>'+(!r.avg?"ไม่มีประวัติ":r.mos<1?"ต่ำมาก":r.mos<2?"ต่ำ":r.mos<=4?"เหมาะสม":"สูงเกิน")+'</td></tr>':'<tr><td>'+esc(medName(r.id))+'</td><td>'+num(r.qty)+'</td><td>'+num(r.avg)+'</td><td>'+num(r.safety)+'</td><td>'+num(r.rop)+'</td><td>'+num(r.need)+'</td></tr>');
 $("reportResult").innerHTML=table(headers,trs);state.reportRows=out;
}
function fiscalYear(date){const d=new Date(date+"T00:00:00");return d.getMonth()>=9?d.getFullYear()+544:d.getFullYear()+543}
function renderFiscalReport(rows,key){
 const ordered=[...rows].sort((a,b)=>String(a.stock_documents?.document_date||a.created_at).localeCompare(String(b.stock_documents?.document_date||b.created_at)));
 const byYear={},running={};
 ordered.forEach(r=>{
  const d=r.stock_documents?.document_date||r.created_at.slice(0,10),fy=fiscalYear(d),id=r.tenant_medicine_id;
  const k=fy+"|"+id;let x=byYear[k];
  if(!x)x=byYear[k]={fy,id,opening:running[id]||0,receive:0,issue:0,adjust:0,q1:0,q2:0,q3:0,q4:0};
  const delta=Number(r.quantity_in)-Number(r.quantity_out);
  x.receive+=Number(r.quantity_in);x.issue+=Number(r.quantity_out);
  if(String(r.movement_type).startsWith("ADJUST")||r.movement_type==="EXPIRE")x.adjust+=delta;
  const month=Number(d.slice(5,7)),q=month>=10?1:month<=3?2:month<=6?3:4;
  x["q"+q]+=delta;running[id]=(running[id]||0)+delta;
 });
 const data=Object.values(byYear).sort((a,b)=>a.fy-b.fy||medName(a.id).localeCompare(medName(b.id),"th"));
 const years=Array.from(new Set(data.map(x=>x.fy))).sort((a,b)=>b-a);
 let display=data;if(key==="fycmp"&&years.length>=2)display=data.filter(x=>x.fy===years[0]||x.fy===years[1]);
 const trs=display.map(r=>'<tr><td>'+r.fy+'</td><td>'+esc(medName(r.id))+'</td><td>'+num(r.opening)+'</td><td>'+num(r.receive)+'</td><td>'+num(r.issue)+'</td><td>'+num(r.adjust)+'</td><td>'+num(r.q1)+'</td><td>'+num(r.q2)+'</td><td>'+num(r.q3)+'</td><td>'+num(r.q4)+'</td><td><b>'+num(r.opening+r.receive-r.issue+r.adjust)+'</b></td></tr>');
 $("reportResult").innerHTML='<div class="report-meta">ปีงบประมาณไทย 1 ต.ค. – 30 ก.ย. · ปีที่มีข้อมูล '+years.join(", ")+'</div>'+table(["ปีงบประมาณ","เวชภัณฑ์","ยกมา","รับ","จ่าย","ปรับ/ตัดหมดอายุ","Q1","Q2","Q3","Q4","คงเหลือ"],trs);state.reportRows=display;
}
async function renderUsers(){
 const {data,error}=await tenantQuery("tenant_memberships","id,user_id,username,role,status,created_at,user_profiles(full_name,position,last_login_at)").order("created_at");if(error)throw error;
 const rows=(data||[]).map(u=>'<tr><td><strong>'+esc(u.user_profiles?.full_name||u.username)+'</strong><div class="subtext">'+esc(u.username)+'</div></td><td>'+esc(u.user_profiles?.position||"-")+'</td><td>'+esc(u.role)+'</td><td>'+esc(u.status)+'</td><td>'+(u.status==="ACTIVE"?'<button class="small-button danger" data-action="deactivate-user" data-id="'+u.user_id+'">ปิดบัญชี</button>':'-')+'</td></tr>');
 pageShell("ผู้ใช้งาน","เพิ่มเจ้าหน้าที่ กำหนดสิทธิ์ และปิดบัญชีผู้ใช้",'<div class="panel-card"><form id="newUserForm" class="inline-form"><h3>เพิ่มผู้ใช้งาน</h3><div class="form-grid">'+field("Username","username","text","",true,'minlength="3"')+field("ชื่อ-นามสกุล","fullName","text","",true)+field("ตำแหน่ง","position")+field("รหัสผ่านเริ่มต้น (อย่างน้อย 12 ตัว)","password","password","",true,'minlength="12"')+selectField("สิทธิ์","role",[{value:"STAFF",label:"เจ้าหน้าที่"},{value:"UNIT_ADMIN",label:"ผู้ดูแลหน่วยบริการ"}])+'</div><button class="primary-button" type="submit">สร้างบัญชี</button></form></div><div class="panel-card">'+table(["ผู้ใช้งาน","ตำแหน่ง","สิทธิ์","สถานะ","จัดการ"],rows)+'</div>');
}
async function renderSettings(){
 const [{data:tenant},{data:settings},{data:sources}]=await Promise.all([
  supabase.from("tenants").select("*").eq("id",state.tenant.id).single(),
  supabase.from("tenant_settings").select("*").eq("tenant_id",state.tenant.id).maybeSingle(),
  tenantQuery("external_sources","id,name,source_type,contact_name,phone,is_active")
 ]);
 pageShell("ตั้งค่าหน่วยบริการ","ข้อมูลหัวรายงาน นโยบายคลัง และแหล่งรับเวชภัณฑ์",'<div class="panel-card"><form id="settingsForm"><div class="form-grid">'+field("ชื่อหน่วยบริการ","name","text",tenant.name,true)+field("ที่อยู่","address","text",tenant.address||"")+field("ชื่อผู้อนุมัติ","headName","text",settings?.head_name||"")+field("ตำแหน่งผู้อนุมัติ","headPosition","text",settings?.head_position||"")+field("ชื่อเจ้าหน้าที่พัสดุ","officerName","text",settings?.officer_name||"")+field("ตำแหน่งเจ้าหน้าที่","officerPosition","text",settings?.officer_position||"")+field("เตือนก่อนหมดอายุ (วัน)","nearExpiryDays","number",settings?.near_expiry_days||90,true,'min="1" max="365"')+field("คำนำหน้าเลขที่เอกสาร","documentPrefix","text",settings?.document_prefix||"ST",true)+'</div><button class="primary-button" type="submit">บันทึกการตั้งค่า</button></form></div><div class="panel-card"><h3>แหล่งรับเวชภัณฑ์</h3><form id="sourceForm" class="toolbar">'+field("ชื่อโรงพยาบาล / คลัง","sourceName","text","",true)+selectField("ประเภท","sourceType",[{value:"HOSPITAL",label:"โรงพยาบาล"},{value:"DISTRICT_STORE",label:"คลังอำเภอ"},{value:"OTHER",label:"อื่น ๆ"}])+'<button class="secondary-button" type="submit">เพิ่มแหล่งรับ</button></form>'+table(["ชื่อแหล่งรับ","ประเภท","สถานะ"],(sources||[]).map(s=>'<tr><td>'+esc(s.name)+'</td><td>'+esc(s.source_type)+'</td><td>'+(s.is_active?"ใช้งาน":"ปิด")+'</td></tr>'))+'</div>');
}
async function renderAudit(){
 const {data,error}=await tenantQuery("audit_events","id,action_code,entity_type,entity_id,created_at,actor_user_id,after_data").order("created_at",{ascending:false}).limit(200);if(error)throw error;
 pageShell("ประวัติและตรวจสอบ","Audit Log 200 รายการล่าสุด",'<div class="panel-card">'+table(["วันเวลา","การกระทำ","ประเภทข้อมูล","รหัสรายการ","รายละเอียด"],(data||[]).map(r=>'<tr><td>'+new Date(r.created_at).toLocaleString("th-TH")+'</td><td>'+esc(r.action_code)+'</td><td>'+esc(r.entity_type)+'</td><td>'+esc(r.entity_id||"-")+'</td><td>'+esc(JSON.stringify(r.after_data||{}))+'</td></tr>'))+'</div>');
}
function renderGuide(){
 pageShell("คู่มือใช้งาน","เริ่มต้นทำงานตามลำดับที่ถูกต้อง",'<div class="guide-grid"><article class="panel-card"><b>01 · ตั้งค่าหน่วยบริการ</b><p>ใส่ชื่อ ที่อยู่ และผู้ลงนาม เพื่อให้หัวเอกสารถูกต้อง</p><button class="text-button" data-action="go-settings">ไปตั้งค่า →</button></article><article class="panel-card"><b>02 · ทะเบียนเวชภัณฑ์</b><p>เลือกใช้รายการจากทะเบียนยากลาง กำหนดรหัสและขั้นต่ำ</p><button class="text-button" data-action="go-medicines">ไปทะเบียนยา →</button></article><article class="panel-card"><b>03 · ยอดยกมาตั้งต้น</b><p>ผู้ดูแลบันทึกยอดตั้งต้นแยก Lot และวันหมดอายุ</p><button class="text-button" data-action="go-receive">ไปหน้ารับเข้า →</button></article><article class="panel-card"><b>04 · รับเข้าและเบิกจ่าย</b><p>บันทึกเอกสารทุกครั้ง ระบบตัดจ่ายตาม FEFO</p><button class="text-button" data-action="go-issue">ไปหน้าเบิกจ่าย →</button></article><article class="panel-card"><b>05 · ตรวจสอบรายงาน</b><p>ตรวจทะเบียนรับ-จ่าย สต๊อกการ์ด ยาใกล้หมดอายุ และสรุปปีงบประมาณ</p><button class="text-button" data-action="go-reports">ดูรายงาน →</button></article></div>');
}
function showAuth(){$("appView").classList.add("hidden");$("authView").classList.remove("hidden")}
function showApp(){$("authView").classList.add("hidden");$("appView").classList.remove("hidden")}
$("loginForm").addEventListener("submit",async e=>{e.preventDefault();const b=e.currentTarget.querySelector("button");setBusy(b,true,"กำลังตรวจสอบ...");try{const data=Object.fromEntries(new FormData(e.currentTarget));const r=await api("auth-login",data);const {error}=await supabase.auth.setSession({access_token:r.session.access_token,refresh_token:r.session.refresh_token});if(error)throw error;await loadWorkspace()}catch(err){$("loginMessage").textContent=err.message||"เข้าสู่ระบบไม่สำเร็จ"}finally{setBusy(b,false)}});
$("showBootstrap").addEventListener("click",()=>{$("loginForm").classList.add("hidden");$("showBootstrap").classList.add("hidden");$("bootstrapForm").classList.remove("hidden");$("authTitle").textContent="ตั้งค่าระบบครั้งแรก"});
$("cancelBootstrap").addEventListener("click",()=>{$("bootstrapForm").classList.add("hidden");$("loginForm").classList.remove("hidden");$("showBootstrap").classList.remove("hidden");$("authTitle").textContent="เข้าสู่ระบบ"});
$("bootstrapForm").addEventListener("submit",async e=>{e.preventDefault();const b=e.currentTarget.querySelector("button[type=submit]");setBusy(b,true,"กำลังสร้างบัญชี...");try{await api("bootstrap-owner",Object.fromEntries(new FormData(e.currentTarget)));notify("สร้างผู้ดูแลระบบแล้ว กรุณาเข้าสู่ระบบ",true);e.currentTarget.reset();$("cancelBootstrap").click()}catch(err){$("bootstrapMessage").textContent=err.message||"ตั้งค่าครั้งแรกไม่สำเร็จ"}finally{setBusy(b,false)}});
$("logoutButton").addEventListener("click",async()=>{await supabase.auth.signOut({scope:"local"});state.tenant=null;state.membership=null;showAuth()});
document.querySelectorAll(".nav-item").forEach(b=>b.addEventListener("click",()=>navTo(b.dataset.page)));
$("content").addEventListener("click",async e=>{
 const b=e.target.closest("[data-action]");if(!b)return;const a=b.dataset.action;
 try{
  if(a.startsWith("go-"))return navTo(a.slice(3));
  if(a==="open-report")return await openReport(b.dataset.id);
  if(a==="back-reports")return renderReports();
  if(a==="run-report")return await runReport();
  if(a==="print-report")return window.print();
  if(a==="export-report"||a==="export-table")return exportVisibleTable(state.reportTitle||"DIP-Stock");
  if(a==="add-requisition-line"){$("requisitionLines").insertAdjacentHTML("beforeend",requisitionLineRow(state.medicines.filter(m=>m.enabled)));return}\n  if(a==="remove-requisition-line"){if($("requisitionLines").querySelectorAll(".requisition-line").length>1)b.closest(".requisition-line").remove();return}\n  if(a==="add-stock-line"){const type=state.page==="receive"?"receive":"issue";$("stockLines").insertAdjacentHTML("beforeend",stockLineRow(type));return}
  if(a==="opening-stock"){if(!isAdmin())throw new Error("เฉพาะผู้ดูแลหน่วยบริการเท่านั้น");const form=$("receiveForm");form.dataset.opening="true";await submitStock("receive",form);return}\n  if(a==="remove-stock-line"){if($("stockLines").querySelectorAll(".stock-line").length>1)b.closest(".stock-line").remove();return}\n  if(a==="submit-adjustment")return await submitAdjustment();
  if(a==="approve-adjustment")return await approveAdjustment(b.dataset.id);\n  if(a==="request-expiry-writeoff")return await submitExpiryWriteoff(b.dataset.id);
  if(a==="deactivate-user"){if(!confirm("ยืนยันปิดบัญชีนี้?"))return;await api("manage-user",{action:"deactivate",tenantId:state.tenant.id,userId:b.dataset.id});notify("ปิดบัญชีแล้ว",true);return renderUsers()}
  if(a==="print-doc")return printDocument(b.dataset.doc);
 }catch(err){notify(err.message||"ดำเนินการไม่สำเร็จ")}
});
$("content").addEventListener("submit",async e=>{
 e.preventDefault();const f=e.target;
 try{
  if(f.id==="receiveForm"||f.id==="issueForm"){const b=f.querySelector("button[type=submit]");setBusy(b,true);await submitStock(f.id==="receiveForm"?"receive":"issue",f);return}
  if(f.id==="procurementPlanForm"){if(!isAdmin())throw new Error("เฉพาะผู้ดูแลหน่วยบริการ");const d=Object.fromEntries(new FormData(f));const {data:stock}=await supabase.from("v_stock_on_hand").select("on_hand_quantity").eq("tenant_id",state.tenant.id).eq("medicine_id",d.medicineId).maybeSingle();const payload={tenant_id:state.tenant.id,fiscal_year:fiscalYear(today()),tenant_medicine_id:d.medicineId,average_monthly_consumption:Number(d.averageMonthly),current_stock:Number(stock?.on_hand_quantity||0),safety_stock:Number(d.safetyStock),suggested_quantity:Number(d.suggestedQuantity),planned_quantity:Number(d.plannedQuantity),unit_cost:Number(d.unitCost),updated_by:(await supabase.auth.getUser()).data.user.id};const {error}=await supabase.from("procurement_plans").upsert(payload,{onConflict:"tenant_id,fiscal_year,tenant_medicine_id"});if(error)throw error;notify("บันทึกแผนจัดหาแล้ว",true);return await renderPlanReport()}
  if(f.id==="hospitalReqForm"){const d=Object.fromEntries(new FormData(f));const lines=[...f.querySelectorAll(".requisition-line")].map(el=>{const x=Object.fromEntries([...el.querySelectorAll("input,select")].map(n=>[n.name,n.value]));if(!x.medicineId||Number(x.requestedQuantity)<=0)throw new Error("กรุณากรอกรายการและจำนวนให้ครบ");return {medicine_id:x.medicineId,requested_quantity:Number(x.requestedQuantity),catalog_unit_cost:Number(x.catalogUnitCost||0),hospital_unit_cost:Number(x.hospitalUnitCost||0)}});const payload={tenant_id:state.tenant.id,request_date:d.requestDate,source_name:d.sourceName,requester_name:d.requesterName,approver_name:d.approverName,category:d.category,notes:d.notes,lines};const {data,error}=await supabase.rpc("create_hospital_requisition",{p_payload:payload,p_request_id:f.dataset.requestId||(f.dataset.requestId=reqId())});if(error)throw error;notify("ส่งใบเบิกแล้ว "+data.request_no,true);return await renderHospitalReqReport()}
  if(f.id==="newReferenceForm"){if(!state.platformAdmin)throw new Error("ไม่มีสิทธิ์จัดการทะเบียนกลาง");const d=Object.fromEntries(new FormData(f));const {data:ref,error:re}=await supabase.from("medicine_references").insert({reference_code:d.referenceCode,generic_name:d.genericName,display_name:d.displayName,dosage_form:d.dosageForm||null,strength:d.strength||null,category_code:d.categoryCode||null,base_unit_code:d.baseUnit}).select("id").single();if(re)throw re;const {error:me}=await supabase.from("tenant_medicines").insert({tenant_id:state.tenant.id,medicine_reference_id:ref.id,local_code:d.localCode||null,local_name:d.localName||null,min_stock:Number(d.minStock||0),enabled:true});if(me)throw me;notify("เพิ่มทะเบียนกลางและผูกกับหน่วยบริการแล้ว",true);return renderMedicines()}
  if(f.id==="addMedicineForm"){const d=Object.fromEntries(new FormData(f));const {error}=await supabase.from("tenant_medicines").insert({tenant_id:state.tenant.id,medicine_reference_id:d.referenceId,local_code:d.localCode||null,local_name:d.localName||null,min_stock:Number(d.minStock||0),max_stock:d.maxStock?Number(d.maxStock):null,enabled:true});if(error)throw error;notify("เพิ่มทะเบียนยาแล้ว",true);return renderMedicines()}
  if(f.id==="newUserForm"){const d=Object.fromEntries(new FormData(f));await api("manage-user",{action:"create",tenantId:state.tenant.id,...d});notify("สร้างบัญชีผู้ใช้แล้ว",true);return renderUsers()}
  if(f.id==="settingsForm"){const d=Object.fromEntries(new FormData(f));const {error:e1}=await supabase.from("tenants").update({name:d.name,address:d.address||null}).eq("id",state.tenant.id);if(e1)throw e1;const {error:e2}=await supabase.from("tenant_settings").upsert({tenant_id:state.tenant.id,head_name:d.headName||null,head_position:d.headPosition||null,officer_name:d.officerName||null,officer_position:d.officerPosition||null,near_expiry_days:Number(d.nearExpiryDays),document_prefix:d.documentPrefix});if(e2)throw e2;state.tenant.name=d.name;$("tenantName").textContent=d.name;notify("บันทึกการตั้งค่าแล้ว",true);return renderSettings()}
  if(f.id==="sourceForm"){const d=Object.fromEntries(new FormData(f));const {error}=await supabase.from("external_sources").insert({tenant_id:state.tenant.id,name:d.sourceName,source_type:d.sourceType});if(error)throw error;notify("เพิ่มแหล่งรับแล้ว",true);return renderSettings()}
 }catch(err){notify(err.message||"บันทึกไม่สำเร็จ")} 
});
$("content").addEventListener("input",e=>{
 if(e.target.id==="medicineSearch"){const q=e.target.value.toLowerCase();document.querySelectorAll("#medicineTable tbody tr").forEach(r=>r.hidden=!r.textContent.toLowerCase().includes(q))}
 if(e.target.id==="stockSearch"){const q=e.target.value.toLowerCase();document.querySelectorAll("#stockTable tbody tr").forEach(r=>r.hidden=!r.textContent.toLowerCase().includes(q))}
 if(e.target.id==="expirySearch"){const q=e.target.value.toLowerCase();document.querySelectorAll("#expiryTable tbody tr").forEach(r=>r.hidden=!r.textContent.toLowerCase().includes(q))}
});
function exportVisibleTable(filename){
 const tables=[...document.querySelectorAll("#reportResult table,#stockTable table")];
 if(!tables.length){notify("ไม่มีตารางให้ส่งออก");return}
 const wb=XLSX.utils.book_new();
 tables.forEach((t,i)=>{
  const ws=XLSX.utils.table_to_sheet(t,{raw:true});
  XLSX.utils.book_append_sheet(wb,ws,(tables.length>1?"Sheet"+(i+1):"รายงาน").slice(0,31));
 });
 const safe=filename.replace(/[^\wก-๙-]/g,"_");
 XLSX.writeFile(wb,safe+".xlsx",{compression:true});
}
async function printDocument(docNo){
 const w=window.open("","_blank");if(!w)throw new Error("กรุณาอนุญาต Pop-up เพื่อพิมพ์เอกสาร");
 const [{data,error},{data:settings}]=await Promise.all([
  tenantQuery("stock_documents","id,document_no,document_type,document_date,source_name,destination_name,requester_name,receiver_name,department,purpose,notes,stock_document_lines(quantity,unit_code,unit_cost,line_value,tenant_medicine_id,lot_id,stock_lots(lot_number,expiry_date))").eq("document_no",docNo).single(),
  supabase.from("tenant_settings").select("head_name,head_position,officer_name,officer_position").eq("tenant_id",state.tenant.id).maybeSingle()
 ]);
 if(error){w.close();throw error;}
 const lines=data.stock_document_lines||[],total=lines.reduce((a,l)=>a+Number(l.line_value||0),0);
 const header='<div class="unit">'+esc(state.tenant.name)+'</div><div class="address">'+esc(state.tenant.address||"")+'</div>';
 const html='<html><head><meta charset="utf-8"><title>'+esc(docNo)+'</title><link href="https://fonts.googleapis.com/css2?family=Sarabun:wght@300;400;500;600;700&display=swap" rel="stylesheet"><style>body{font-family:Sarabun,Arial;padding:28px 34px;color:#222}.unit{text-align:center;font-size:18px;font-weight:700}.address{text-align:center;font-size:12px;color:#555}h2{text-align:center;margin:12px 0 18px}.meta{display:grid;grid-template-columns:1fr 1fr;gap:5px 20px;font-size:12px}table{width:100%;border-collapse:collapse;margin-top:18px;font-size:12px}td,th{border:1px solid #777;padding:7px;text-align:left}th{background:#f0f3f1}.num{text-align:right}.total{text-align:right;font-weight:700;margin-top:12px}.sign{display:flex;justify-content:space-around;gap:30px;margin-top:65px;text-align:center;font-size:12px}.muted{color:#666}@media print{body{padding:0}}</style></head><body>'+header+'<h2>'+docType(data.document_type)+'</h2><div class="meta"><div>เลขที่เอกสาร: <b>'+esc(data.document_no)+'</b></div><div>วันที่: <b>'+thaiDate(data.document_date)+'</b></div><div>แหล่งจ่าย: '+esc(data.source_name||"-")+'</div><div>ผู้รับ: '+esc(data.receiver_name||data.destination_name||"-")+'</div><div>ผู้เบิก: '+esc(data.requester_name||"-")+'</div><div>หน่วยงาน: '+esc(data.department||"-")+'</div><div>วัตถุประสงค์: '+esc(data.purpose||"-")+'</div></div><table><tr><th>ลำดับ</th><th>รายการ</th><th>Lot</th><th>วันหมดอายุ</th><th class="num">จำนวน</th><th>หน่วย</th><th class="num">ราคา/หน่วย</th><th class="num">รวม</th></tr>'+lines.map((l,i)=>'<tr><td>'+(i+1)+'</td><td>'+esc(medName(l.tenant_medicine_id))+'</td><td>'+esc(l.stock_lots?.lot_number||"-")+'</td><td>'+thaiDate(l.stock_lots?.expiry_date)+'</td><td class="num">'+num(l.quantity)+'</td><td>'+esc(l.unit_code)+'</td><td class="num">'+baht(l.unit_cost)+'</td><td class="num">'+baht(l.line_value)+'</td></tr>').join("")+'</table><div class="total">รวมมูลค่า '+baht(total)+'</div><div class="sign"><div>ลงชื่อ........................................<br>('+esc(settings?.officer_name||data.requester_name||"")+')<br>'+esc(settings?.officer_position||"ผู้รับ/ผู้เบิก")+'</div><div>ลงชื่อ........................................<br>('+esc(settings?.head_name||"")+')<br>'+esc(settings?.head_position||"ผู้อนุมัติ")+'</div></div><p class="muted" style="text-align:center;margin-top:28px;font-size:10px">Developed by AofByte · DIP Stock</p><script>window.print()<\/script></body></html>';
 w.document.write(html);w.document.close();
}
const bootstrapToken=new URLSearchParams(location.hash.slice(1)).get("bootstrap");
if(bootstrapToken){$("showBootstrap").click();$("bootstrapForm").querySelector('[name="bootstrapSecret"]').value=bootstrapToken;history.replaceState(null,"",location.pathname+location.search);}
supabase.auth.onAuthStateChange((_event,session)=>{if(!session)showAuth()});
loadWorkspace().catch(e=>{console.error(e);showAuth()}); 