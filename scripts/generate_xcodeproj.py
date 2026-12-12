#!/usr/bin/env python3
"""Generate FuelRings.xcodeproj with Host Menu Bar App + WidgetKit Extension."""

import argparse
import hashlib
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJ_DIR = ROOT / "FuelRings.xcodeproj"
SCHEME_DIR = PROJ_DIR / "xcshareddata" / "xcschemes"
GENERATED_DIR = ROOT / ".build" / "generated"


def make_id(seed: str) -> str:
    return hashlib.sha1(seed.encode("utf-8")).hexdigest()[:24].upper()


def collect_swift_files(rel_dir: str) -> list[str]:
    base = ROOT / rel_dir
    return sorted(p.relative_to(ROOT).as_posix() for p in base.rglob("*.swift"))


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Generate FuelRings.xcodeproj")
    parser.add_argument("--team", default=os.environ.get("DEVELOPMENT_TEAM", ""))
    parser.add_argument("--identity", default=os.environ.get("CODE_SIGN_IDENTITY", "Apple Development"))
    parser.add_argument("--bundle-prefix", default=os.environ.get("BUNDLE_ID_PREFIX", "com.fuelrings"))
    return parser.parse_args()


args = parse_args()
team_id = args.team.strip()
sign_identity = args.identity.strip() or "Apple Development"
bundle_prefix = args.bundle_prefix.strip() or "com.fuelrings"
app_bundle_id = f"{bundle_prefix}.FuelRings"
widget_bundle_id = f"{app_bundle_id}.widget"
app_group_id = f"{team_id}.{bundle_prefix}.shared" if team_id else f"{bundle_prefix}.shared"

# Materialize resolved entitlements under .build/generated/ so AppConfig stays clean & generic.
GENERATED_DIR.mkdir(parents=True, exist_ok=True)
for src_name in ["FuelRings.entitlements", "FuelRingsWidget.entitlements"]:
    template = (ROOT / "AppConfig" / src_name).read_text(encoding="utf-8")
    resolved = template.replace("__FUELRINGS_APP_GROUP_ID__", app_group_id)
    (GENERATED_DIR / src_name).write_text(resolved, encoding="utf-8")

core_files = collect_swift_files("Sources/FuelRingsCore")
ui_files = collect_swift_files("Sources/FuelRingsUI")
app_files = collect_swift_files("Sources/FuelRingsApp")
widget_files = collect_swift_files("Sources/FuelRingsWidget")

extra_files = [
    "AppConfig/FuelRings-Info.plist",
    "AppConfig/FuelRings.entitlements",
    "AppConfig/FuelRingsWidget-Info.plist",
    "AppConfig/FuelRingsWidget.entitlements",
    "AppConfig/AppIcon.icns",
]

