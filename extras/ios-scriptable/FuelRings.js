// FuelRings iOS Widget for Scriptable
// Reads sanitized iCloud snapshot mirrored by the FuelRings macOS app.
// Medium widget: 1-3 providers with concentric rings.
// Small widget: 1 provider (Parameter examples: claude | gemini, #2B4560 | codex, slate).
// Run directly inside Scriptable app to pick an independent iPhone background theme.

const DEFAULT_THEME_HEX = "#2E3B4D";
const REFRESH_INTERVAL_MS = 5 * 60 * 1000;
const STALE_MS = 30 * 60 * 1000;
const UNKNOWN_RESET_MS = 24 * 60 * 60 * 1000;
const SCRIPTABLE_FILE = "fuelrings_snapshot.json";
const ICLOUD_DRIVE_FOLDER = "FuelRings";
const ICLOUD_DRIVE_FILE = "snapshot.json";
const IOS_CACHE_FILE = "fuelrings_last_readings.json";
// Keep only display fields, even if a bookmarked file contains extra metadata.
const CACHE_FIELDS = [
  "schemaVersion", "fetchedAt", "language", "resetTimeDisplayMode", "backgroundMode",
  "customColorHex", "customHue", "customSaturation", "customBrightness", "providers",
  "id", "name", "windows", "kind", "label", "percentageText", "remainingPercent",
  "lastSuccessAt", "resetAt", "blockReason", "cached",
];
const IOS_THEME_FILE = "fuelrings_ios_theme.json";

const IOS_THEME_PRESETS = [
  { id: "weatherSlate", aliases: ["weatherslate", "slate"], hex: "#2E3B4D", hue: 0.6, sat: 0.4, bri: 0.3 },
  { id: "softCharcoal", aliases: ["softcharcoal", "charcoal", "gray"], hex: "#38363D", hue: 0.78, sat: 0.1, bri: 0.24 },
  { id: "sunsetPlum", aliases: ["sunsetplum", "plum"], hex: "#612E48", hue: 0.92, sat: 0.52, bri: 0.38 },
  { id: "midnightViolet", aliases: ["midnightviolet", "violet", "purple"], hex: "#391E42", hue: 0.73, sat: 0.54, bri: 0.26 },
  { id: "pineTeal", aliases: ["pineteal", "teal", "green"], hex: "#1F4742", hue: 0.48, sat: 0.56, bri: 0.28 },
  { id: "amberDusk", aliases: ["amberdusk", "amber"], hex: "#573B27", hue: 0.07, sat: 0.55, bri: 0.34 },
];

const STRINGS = {
  "zh-Hans": {
    sync: "同步",
    asOf: "截至",
    yesterday: "昨天",
    soon: "即将重置",
    weeklyExhausted: "周限已尽",
    accountRestricted: "已受限",
    full: "满额",
    waitSync: "待同步",
    noData: "无数据",
    missingTitle: "未找到 FuelRings 数据",
    missingBody: "请在 Mac 端开启「设置 → iCloud 同步」，并等待 iCloud 完成首次同步。",
    weekdays: ["周日", "周一", "周二", "周三", "周四", "周五", "周六"],
    minutes: (m) => `${m}分`,
    hours: (h, m) => (m === 0 ? `${h}时` : `${h}时${m}分`),
    days: (d, h) => (h === 0 ? `${d}天` : `${d}天${h}时`),
    longLabel: "7天",
    menuTitle: "FuelRings iOS 小组件",
    menuSubtitle: "当前手机背景：",
    menuPickTheme: "更改手机专属背景颜色",
    menuPreviewMedium: "预览中号小组件",
    menuPreviewSmall: "预览小号小组件",
    menuCancel: "取消",
    themeSheetTitle: "选择手机小组件背景",
    themeSheetMessage: "仅影响 iPhone 上的 FuelRings 小组件，不影响 Mac 端外观。",
    themeFollowMac: "跟随 Mac 端设置",
    themeAuto: "自动深浅色",
    themeLight: "纯白浅色",
    themeDark: "纯黑深色",
    themeCustomHex: "自定义 #HEX 颜色...",
    hexPromptTitle: "输入背景颜色 (#HEX)",
    hexPromptMessage: "例如 #2B4560（深灰蓝）或 #1E293B（暗石板蓝）",
    hexSave: "保存",
    hexInvalid: "色号格式无效，请输入 6 位十六进制颜色如 #2B4560。",
    presetNames: {
      weatherSlate: "深蓝天气",
      softCharcoal: "柔和石墨",
      sunsetPlum: "暮光玻璃",
      midnightViolet: "极夜深紫",
      pineTeal: "松石青绿",
      amberDusk: "暖琥珀棕",
    },
  },
  en: {
    sync: "Sync",
    asOf: "As of",
    yesterday: "Yesterday",
    soon: "Soon",
    weeklyExhausted: "Weekly 0%",
    accountRestricted: "Limited",
    full: "Full",
    waitSync: "Pending",
    noData: "No data",
    missingTitle: "FuelRings Snapshot Missing",
    missingBody: "Enable Settings → iCloud Sync in the FuelRings macOS app and wait for iCloud Drive.",
    weekdays: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"],
    minutes: (m) => `${m}m`,
    hours: (h, m) => (m === 0 ? `${h}h` : `${h}h${m}m`),
    days: (d, h) => (h === 0 ? `${d}d` : `${d}d${h}h`),
    longLabel: "7d",
    menuTitle: "FuelRings iOS Widget",
    menuSubtitle: "Phone background: ",
    menuPickTheme: "Change iPhone Background",
    menuPreviewMedium: "Preview Medium Widget",
    menuPreviewSmall: "Preview Small Widget",
    menuCancel: "Cancel",
    themeSheetTitle: "iPhone Widget Background",
    themeSheetMessage: "Applies to iPhone widgets only without changing Mac settings.",
    themeFollowMac: "Follow Mac Appearance",
    themeAuto: "Auto (Light / Dark)",
    themeLight: "Light",
    themeDark: "Dark",
    themeCustomHex: "Custom #HEX Color...",
    hexPromptTitle: "Enter Background #HEX",
    hexPromptMessage: "Example: #2B4560 or #1E293B",
    hexSave: "Save",
    hexInvalid: "Invalid hex color. Please enter 6 hex digits such as #2B4560.",
    presetNames: {
      weatherSlate: "Weather Slate",
      softCharcoal: "Soft Charcoal",
      sunsetPlum: "Twilight Plum",
      midnightViolet: "Midnight Violet",
      pineTeal: "Pine Teal",
      amberDusk: "Amber Dusk",
    },
  },
  ja: {
    sync: "同期",
    asOf: "時点",
    yesterday: "昨日",
    soon: "まもなく",
    weeklyExhausted: "週次上限",
    accountRestricted: "制限中",
    full: "満額",
    waitSync: "同期待ち",
    noData: "データなし",
    missingTitle: "FuelRings データ未検出",
    missingBody: "Mac 版の「設定 → iCloud 同期」を有効にして iCloud Drive の同期待ちをしてください。",
    weekdays: ["日", "月", "火", "水", "木", "金", "土"],
    minutes: (m) => `${m}分`,
    hours: (h, m) => (m === 0 ? `${h}時間` : `${h}時間${m}分`),
    days: (d, h) => (h === 0 ? `${d}日` : `${d}日${h}時間`),
    longLabel: "週間",
    menuTitle: "FuelRings iOS ウィジェット",
    menuSubtitle: "iPhone 背景設定: ",
    menuPickTheme: "iPhone 専用の背景色を変更",
    menuPreviewMedium: "中サイズをプレビュー",
    menuPreviewSmall: "小サイズをプレビュー",
    menuCancel: "キャンセル",
    themeSheetTitle: "iPhone ウィジェットの背景",
    themeSheetMessage: "iPhone 側のウィジェットのみ変更され、Mac 側の設定には影響しません。",
    themeFollowMac: "Mac の設定に合わせる",
    themeAuto: "自動（ライト／ダーク）",
    themeLight: "ライト",
    themeDark: "ダーク",
    themeCustomHex: "カスタム #HEX カラー...",
    hexPromptTitle: "背景カラー (#HEX) を入力",
    hexPromptMessage: "例: #2B4560 または #1E293B",
    hexSave: "保存",
    hexInvalid: "カラーコードが無効です。#2B4560 のような 6 桁の HEX を入力してください。",
    presetNames: {
      weatherSlate: "スレートブルー",
      softCharcoal: "チャコール",
      sunsetPlum: "トワイライト",
      midnightViolet: "ミッドナイト",
      pineTeal: "パインティール",
      amberDusk: "アンバーダスク",
    },
  },
};

