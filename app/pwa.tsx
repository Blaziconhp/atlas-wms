'use client';
import {useEffect} from 'react';
const base=process.env.NEXT_PUBLIC_BASE_PATH??'';
export function Pwa(){useEffect(()=>{if('serviceWorker' in navigator)navigator.serviceWorker.register(`${base}/sw.js`,{scope:`${base}/`}).catch(()=>{});},[]);return null;}
