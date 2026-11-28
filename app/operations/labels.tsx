'use client';
import {useEffect,useRef} from 'react';
import JsBarcode from 'jsbarcode';
export function BarcodeLabels({records}:{records:{serial:string;level:string;quantity:number|string}[]}){const ref=useRef<HTMLDivElement>(null);useEffect(()=>{ref.current?.querySelectorAll<SVGSVGElement>('svg').forEach(svg=>{try{JsBarcode(svg,svg.dataset.serial??'',{format:'CODE128',displayValue:true,fontSize:14,height:45,width:1.5,margin:8});}catch{svg.textContent='Serial cannot be encoded';}});},[records]);return <div id="print-area" ref={ref}>{records.map(r=><div className="barcode-label" key={r.serial}><strong>ATLAS WMS · {r.level}</strong><svg data-serial={r.serial}/><span>{r.quantity} units</span></div>)}</div>;}