const PALETTES = {
  claude: {
    dark: {
      start: [0.84, 0.22, 0.16],
      mid: [0.97, 0.44, 0.24],
      end: [1.0, 0.74, 0.36],
      numberHi: "#FF8A4D",
      numberSec: "#F56B3D",
      track: "#401A14",
      customTint: [0.96, 0.42, 0.24],
      lowWarn: "#FF8F6B",
    },
    light: {
      start: [0.8, 0.18, 0.13],
      mid: [0.95, 0.39, 0.19],
      end: [1.0, 0.65, 0.24],
      numberHi: "#E03D21",
      numberSec: "#C7331F",
      track: "#FAE6DE",
      customTint: [0.96, 0.42, 0.24],
      lowWarn: "#E03824",
    },
  },
  gemini: {
    dark: {
      start: [0.07, 0.22, 0.76],
      mid: [0.2, 0.52, 1.0],
      end: [0.56, 0.88, 1.0],
      numberHi: "#61C7FF",
      numberSec: "#479EFF",
      track: "#14294D",
      customTint: [0.24, 0.56, 1.0],
      lowWarn: "#FF8F6B",
    },
    light: {
      start: [0.06, 0.2, 0.72],
      mid: [0.16, 0.46, 0.96],
      end: [0.42, 0.78, 1.0],
      numberHi: "#216BF0",
      numberSec: "#1A57D6",
      track: "#E0EDFF",
      customTint: [0.24, 0.56, 1.0],
      lowWarn: "#E03824",
    },
  },
  codex: {
    dark: {
      start: [0.0, 0.5, 0.36],
      mid: [0.06, 0.82, 0.54],
      end: [0.32, 0.98, 0.78],
      numberHi: "#38F0AD",
      numberSec: "#1ACC8F",
      track: "#0F3824",
      customTint: [0.1, 0.82, 0.52],
      lowWarn: "#FF8F6B",
    },
    light: {
      start: [0.0, 0.45, 0.32],
      mid: [0.04, 0.72, 0.46],
      end: [0.18, 0.9, 0.66],
      numberHi: "#059966",
      numberSec: "#058057",
      track: "#DBF5E8",
      customTint: [0.1, 0.82, 0.52],
      lowWarn: "#E03824",
    },
  },
};

function clamp01(value) {
  return Math.max(0, Math.min(1, value));
}

function rgbToHex(r, g, b) {
  const byte = (v) =>
    Math.round(clamp01(v) * 255)
      .toString(16)
      .padStart(2, "0")
      .toUpperCase();
  return `#${byte(r)}${byte(g)}${byte(b)}`;
}

function hsbToRgb(h, s, b) {
  const hue = ((h % 1) + 1) % 1;
  const sat = clamp01(s);
  const bri = clamp01(b);
  const h6 = hue * 6;
  const sector = Math.floor(h6) % 6;
  const f = h6 - Math.floor(h6);
  const p = bri * (1 - sat);
  const q = bri * (1 - sat * f);
  const t = bri * (1 - sat * (1 - f));
  switch (sector) {
    case 0:
      return [bri, t, p];
    case 1:
      return [q, bri, p];
    case 2:
      return [p, bri, t];
    case 3:
      return [p, q, bri];
    case 4:
      return [t, p, bri];
    default:
      return [bri, p, q];
  }
}

function hsbColor(h, s, b, alpha = 1) {
  const [r, g, bl] = hsbToRgb(h, s, b);
  return new Color(rgbToHex(r, g, bl), alpha);
}

function lerpColor(rgbA, rgbB, t, alpha = 1) {
  const k = clamp01(t);
  return new Color(
    rgbToHex(
      rgbA[0] + (rgbB[0] - rgbA[0]) * k,
      rgbA[1] + (rgbB[1] - rgbA[1]) * k,
      rgbA[2] + (rgbB[2] - rgbA[2]) * k
    ),
    alpha
  );
}

function rgbColor(rgb, alpha = 1) {
  return new Color(rgbToHex(rgb[0], rgb[1], rgb[2]), alpha);
}

function validSnapshot(data) {
  return data && !data.isDemo && (data.schemaVersion == null || data.schemaVersion === 1) &&
    Number.isFinite(Date.parse(data.fetchedAt)) && Array.isArray(data.providers) &&
    data.providers.length > 0 && data.providers.every(p => p && typeof p.id === "string" &&
      Array.isArray(p.windows) && p.windows.every(win => win && ["short", "long"].includes(win.kind)));
}

