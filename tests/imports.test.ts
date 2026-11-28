import {test} from 'node:test';import assert from 'node:assert/strict';import {parseCsv} from '../lib/imports';
test('CSV parser preserves quoted commas, newlines and escaped quotes',()=>assert.deepEqual(parseCsv('reference,name\r\n"A,1","Hello ""world"""\r\nB,"Line\nTwo"'),[['reference','name'],['A,1','Hello "world"'],['B','Line\nTwo']]));
test('CSV parser rejects incomplete quoted cells',()=>assert.throws(()=>parseCsv('a,"broken')));
