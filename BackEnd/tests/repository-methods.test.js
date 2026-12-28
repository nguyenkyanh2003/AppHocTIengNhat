import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import test from 'node:test';

const MODULES_DIR = new URL('../src/modules/', import.meta.url);

/**
 * Test service dùng repository giả, nên giả có mà thật không có thì mọi test vẫn xanh còn API
 * trả 500 (đã xảy ra với chi tiết từ vựng khi chuyển sang MySQL). Ở đây đọc mã nguồn: tên nào
 * trỏ tới một repository thật thì mọi hàm gọi qua tên đó phải có thật.
 */
const repositoryAliases = (source) => {
  const imports = new Map();
  for (const [, names, from] of source.matchAll(/import \{([^}]+)\} from '([^']*repository\.js)'/g)) {
    for (const entry of names.split(',')) {
      const [exported, local = exported] = entry.trim().split(' as ');
      if (local.endsWith('Repository') && !local.startsWith('create')) imports.set(local, { exported, from });
    }
  }
  const aliases = new Map([...imports].map(([name, target]) => [name, target]));
  // `repository = xRepository`, `lessonRepository: repository`, `{ srs: cards = srsRepository }`
  for (const [, field, renamed, target] of source.matchAll(/(\w+)(?::\s*(\w+))?\s*=\s*(\w+Repository)\b/g)) {
    if (imports.has(target)) aliases.set(renamed ?? field, imports.get(target));
  }
  for (const [, target, renamed] of source.matchAll(/(\w+Repository):\s*(\w+)/g)) {
    if (imports.has(target)) aliases.set(renamed, imports.get(target));
  }
  return aliases;
};

test('service chỉ gọi những hàm mà repository thật có', async () => {
  const missing = [];
  let checked = 0;
  for (const moduleName of readdirSync(MODULES_DIR)) {
    const dir = new URL(`${moduleName}/`, MODULES_DIR);
    for (const file of readdirSync(dir).filter((name) => name.endsWith('.js') && !name.includes('.repository.'))) {
      const source = readFileSync(new URL(file, dir), 'utf8');
      for (const [alias, { exported, from }] of repositoryAliases(source)) {
        const repository = (await import(new URL(from, new URL(file, dir))))[exported];
        for (const [, method] of source.matchAll(new RegExp(`(?<![\\w.])${alias}\\s*\\.(\\w+)\\(`, 'g'))) {
          checked += 1;
          if (typeof repository?.[method] !== 'function') missing.push(`${moduleName}/${file}: ${alias}.${method}()`);
        }
      }
    }
  }
  assert.ok(checked > 200, `chỉ thấy ${checked} lời gọi: cách đọc mã nguồn đã hỏng`);
  assert.deepEqual(missing, []);
});