function readPhoneCache() {
  try {
    const fm = FileManager.local();
    const path = fm.joinPath(fm.documentsDirectory(), IOS_CACHE_FILE);
    const saved = fm.fileExists(path) && JSON.parse(fm.readString(path));
    if (validSnapshot(saved)) return saved;
  } catch (_) {
    // iCloud may still be available when local storage is unavailable.
  }
  return null;
}

// Respect the Mac's current provider/window selection. Never advance a failed
// reading's clock just because another provider exported a newer snapshot.
function mergeReadings(snapshot, previous) {
  const providers = snapshot.providers.map(provider => {
    const prior = previous?.providers.find(p => p.id === provider.id);
    const windows = provider.windows.map(win => {
      const old = prior?.windows.find(item => item.kind === win.kind && item.id === win.id);
      const success = Number.isFinite(win.remainingPercent);
      const stamp = Number.isFinite(Date.parse(win.lastSuccessAt)) ? win.lastSuccessAt : snapshot.fetchedAt;
      if (Number.isFinite(old?.remainingPercent) && win.blockReason !== "accountRestricted" &&
          (!success || Date.parse(old.lastSuccessAt) > Date.parse(stamp))) {
        return { ...old, label: win.label || old.label, cached: true,
          blockReason: win.blockReason || old.blockReason };
      }
      return { ...win, lastSuccessAt: success ? stamp : null,
        cached: success && Date.parse(stamp) < Date.parse(snapshot.fetchedAt) };
    });
    const long = windows.find(win => win.kind === "long");
    const short = windows.find(win => win.kind === "short");
    if (short && long?.cached && long.remainingPercent === 0 &&
        prior?.windows.some(win => win.kind === "short" && win.blockReason === "weeklyExhausted")) {
      short.blockReason = "weeklyExhausted";
    }
    return { ...provider, windows };
  });
  return { ...snapshot, providers };
}

async function loadSnapshot({ menuOnly = false, previous = null } = {}) {
  const saved = readPhoneCache();
  const fallback = !previous || (saved && Date.parse(saved.fetchedAt) > Date.parse(previous.fetchedAt))
    ? saved : previous;
  let cloud;
  try {
    cloud = await readCloudSnapshot(menuOnly);
  } catch (_) {
    // FileManager.iCloud() itself may be unavailable.
  }
  if (!cloud || (fallback && Date.parse(cloud.fetchedAt) < Date.parse(fallback.fetchedAt))) {
    return fallback && { ...fallback, fromCache: true };
  }
  const snapshot = mergeReadings(cloud, fallback);
  if (!menuOnly) {
    try {
      const fm = FileManager.local();
      const path = fm.joinPath(fm.documentsDirectory(), IOS_CACHE_FILE);
      const data = JSON.stringify(snapshot, CACHE_FIELDS);
      if (data !== JSON.stringify(saved, CACHE_FIELDS)) fm.writeString(path, data);
    } catch (_) {
      // A cache error must not prevent a live reading from rendering.
    }
  }
  return snapshot;
}

async function readCloudSnapshot(menuOnly) {
  const fm = FileManager.iCloud();
  const docsDir = fm.documentsDirectory();
  const candidates = [
    fm.joinPath(docsDir, SCRIPTABLE_FILE),
    fm.joinPath(fm.joinPath(docsDir, ICLOUD_DRIVE_FOLDER), ICLOUD_DRIVE_FILE),
  ];

  try {
    if (fm.bookmarkExists("FuelRings")) {
      const bookmarked = fm.bookmarkedPath("FuelRings");
      if (bookmarked.endsWith(".json")) {
        candidates.push(bookmarked);
      } else {
        candidates.push(fm.joinPath(bookmarked, ICLOUD_DRIVE_FILE));
        candidates.push(fm.joinPath(bookmarked, SCRIPTABLE_FILE));
      }
    }
  } catch (_) {
    // An expired bookmark must not block the Scriptable folder.
  }

  const paths = [...new Set(candidates)];
  // The settings menu only needs the language. Don't make it wait for iCloud.
  if (menuOnly) return latestLocalSnapshot(fm, paths);

  await downloadSnapshots(fm, paths);
  const first = latestLocalSnapshot(fm, paths);
  if (first && Date.now() - Date.parse(first.fetchedAt) < REFRESH_INTERVAL_MS) return first;

  // Recheck once if iCloud is still delivering or replacing an old file.
  await new Promise(resolve => Timer.schedule(1200, false, resolve));
  await downloadSnapshots(fm, paths);
  return latestLocalSnapshot(fm, paths, first);
}

async function downloadSnapshots(fm, paths) {
  // A slow download should not block an already readable local copy.
  const downloads = paths.map(async path => {
    try {
      if (fm.fileExists(path)) await fm.downloadFileFromiCloud(path);
    } catch (_) {
      // Offline files may still be readable below.
    }
  });
  let timer;
  const timeout = new Promise(resolve => { timer = Timer.schedule(2500, false, resolve); });
  await Promise.race([Promise.all(downloads), timeout]);
  timer.invalidate();
}

function latestLocalSnapshot(fm, paths, previous = null) {
  let latest = previous;
  let latestTime = previous ? Date.parse(previous.fetchedAt) : -Infinity;
  for (const path of paths) {
    try {
      if (!fm.fileExists(path)) continue;
      const data = JSON.parse(fm.readString(path));
      if (!validSnapshot(data)) continue;
      const time = Date.parse(data.fetchedAt);
      if (time > latestTime || (time === latestTime && latest === previous)) {
        latest = data;
        latestTime = time;
      }
    } catch (_) {
      // Skip unavailable or incomplete files and try the next location.
    }
  }
  return latest;
}

function resolveStrings(snapshot) {
  if (snapshot && STRINGS[snapshot.language]) {
    return STRINGS[snapshot.language];
  }
  const sysLang = Device.language();
  if (sysLang.startsWith("zh")) return STRINGS["zh-Hans"];
  if (sysLang.startsWith("ja")) return STRINGS.ja;
  return STRINGS.en;
}

function isSameCalendarDay(a, b) {
  return (
    a.getFullYear() === b.getFullYear() &&
    a.getMonth() === b.getMonth() &&
    a.getDate() === b.getDate()
  );
}

function pad2(num) {
  return String(num).padStart(2, "0");
}

function asOfTime(date, now, l10n) {
  const time = `${pad2(date.getHours())}:${pad2(date.getMinutes())}`;
  if (isSameCalendarDay(date, now)) return time;
  const yesterday = new Date(now.getTime());
  yesterday.setDate(yesterday.getDate() - 1);
  const day = isSameCalendarDay(date, yesterday) ? l10n.yesterday : `${date.getMonth() + 1}/${date.getDate()}`;
  return `${day} ${time}`;
}