IDS = {
    "project": make_id("project"),
    "mainGroup": make_id("mainGroup"),
    "productsGroup": make_id("productsGroup"),
    "frameworksGroup": make_id("frameworksGroup"),
    "sourcesGroup": make_id("sourcesGroup"),
    "appConfigGroup": make_id("appConfigGroup"),
    "projectBuildConfigList": make_id("projectBuildConfigList"),
    "projectDebug": make_id("projectDebug"),
    "projectRelease": make_id("projectRelease"),
    # Targets
    "coreTarget": make_id("coreTarget"),
    "uiTarget": make_id("uiTarget"),
    "widgetTarget": make_id("widgetTarget"),
    "appTarget": make_id("appTarget"),
    # Build config lists & configs
    "coreConfigList": make_id("coreConfigList"),
    "coreDebug": make_id("coreDebug"),
    "coreRelease": make_id("coreRelease"),
    "uiConfigList": make_id("uiConfigList"),
    "uiDebug": make_id("uiDebug"),
    "uiRelease": make_id("uiRelease"),
    "widgetConfigList": make_id("widgetConfigList"),
    "widgetDebug": make_id("widgetDebug"),
    "widgetRelease": make_id("widgetRelease"),
    "appConfigList": make_id("appConfigList"),
    "appDebug": make_id("appDebug"),
    "appRelease": make_id("appRelease"),
    # Products
    "coreProduct": make_id("coreProduct"),
    "uiProduct": make_id("uiProduct"),
    "widgetProduct": make_id("widgetProduct"),
    "appProduct": make_id("appProduct"),
    # Build phases
    "coreSourcesPhase": make_id("coreSourcesPhase"),
    "uiSourcesPhase": make_id("uiSourcesPhase"),
    "uiFrameworksPhase": make_id("uiFrameworksPhase"),
    "widgetSourcesPhase": make_id("widgetSourcesPhase"),
    "widgetFrameworksPhase": make_id("widgetFrameworksPhase"),
    "widgetResourcesPhase": make_id("widgetResourcesPhase"),
    "appSourcesPhase": make_id("appSourcesPhase"),
    "appFrameworksPhase": make_id("appFrameworksPhase"),
    "appResourcesPhase": make_id("appResourcesPhase"),
    "appEmbedPluginsPhase": make_id("appEmbedPluginsPhase"),
    # Localization variant group & refs
    "locVariantGroup": make_id("locVariantGroup"),
    "locRefEn": make_id("locRefEn"),
    "locRefZhHans": make_id("locRefZhHans"),
    "locRefJa": make_id("locRefJa"),
    # Target dependencies & container proxies
    "uiDepCore": make_id("uiDepCore"),
    "uiDepCoreProxy": make_id("uiDepCoreProxy"),
    "widgetDepCore": make_id("widgetDepCore"),
    "widgetDepCoreProxy": make_id("widgetDepCoreProxy"),
    "widgetDepUI": make_id("widgetDepUI"),
    "widgetDepUIProxy": make_id("widgetDepUIProxy"),
    "appDepCore": make_id("appDepCore"),
    "appDepCoreProxy": make_id("appDepCoreProxy"),
    "appDepUI": make_id("appDepUI"),
    "appDepUIProxy": make_id("appDepUIProxy"),
    "appDepWidget": make_id("appDepWidget"),
    "appDepWidgetProxy": make_id("appDepWidgetProxy"),
    # System frameworks
    "fwWidgetKit": make_id("fwWidgetKit"),
    "fwAppIntents": make_id("fwAppIntents"),
    "fwSwiftUI": make_id("fwSwiftUI"),
    "fwAppKit": make_id("fwAppKit"),
    "fwServiceManagement": make_id("fwServiceManagement"),
    "fwUserNotifications": make_id("fwUserNotifications"),
    # Link & embed & resource build files
    "linkCoreInUI": make_id("linkCoreInUI"),
    "linkCoreInWidget": make_id("linkCoreInWidget"),
    "linkUIInWidget": make_id("linkUIInWidget"),
    "linkWidgetKitInWidget": make_id("linkWidgetKitInWidget"),
    "linkAppIntentsInWidget": make_id("linkAppIntentsInWidget"),
    "linkSwiftUIInWidget": make_id("linkSwiftUIInWidget"),
    "linkCoreInApp": make_id("linkCoreInApp"),
    "linkUIInApp": make_id("linkUIInApp"),
    "linkWidgetKitInApp": make_id("linkWidgetKitInApp"),
    "linkAppIntentsInApp": make_id("linkAppIntentsInApp"),
    "linkSwiftUIInApp": make_id("linkSwiftUIInApp"),
    "linkAppKitInApp": make_id("linkAppKitInApp"),
    "linkSMInApp": make_id("linkSMInApp"),
    "linkUNInApp": make_id("linkUNInApp"),
    "resAppIconInApp": make_id("resAppIconInApp"),
    "resLocStringsInApp": make_id("resLocStringsInApp"),
    "resLocStringsInWidget": make_id("resLocStringsInWidget"),
    "embedWidgetInApp": make_id("embedWidgetInApp"),
}

file_ref_ids = {}
build_file_ids = {}

for path in core_files + ui_files + app_files + widget_files + extra_files:
    file_ref_ids[path] = make_id(f"fileref:{path}")
for path in core_files + ui_files + app_files + widget_files:
    build_file_ids[path] = make_id(f"buildfile:{path}")

lines = []
lines.append("// !$*UTF8*$!")
lines.append("{")
lines.append("\tarchiveVersion = 1;")
lines.append("\tclasses = {};")
lines.append("\tobjectVersion = 56;")
lines.append("\tobjects = {")

# PBXBuildFile
lines.append("/* Begin PBXBuildFile section */")
for path in core_files + ui_files + app_files + widget_files:
    name = Path(path).name
    lines.append(
        f'\t\t{build_file_ids[path]} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ref_ids[path]} /* {name} */; }};'
    )

