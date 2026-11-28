'use client';
import {useEffect,useState} from 'react';
import {supabase} from '../../lib/supabase';
const base=process.env.NEXT_PUBLIC_BASE_PATH??'';
export default function Login(){
 const [error,setError]=useState(''),[busy,setBusy]=useState(false);
 useEffect(()=>{if(!supabase)return;const {data}=supabase.auth.onAuthStateChange((event)=>{if(event==='PASSWORD_RECOVERY')window.location.replace(`${base}/account/`);});return()=>data.subscription.unsubscribe();},[]);
 async function reset(){if(!supabase||busy)return;const email=(document.querySelector('input[name=email]') as HTMLInputElement)?.value;if(!email){setError('Enter your email address first.');return;}setBusy(true);try{await supabase.auth.resetPasswordForEmail(email,{redirectTo:`${window.location.origin}${base}/account/`});setError('If this email has an account, a recovery link will be sent.');}catch{setError('Unable to connect. Try again.');}finally{setBusy(false);}}
 async function signIn(event:React.FormEvent<HTMLFormElement>){event.preventDefault();if(!supabase)return;setBusy(true);setError('');const form=new FormData(event.currentTarget);try{const {error}=await supabase.auth.signInWithPassword({email:String(form.get('email')),password:String(form.get('password'))});if(error)setError('Sign-in failed. Check your credentials.');else window.location.assign(`${base}/`);}catch{setError('Unable to connect. Try again.');}finally{setBusy(false);}}
 return <main className="login"><form onSubmit={signIn}><div className="brand">ATLAS / WMS</div><h1>Your warehouse.<br/>One workspace.</h1><p>Sign in with your assigned warehouse account.</p><label>Email<input name="email" type="email" required autoComplete="username"/></label><label>Password<input name="password" type="password" required autoComplete="current-password"/></label>{!supabase&&<p>Workspace setup is pending.</p>}{error&&<p role="alert">{error}</p>}<button disabled={busy||!supabase}>{busy?'Signing in…':'Sign in'}</button><button className="quiet" type="button" disabled={busy||!supabase} onClick={reset}>Forgot password</button></form></main>;
}