function expiryTime(win) {
  const reset = Date.parse(win.resetAt);
  return Number.isFinite(reset) ? reset : Date.parse(win.lastSuccessAt) + UNKNOWN_RESET_MS;
}

function displayProvider(provider, now, l10n) {
  const times = provider.windows.map(win => Date.parse(win.lastSuccessAt)).filter(Number.isFinite);
  const updated = times.length ? Math.min(...times) : null;
  const windows = provider.windows.map(win => {
    const expired = expiryTime(win) <= now.getTime();
    if (expired || !Number.isFinite(win.remainingPercent)) {
      return { ...win, remainingPercent: null, percentageText: null, resetAt: null,
        pending: true, subtitleOverride: l10n.waitSync, blockReason: expired ? null : win.blockReason };
    }
    return { ...win, subtitleOverride: win.cached ? null : win.subtitleOverride };
  });

  // A weekly reset cannot prove what is available in the short window.
  const short = windows.find(win => win.kind === "short");
  const long = windows.find(win => win.kind === "long");
  const blocked = provider.windows.some(win => win.kind === "short" && win.blockReason === "weeklyExhausted");
  if (short && blocked) {
    if (long?.remainingPercent === 0) {
      short.blockReason = "weeklyExhausted";
    } else {
      Object.assign(short, { blockReason: null, pending: true, remainingPercent: null,
        percentageText: null, resetAt: null, subtitleOverride: l10n.waitSync });
    }
  }
  return { ...provider, windows, updated, cached: windows.some(win => win.cached) };
}

function formatResetTiming(win, now, mode, l10n) {
  if (win.blockReason === "weeklyExhausted") return l10n.weeklyExhausted;
  if (win.blockReason === "accountRestricted") return l10n.accountRestricted;
  if (win.subtitleOverride && win.subtitleOverride.length > 0) return win.subtitleOverride;

  if (!win.resetAt) {
    if (win.remainingPercent === 100 && win.percentageText !== ">99%") return l10n.full;
    if (win.remainingPercent === null || win.remainingPercent === undefined) return l10n.waitSync;
    return "";
  }

  const resetDate = new Date(win.resetAt);
  if (Number.isNaN(resetDate.getTime())) return "";

  const deltaSec = Math.floor((resetDate.getTime() - now.getTime()) / 1000);
  if (deltaSec <= 0 || (mode === "countdown" && deltaSec <= 60)) {
    return l10n.soon;
  }

  if (mode === "countdown") {
    if (deltaSec < 3600) {
      return l10n.minutes(Math.floor(deltaSec / 60));
    }
    if (deltaSec < 86400) {
      const h = Math.floor(deltaSec / 3600);
      const m = Math.floor((deltaSec % 3600) / 60);
      return l10n.hours(h, m);
    }
    const d = Math.floor(deltaSec / 86400);
    const h = Math.floor((deltaSec % 86400) / 3600);
    return l10n.days(d, h);
  }

  const hhmm = `${pad2(resetDate.getHours())}:${pad2(resetDate.getMinutes())}`;
  if (isSameCalendarDay(resetDate, now)) {
    return hhmm;
  }
  if (mode === "weekday") {
    return `${l10n.weekdays[resetDate.getDay()]} ${hhmm}`;
  }
  return `${resetDate.getMonth() + 1}/${resetDate.getDate()} ${hhmm}`;
}

function resolveSurface(snapshot, localTheme, paramTheme) {
  const override = paramTheme || (localTheme && localTheme.mode !== "followMac" ? localTheme : null);
  const mode = override?.mode || snapshot?.backgroundMode || "custom";
  const isLightSurface = mode === "light";

  const hue = typeof override?.hue === "number" ? override.hue : typeof snapshot?.customHue === "number" ? snapshot.customHue : 0.6;
  const sat =
    typeof override?.saturation === "number"
      ? clamp01(override.saturation)
      : typeof snapshot?.customSaturation === "number"
        ? clamp01(snapshot.customSaturation)
        : 0.4;
  const bri =
    typeof override?.brightness === "number"
      ? Math.max(0.15, Math.min(0.48, override.brightness))
      : typeof snapshot?.customBrightness === "number"
        ? Math.max(0.15, Math.min(0.48, snapshot.customBrightness))
        : 0.3;
  const hex = override?.hex || snapshot?.customColorHex || DEFAULT_THEME_HEX;

  return {
    mode,
    isLightSurface,
    isCustom: mode === "custom",
    hue,
    sat,
    bri,
    hex,
  };
}

function hexToHsb(rawHex) {
  let cleaned = (rawHex || "").trim();
  if (cleaned.startsWith("#")) cleaned = cleaned.slice(1);
  if (!/^[0-9a-fA-F]{6}$/.test(cleaned)) return null;

  const r = parseInt(cleaned.slice(0, 2), 16) / 255;
  const g = parseInt(cleaned.slice(2, 4), 16) / 255;
  const b = parseInt(cleaned.slice(4, 6), 16) / 255;

  const maxC = Math.max(r, g, b);
  const minC = Math.min(r, g, b);
  const delta = maxC - minC;

  let h = 0;
  if (delta > 0.0001) {
    if (maxC === r) h = ((g - b) / delta) % 6;
    else if (maxC === g) h = (b - r) / delta + 2;
    else h = (r - g) / delta + 4;
    h /= 6;
    if (h < 0) h += 1;
  }
  const s = maxC > 0.0001 ? delta / maxC : 0;
  return {
    hex: `#${cleaned.toUpperCase()}`,
    hue: h,
    saturation: clamp01(s),
    brightness: Math.max(0.15, Math.min(0.48, maxC)),
  };
}

function loadLocalTheme() {
  try {
    const fm = FileManager.local();
    const path = fm.joinPath(fm.documentsDirectory(), IOS_THEME_FILE);
    if (!fm.fileExists(path)) return { mode: "followMac" };
    const parsed = JSON.parse(fm.readString(path));
    if (parsed && typeof parsed.mode === "string") return parsed;
  } catch (_) {
    // Fallback to followMac on corrupt local config.
  }
  return { mode: "followMac" };
}

function saveLocalTheme(themeConfig) {
  try {
    const fm = FileManager.local();
    const path = fm.joinPath(fm.documentsDirectory(), IOS_THEME_FILE);
    fm.writeString(path, JSON.stringify(themeConfig, null, 2));
  } catch (_) {
    // Ignore write failures in read-only contexts.
  }
}

