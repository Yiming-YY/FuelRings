// FuelRings iOS Widget for Scriptable
// Reads sanitized iCloud snapshot mirrored by the FuelRings macOS app.
// Medium widget: 1-3 providers with concentric rings.
// Small widget: 1 provider (Parameter examples: claude | gemini, #2B4560 | codex, slate).
// Run directly inside Scriptable app to pick an independent iPhone background theme.

const DEFAULT_THEME_HEX = "#2E3B4D";
const SCRIPTABLE_FILE = "fuelrings_snapshot.json";
const ICLOUD_DRIVE_FOLDER = "FuelRings";
const ICLOUD_DRIVE_FILE = "snapshot.json";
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
    title: "AI 额度",
    sync: "同步",
    stale: "较久未同步",
    soon: "即将重置",
    weeklyExhausted: "周限已尽",
    accountRestricted: "已受限",
    full: "满额",
    waitSync: "等待同步",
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
    title: "AI Quota",
    sync: "Sync",
    stale: "Stale",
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
    title: "AI クォータ",
    sync: "同期",
    stale: "古いデータ",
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

async function loadSnapshot() {
  const fm = FileManager.iCloud();
  const docsDir = fm.documentsDirectory();
  const candidates = [
    fm.joinPath(docsDir, SCRIPTABLE_FILE),
    fm.joinPath(fm.joinPath(docsDir, ICLOUD_DRIVE_FOLDER), ICLOUD_DRIVE_FILE),
  ];

  if (fm.bookmarkExists("FuelRings")) {
    const bookmarked = fm.bookmarkedPath("FuelRings");
    if (bookmarked.endsWith(".json")) {
      candidates.push(bookmarked);
    } else {
      candidates.push(fm.joinPath(bookmarked, ICLOUD_DRIVE_FILE));
      candidates.push(fm.joinPath(bookmarked, SCRIPTABLE_FILE));
    }
  }

  for (const path of candidates) {
    if (!fm.fileExists(path)) {
      continue;
    }
    try {
      await fm.downloadFileFromiCloud(path);
    } catch (_) {
      // Proceed to read local copy if offline or already downloaded.
    }
    try {
      const raw = fm.readString(path);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (parsed && Array.isArray(parsed.providers)) {
          return parsed;
        }
      }
    } catch (_) {
      // Try next candidate.
    }
  }
  return null;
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
  const systemDark = Device.isUsingDarkAppearance();
  const isLightSurface = mode === "light" || (mode === "auto" && !systemDark);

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

function drawGradientArc(ctx, cx, cy, pathDiameter, strokeWidth, fraction, palette, isOuter, isDimmed) {
  const clamped = clamp01(fraction);
  if (clamped <= 0.004) return;

  const alpha = (isOuter ? 0.92 : 1.0) * (isDimmed ? 0.42 : 1.0);
  const radius = pathDiameter / 2;
  const startColor = isDimmed ? [0.62, 0.62, 0.65] : clamped < 0.12 ? palette.mid : palette.start;
  const midColor = isDimmed ? [0.66, 0.66, 0.69] : palette.mid;
  const endColor = isDimmed ? [0.7, 0.7, 0.73] : palette.end;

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
    if (dimmed) {
      return surface.isLightSurface ? new Color("#000000", 0.08) : new Color("#FFFFFF", 0.14);
    }
    if (surface.isCustom) {
      return rgbColor(palette.customTint, isOuter ? 0.16 : 0.2);
    }
    return new Color(palette.track);
  };

  if (singleWin) {
    const stroke = metrics.strokeWidth + 1.8;
    const diameter = metrics.outerPathDiameter + metrics.strokeWidth - stroke;
    const isDimmed = Boolean(singleWin.blockReason);
    if (surface.isCustom && !isDimmed) {
      drawArcTrack(ctx, cx, cy, diameter, stroke, new Color("#000000", 0.42));
    }
    drawArcTrack(ctx, cx, cy, diameter, stroke, trackColor(isDimmed, singleWin.kind === "long"));
    if (typeof singleWin.remainingPercent === "number") {
      drawGradientArc(
        ctx,
        cx,
        cy,
        diameter,
        stroke,
        singleWin.remainingPercent / 100,
        palette,
        singleWin.kind === "long",
        isDimmed
      );
    }
  } else {
    if (longWin) {
      const longDim = Boolean(longWin.blockReason);
      if (surface.isCustom && !longDim) {
        drawArcTrack(ctx, cx, cy, metrics.outerPathDiameter, metrics.strokeWidth, new Color("#000000", 0.42));
      }
      drawArcTrack(ctx, cx, cy, metrics.outerPathDiameter, metrics.strokeWidth, trackColor(longDim, true));
      if (typeof longWin.remainingPercent === "number") {
        drawGradientArc(
          ctx,
          cx,
          cy,
          metrics.outerPathDiameter,
          metrics.strokeWidth,
          longWin.remainingPercent / 100,
          palette,
          true,
          longDim
        );
      }
    }
    if (shortWin) {
      const shortDim = Boolean(shortWin.blockReason);
      if (surface.isCustom && !shortDim) {
        drawArcTrack(ctx, cx, cy, metrics.innerPathDiameter, metrics.strokeWidth, new Color("#000000", 0.42));
      }
      drawArcTrack(ctx, cx, cy, metrics.innerPathDiameter, metrics.strokeWidth, trackColor(shortDim, false));
      if (typeof shortWin.remainingPercent === "number") {
        drawGradientArc(
          ctx,
          cx,
          cy,
          metrics.innerPathDiameter,
          metrics.strokeWidth,
          shortWin.remainingPercent / 100,
          palette,
          false,
          shortDim
        );
      }
    }
  }

  const iconColor = surface.isLightSurface ? new Color("#242429") : new Color("#FFFFFF", 0.95);
  drawCenterGlyph(ctx, provider.id, cx, cy, metrics.iconSize, iconColor);
  return ctx.getImage();
}

