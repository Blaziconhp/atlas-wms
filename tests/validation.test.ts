import {test} from 'node:test';import assert from 'node:assert/strict';import {masterSchema} from '../lib/validation';
const base={kind:'products',tenant_id:'00000000-0000-4000-8000-000000000001',sku:'A',name:'Product',tracking:'expiry',serialization:'unit'};
test('accepts expiry products with optional serialisation',()=>assert.ok(masterSchema.safeParse(base).success));
test('rejects tenant injection and empty SKU',()=>{assert.equal(masterSchema.safeParse({...base,tenant_id:'bad'}).success,false);assert.equal(masterSchema.safeParse({...base,sku:' '}).success,false)});
test('rejects unsupported tracking modes',()=>assert.equal(masterSchema.safeParse({...base,tracking:'invented'}).success,false));