function themeFromToken(rawToken) {
  let token = (rawToken || "").trim().toLowerCase();
  if (token.startsWith("theme=")) token = token.slice(6);
  if (token.startsWith("bg=")) token = token.slice(3);
  if (!token) return null;

  if (token === "mac" || token === "follow" || token === "followmac") {
    return { mode: "followMac" };
  }
  if (token === "auto" || token === "light" || token === "dark") {
    return { mode: token };
  }
  for (const preset of IOS_THEME_PRESETS) {
    if (preset.aliases.includes(token)) {
      return {
        mode: "custom",
        presetId: preset.id,
        hex: preset.hex,
        hue: preset.hue,
        saturation: preset.sat,
        brightness: preset.bri,
      };
    }
  }
  if (/^#?[0-9a-f]{6}$/i.test(token)) {
    const hsb = hexToHsb(token);
    if (hsb) {
      return {
        mode: "custom",
        hex: hsb.hex,
        hue: hsb.hue,
        saturation: hsb.saturation,
        brightness: hsb.brightness,
      };
    }
  }
  return null;
}

function parseWidgetParameter(rawParam) {
  const parts = (rawParam || "")
    .split(/[,\s，;；]+/)
    .map((s) => s.trim())
    .filter(Boolean);
  let providerID = null;
  let themeOverride = null;

  for (const part of parts) {
    let lower = part.toLowerCase();
    if (lower.startsWith("provider=")) lower = lower.slice(9);
    if (lower === "claude" || lower === "gemini" || lower === "codex") {
      providerID = lower;
      continue;
    }
    const parsedTheme = themeFromToken(part);
    if (parsedTheme) {
      themeOverride = parsedTheme;
    }
  }
  return { providerID, themeOverride };
}

function describeTheme(themeConfig, l10n) {
  if (!themeConfig || themeConfig.mode === "followMac") return l10n.themeFollowMac;
  if (themeConfig.mode === "auto") return l10n.themeAuto;
  if (themeConfig.mode === "light") return l10n.themeLight;
  if (themeConfig.mode === "dark") return l10n.themeDark;
  if (themeConfig.presetId && l10n.presetNames[themeConfig.presetId]) {
    return l10n.presetNames[themeConfig.presetId];
  }
  return themeConfig.hex || l10n.themeCustomHex;
}

function surfaceColor(surface, light, dark, darkAlpha = 1) {
  const day = new Color(light);
  const night = new Color(dark, darkAlpha);
  if (surface.mode === "auto") return Color.dynamic(day, night);
  return surface.isLightSurface ? day : night;
}

function applyBackground(widget, surface) {
  if (surface.mode === "light") {
    widget.backgroundColor = new Color("#FFFFFF");
    return;
  }
  if (surface.mode === "dark") {
    widget.backgroundColor = new Color("#1C1C1E");
    return;
  }
  if (surface.mode === "auto") {
    widget.backgroundColor = Color.dynamic(new Color("#FFFFFF"), new Color("#1C1C1E"));
    return;
  }

  const grad = new LinearGradient();
  grad.startPoint = new Point(0, 0);
  grad.endPoint = new Point(1, 1);
  const topLeading = hsbColor(surface.hue, Math.min(surface.sat * 0.92, 0.82), Math.min(surface.bri + 0.04, 0.5));
  const middle = hsbColor(
    (surface.hue + 0.045) % 1,
    Math.min(surface.sat * 1.08, 0.86),
    Math.min(surface.bri + 0.08, 0.52)
  );
  const bottomTrailing = hsbColor(surface.hue, Math.min(surface.sat * 1.02, 0.85), Math.max(surface.bri - 0.09, 0.1));
  grad.colors = [topLeading, middle, bottomTrailing];
  grad.locations = [0, 0.55, 1];
  widget.backgroundGradient = grad;
  widget.backgroundColor = new Color(surface.hex || DEFAULT_THEME_HEX);
}

function drawArcTrack(ctx, cx, cy, pathDiameter, strokeWidth, color) {
  const r = pathDiameter / 2;
  ctx.setStrokeColor(color);
  ctx.setLineWidth(strokeWidth);
  ctx.strokeEllipse(new Rect(cx - r, cy - r, pathDiameter, pathDiameter));
}

function drawGradientArc(ctx, cx, cy, pathDiameter, strokeWidth, fraction, palette, isOuter, cached) {
  const clamped = clamp01(fraction);
  if (clamped <= 0.004) return;

  const alpha = (isOuter ? 0.92 : 1.0) * (cached ? 0.72 : 1.0);
  const radius = pathDiameter / 2;
  const startColor = clamped < 0.12 ? palette.mid : palette.start;
  const midColor = palette.mid;
  const endColor = palette.end;

  const steps = Math.max(16, Math.round(clamped * 84));
  const totalAngle = clamped * Math.PI * 2;

  for (let i = 0; i <= steps; i++) {
    const progress = i / steps;
    const theta = -Math.PI / 2 + progress * totalAngle;
    const px = cx + Math.cos(theta) * radius;
    const py = cy + Math.sin(theta) * radius;

    let color;
    if (clamped < 0.12) {
      color = lerpColor(startColor, endColor, progress, alpha);
    } else if (progress < 0.48) {
      color = lerpColor(startColor, midColor, progress / 0.48, alpha);
    } else {
      color = lerpColor(midColor, endColor, (progress - 0.48) / 0.52, alpha);
    }

    if (i === steps && clamped > 0.9) {
      ctx.setFillColor(new Color("#000000", 0.28 * alpha));
      ctx.fillEllipse(new Rect(px - strokeWidth / 2, py - strokeWidth / 2 + 0.6, strokeWidth, strokeWidth));
    }

    ctx.setFillColor(color);
    ctx.fillEllipse(new Rect(px - strokeWidth / 2, py - strokeWidth / 2, strokeWidth, strokeWidth));
  }
}

