const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const { parseHTML } = require('./dom-runtime/node_modules/linkedom');

const root = path.resolve(__dirname, '..');
const html = fs.readFileSync(path.join(root, '小说创作工作台.html'), 'utf8');
const source = fs.readFileSync(path.join(root, '小说创作工作台.js'), 'utf8');
const { window } = parseHTML(html);
const document = window.document;
Object.defineProperty(window.HTMLSelectElement.prototype, 'value', {
  get() { return this.querySelector('option[selected]')?.value || this.querySelector('option')?.value || ''; },
  set(value) { this.querySelectorAll('option').forEach(option => option.toggleAttribute('selected', option.value === String(value))); }
});
Object.defineProperty(window.HTMLInputElement.prototype, 'checked', {
  get() { return this.hasAttribute('checked'); },
  set(value) { this.toggleAttribute('checked', !!value); }
});
window.HTMLElement.prototype.focus = function () {};
window.HTMLElement.prototype.scrollIntoView = function () {};
window.getSelection = () => null;
window.innerWidth = 1440;
const storage = new Map();
const ctx = { window, document, console, navigator: { clipboard: { writeText: async () => {} } }, localStorage: { getItem: key => storage.get(key) || null, setItem: (key, value) => storage.set(key, value) }, setTimeout: () => 1, clearTimeout: () => {} };
const hooks = 'globalThis.qa={project,render,addTimelineEvent,relationSnapshot,relationshipEvents,contextTextForCharacter,contextTextForLore,eventSubjectIds,loreReferenceReason,setProject:id=>{projectId=id;render();},setTab:value=>{moduleId="setting";settingTab=value;render();}};})();';
vm.runInNewContext(source.replace(/\}\)\(\);\s*$/, hooks), ctx);
const qa = ctx.qa;
const get = selector => { const element = document.querySelector(selector); assert.ok(element, `Missing ${selector}`); return element; };
const all = selector => Array.from(document.querySelectorAll(selector));
const click = selector => { const element = get(selector), event = new window.Event('click', { bubbles: true, cancelable: true }); if (element.namespaceURI === 'http://www.w3.org/2000/svg' && typeof element.onclick === 'function') element.onclick(event); else element.dispatchEvent(event); };
qa.setTab('relationships');
const project = qa.project();

assert.ok(get('.rg-canvas'));
assert.equal(all('.rg-node.character').length, project.chars.length);
assert.equal(all('.rg-node.lore').length, project.lore.length);
assert.ok(all('.rg-edge').length > 0);
assert.equal(all('.rg-catalog button').length, project.relations.length);
assert.equal(all('.rg-time-point').length, qa.relationshipEvents().length + 2);
assert.ok(all('.rg-time-point').every(button => button.dataset.networkPoint === 'start' || button.dataset.networkPoint === 'latest' || qa.relationshipEvents().some(event => event.id === button.dataset.networkPoint)));
assert.equal(all('.rg-edge[data-select-relation="demo-rel-senior"]').length, 0);
click('.rg-catalog [data-select-relation="demo-rel-senior"]');
assert.ok(get('.rg-current').textContent.includes('已结束'));
assert.ok(get('.rg-catalog [data-select-relation="demo-rel-senior"].active'));
const rupture = qa.relationshipEvents().find(event => event.title === '断剑崖师兄弟决裂');
click(`[data-network-point="${rupture.id}"]`);
assert.equal(all('.rg-edge[data-select-relation="demo-rel-senior"]').length, 1);
click('[data-network-point="latest"]');
assert.equal(all('.rg-edge[data-select-relation="demo-rel-senior"]').length, 0);

click('[data-network-point="start"]');
assert.equal(all('.rg-edge[data-select-relation="demo-rel-lz-sect"]').length, 0);
assert.equal(all('.rg-catalog [data-select-relation="demo-rel-lz-sect"]').length, 1);
click('[data-network-point="demo-rel-event-join"]');
assert.equal(all('.rg-edge[data-select-relation="demo-rel-lz-sect"]').length, 1);
click('[data-network-side="before"]');
assert.equal(all('.rg-edge[data-select-relation="demo-rel-lz-sect"]').length, 0);
click('[data-network-side="after"]');
assert.equal(all('.rg-edge[data-select-relation="demo-rel-lz-sect"]').length, 1);

click('[data-select-relation="demo-rel-lz-sect"]');
assert.ok(get('.rg-current').textContent.includes('林昭正式入宗'));
assert.ok(get('[data-network-source="demo-rel-event-join"]'));
click('[data-graph-node="lore:demo-lore-sect"]');
assert.ok(get('.rg-inspector').textContent.includes('世界设定'));
assert.ok(get('[data-network-open-entity="lore:demo-lore-sect"]'));
click('[data-network-open-entity="lore:demo-lore-sect"]');
assert.ok(get('[data-open-network-node="lore:demo-lore-sect"]'));
click('[data-open-network-node="lore:demo-lore-sect"]');
assert.ok(get('.rg-node.lore.selected'));

const beforeEvents = qa.relationshipEvents().length;
get('[data-network-from]').value = 'character:demo-ssy';
get('[data-network-to]').value = 'lore:demo-lore-guixu';
get('[data-network-label]').value = '采药许可';
get('[data-network-initial-active]').checked = false;
click('[data-create-network-relation]');
const created = project.relations.find(relation => relation.label === '采药许可');
assert.ok(created);
assert.equal(created.fromType, 'character');
assert.equal(created.toType, 'lore');
assert.equal(created.initialActive, false);
assert.equal(qa.relationshipEvents().length, beforeEvents);
assert.equal(all(`.rg-edge[data-select-relation="${created.id}"]`).length, 0);
assert.equal(all(`.rg-catalog [data-select-relation="${created.id}"]`).length, 1);

const chapter = project.chapters[4];
const event = qa.addTimelineEvent(chapter.id, { sceneId: chapter.scenes[0].id, beatId: chapter.scenes[0].beats[0].id, title: '苏疏影获准入境', effects: [{ type: 'relation', relationId: created.id, operation: 'start', state: '获准入境' }] });
qa.render();
click(`[data-network-point="${event.id}"]`);
assert.equal(all(`.rg-edge[data-select-relation="${created.id}"]`).length, 1);
click('[data-network-side="before"]');
assert.equal(all(`.rg-edge[data-select-relation="${created.id}"]`).length, 0);
click('[data-network-side="after"]');
assert.equal(all(`.rg-edge[data-select-relation="${created.id}"]`).length, 1);
assert.ok(qa.contextTextForCharacter(project.chars[2], { chapterId: chapter.id, sceneId: '', side: 'after', order: Infinity }).includes('归墟秘境：采药许可'));
assert.ok(qa.contextTextForLore(project.lore[0], { chapterId: chapter.id, sceneId: '', side: 'after', order: Infinity }).includes('苏疏影：采药许可'));
assert.equal(qa.eventSubjectIds(event).includes('demo-lore-guixu'), false);
assert.ok(qa.loreReferenceReason('demo-lore-guixu'));
qa.setProject('b1');
qa.setTab('relationships');
assert.ok(qa.project().relations.every(relation => relation.fromType === 'character' && relation.toType === 'character'));
assert.equal(all('.rg-node').length, qa.project().chars.length + qa.project().lore.length);
console.log('关系图、混合端点、前后状态、来源和入口验证通过');
