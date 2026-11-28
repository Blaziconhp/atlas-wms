import type {MetadataRoute} from 'next';
export const dynamic='force-static';
const base=process.env.NEXT_PUBLIC_BASE_PATH??'';
export default function manifest():MetadataRoute.Manifest{return {name:'Atlas Warehouse Management',short_name:'Atlas WMS',start_url:`${base}/`,scope:`${base}/`,display:'standalone',background_color:'#f3f6f7',theme_color:'#102b35',icons:[{src:`${base}/icon.svg`,sizes:'any',type:'image/svg+xml',purpose:'any'}]};}
