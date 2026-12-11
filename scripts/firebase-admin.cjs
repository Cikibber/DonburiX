#!/usr/bin/env node
// Owner-only Firestore admin tasks for the shared Firebase project.
// Uses the Firebase CLI login (`firebase login`), so it bypasses security
// rules: run it only from the owner's machine, never in CI.
//
//   node scripts/firebase-admin.cjs backup <project> <out.json>
//   node scripts/firebase-admin.cjs seed-ingredients <project> [--zero-stock]
//   node scripts/firebase-admin.cjs set-admin <project> <uid> [role]
//   node scripts/firebase-admin.cjs remove-admin <project> <uid>
const path = require('path');
const fs = require('fs');
const { execSync } = require('child_process');

const root = execSync('npm root -g').toString().trim();
const { getAccessToken, getGlobalDefaultAccount } = require(
  path.join(root, 'firebase-tools/lib/auth'),
);

// Same catalogue as the app's demo repository (demo_bowl_repository.dart).
const INGREDIENTS = [
  ['rice', 'Nasi putih', 'base', 6000, 20],
  ['brown-rice', 'Nasi merah', 'base', 8000, 8],
  ['chicken', 'Ayam teriyaki', 'protein', 14000, 12],
  ['tofu', 'Tahu crispy', 'protein', 10000, 6],
  ['beef', 'Sapi yakiniku', 'protein', 18000, 0],
  ['teriyaki', 'Saus teriyaki', 'sauce', 2000, 20],
  ['sambal', 'Sambal matah', 'sauce', 3000, 10],
  ['egg', 'Telur', 'addon', 3000, 10],
  ['vegetables', 'Sayur segar', 'addon', 2000, 15],
];

const API = 'https://firestore.googleapis.com/v1/';

async function client(project) {
  const account = getGlobalDefaultAccount();
  if (!account) throw new Error('Run `firebase login` first.');
  const { access_token: token } = await getAccessToken(account.tokens.refresh_token, [
    'https://www.googleapis.com/auth/cloud-platform',
  ]);
  const docs = `projects/${project}/databases/(default)/documents`;
  const call = async (method, url, body) => {
    const res = await fetch(url, {
      method,
      headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
      body: body ? JSON.stringify(body) : undefined,
    });
    if (!res.ok) {
      const err = new Error(`${method} ${url}: ${res.status} ${await res.text()}`);
      err.status = res.status;
      throw err;
    }
    return res.status === 204 ? null : res.json();
  };
  return { docs, call };
}

const str = (v) => ({ stringValue: v });
const int = (v) => ({ integerValue: String(v) });

async function backup(project, outFile) {
  const { docs, call } = await client(project);
  const out = {};
  async function dump(parent) {
    const { collectionIds = [] } = await call('POST', `${API}${parent}:listCollectionIds`, { pageSize: 300 });
    for (const id of collectionIds) {
      let pageToken = '';
      do {
        const page = await call('GET', `${API}${parent}/${id}?pageSize=300${pageToken ? `&pageToken=${pageToken}` : ''}`);
        for (const d of page.documents ?? []) {
          out[d.name.split('/documents/')[1]] = d.fields ?? {};
          await dump(d.name);
        }
        pageToken = page.nextPageToken ?? '';
      } while (pageToken);
    }
  }
  await dump(docs);
  fs.mkdirSync(path.dirname(path.resolve(outFile)), { recursive: true });
  fs.writeFileSync(outFile, JSON.stringify(out, null, 1));
  const counts = {};
  for (const k of Object.keys(out)) counts[k.split('/')[0]] = (counts[k.split('/')[0]] ?? 0) + 1;
  console.log(`Backup ${project} -> ${outFile}`, counts);
}

// Creates missing ingredients only; never overwrites live stock or prices.
async function seedIngredients(project, zeroStock) {
  const { docs, call } = await client(project);
  for (const [i, [id, name, category, price, stock]] of INGREDIENTS.entries()) {
    try {
      await call('PATCH', `${API}${docs}/ingredients/${id}?currentDocument.exists=false`, {
        fields: {
          name: str(name),
          category: str(category),
          price: int(price),
          stock: int(zeroStock ? 0 : stock),
          sortOrder: int(i),
        },
      });
      console.log(`  created ingredients/${id}`);
    } catch (e) {
      // Only "document exists" is skipped; any other 400 is a real error.
      if (!/ALREADY_EXISTS|FAILED_PRECONDITION/.test(e.message)) throw e;
      console.log(`  kept    ingredients/${id} (already exists)`);
    }
  }
}

async function setAdmin(project, uid, role = 'staff') {
  const { docs, call } = await client(project);
  const url = `${API}${docs}/admins/${uid}`;
  await call('PATCH', url, { fields: { role: str(role), addedAt: { timestampValue: new Date().toISOString() } } });
  const got = await call('GET', url);
  console.log(`admins/${uid}`, JSON.stringify(got.fields));
}

async function removeAdmin(project, uid) {
  const { docs, call } = await client(project);
  await call('DELETE', `${API}${docs}/admins/${uid}`);
  console.log(`removed admins/${uid}`);
}

const [cmd, project, ...rest] = process.argv.slice(2);
const tasks = {
  backup: () => backup(project, rest[0]),
  'seed-ingredients': () => seedIngredients(project, rest.includes('--zero-stock')),
  'set-admin': () => setAdmin(project, rest[0], rest[1]),
  'remove-admin': () => removeAdmin(project, rest[0]),
};
if (!tasks[cmd] || !project) {
  console.error('Usage: see the header of scripts/firebase-admin.cjs');
  process.exit(2);
}
tasks[cmd]().catch((e) => {
  console.error(e.message);
  process.exit(1);
});
