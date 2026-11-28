'use client';
import {useState} from 'react';
import {supabase} from '../../lib/supabase';
const base=process.env.NEXT_PUBLIC_BASE_PATH??'';
export default function Login(){
 const [error,setError]=useState(''),[busy,setBusy]=useState(false);
 async function signIn(event:React.FormEvent<HTMLFormElement>){event.preventDefault();if(!supabase)return;setBusy(true);setError('');const form=new FormData(event.currentTarget);try{const {error}=await supabase.auth.signInWithPassword({email:String(form.get('email')),password:String(form.get('password'))});if(error)setError('Sign-in failed. Check your credentials.');else window.location.assign(`${base}/`);}catch{setError('Unable to connect. Try again.');}finally{setBusy(false);}}
 return <main className="login"><form onSubmit={signIn}><div className="brand">ATLAS / WMS</div><h1>Your warehouse.<br/>One workspace.</h1><p>Sign in with your assigned warehouse account.</p><label>Email<input name="email" type="email" required autoComplete="username"/></label><label>Password<input name="password" type="password" required autoComplete="current-password"/></label>{!supabase&&<p>Workspace setup is pending.</p>}{error&&<p role="alert">{error}</p>}<button disabled={busy||!supabase}>{busy?'Signing in…':'Sign in'}</button></form></main>;
}
