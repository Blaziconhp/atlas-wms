import {readFileSync} from 'node:fs';
import {join} from 'node:path';
import {Pwa} from './pwa';
import type {Metadata,Viewport} from 'next';
const base=process.env.NEXT_PUBLIC_BASE_PATH??'';
// Embed the shared CSS during static export so a stale or failed asset request
// cannot leave an authenticated warehouse screen without its layout.
const styles=readFileSync(join(process.cwd(),'app/style.css'),'utf8');
export const metadata:Metadata={title:'Atlas WMS',description:'Warehouse operations workspace',manifest:`${base}/manifest.webmanifest`};
export const viewport:Viewport={width:'device-width',initialScale:1,themeColor:'#102b35'};
export default function Layout({children}:{children:React.ReactNode}){return <html lang="en"><head><style id="atlas-styles" dangerouslySetInnerHTML={{__html:styles}}/></head><body><Pwa/>{children}</body></html>}