function drawCenterGlyph(ctx, providerID, cx, cy, size, iconColor) {
  ctx.setFillColor(iconColor);
  ctx.setStrokeColor(iconColor);

  if (providerID === "claude") {
    const r = size * 0.46;
    const w = Math.max(1.2, size * 0.13);
    for (let i = 0; i < 4; i++) {
      const a = (i * Math.PI) / 4;
      const dx = Math.cos(a) * r;
      const dy = Math.sin(a) * r;
      const nx = (-Math.sin(a) * w) / 2;
      const ny = (Math.cos(a) * w) / 2;
      const p = new Path();
      p.move(new Point(cx - dx + nx, cy - dy + ny));
      p.addLine(new Point(cx - dx - nx, cy - dy - ny));
      p.addLine(new Point(cx + dx - nx, cy + dy - ny));
      p.addLine(new Point(cx + dx + nx, cy + dy + ny));
      p.closeSubpath();
      ctx.addPath(p);
      ctx.fillPath();
    }
    return;
  }

  if (providerID === "gemini") {
    const r = size * 0.48;
    const p = new Path();
    p.move(new Point(cx, cy - r));
    p.addQuadCurve(new Point(cx + r, cy), new Point(cx, cy));
    p.addQuadCurve(new Point(cx, cy + r), new Point(cx, cy));
    p.addQuadCurve(new Point(cx - r, cy), new Point(cx, cy));
    p.addQuadCurve(new Point(cx, cy - r), new Point(cx, cy));
    p.closeSubpath();
    ctx.addPath(p);
    ctx.fillPath();
    return;
  }

  // Codex: 3 tilted orbits + center dot
  const rx = size * 0.44;
  const ry = size * 0.21;
  ctx.setLineWidth(Math.max(1.0, size * 0.1));
  for (let k = 0; k < 3; k++) {
    const angle = (k * Math.PI) / 3;
    const cosA = Math.cos(angle);
    const sinA = Math.sin(angle);
    const p = new Path();
    const segs = 24;
    for (let i = 0; i <= segs; i++) {
      const t = (i / segs) * Math.PI * 2;
      const ex = Math.cos(t) * rx;
      const ey = Math.sin(t) * ry;
      const pt = new Point(cx + ex * cosA - ey * sinA, cy + ex * sinA + ey * cosA);
      if (i === 0) p.move(pt);
      else p.addLine(pt);
    }
    ctx.addPath(p);
    ctx.strokePath();
  }
  const dot = Math.max(2.2, size * 0.2);
  ctx.fillEllipse(new Rect(cx - dot / 2, cy - dot / 2, dot, dot));
}

function renderConcentricRingImage(provider, surface, metrics) {
  const canvasSize = metrics.outerPathDiameter + metrics.strokeWidth + 4;
  const cx = canvasSize / 2;
  const cy = canvasSize / 2;

  const ctx = new DrawContext();
  ctx.size = new Size(canvasSize, canvasSize);
  ctx.opaque = false;
  ctx.respectScreenScale = true;

  const paletteSet = PALETTES[provider.id] || PALETTES.claude;
  const palette = surface.isLightSurface ? paletteSet.light : paletteSet.dark;

  const windows = Array.isArray(provider.windows) ? provider.windows : [];
  const shortWin = windows.find((w) => w.kind === "short");
  const longWin = windows.find((w) => w.kind === "long");
  const singleWin = windows.length === 1 ? windows[0] : null;

  const trackColor = (dimmed, isOuter) => {
    // DrawContext produces a static image. Translucent tracks let the
    // dynamic background show through even before the next widget run.
    if (dimmed) return new Color("#888891", 0.32);
    if (surface.mode === "auto") return rgbColor(palette.customTint, isOuter ? 0.21 : 0.25);
    if (surface.isCustom) {
      return rgbColor(palette.customTint, isOuter ? 0.16 : 0.2);
    }
    return new Color(palette.track);
  };

  if (singleWin) {
    const stroke = metrics.strokeWidth + 1.8;
    const diameter = metrics.outerPathDiameter + metrics.strokeWidth - stroke;
    const isDimmed = Boolean(singleWin.blockReason || singleWin.pending);
    if (surface.isCustom && !isDimmed) {
      drawArcTrack(ctx, cx, cy, diameter, stroke, new Color("#000000", 0.42));
    }
    drawArcTrack(ctx, cx, cy, diameter, stroke, trackColor(isDimmed, singleWin.kind === "long"));
    if (!isDimmed && typeof singleWin.remainingPercent === "number") {
      drawGradientArc(
        ctx,
        cx,
        cy,
        diameter,
        stroke,
        singleWin.remainingPercent / 100,
        palette,
        singleWin.kind === "long",
        singleWin.cached
      );
    }
  } else {
    if (longWin) {
      const longDim = Boolean(longWin.blockReason || longWin.pending);
      if (surface.isCustom && !longDim) {
        drawArcTrack(ctx, cx, cy, metrics.outerPathDiameter, metrics.strokeWidth, new Color("#000000", 0.42));
      }
      drawArcTrack(ctx, cx, cy, metrics.outerPathDiameter, metrics.strokeWidth, trackColor(longDim, true));
      if (!longDim && typeof longWin.remainingPercent === "number") {
        drawGradientArc(
          ctx,
          cx,
          cy,
          metrics.outerPathDiameter,
          metrics.strokeWidth,
          longWin.remainingPercent / 100,
          palette,
          true,
          longWin.cached
        );
      }
    }
    if (shortWin) {
      const shortDim = Boolean(shortWin.blockReason || shortWin.pending);
      if (surface.isCustom && !shortDim) {
        drawArcTrack(ctx, cx, cy, metrics.innerPathDiameter, metrics.strokeWidth, new Color("#000000", 0.42));
      }
      drawArcTrack(ctx, cx, cy, metrics.innerPathDiameter, metrics.strokeWidth, trackColor(shortDim, false));
      if (!shortDim && typeof shortWin.remainingPercent === "number") {
        drawGradientArc(
          ctx,
          cx,
          cy,
          metrics.innerPathDiameter,
          metrics.strokeWidth,
          shortWin.remainingPercent / 100,
          palette,
          false,
          shortWin.cached
        );
      }
    }
  }

  const iconColor = surface.mode === "auto" ? new Color("#787882")
    : surface.isLightSurface ? new Color("#242429") : new Color("#FFFFFF", 0.95);
  drawCenterGlyph(ctx, provider.id, cx, cy, metrics.iconSize, iconColor);
  return ctx.getImage();
}

// Same 18-point coordinate system as FuelRingsMark.swift.
function drawFuelRingsMark(color) {
  const ctx = new DrawContext();
  ctx.size = new Size(18, 18);
  ctx.opaque = false;
  ctx.respectScreenScale = true;
  ctx.setFillColor(color);
  ctx.setStrokeColor(color);

  const flame = new Path();
  flame.move(new Point(6.7, 3.05));
  flame.addCurve(new Point(2.1, 10.52), new Point(6.78, 5.12), new Point(2.1, 5.9));
  flame.addCurve(new Point(15.9, 10.52), new Point(2.1, 19.56), new Point(15.9, 19.56));
  flame.addCurve(new Point(9.65, 0.34), new Point(15.9, 4.22), new Point(8.7, 4.29));
  flame.addCurve(new Point(14.3, 10.52), new Point(5.92, 4.39), new Point(14.3, 4.99));
  flame.addCurve(new Point(3.7, 10.52), new Point(14.3, 17.43), new Point(3.7, 17.43));
  flame.addCurve(new Point(6.7, 3.05), new Point(3.7, 6.72), new Point(8.1, 6.48));
  flame.closeSubpath();
  ctx.addPath(flame);
  ctx.fillPath();

  for (const [radius, start, end, width] of [[3.6, -69, 178, 1.32], [1.54, -83, 193, 1.04]]) {
    const arc = new Path();
    for (let step = 0; step <= 32; step++) {
      const angle = (start + (end - start) * step / 32) * Math.PI / 180;
      const x = 9 + radius * Math.cos(angle);
      const y = 10.5 + radius * Math.sin(angle);
      if (step === 0) arc.move(new Point(x, y));
      else arc.addLine(new Point(x, y));
      if (step === 0 || step === 32) ctx.fillEllipse(new Rect(x - width / 2, y - width / 2, width, width));
    }
    ctx.setLineWidth(width);
    ctx.addPath(arc);
    ctx.strokePath();
  }
  return ctx.getImage();
}

