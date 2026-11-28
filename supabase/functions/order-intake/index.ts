// Authenticated Phase 1 contract endpoint. Order persistence ships with the order module.
import { createClient } from 'npm:@supabase/supabase-js@2';
Deno.serve(async (request: Request) => {
 const json=(body:unknown,status:number)=>Response.json(body,{status});
 if(request.method!=='POST')return json({error:'Method not allowed'},405);
 const authorization=request.headers.get('Authorization');
 if(!authorization?.startsWith('Bearer '))return json({error:'Unauthorized'},401);
 const client=createClient(Deno.env.get('SUPABASE_URL')!,Deno.env.get('SUPABASE_ANON_KEY')!,{global:{headers:{Authorization:authorization}}});
 const {data:{user},error}=await client.auth.getUser();
 if(error||!user)return json({error:'Unauthorized'},401);
 // Explicitly fail closed: never acknowledge an unpersisted order as accepted.
 return json({error:'Order intake is not enabled in Phase 1',code:'MODULE_NOT_ENABLED'},501);
});
