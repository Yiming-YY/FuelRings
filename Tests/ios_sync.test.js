// Run with node --test Tests/ios_sync.test.js. No iCloud or provider access.
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const source = fs.readFileSync(require.resolve("../extras/ios-scriptable/FuelRings.js"), "utf8");

const primary = "/docs/fuelrings_snapshot.json";
const secondary = "/bookmark/snapshot.json";
const now = new Date(2026, 0, 1, 12).getTime(); // Local noon keeps same-day cases away from midnight.
function snapshot(name, minutesAgo = 0) {
  return JSON.stringify({
    schemaVersion: 1, fetchedAt: new Date(now - minutesAgo * 60000).toISOString(),
    providers: [{ id: "codex", name, windows: [] }], backgroundMode: "dark",
  });
}

async function render(files, family = "medium", options = {}) {
  const labels = [];
  const images = [];
  const texts = [];
  const local = options.local || {};
  const localFM = {
    documentsDirectory: () => "/local",
    joinPath: (dir, file) => dir + "/" + file,
    fileExists: path => Object.hasOwn(local, path),
    readString: path => local[path],
    writeString: (path, value) => { if (options.readOnly) throw Error("storage full"); local[path] = value; },
  };
  const fm = {
    documentsDirectory: () => "/docs",
    joinPath: (dir, file) => dir + "/" + file,
    bookmarkExists: () => true,
    bookmarkedPath: () => "/bookmark",
    fileExists: path => Object.hasOwn(files, path),
    downloadFileFromiCloud: async () => { if (options.offline) throw Error("offline"); return options.download?.(); },
    readString: path => files[path],
  };
  // Ignore drawing, but capture the text and refresh request sent to Scriptable.
  const noop = () => ({});
  const drawing = new Proxy({}, { get: () => noop });
  class ListWidget {
    presentMedium() { widget = this; }
    presentSmall() { widget = this; }
    setPadding() {}
    addSpacer() {}
    addStack() { return this; }
    layoutHorizontally() {}
    layoutVertically() {}
    centerAlignContent() {}
    addImage() { const image = {}; images.push(image); return image; }
    addText(label) { labels.push(label); const text = {}; texts.push(text); return text; }
  }
  let widget;
  await vm.runInNewContext(`(async () => { ${source} })()`, {
    Date: class extends Date { static now() { return now; } constructor(time = now) { super(time); } },
    config: { runsInWidget: !options.onPreview, widgetFamily: family }, args: {},
    Timer: { schedule(ms, repeats, callback) {
      const id = setImmediate(() => { options.onTimer?.(ms); callback(); });
      return { invalidate: () => clearImmediate(id) };
    } },
    Alert: class {
      addAction() {}
      addCancelAction() {}
      async presentSheet() { options.onPreview(); return family === "small" ? 2 : 1; }
    },
    FileManager: { iCloud: () => { if (options.noCloud) throw Error("unavailable"); return fm; }, local: () => localFM },
    Device: { language: () => "en", isUsingDarkAppearance: () => { throw Error("unsupported in widgets"); } },
    ListWidget, Font: drawing, Color: class {
      constructor(hex, alpha) { this.hex = hex; this.alpha = alpha; }
      static white() { return new this("#FFFFFF"); }
      static dynamic(light, dark) { return { light, dark }; }
    },
    DrawContext: class { constructor() { return drawing; } },
    Point: class {}, Size: class { constructor(width, height) { this.width = width; this.height = height; } },
    Path: class { constructor() { return drawing; } },
    Rect: class {}, LinearGradient: class {},
    Script: { setWidget: value => { widget = value; }, complete() {} },
  });
  return { labels, images, texts, widget, delay: widget.refreshAfterDate?.getTime() - now };
}

test("a fresher bookmark wins over an older Scriptable copy", async () => {
  const view = await render({ [primary]: snapshot("old", 20), [secondary]: snapshot("new") });
  assert.ok(view.labels.includes("new"));
});

test("a corrupt or undated copy cannot mask a working snapshot", async () => {
  for (const broken of ["{", '{"providers":[],"fetchedAt":"bad"}']) {
    const view = await render({ [primary]: broken, [secondary]: snapshot("valid") });
    assert.ok(view.labels.includes("valid"));
  }
});

test("offline reads still use the newest available local data", async () => {
  const view = await render({ [primary]: snapshot("cached"), [secondary]: snapshot("old", 10) }, "small", { offline: true });
  assert.ok(view.labels.includes("cached"));
});