build_links = [
    (IDS["linkCoreInUI"], IDS["coreProduct"], "libFuelRingsCore.a in Frameworks", ""),
    (IDS["linkCoreInWidget"], IDS["coreProduct"], "libFuelRingsCore.a in Frameworks", ""),
    (IDS["linkUIInWidget"], IDS["uiProduct"], "libFuelRingsUI.a in Frameworks", ""),
    (IDS["linkWidgetKitInWidget"], IDS["fwWidgetKit"], "WidgetKit.framework in Frameworks", ""),
    (IDS["linkAppIntentsInWidget"], IDS["fwAppIntents"], "AppIntents.framework in Frameworks", ""),
    (IDS["linkSwiftUIInWidget"], IDS["fwSwiftUI"], "SwiftUI.framework in Frameworks", ""),
    (IDS["linkCoreInApp"], IDS["coreProduct"], "libFuelRingsCore.a in Frameworks", ""),
    (IDS["linkUIInApp"], IDS["uiProduct"], "libFuelRingsUI.a in Frameworks", ""),
    (IDS["linkWidgetKitInApp"], IDS["fwWidgetKit"], "WidgetKit.framework in Frameworks", ""),
    (IDS["linkAppIntentsInApp"], IDS["fwAppIntents"], "AppIntents.framework in Frameworks", ""),
    (IDS["linkSwiftUIInApp"], IDS["fwSwiftUI"], "SwiftUI.framework in Frameworks", ""),
    (IDS["linkAppKitInApp"], IDS["fwAppKit"], "AppKit.framework in Frameworks", ""),
    (IDS["linkSMInApp"], IDS["fwServiceManagement"], "ServiceManagement.framework in Frameworks", ""),
    (IDS["linkUNInApp"], IDS["fwUserNotifications"], "UserNotifications.framework in Frameworks", ""),
    (IDS["resAppIconInApp"], file_ref_ids["AppConfig/AppIcon.icns"], "AppIcon.icns in Resources", ""),
    (IDS["resLocStringsInApp"], IDS["locVariantGroup"], "Localizable.strings in Resources", ""),
    (IDS["resLocStringsInWidget"], IDS["locVariantGroup"], "Localizable.strings in Resources", ""),
    (
        IDS["embedWidgetInApp"],
        IDS["widgetProduct"],
        "FuelRingsWidget.appex in Embed Foundation Extensions",
        " settings = {ATTRIBUTES = (RemoveHeadersOnCopy, CodeSignOnCopy, ); };",
    ),
]
for bf_id, ref_id, comment, extra in build_links:
    lines.append(
        f"\t\t{bf_id} /* {comment} */ = {{isa = PBXBuildFile; fileRef = {ref_id};{extra} }};"
    )
lines.append("/* End PBXBuildFile section */")

# PBXContainerItemProxy
lines.append("/* Begin PBXContainerItemProxy section */")
proxies = [
    (IDS["uiDepCoreProxy"], IDS["coreTarget"], "FuelRingsCore"),
    (IDS["widgetDepCoreProxy"], IDS["coreTarget"], "FuelRingsCore"),
    (IDS["widgetDepUIProxy"], IDS["uiTarget"], "FuelRingsUI"),
    (IDS["appDepCoreProxy"], IDS["coreTarget"], "FuelRingsCore"),
    (IDS["appDepUIProxy"], IDS["uiTarget"], "FuelRingsUI"),
    (IDS["appDepWidgetProxy"], IDS["widgetTarget"], "FuelRingsWidgetExtension"),
]
for pid, target_id, name in proxies:
    lines.append(
        f'\t\t{pid} /* PBXContainerItemProxy */ = {{isa = PBXContainerItemProxy; containerPortal = {IDS["project"]} /* Project object */; proxyType = 1; remoteGlobalIDString = {target_id}; remoteInfo = {name}; }};'
    )
lines.append("/* End PBXContainerItemProxy section */")

