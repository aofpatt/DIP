import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.0";

const allowedOrigins = ["https://dip-stock.pages.dev", "https://1e449221.dip-stock.pages.dev"];
const cors = (origin:string|null)=>({
  "Access-Control-Allow-Origin":origin && allowedOrigins.includes(origin)?origin:"null",
  "Access-Control-Allow-Headers":"authorization, apikey, content-type",
  "Access-Control-Allow-Methods":"POST, OPTIONS",
  "Vary":"Origin","Content-Type":"application/json"
});
const response=(body:unknown,status=200,origin:string|null=null)=>new Response(JSON.stringify(body),{status,headers:cors(origin)});
const envKey=(jsonEnv:string|undefined,legacy:string|undefined)=>{
  if(legacy)return legacy;if(!jsonEnv)return undefined;
  try{return JSON.parse(jsonEnv)?.default as string|undefined;}catch{return undefined;}
};

Deno.serve(async req=>{
  const origin=req.headers.get("origin");
  if(origin && !allowedOrigins.includes(origin))return response({error:"ORIGIN_NOT_ALLOWED"},403,origin);
  if(!allowedOrigins.length)return response({error:"SERVICE_NOT_CONFIGURED"},503,origin);
  if(req.method==="OPTIONS")return new Response("ok",{headers:cors(origin)});
  if(req.method!=="POST")return response({error:"METHOD_NOT_ALLOWED"},405,origin);
  try{
    const auth=req.headers.get("authorization")??"";
    const token=auth.startsWith("Bearer ")?auth.slice(7):"";
    if(!token)return response({error:"UNAUTHORIZED"},401,origin);
    const url=Deno.env.get("SUPABASE_URL");
    const serviceKey=envKey(Deno.env.get("SUPABASE_SECRET_KEYS"),Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"));
    const publishable=envKey(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS"),Deno.env.get("SUPABASE_ANON_KEY"));
    if(!url||!serviceKey||!publishable)return response({error:"SERVICE_NOT_CONFIGURED"},503,origin);
    const userClient=createClient(url,publishable,{global:{headers:{Authorization:`Bearer ${token}`}},auth:{persistSession:false,autoRefreshToken:false}});
    const {data:{user:actor},error:authError}=await userClient.auth.getUser(token);
    if(authError||!actor)return response({error:"UNAUTHORIZED"},401,origin);
    const admin=createClient(url,serviceKey,{auth:{persistSession:false,autoRefreshToken:false}});
    const body=await req.json();
    const tenantId=String(body?.tenantId??"");
    const action=String(body?.action??"");
    const {data:membership}=await admin.from("tenant_memberships").select("role,status")
      .eq("tenant_id",tenantId).eq("user_id",actor.id).maybeSingle();
    if(!membership||membership.role!=="UNIT_ADMIN"||membership.status!=="ACTIVE")
      return response({error:"FORBIDDEN"},403,origin);

    if(action==="create"){
      const username=String(body?.username??"").trim();
      const fullName=String(body?.fullName??"").trim();
      const password=String(body?.password??"");
      const position=String(body?.position??"").trim();
      const role=body?.role==="UNIT_ADMIN"?"UNIT_ADMIN":"STAFF";
      if(!/^[a-zA-Z0-9._-]{3,64}$/.test(username)||fullName.length<2||fullName.length>160||password.length<12||password.length>128)
        return response({error:"INVALID_INPUT"},400,origin);
      const normalized=username.toLowerCase();
      const {data:exists}=await admin.from("tenant_memberships").select("id").eq("tenant_id",tenantId).eq("normalized_username",normalized).maybeSingle();
      if(exists)return response({error:"USERNAME_EXISTS"},409,origin);
      const internalEmail=`u_${crypto.randomUUID().replaceAll("-","")}@login.dipstock.invalid`;
      const {data:created,error:createError}=await admin.auth.admin.createUser({email:internalEmail,password,email_confirm:true});
      if(createError||!created.user)return response({error:"USER_CREATE_FAILED"},400,origin);
      const userId=created.user.id;
      const {error:profileError}=await admin.from("user_profiles").insert({id:userId,full_name:fullName,position:position||null,status:"ACTIVE",auth_email:internalEmail});
      const {error:memberError}=profileError?{error:profileError}:await admin.from("tenant_memberships").insert({
        tenant_id:tenantId,user_id:userId,username,normalized_username:normalized,role,status:"ACTIVE"
      });
      if(profileError||memberError){
        await admin.auth.admin.deleteUser(userId);
        return response({error:"USER_CREATE_FAILED"},400,origin);
      }
      await admin.from("audit_events").insert({tenant_id:tenantId,actor_user_id:actor.id,action_code:"USER_CREATED",entity_type:"tenant_membership",entity_id:userId,after_data:{username,role}});
      return response({ok:true,userId,username,role},200,origin);
    }

    const userId=String(body?.userId??"");
    if(!/^[0-9a-f-]{36}$/i.test(userId))return response({error:"INVALID_USER"},400,origin);
    const {data:target}=await admin.from("tenant_memberships").select("id,role,status,user_id")
      .eq("tenant_id",tenantId).eq("user_id",userId).maybeSingle();
    if(!target)return response({error:"USER_NOT_FOUND"},404,origin);
    if((action==="deactivate" || action==="update_role") && target.role==="UNIT_ADMIN"){
      const wouldRemoveAdmin = action==="deactivate" || body?.role!=="UNIT_ADMIN";
      if(wouldRemoveAdmin){
        const {count}=await admin.from("tenant_memberships").select("id",{count:"exact",head:true})
          .eq("tenant_id",tenantId).eq("role","UNIT_ADMIN").eq("status","ACTIVE");
        if((count??0)<=1)return response({error:"LAST_UNIT_ADMIN"},409,origin);
      }
    }
    if(action==="reset_password"){
      const password=String(body?.password??"");
      if(password.length<12||password.length>128)return response({error:"INVALID_PASSWORD"},400,origin);
      const {error}=await admin.auth.admin.updateUserById(userId,{password});
      if(error)return response({error:"PASSWORD_RESET_FAILED"},400,origin);
      await admin.from("user_profiles").update({must_change_password:true}).eq("id",userId);
    }else if(action==="deactivate"){
      if(userId===actor.id)return response({error:"CANNOT_DEACTIVATE_SELF"},400,origin);
      const {error}=await admin.from("tenant_memberships").update({status:"DEACTIVATED",deactivated_at:new Date().toISOString()})
        .eq("tenant_id",tenantId).eq("user_id",userId);
      if(error)return response({error:"DEACTIVATE_FAILED"},400,origin);
    }else if(action==="update_role"){
      const role=body?.role==="UNIT_ADMIN"?"UNIT_ADMIN":"STAFF";
      const {error}=await admin.from("tenant_memberships").update({role}).eq("tenant_id",tenantId).eq("user_id",userId);
      if(error)return response({error:"ROLE_UPDATE_FAILED"},400,origin);
    }else return response({error:"UNKNOWN_ACTION"},400,origin);
    await admin.from("audit_events").insert({tenant_id:tenantId,actor_user_id:actor.id,action_code:`USER_${action.toUpperCase()}`,entity_type:"tenant_membership",entity_id:userId});
    return response({ok:true},200,origin);
  }catch(e){
    console.error("manage-user failed",e instanceof Error?e.message:"unknown");
    return response({error:"INTERNAL_ERROR"},500,req.headers.get("origin"));
  }
});