function addLegendRow(container, win, now, mode, l10n, palette, surface, fontSize) {
  const row = container.addStack();
  row.layoutHorizontally();
  row.centerAlignContent();
  row.spacing = 1.5;
  row.addSpacer();

  const isLong = win.kind === "long";
  const labelText = row.addText(win.label || (isLong ? l10n.longLabel : "5h"));
  labelText.font = Font.mediumSystemFont(fontSize);
  labelText.textColor = surfaceColor(surface, "#62626A", "#FFFFFF", 0.79);
  labelText.lineLimit = 1;
  labelText.minimumScaleFactor = 0.85;

  const timing = formatResetTiming(win, now, mode, l10n);
  if (win.blockReason || win.pending) {
    const status = row.addText(timing);
    status.font = Font.mediumSystemFont(fontSize);
    status.textColor = win.blockReason
      ? surfaceColor(surface, "#B74728", "#FFAB8E")
      : surfaceColor(surface, "#62626A", "#FFFFFF", 0.68);
    status.lineLimit = 1;
    status.minimumScaleFactor = 0.75;
    row.addSpacer();
    return;
  }

  const pct = win.percentageText || `${win.remainingPercent}%`;
  const pctText = row.addText(pct);
  pctText.font = Font.boldSystemFont(fontSize + 0.4);
  const key = isLong && win.remainingPercent <= 15 ? "lowWarn" : isLong ? "numberSec" : "numberHi";
  pctText.textColor = surfaceColor(surface, palette.light[key], palette.dark[key]);
  pctText.lineLimit = 1;
  pctText.minimumScaleFactor = 0.85;

  if (timing) {
    const timeText = row.addText(`· ${timing}`);
    timeText.font = Font.mediumSystemFont(fontSize - 0.3);
    timeText.textColor = surfaceColor(surface, "#62626A", "#FFFFFF", 0.87);
    timeText.lineLimit = 1;
    timeText.minimumScaleFactor = 0.65;
  }

  row.addSpacer();
}

function addProviderColumn(parent, provider, now, mode, l10n, surface, metrics) {
  const col = parent.addStack();
  col.layoutVertically();
  col.centerAlignContent();
  col.spacing = 2;

  const imgStack = col.addStack();
  imgStack.layoutHorizontally();
  imgStack.addSpacer();
  const ringImg = imgStack.addImage(renderConcentricRingImage(provider, surface, metrics));
  const canvasSize = metrics.outerPathDiameter + metrics.strokeWidth + 4;
  ringImg.imageSize = new Size(canvasSize, canvasSize);
  imgStack.addSpacer();

  const nameRow = col.addStack();
  nameRow.layoutHorizontally();
  nameRow.addSpacer();
  const providerName = provider.name || provider.id;
  const name = nameRow.addText(provider.olderTime ? `${providerName} · ${provider.olderTime}` : providerName);
  name.minimumScaleFactor = 0.65;
  name.font = Font.boldSystemFont(metrics.titleFontSize);
  name.textColor = provider.olderTime || provider.cached
    ? surfaceColor(surface, "#62626A", "#FFFFFF", 0.73)
    : surfaceColor(surface, "#1C1C1F", "#FFFFFF", 0.96);
  name.lineLimit = 1;
  nameRow.addSpacer();

  const palette = PALETTES[provider.id] || PALETTES.claude;

  const legend = col.addStack();
  legend.layoutVertically();
  legend.centerAlignContent();
  legend.spacing = 1.5;

  const windows = Array.isArray(provider.windows) ? provider.windows : [];
  for (const win of windows) {
    addLegendRow(legend, win, now, mode, l10n, palette, surface, metrics.rowFontSize);
  }
}

function buildMissingWidget(l10n) {
  const w = new ListWidget();
  w.backgroundColor = new Color("#1C1C1E");
  w.setPadding(14, 16, 14, 16);
  const title = w.addText(l10n.missingTitle);
  title.font = Font.boldSystemFont(13);
  title.textColor = Color.white();
  w.addSpacer(6);
  const body = w.addText(l10n.missingBody);
  body.font = Font.systemFont(11);
  body.textColor = new Color("#FFFFFF", 0.72);
  return w;
}

