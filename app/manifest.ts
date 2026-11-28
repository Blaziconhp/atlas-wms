import type {MetadataRoute} from 'next';
export default function manifest():MetadataRoute.Manifest{return {name:'Atlas Warehouse Management',short_name:'Atlas WMS',start_url:'/',display:'standalone',background_color:'#f3f6f7',theme_color:'#102b35',icons:[{src:'/icon.svg',sizes:'any',type:'image/svg+xml',purpose:'any'}]};}