function addLegendRow(container, win, now, mode, l10n, palette, surface, fontSize) {
  const row = container.addStack();
  row.layoutHorizontally();
  row.centerAlignContent();
  row.spacing = 2;
  row.addSpacer();

  const isDimmed = Boolean(win.blockReason);
  const isLong = win.kind === "long";
  const dot = row.addText("●");
  dot.font = Font.systemFont(Math.max(5.5, fontSize - 3));
  if (isDimmed) {
    dot.textColor = surface.isLightSurface ? new Color("#000000", 0.35) : new Color("#FFFFFF", 0.42);
  } else {
    dot.textColor = new Color(isLong ? palette.numberSec : palette.numberHi, isLong ? 0.85 : 1.0);
  }

  const labelText = row.addText(win.label || (isLong ? l10n.longLabel : "5h"));
  labelText.font = Font.mediumSystemFont(fontSize);
  labelText.textColor = surface.isLightSurface ? new Color("#707078") : new Color("#FFFFFF", 0.65);
  labelText.lineLimit = 1;

  const pct = win.percentageText || (typeof win.remainingPercent === "number" ? `${win.remainingPercent}%` : "--");
  const pctText = row.addText(pct);
  pctText.font = Font.boldSystemFont(fontSize);
  if (win.remainingPercent === null || win.remainingPercent === undefined) {
    pctText.textColor = surface.isLightSurface ? new Color("#000000", 0.38) : new Color("#FFFFFF", 0.45);
  } else if (isDimmed) {
    pctText.textColor = surface.isLightSurface ? new Color("#000000", 0.45) : new Color("#FFFFFF", 0.56);
  } else if (isLong && win.remainingPercent <= 15) {
    pctText.textColor = new Color(palette.lowWarn);
  } else {
    pctText.textColor = new Color(isLong ? palette.numberSec : palette.numberHi);
  }
  pctText.lineLimit = 1;

  const timing = formatResetTiming(win, now, mode, l10n);
  if (timing) {
    const timeText = row.addText(`· ${timing}`);
    timeText.font = Font.systemFont(Math.max(8, fontSize - 0.5));
    timeText.textColor = surface.isLightSurface ? new Color("#707078") : new Color("#FFFFFF", 0.62);
    timeText.lineLimit = 1;
    timeText.minimumScaleFactor = 0.65;
  }

  row.addSpacer();
}