for (const family of ["small", "medium"]) {
  test(family + " requests a refresh in five minutes", async () => {
    assert.equal((await render({ [primary]: snapshot("fresh") }, family)).delay, 300000);
  });
}

test("a missing snapshot also schedules a retry", async () => {
  assert.equal((await render({})).delay, 300000);
});

test("a snapshot arriving during the short retry appears on the same render", async () => {
  const files = {};
  const view = await render(files, "small", {
    onTimer(ms) { if (ms === 1200) files[primary] = snapshot("arrived"); },
  });
  assert.ok(view.labels.includes("arrived"));
});

test("a stalled download does not hide an available local file", async () => {
  const view = await render({ [primary]: snapshot("local") }, "medium", {
    download: () => new Promise(() => {}),
  });
  assert.ok(view.labels.includes("local"));
});

for (const family of ["small", "medium"]) {
  test(family + " preview re-reads after the menu opens", async () => {
    const files = { [primary]: snapshot("old", 10) };
    const view = await render(files, family, {
      onPreview() { files[primary] = snapshot("new"); },
    });
    assert.ok(view.labels.includes("new"));
  });
}

test("an old local copy is checked again while iCloud catches up", async () => {
  const files = { [primary]: snapshot("old", 10) };
  const view = await render(files, "medium", {
    onTimer(ms) { if (ms === 1200) files[primary] = snapshot("arrived"); },
  });
  assert.ok(view.labels.includes("arrived"));
});

test("a preview does not go backwards when a file is being replaced", async () => {
  const files = { [primary]: snapshot("recent"), [secondary]: snapshot("older", 45) };
  const view = await render(files, "small", {
    onPreview() { delete files[primary]; },
  });
  assert.ok(view.labels.includes("recent"));
});

for (const [language, blocked, period] of [
  ["zh-Hans", "周限已尽", "7天"], ["en", "Weekly 0%", "7d"], ["ja", "週次上限", "週間"],
]) {
  test(language + " hides blocked percentages and keeps the weekly reset in both sizes", async () => {
    const reset = new Date(now + 3 * 86400000);
    reset.setHours(13, 4, 0, 0);
    const data = {
      ...JSON.parse(snapshot("sample")), language, resetTimeDisplayMode: "weekday",
      providers: ["claude", "gemini", "codex"].map(id => ({
        id, name: id, windows: [
          { kind: "short", remainingPercent: 100, blockReason: "weeklyExhausted" },
          { kind: "long", remainingPercent: 0, resetAt: reset.toISOString() },
        ],
      })),
    };
    for (const family of ["small", "medium"]) {
      const { labels, images } = await render({ [primary]: JSON.stringify(data) }, family);
      const count = family === "small" ? 1 : 3;
      assert.equal(labels[0], "FuelRings");
      assert.equal(images.length, 1 + count);
      assert.equal(images[0].imageSize.width, 14);
      for (const ring of images.slice(1)) {
        // Each image has 2pt of transparent padding per edge.
        assert.equal(ring.imageSize.width - 4, family === "small" ? 75.8 : 69.1);
      }
      assert.ok(!labels.includes("●"));
      assert.ok(!labels.includes("100%"));
      for (const value of ["5h", blocked, period, "0%"]) {
        assert.equal(labels.filter(text => text === value).length, count);
      }
      assert.equal(labels.filter(text => text.endsWith(" 13:04")).length, count);
    }
  });
}

const at = minutes => new Date(now + minutes * 60000).toISOString();
const windowData = (kind, remainingPercent, minutes, extra = {}) => ({
  kind, remainingPercent, resetAt: minutes == null ? null : at(minutes), ...extra,
});
function mirror(minutes, windows, others = [], backgroundMode = "auto") {
  return { [primary]: JSON.stringify({
    schemaVersion: 1, language: "zh-Hans", fetchedAt: at(-minutes), backgroundMode,
    providers: [{ id: "codex", name: "Codex", windows }, ...others],
  }) };
}

test("auto uses dynamic text, logo and background without querying widget appearance", async () => {
  const view = await render(mirror(0, [windowData("short", 58, 90)]));
  for (const color of [view.widget.backgroundColor, view.images[0].tintColor, ...view.texts.map(t => t.textColor)]) {
    assert.ok(color.light && color.dark);
    assert.notEqual(color.light.hex, color.dark.hex);
  }
});

