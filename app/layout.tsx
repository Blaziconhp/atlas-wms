import './style.css';
import {Pwa} from './pwa';
import type {Metadata,Viewport} from 'next';
const base=process.env.NEXT_PUBLIC_BASE_PATH??'';
export const metadata:Metadata={title:'Atlas WMS',description:'Warehouse operations workspace',manifest:`${base}/manifest.webmanifest`};
export const viewport:Viewport={width:'device-width',initialScale:1,themeColor:'#102b35'};
export default function Layout({children}:{children:React.ReactNode}){return <html lang="en"><body><Pwa/>{children}</body></html>}