function addProviderColumn(parent, provider, now, mode, l10n, surface, metrics) {
  const col = parent.addStack();
  col.layoutVertically();
  col.centerAlignContent();
  col.spacing = 3;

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
  const name = nameRow.addText(provider.name || provider.id);
  name.font = Font.boldSystemFont(metrics.titleFontSize);
  name.textColor = surface.isLightSurface ? new Color("#1C1C1F") : new Color("#FFFFFF", 0.96);
  name.lineLimit = 1;
  nameRow.addSpacer();

  const paletteSet = PALETTES[provider.id] || PALETTES.claude;
  const palette = surface.isLightSurface ? paletteSet.light : paletteSet.dark;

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
  const providers = snapshot.providers.slice(0, 3).map((provider) => ({
    ...provider,
    windows: (provider.windows || []).map((win) => {
      const age = now - new Date(win.lastSuccessAt || snapshot.fetchedAt);
      if (age >= 30 * 60 * 1000) {
        return { ...win, remainingPercent: null, percentageText: "--", resetAt: null,
          subtitleOverride: l10n.stale, blockReason: null };
      }
      return win;
    }),
  }));

  const w = new ListWidget();
  applyBackground(w, surface);
  w.setPadding(10, 12, 10, 12);

  // Header
  const header = w.addStack();
  header.layoutHorizontally();
  header.centerAlignContent();
  header.spacing = 4;

  const title = header.addText(l10n.title);
  title.font = Font.semiboldSystemFont(family === "small" ? 9.5 : 10.5);
  title.textColor = surface.isLightSurface ? new Color("#5C5C64") : new Color("#FFFFFF", 0.78);
  title.lineLimit = 1;

  if (snapshot.isDemo) {
    const badge = header.addText("DEMO");
    badge.font = Font.boldSystemFont(8.5);
    badge.textColor = surface.isLightSurface ? new Color("#404047") : new Color("#FFFFFF", 0.85);
  }

  header.addSpacer();

  const fetchedDate = snapshot.fetchedAt ? new Date(snapshot.fetchedAt) : null;
  const validFetched = fetchedDate && !Number.isNaN(fetchedDate.getTime()) ? fetchedDate : null;
  const isStale = validFetched ? now.getTime() - validFetched.getTime() > 30 * 60 * 1000 : false;
  const hhmm = validFetched ? `${pad2(validFetched.getHours())}:${pad2(validFetched.getMinutes())}` : "--:--";
  const syncString = family === "small" ? (isStale ? `${l10n.stale}` : hhmm) : isStale ? `${l10n.stale} · ${hhmm}` : `${l10n.sync} ${hhmm}`;

  const syncLabel = header.addText(syncString);
  syncLabel.font = Font.systemFont(family === "small" ? 9 : 9.5);
  syncLabel.textColor = isStale
    ? new Color("#FFA03A")
    : surface.isLightSurface
      ? new Color("#6E6E75")
      : new Color("#FFFFFF", 0.65);
  syncLabel.lineLimit = 1;
  syncLabel.minimumScaleFactor = 0.75;

  w.addSpacer();

  if (family === "small") {
    const chosen = providers.find((p) => p.id === parsedParam.providerID) || providers[0];
    const metrics = {
      outerPathDiameter: 56,
      innerPathDiameter: 34,
      strokeWidth: 8.2,
      iconSize: 12.5,
      titleFontSize: 11,
      rowFontSize: 9.2,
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
              outerPathDiameter: 54,
              innerPathDiameter: 36,
              strokeWidth: 6.2,
              iconSize: 13,
              titleFontSize: 11,
              rowFontSize: 8.8,
            };

    const row = w.addStack();
    row.layoutHorizontally();
    row.centerAlignContent();
    row.spacing = count === 2 ? 12 : 6;
    if (count === 1) row.addSpacer();
    for (let i = 0; i < providers.length; i++) {
      if (i > 0) row.addSpacer();
      addProviderColumn(row, providers[i], now, mode, l10n, surface, metrics);
    }
    if (count === 1) row.addSpacer();
  }

  w.addSpacer();
  w.refreshAfterDate = new Date(now.getTime() + 15 * 60 * 1000);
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

const snapshot = await loadSnapshot();

if (config.runsInWidget) {
  const widget = buildWidget(snapshot);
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
  if (choice === 0) {
    const updated = await presentThemePicker(l10n);
    if (updated) {
      await buildWidget(snapshot, "medium").presentMedium();
    }
  } else if (choice === 1) {
    await buildWidget(snapshot, "medium").presentMedium();
  } else if (choice === 2) {
    await buildWidget(snapshot, "small").presentSmall();
  }
}
Script.complete();
