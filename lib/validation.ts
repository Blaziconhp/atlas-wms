import {z} from 'zod';
export const masterSchema=z.discriminatedUnion('kind',[
 z.object({kind:z.literal('products'),tenant_id:z.uuid(),sku:z.string().trim().min(1).max(80),name:z.string().trim().min(1).max(200),tracking:z.enum(['quantity','batch','expiry','serial','batch_serial']),serialization:z.enum(['none','unit','carton','pallet'])}),
 z.object({kind:z.literal('warehouses'),tenant_id:z.uuid(),code:z.string().trim().min(1).max(40),name:z.string().trim().min(1).max(200)}),
 z.object({kind:z.literal('suppliers'),tenant_id:z.uuid(),code:z.string().trim().min(1).max(40),name:z.string().trim().min(1).max(200)})]);