# PBXCopyFilesBuildPhase
lines.append("/* Begin PBXCopyFilesBuildPhase section */")
lines.append(f'\t\t{IDS["appEmbedPluginsPhase"]} /* Embed Foundation Extensions */ = {{')
lines.append("\t\t\tisa = PBXCopyFilesBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append('\t\t\tdstPath = "";')
lines.append("\t\t\tdstSubfolderSpec = 13;")
lines.append("\t\t\tfiles = (")
lines.append(f'\t\t\t\t{IDS["embedWidgetInApp"]} /* FuelRingsWidget.appex in Embed Foundation Extensions */,')
lines.append("\t\t\t);")
lines.append('\t\t\tname = "Embed Foundation Extensions";')
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")
lines.append("/* End PBXCopyFilesBuildPhase section */")

# PBXFileReference
lines.append("/* Begin PBXFileReference section */")
for path in core_files + ui_files + app_files + widget_files:
    name = Path(path).name
    lines.append(
        f'\t\t{file_ref_ids[path]} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; name = "{name}"; path = "{path}"; sourceTree = SOURCE_ROOT; }};'
    )

for path in extra_files:
    name = Path(path).name
    if path.endswith(".entitlements"):
        ftype = "text.plist.entitlements"
    elif path.endswith(".icns"):
        ftype = "image.icns"
    else:
        ftype = "text.plist.xml"
    lines.append(
        f'\t\t{file_ref_ids[path]} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {ftype}; name = "{name}"; path = "{path}"; sourceTree = SOURCE_ROOT; }};'
    )

lines.append(
    f'\t\t{IDS["coreProduct"]} /* libFuelRingsCore.a */ = {{isa = PBXFileReference; explicitFileType = archive.ar; includeInIndex = 0; path = libFuelRingsCore.a; sourceTree = BUILT_PRODUCTS_DIR; }};'
)
lines.append(
    f'\t\t{IDS["uiProduct"]} /* libFuelRingsUI.a */ = {{isa = PBXFileReference; explicitFileType = archive.ar; includeInIndex = 0; path = libFuelRingsUI.a; sourceTree = BUILT_PRODUCTS_DIR; }};'
)
lines.append(
    f'\t\t{IDS["widgetProduct"]} /* FuelRingsWidget.appex */ = {{isa = PBXFileReference; explicitFileType = "wrapper.app-extension"; includeInIndex = 0; path = FuelRingsWidget.appex; sourceTree = BUILT_PRODUCTS_DIR; }};'
)
lines.append(
    f'\t\t{IDS["appProduct"]} /* FuelRings.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = FuelRings.app; sourceTree = BUILT_PRODUCTS_DIR; }};'
)

system_fws = [
    (IDS["fwWidgetKit"], "WidgetKit.framework", "System/Library/Frameworks/WidgetKit.framework"),
    (IDS["fwAppIntents"], "AppIntents.framework", "System/Library/Frameworks/AppIntents.framework"),
    (IDS["fwSwiftUI"], "SwiftUI.framework", "System/Library/Frameworks/SwiftUI.framework"),
    (IDS["fwAppKit"], "AppKit.framework", "System/Library/Frameworks/AppKit.framework"),
    (IDS["fwServiceManagement"], "ServiceManagement.framework", "System/Library/Frameworks/ServiceManagement.framework"),
    (IDS["fwUserNotifications"], "UserNotifications.framework", "System/Library/Frameworks/UserNotifications.framework"),
]
for fid, name, path in system_fws:
    lines.append(
        f'\t\t{fid} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = wrapper.framework; name = {name}; path = {path}; sourceTree = SDKROOT; }};'
    )
lines.append(
    f'\t\t{IDS["locRefEn"]} /* en */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.strings; name = en; path = "AppConfig/Localizations/en.lproj/Localizable.strings"; sourceTree = SOURCE_ROOT; }};'
)
lines.append(
    f'\t\t{IDS["locRefZhHans"]} /* zh-Hans */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.strings; name = "zh-Hans"; path = "AppConfig/Localizations/zh-Hans.lproj/Localizable.strings"; sourceTree = SOURCE_ROOT; }};'
)
lines.append(
    f'\t\t{IDS["locRefJa"]} /* ja */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.strings; name = ja; path = "AppConfig/Localizations/ja.lproj/Localizable.strings"; sourceTree = SOURCE_ROOT; }};'
)
lines.append("/* End PBXFileReference section */")

# PBXFrameworksBuildPhase
lines.append("/* Begin PBXFrameworksBuildPhase section */")
fw_phases = [
    (IDS["uiFrameworksPhase"], [IDS["linkCoreInUI"]]),
    (
        IDS["widgetFrameworksPhase"],
        [
            IDS["linkCoreInWidget"],
            IDS["linkUIInWidget"],
            IDS["linkWidgetKitInWidget"],
            IDS["linkAppIntentsInWidget"],
            IDS["linkSwiftUIInWidget"],
        ],
    ),
    (
        IDS["appFrameworksPhase"],
        [
            IDS["linkCoreInApp"],
            IDS["linkUIInApp"],
            IDS["linkWidgetKitInApp"],
            IDS["linkAppIntentsInApp"],
            IDS["linkSwiftUIInApp"],
            IDS["linkAppKitInApp"],
            IDS["linkSMInApp"],
            IDS["linkUNInApp"],
        ],
    ),
]
for phase_id, items in fw_phases:
    lines.append(f"\t\t{phase_id} /* Frameworks */ = {{")
    lines.append("\t\t\tisa = PBXFrameworksBuildPhase;")
    lines.append("\t\t\tbuildActionMask = 2147483647;")
    lines.append("\t\t\tfiles = (")
    for item in items:
        lines.append(f"\t\t\t\t{item},")
    lines.append("\t\t\t);")
    lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    lines.append("\t\t};")
lines.append("/* End PBXFrameworksBuildPhase section */")

# PBXResourcesBuildPhase
lines.append("/* Begin PBXResourcesBuildPhase section */")
lines.append(f'\t\t{IDS["widgetResourcesPhase"]} /* Resources */ = {{')
lines.append("\t\t\tisa = PBXResourcesBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append("\t\t\tfiles = (")
lines.append(f'\t\t\t\t{IDS["resLocStringsInWidget"]} /* Localizable.strings in Resources */,')
lines.append("\t\t\t);")
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")
lines.append(f'\t\t{IDS["appResourcesPhase"]} /* Resources */ = {{')
lines.append("\t\t\tisa = PBXResourcesBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append("\t\t\tfiles = (")
lines.append(f'\t\t\t\t{IDS["resAppIconInApp"]} /* AppIcon.icns in Resources */,')
lines.append(f'\t\t\t\t{IDS["resLocStringsInApp"]} /* Localizable.strings in Resources */,')
lines.append("\t\t\t);")
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")
lines.append("/* End PBXResourcesBuildPhase section */")

# PBXGroup
lines.append("/* Begin PBXGroup section */")
lines.append(f'\t\t{IDS["mainGroup"]} = {{')
lines.append("\t\t\tisa = PBXGroup;")
lines.append("\t\t\tchildren = (")
lines.append(f'\t\t\t\t{IDS["sourcesGroup"]} /* Sources */,')
lines.append(f'\t\t\t\t{IDS["appConfigGroup"]} /* AppConfig */,')
lines.append(f'\t\t\t\t{IDS["frameworksGroup"]} /* Frameworks */,')
lines.append(f'\t\t\t\t{IDS["productsGroup"]} /* Products */,')
lines.append("\t\t\t);")
lines.append('\t\t\tsourceTree = "<group>";')
lines.append("\t\t};")

lines.append(f'\t\t{IDS["sourcesGroup"]} /* Sources */ = {{')
lines.append("\t\t\tisa = PBXGroup;")
lines.append("\t\t\tchildren = (")
for path in core_files + ui_files + app_files + widget_files:
    lines.append(f"\t\t\t\t{file_ref_ids[path]},")
lines.append("\t\t\t);")
lines.append('\t\t\tname = Sources;')
lines.append('\t\t\tsourceTree = "<group>";')
lines.append("\t\t};")

lines.append(f'\t\t{IDS["appConfigGroup"]} /* AppConfig */ = {{')
lines.append("\t\t\tisa = PBXGroup;")
lines.append("\t\t\tchildren = (")
for path in extra_files:
    lines.append(f"\t\t\t\t{file_ref_ids[path]},")
lines.append(f'\t\t\t\t{IDS["locVariantGroup"]} /* Localizable.strings */,')
lines.append("\t\t\t);")
lines.append('\t\t\tname = AppConfig;')
lines.append('\t\t\tsourceTree = "<group>";')
lines.append("\t\t};")

lines.append(f'\t\t{IDS["frameworksGroup"]} /* Frameworks */ = {{')
lines.append("\t\t\tisa = PBXGroup;")
lines.append("\t\t\tchildren = (")
for fid, _, _ in system_fws:
    lines.append(f"\t\t\t\t{fid},")
lines.append("\t\t\t);")
lines.append('\t\t\tname = Frameworks;')
lines.append('\t\t\tsourceTree = "<group>";')
lines.append("\t\t};")

lines.append(f'\t\t{IDS["productsGroup"]} /* Products */ = {{')
lines.append("\t\t\tisa = PBXGroup;")
lines.append("\t\t\tchildren = (")
lines.append(f'\t\t\t\t{IDS["appProduct"]} /* FuelRings.app */,')
lines.append(f'\t\t\t\t{IDS["widgetProduct"]} /* FuelRingsWidget.appex */,')
lines.append(f'\t\t\t\t{IDS["coreProduct"]} /* libFuelRingsCore.a */,')
lines.append(f'\t\t\t\t{IDS["uiProduct"]} /* libFuelRingsUI.a */,')
lines.append("\t\t\t);")
lines.append('\t\t\tname = Products;')
lines.append('\t\t\tsourceTree = "<group>";')
lines.append("\t\t};")
lines.append("/* End PBXGroup section */")

# PBXNativeTarget
lines.append("/* Begin PBXNativeTarget section */")
targets_spec = [
    (
        IDS["coreTarget"],
        "FuelRingsCore",
        "FuelRingsCore",
        "com.apple.product-type.library.static",
        IDS["coreProduct"],
        IDS["coreConfigList"],
        [IDS["coreSourcesPhase"]],
        [],
    ),
    (
        IDS["uiTarget"],
        "FuelRingsUI",
        "FuelRingsUI",
        "com.apple.product-type.library.static",
        IDS["uiProduct"],
        IDS["uiConfigList"],
        [IDS["uiSourcesPhase"], IDS["uiFrameworksPhase"]],
        [IDS["uiDepCore"]],
    ),
    (
        IDS["widgetTarget"],
        "FuelRingsWidgetExtension",
        "FuelRingsWidget",
        "com.apple.product-type.app-extension",
        IDS["widgetProduct"],
        IDS["widgetConfigList"],
        [IDS["widgetSourcesPhase"], IDS["widgetFrameworksPhase"], IDS["widgetResourcesPhase"]],
        [IDS["widgetDepCore"], IDS["widgetDepUI"]],
    ),
    (
        IDS["appTarget"],
        "FuelRings",
        "FuelRings",
        "com.apple.product-type.application",
        IDS["appProduct"],
        IDS["appConfigList"],
        [IDS["appSourcesPhase"], IDS["appFrameworksPhase"], IDS["appResourcesPhase"], IDS["appEmbedPluginsPhase"]],
        [IDS["appDepCore"], IDS["appDepUI"], IDS["appDepWidget"]],
    ),
]
for tid, name, product_name, ptype, prod_ref, cfg_list, phases, deps in targets_spec:
    lines.append(f"\t\t{tid} /* {name} */ = {{")
    lines.append("\t\t\tisa = PBXNativeTarget;")
    lines.append(f"\t\t\tbuildConfigurationList = {cfg_list};")
    lines.append("\t\t\tbuildPhases = (")
    for ph in phases:
        lines.append(f"\t\t\t\t{ph},")
    lines.append("\t\t\t);")
    lines.append("\t\t\tbuildRules = ();")
    lines.append("\t\t\tdependencies = (")
    for dep in deps:
        lines.append(f"\t\t\t\t{dep},")
    lines.append("\t\t\t);")
    lines.append(f"\t\t\tname = {name};")
    lines.append(f"\t\t\tproductName = {product_name};")
    lines.append(f"\t\t\tproductReference = {prod_ref};")
    lines.append(f'\t\t\tproductType = "{ptype}";')
    lines.append("\t\t};")
lines.append("/* End PBXNativeTarget section */")

# PBXProject
lines.append("/* Begin PBXProject section */")
lines.append(f'\t\t{IDS["project"]} /* Project object */ = {{')
lines.append("\t\t\tisa = PBXProject;")
lines.append("\t\t\tattributes = {")
lines.append("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
lines.append("\t\t\t\tLastSwiftUpdateCheck = 2600;")
lines.append("\t\t\t\tLastUpgradeCheck = 2600;")
lines.append("\t\t\t\tTargetAttributes = {")
style_attr = "Manual" if team_id else "Automatic"
for tid in [IDS["coreTarget"], IDS["uiTarget"], IDS["widgetTarget"], IDS["appTarget"]]:
    if team_id:
        lines.append(f"\t\t\t\t\t{tid} = {{ DevelopmentTeam = {team_id}; ProvisioningStyle = {style_attr}; }};")
    else:
        lines.append(f"\t\t\t\t\t{tid} = {{ ProvisioningStyle = {style_attr}; }};")
lines.append("\t\t\t\t};")
lines.append("\t\t\t};")
lines.append(f'\t\t\tbuildConfigurationList = {IDS["projectBuildConfigList"]};')
lines.append('\t\t\tcompatibilityVersion = "Xcode 14.0";')
lines.append("\t\t\tdevelopmentRegion = en;")
lines.append("\t\t\thasScannedForEncodings = 0;")
lines.append('\t\t\tknownRegions = (en, "zh-Hans", ja, Base);')
lines.append(f'\t\t\tmainGroup = {IDS["mainGroup"]};')
lines.append(f'\t\t\tproductRefGroup = {IDS["productsGroup"]} /* Products */;')
lines.append('\t\t\tprojectDirPath = "";')
lines.append('\t\t\tprojectRoot = "";')
lines.append("\t\t\ttargets = (")
lines.append(f'\t\t\t\t{IDS["appTarget"]} /* FuelRings */,')
lines.append(f'\t\t\t\t{IDS["widgetTarget"]} /* FuelRingsWidgetExtension */,')
lines.append(f'\t\t\t\t{IDS["coreTarget"]} /* FuelRingsCore */,')
lines.append(f'\t\t\t\t{IDS["uiTarget"]} /* FuelRingsUI */,')
lines.append("\t\t\t);")
lines.append("\t\t};")
lines.append("/* End PBXProject section */")

# PBXVariantGroup
lines.append("/* Begin PBXVariantGroup section */")
lines.append(f'\t\t{IDS["locVariantGroup"]} /* Localizable.strings */ = {{')
lines.append("\t\t\tisa = PBXVariantGroup;")
lines.append("\t\t\tchildren = (")
lines.append(f'\t\t\t\t{IDS["locRefEn"]} /* en */,')
lines.append(f'\t\t\t\t{IDS["locRefZhHans"]} /* zh-Hans */,')
lines.append(f'\t\t\t\t{IDS["locRefJa"]} /* ja */,')
lines.append("\t\t\t);")
lines.append("\t\t\tname = Localizable.strings;")
lines.append('\t\t\tsourceTree = "<group>";')
lines.append("\t\t};")
lines.append("/* End PBXVariantGroup section */")

# PBXSourcesBuildPhase
lines.append("/* Begin PBXSourcesBuildPhase section */")
sources_spec = [
    (IDS["coreSourcesPhase"], core_files),
    (IDS["uiSourcesPhase"], ui_files),
    (IDS["widgetSourcesPhase"], widget_files),
    (IDS["appSourcesPhase"], app_files),
]
for phase_id, files in sources_spec:
    lines.append(f"\t\t{phase_id} /* Sources */ = {{")
    lines.append("\t\t\tisa = PBXSourcesBuildPhase;")
    lines.append("\t\t\tbuildActionMask = 2147483647;")
    lines.append("\t\t\tfiles = (")
    for path in files:
        lines.append(f"\t\t\t\t{build_file_ids[path]},")
    lines.append("\t\t\t);")
    lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    lines.append("\t\t};")
lines.append("/* End PBXSourcesBuildPhase section */")

# PBXTargetDependency
lines.append("/* Begin PBXTargetDependency section */")
deps_spec = [
    (IDS["uiDepCore"], IDS["coreTarget"], IDS["uiDepCoreProxy"]),
    (IDS["widgetDepCore"], IDS["coreTarget"], IDS["widgetDepCoreProxy"]),
    (IDS["widgetDepUI"], IDS["uiTarget"], IDS["widgetDepUIProxy"]),
    (IDS["appDepCore"], IDS["coreTarget"], IDS["appDepCoreProxy"]),
    (IDS["appDepUI"], IDS["uiTarget"], IDS["appDepUIProxy"]),
    (IDS["appDepWidget"], IDS["widgetTarget"], IDS["appDepWidgetProxy"]),
]
for dep_id, target_id, proxy_id in deps_spec:
    lines.append(f"\t\t{dep_id} /* PBXTargetDependency */ = {{")
    lines.append("\t\t\tisa = PBXTargetDependency;")
    lines.append(f"\t\t\ttarget = {target_id};")
    lines.append(f"\t\t\ttargetProxy = {proxy_id};")
    lines.append("\t\t};")
lines.append("/* End PBXTargetDependency section */")

# XCBuildConfiguration
lines.append("/* Begin XCBuildConfiguration section */")


def add_build_config(cfg_id: str, name: str, settings: dict[str, str]):
    lines.append(f"\t\t{cfg_id} /* {name} */ = {{")
    lines.append("\t\t\tisa = XCBuildConfiguration;")
    lines.append("\t\t\tbuildSettings = {")
    for k, v in settings.items():
        lines.append(f"\t\t\t\t{k} = {v};")
    lines.append("\t\t\t};")
    lines.append(f"\t\t\tname = {name};")
    lines.append("\t\t};")


common_project = {
    "ALWAYS_SEARCH_USER_PATHS": "NO",
    "CLANG_ENABLE_MODULES": "YES",
    "CODE_SIGN_IDENTITY": f'"{sign_identity}"',
    "CODE_SIGN_STYLE": "Manual" if team_id else "Automatic",
    "ENABLE_STRICT_OBJC_MSGSEND": "YES",
    "MACOSX_DEPLOYMENT_TARGET": "14.0",
    "PROVISIONING_PROFILE_SPECIFIER": '""',
    "FUELRINGS_APP_GROUP_ID": f'"{app_group_id}"',
    "SDKROOT": "macosx",
    "SWIFT_VERSION": "6.0",
}
if team_id:
    common_project["DEVELOPMENT_TEAM"] = team_id

add_build_config(
    IDS["projectDebug"],
    "Debug",
    {
        **common_project,
        "DEBUG_INFORMATION_FORMAT": "dwarf",
        "ENABLE_TESTABILITY": "YES",
        "GCC_OPTIMIZATION_LEVEL": "0",
        "ONLY_ACTIVE_ARCH": "YES",
        "SWIFT_OPTIMIZATION_LEVEL": '"-Onone"',
    },
)
add_build_config(
    IDS["projectRelease"],
    "Release",
    {
        **common_project,
        "DEBUG_INFORMATION_FORMAT": '"dwarf-with-dsym"',
        "SWIFT_COMPILATION_MODE": "wholemodule",
        "SWIFT_OPTIMIZATION_LEVEL": '"-O"',
    },
)

for dbg_id, rel_id, mod_name in [
    (IDS["coreDebug"], IDS["coreRelease"], "FuelRingsCore"),
    (IDS["uiDebug"], IDS["uiRelease"], "FuelRingsUI"),
]:
    lib_settings = {
        "APPLICATION_EXTENSION_API_ONLY": "YES",
        "CODE_SIGNING_ALLOWED": "NO",
        "EXECUTABLE_PREFIX": "lib",
        "PRODUCT_MODULE_NAME": mod_name,
        "PRODUCT_NAME": mod_name,
        "SKIP_INSTALL": "YES",
    }
    add_build_config(dbg_id, "Debug", lib_settings)
    add_build_config(rel_id, "Release", lib_settings)

widget_settings = {
    "APPLICATION_EXTENSION_API_ONLY": "YES",
    "CODE_SIGN_ENTITLEMENTS": ".build/generated/FuelRingsWidget.entitlements",
    "GENERATE_INFOPLIST_FILE": "NO",
    "INFOPLIST_FILE": "AppConfig/FuelRingsWidget-Info.plist",
    "LD_RUNPATH_SEARCH_PATHS": '"$(inherited) @executable_path/../Frameworks @executable_path/../../../../Frameworks"',
    "PRODUCT_BUNDLE_IDENTIFIER": widget_bundle_id,
    "PRODUCT_MODULE_NAME": "FuelRingsWidget",
    "PRODUCT_NAME": "FuelRingsWidget",
    "SKIP_INSTALL": "YES",
    "SWIFT_EMIT_LOC_STRINGS": "YES",
}
add_build_config(IDS["widgetDebug"], "Debug", widget_settings)
add_build_config(IDS["widgetRelease"], "Release", widget_settings)

app_settings = {
    "CODE_SIGN_ENTITLEMENTS": ".build/generated/FuelRings.entitlements",
    "GENERATE_INFOPLIST_FILE": "NO",
    "INFOPLIST_FILE": "AppConfig/FuelRings-Info.plist",
    "LD_RUNPATH_SEARCH_PATHS": '"$(inherited) @executable_path/../Frameworks"',
    "PRODUCT_BUNDLE_IDENTIFIER": app_bundle_id,
    "PRODUCT_MODULE_NAME": "FuelRings",
    "PRODUCT_NAME": "FuelRings",
    "SWIFT_EMIT_LOC_STRINGS": "YES",
}
add_build_config(IDS["appDebug"], "Debug", app_settings)
add_build_config(IDS["appRelease"], "Release", app_settings)
lines.append("/* End XCBuildConfiguration section */")

# XCConfigurationList
lines.append("/* Begin XCConfigurationList section */")
cfg_lists = [
    (IDS["projectBuildConfigList"], IDS["projectDebug"], IDS["projectRelease"], "Release", "PBXProject"),
    (IDS["coreConfigList"], IDS["coreDebug"], IDS["coreRelease"], "Release", "FuelRingsCore"),
    (IDS["uiConfigList"], IDS["uiDebug"], IDS["uiRelease"], "Release", "FuelRingsUI"),
    (IDS["widgetConfigList"], IDS["widgetDebug"], IDS["widgetRelease"], "Release", "FuelRingsWidgetExtension"),
    (IDS["appConfigList"], IDS["appDebug"], IDS["appRelease"], "Release", "FuelRings"),
]
for list_id, dbg_id, rel_id, default_name, comment in cfg_lists:
    lines.append(f"\t\t{list_id} /* Build configuration list for {comment} */ = {{")
    lines.append("\t\t\tisa = XCConfigurationList;")
    lines.append("\t\t\tbuildConfigurations = (")
    lines.append(f"\t\t\t\t{dbg_id} /* Debug */,")
    lines.append(f"\t\t\t\t{rel_id} /* Release */,")
    lines.append("\t\t\t);")
    lines.append("\t\t\tdefaultConfigurationIsVisible = 0;")
    lines.append(f"\t\t\tdefaultConfigurationName = {default_name};")
    lines.append("\t\t};")
lines.append("/* End XCConfigurationList section */")

lines.append("\t};")
lines.append(f'\trootObject = {IDS["project"]} /* Project object */;')
lines.append("}")

PROJ_DIR.mkdir(parents=True, exist_ok=True)
(PROJ_DIR / "project.pbxproj").write_text("\n".join(lines) + "\n", encoding="utf-8")

SCHEME_DIR.mkdir(parents=True, exist_ok=True)
scheme_xml = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "2600"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{IDS["appTarget"]}"
               BuildableName = "FuelRings.app"
               BlueprintName = "FuelRings"
               ReferencedContainer = "container:FuelRings.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <LaunchAction
      buildConfiguration = "Release"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{IDS["appTarget"]}"
            BuildableName = "FuelRings.app"
            BlueprintName = "FuelRings"
            ReferencedContainer = "container:FuelRings.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
</Scheme>
"""
(SCHEME_DIR / "FuelRings.xcscheme").write_text(scheme_xml, encoding="utf-8")
print(f"Generated {PROJ_DIR} (bundle={app_bundle_id}, team={team_id or 'auto'}, appGroup={app_group_id})")