function buildWidget(snapshot, familyOverride) {
  const l10n = resolveStrings(snapshot);
  if (!snapshot || !Array.isArray(snapshot.providers) || snapshot.providers.length === 0) {
    return buildMissingWidget(l10n);
  }

  const now = new Date();
  const parsedParam = parseWidgetParameter(args.widgetParameter);
  const localTheme = loadLocalTheme();
  const surface = resolveSurface(snapshot, localTheme, parsedParam.themeOverride);
  const family = familyOverride || config.widgetFamily || "medium";
  const mode = snapshot.resetTimeDisplayMode || "countdown";
  const selected = family === "small"
    ? [snapshot.providers.find(p => p.id === parsedParam.providerID) || snapshot.providers[0]]
    : snapshot.providers.slice(0, 3);
  const providers = selected.map(provider => displayProvider(provider, now, l10n));
  const dates = providers.map(p => p.updated).filter(Number.isFinite);
  const latest = dates.length ? Math.max(...dates) : Date.parse(snapshot.fetchedAt);
  const stale = snapshot.fromCache || now - latest >= STALE_MS ||
    providers.every(p => p.cached) || !isSameCalendarDay(now, new Date(latest));
  for (const provider of providers) {
    if (provider.updated != null && provider.updated < latest) {
      provider.olderTime = asOfTime(new Date(provider.updated), now, l10n);
    }
  }

  const w = new ListWidget();
  applyBackground(w, surface);
  w.setPadding(7, 9, 7, 9);

  // Header
  const header = w.addStack();
  header.layoutHorizontally();
  header.centerAlignContent();
  header.spacing = 3;

  const titleColor = surfaceColor(surface, "#43434A", "#FFFFFF", 0.91);
  const mark = header.addImage(drawFuelRingsMark(Color.white()));
  mark.tintColor = titleColor;
  mark.imageSize = new Size(14, 14);
  const title = header.addText("FuelRings");
  title.font = Font.semiboldSystemFont(10.2);
  title.textColor = titleColor;
  title.lineLimit = 1;
  title.minimumScaleFactor = 0.85;

  if (snapshot.isDemo) {
    const badge = header.addText("DEMO");
    badge.font = Font.boldSystemFont(8.5);
    badge.textColor = surfaceColor(surface, "#404047", "#FFFFFF", 0.85);
  }

  header.addSpacer();

  const stamp = asOfTime(new Date(latest), now, l10n);
  const syncLabel = header.addText(stale
    ? (isSameCalendarDay(now, new Date(latest)) ? `${l10n.asOf} ${stamp}` : stamp)
    : family === "small" ? stamp : `${l10n.sync} ${stamp}`);
  syncLabel.font = Font.systemFont(family === "small" ? 9 : 9.5);
  syncLabel.textColor = stale
    ? surfaceColor(surface, "#A65000", "#FFA03A")
    : surfaceColor(surface, "#62626A", "#FFFFFF", 0.77);
  syncLabel.lineLimit = 1;
  syncLabel.minimumScaleFactor = 0.75;

  w.addSpacer();

  if (family === "small") {
    const chosen = providers[0];
    const metrics = {
      outerPathDiameter: 67,
      innerPathDiameter: 42,
      strokeWidth: 8.8,
      iconSize: 14.5,
      titleFontSize: 11.6,
      rowFontSize: 10.2,
    };
    addProviderColumn(w, chosen, now, mode, l10n, surface, metrics);
  } else {
    const count = providers.length;
    const metrics =
      count === 1
        ? {
            outerPathDiameter: 68,
            innerPathDiameter: 44,
            strokeWidth: 8.6,
            iconSize: 16,
            titleFontSize: 12.5,
            rowFontSize: 10.5,
          }
        : count === 2
          ? {
              outerPathDiameter: 58,
              innerPathDiameter: 38,
              strokeWidth: 7.0,
              iconSize: 14,
              titleFontSize: 11.5,
              rowFontSize: 9.5,
            }
          : {
              outerPathDiameter: 62.5,
              innerPathDiameter: 42,
              strokeWidth: 6.6,
              iconSize: 14.5,
              titleFontSize: 11.6,
              rowFontSize: 9.6,
            };

    const row = w.addStack();
    row.layoutHorizontally();
    row.centerAlignContent();
    row.spacing = count === 2 ? 12 : 4;
    if (count === 1) row.addSpacer();
    for (let i = 0; i < providers.length; i++) {
      if (count === 2 && i > 0) row.addSpacer();
      addProviderColumn(row, providers[i], now, mode, l10n, surface, metrics);
    }
    if (count === 1) row.addSpacer();
  }

  w.addSpacer();
  return w;
}

async function presentThemePicker(l10n) {
  const sheet = new Alert();
  sheet.title = l10n.themeSheetTitle;
  sheet.message = l10n.themeSheetMessage;

  const choices = [
    { label: l10n.themeFollowMac, value: { mode: "followMac" } },
    { label: l10n.themeAuto, value: { mode: "auto" } },
    { label: l10n.themeLight, value: { mode: "light" } },
    { label: l10n.themeDark, value: { mode: "dark" } },
    ...IOS_THEME_PRESETS.map((preset) => ({
      label: l10n.presetNames[preset.id] || preset.id,
      value: {
        mode: "custom",
        presetId: preset.id,
        hex: preset.hex,
        hue: preset.hue,
        saturation: preset.sat,
        brightness: preset.bri,
      },
    })),
    { label: l10n.themeCustomHex, value: "customHex" },
  ];

  for (const item of choices) {
    sheet.addAction(item.label);
  }
  sheet.addCancelAction(l10n.menuCancel);

  const idx = await sheet.presentSheet();
  if (idx < 0 || idx >= choices.length) return false;

  const picked = choices[idx].value;
  if (picked !== "customHex") {
    saveLocalTheme(picked);
    return true;
  }

  const current = loadLocalTheme();
  const prompt = new Alert();
  prompt.title = l10n.hexPromptTitle;
  prompt.message = l10n.hexPromptMessage;
  prompt.addTextField("#2B4560", current.hex || "#2B4560");
  prompt.addAction(l10n.hexSave);
  prompt.addCancelAction(l10n.menuCancel);

  const res = await prompt.presentAlert();
  if (res !== 0) return false;

  const hsb = hexToHsb(prompt.textFieldValue(0));
  if (!hsb) {
    const err = new Alert();
    err.message = l10n.hexInvalid;
    err.addAction("OK");
    await err.presentAlert();
    return false;
  }

  saveLocalTheme({
    mode: "custom",
    hex: hsb.hex,
    hue: hsb.hue,
    saturation: hsb.saturation,
    brightness: hsb.brightness,
  });
  return true;
}

const snapshot = await loadSnapshot({ menuOnly: !config.runsInWidget });

if (config.runsInWidget) {
  const widget = buildWidget(snapshot);
  // iOS chooses the actual reload time. Ask earlier at a known state change.
  const now = Date.now();
  let next = now + REFRESH_INTERVAL_MS;
  for (const provider of snapshot?.providers || []) {
    for (const win of provider.windows) {
      for (const time of [expiryTime(win), Date.parse(win.lastSuccessAt) + STALE_MS]) {
        if (time > now && time < next) next = time;
      }
    }
  }
  widget.refreshAfterDate = new Date(next);
  Script.setWidget(widget);
} else {
  const l10n = resolveStrings(snapshot);
  const currentTheme = loadLocalTheme();
  const menu = new Alert();
  menu.title = l10n.menuTitle;
  menu.message = `${l10n.menuSubtitle}${describeTheme(currentTheme, l10n)}`;
  menu.addAction(l10n.menuPickTheme);
  menu.addAction(l10n.menuPreviewMedium);
  menu.addAction(l10n.menuPreviewSmall);
  menu.addCancelAction(l10n.menuCancel);

  const choice = await menu.presentSheet();
  const updated = choice === 0 && await presentThemePicker(l10n);
  if (updated || choice === 1 || choice === 2) {
    // A newer export may have arrived while the menu was open.
    const preview = await loadSnapshot({ previous: snapshot });
    if (choice === 2) {
      await buildWidget(preview, "small").presentSmall();
    } else {
      await buildWidget(preview, "medium").presentMedium();
    }
  }
}
Script.complete();