test("old readings survive until their own reset, with only one as-of timestamp", async () => {
  const { labels } = await render(mirror(72, [windowData("short", 31, 45), windowData("long", 67, 3000)]));
  assert.ok(labels.includes("31%") && labels.includes("67%") && labels.includes("· 45分"));
  assert.equal(labels.filter(s => s.includes("截至")).length, 1);
  assert.ok(!labels.some(s => s.includes("较久未同步")));
});

test("reset and 24h boundaries expire only the affected windows", async () => {
  for (const [age, reset] of [[15, 0], [1440, null]]) {
    const { labels } = await render(mirror(age, [windowData("short", 77, reset), windowData("long", 62, 2400)]));
    assert.ok(labels.includes("待同步") && labels.includes("62%"));
    assert.ok(!labels.includes("77%") && !labels.includes("100%"));
  }
});

test("yesterday and older snapshots retain an unambiguous day", async () => {
  const windows = [windowData("long", 30, 5000)];
  assert.ok((await render(mirror(1440, windows))).labels.some(s => s.includes("昨天")));
  assert.ok((await render(mirror(2880, windows), "small")).labels.some(s => /\d+\/\d+ /.test(s)));
});

test("phone cache survives a missing file, offline iCloud, and an older replacement", async () => {
  const local = {};
  await render(mirror(10, [windowData("short", 52, 20)]), "medium", { local });
  for (const files of [{}, { [primary]: "{" }, mirror(40, [windowData("short", 90, 90)])]) {
    const view = await render(files, "small", { local });
    assert.ok(view.labels.includes("52%") && !view.labels.includes("90%"));
  }
  assert.ok((await render({}, "medium", { local, noCloud: true })).labels.includes("52%"));
});

test("independent provider fallback preserves the original time and recovers", async () => {
  const local = {};
  await render(mirror(72, [windowData("short", 52, 200)]), "medium", { local });
  const other = { id: "gemini", name: "Gemini", windows: [windowData("short", 81, 95)] };
  const view = await render(mirror(0, [windowData("short", null, null)], [other]), "medium", { local });
  assert.ok(view.labels.includes("52%") && view.labels.includes("81%"));
  assert.ok(view.labels.some(s => s.includes("Codex") && s.includes(":")));
  const fresh = await render(mirror(0, [windowData("short", 47, 97)]), "medium", { local });
  assert.ok(fresh.labels.includes("47%") && !fresh.labels.includes("52%"));
  assert.ok(!(await render({}, "medium", { local })).labels.includes("Gemini"));
});

test("weekly reset cannot unlock an old full short reading", async () => {
  const short = windowData("short", 100, 60, { blockReason: "weeklyExhausted" });
  const { labels } = await render(mirror(45, [short, windowData("long", 0, -1)]));
  assert.ok(labels.includes("待同步") && !labels.includes("100%") && !labels.includes("周限已尽"));
});

test("an imminent reset or stale boundary shortens the requested refresh delay", async () => {
  assert.equal((await render(mirror(5, [windowData("short", 41, 2)]))).delay, 120000);
  assert.equal((await render(mirror(29, [windowData("short", 41, 45)]))).delay, 60000);
});

test("a corrupt or unwritable cache cannot hide new readings, and private fields stay out", async () => {
  const local = { "/local/fuelrings_last_readings.json": "{" };
  const files = mirror(0, [windowData("short", 32, 50, { extra: "not-for-cache" })]);
  const view = await render(files, "medium", { local, readOnly: true });
  assert.ok(view.labels.includes("32%"));
  await render(files, "medium", { local });
  assert.ok(!JSON.stringify(local).includes("not-for-cache"));
  assert.ok((await render({}, "medium", { local })).labels.includes("32%"));
});

test("the last confirmed week still blocks a fresh short reading when the week fails", async () => {
  const local = {};
  const blocked = windowData("short", 100, 60, { blockReason: "weeklyExhausted" });
  await render(mirror(10, [blocked, windowData("long", 0, 540)]), "small", { local });
  const view = await render(mirror(0, [windowData("short", 100, 300), windowData("long", null)]), "small", { local });
  assert.ok(view.labels.includes("周限已尽") && !view.labels.includes("100%"));
});

test("a new account restriction never restores a cached percentage", async () => {
  const local = {};
  await render(mirror(8, [windowData("short", 84, 110)]), "medium", { local });
  const view = await render(mirror(0, [windowData("short", null, null, { blockReason: "accountRestricted" })]), "medium", { local });
  assert.ok(view.labels.includes("已受限") && !view.labels.includes("84%"));
});
