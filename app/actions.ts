"use server";
import {db} from '../lib/supabase';
import {masterSchema} from '../lib/validation';
import {revalidatePath} from 'next/cache';
import {redirect} from 'next/navigation';
export async function saveMaster(form:FormData){
 const result=masterSchema.safeParse(Object.fromEntries(form));
 if(!result.success)redirect('/?message=Invalid%20master%20data');
 const client=await db();const {data:{user}}=await client.auth.getUser();if(!user)redirect('/login');
 const {kind,...record}=result.data;const {error}=await client.from(kind).insert(record as Record<string, unknown>);
 if(error)redirect('/?message=Unable%20to%20save.%20Check%20permissions%20and%20duplicate%20codes.');
 revalidatePath('/');redirect('/?message=Saved');
}
export async function signOut(){const client=await db();await client.auth.signOut();redirect('/login');}
