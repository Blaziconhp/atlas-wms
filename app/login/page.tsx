import {db} from '../../lib/supabase';
import {redirect} from 'next/navigation';
export default async function Login({searchParams}:{searchParams:Promise<{error?:string}>}) {
 const {error}=await searchParams;
 async function signIn(form:FormData){'use server';const client=await db();const {error}=await client.auth.signInWithPassword({email:String(form.get('email')),password:String(form.get('password'))});if(error)redirect('/login?error=Sign-in%20failed');redirect('/');}
 return <main className="login"><form action={signIn}><div className="brand">ATLAS / WMS</div><h1>Your warehouse.<br/>One workspace.</h1><p>Sign in with your assigned warehouse account.</p><label>Email<input name="email" type="email" required autoComplete="username"/></label><label>Password<input name="password" type="password" required autoComplete="current-password"/></label>{error&&<p role="alert">{error}</p>}<button>Sign in</button></form></main>;
}
