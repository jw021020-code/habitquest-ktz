import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const catalogPath = path.join(__dirname, '../src/lib/game/pets-catalog.json');
const outPath = path.join(__dirname, '../supabase/migrations/release_v3_3_0_pets_catalog.sql');

const catalog = JSON.parse(fs.readFileSync(catalogPath, 'utf8'));
const esc = (v) => (v === null || v === undefined ? 'null' : `'${String(v).replace(/'/g, "''")}'`);

const lines = [
  '-- HabitQuest KTZ v3.3.0 — Enriquecimento do Catálogo de 1.248 Mascotes',
  'alter table public.game_pet_catalog',
  '  add column if not exists category text,',
  '  add column if not exists species text,',
  '  add column if not exists potion text,',
  '  add column if not exists rarity text,',
  '  add column if not exists primary_attr text,',
  '  add column if not exists secondary_attr text,',
  '  add column if not exists bonus_type text,',
  '  add column if not exists passive_id text;',
  '',
  'insert into public.game_pet_catalog (id, name, category, species, potion, rarity, primary_attr, secondary_attr, bonus_type, passive_id)',
  'values',
];

const values = catalog.map(
  (p) =>
    `  (${esc(p.id)}, ${esc(p.name)}, ${esc(p.category)}, ${esc(p.species)}, ${esc(p.potion)}, ${esc(p.rarity)}, ${esc(p.primaryAttr)}, ${esc(p.secondaryAttr)}, ${esc(p.bonusType)}, ${esc(p.passiveId)})`
);

lines.push(values.join(',\n'));
lines.push('on conflict (id) do update set');
lines.push('  name = excluded.name,');
lines.push('  category = excluded.category,');
lines.push('  species = excluded.species,');
lines.push('  potion = excluded.potion,');
lines.push('  rarity = excluded.rarity,');
lines.push('  primary_attr = excluded.primary_attr,');
lines.push('  secondary_attr = excluded.secondary_attr,');
lines.push('  bonus_type = excluded.bonus_type,');
lines.push('  passive_id = excluded.passive_id;');
lines.push('');

fs.writeFileSync(outPath, lines.join('\n'), 'utf8');
console.log(`Gerado ${outPath} com ${catalog.length} mascotes.`);
