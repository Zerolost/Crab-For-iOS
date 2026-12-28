from __future__ import annotations

import argparse
import hashlib
import re
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[1] / "App" / "CrabNative.xcodeproj" / "project.pbxproj"
PREFIX = "crabnative-ui:"
SEEDS = {
  "target": "test_target",
  "product": "test_product",
  "group": "ui_group",
  "config_list": "test_config_list",
}
IDS = {
  "target": "F3FB90008CAE159504F31076",
  "product": "7124F627535A94EE7FA49EFC",
  "group": "B209BC3071512C2D07F96DC0",
  "source_ref": "7ECDC61745AF60ED3C5EE951",
  "source_build": "BA098B82A7968AEBA13B8D83",
  "sources_phase": "B9E9E9CDA8C2066F5A96CC78",
  "frameworks_phase": "718756B4D722FAA66DA2A37A",
  "resources_phase": "FD4838AAE208998FEAEE5F90",
  "config_list": "9F15454F29580835D9E91767",
  "debug_config": "7B228FECFC5133BA13D1012C",
  "release_config": "08E849134540302D0130A9D5",
  "dependency": "74FF4480F6FE9C7E8F6AAE92",
  "proxy": "A6868102153BA3A7466B8585",
  "test_framework_ref": "0A59AAEA4EBDFCC0AD16F470",
  "test_framework_build": "511FB38AC0FFECAC6AFA1A16",
}


def identifier(name: str) -> str:
  seed: str = SEEDS.get(name, name)
  return hashlib.md5((PREFIX + seed).encode("utf-8")).hexdigest()[:24].upper()


def matching_brace(text: str, opening: int) -> int:
  depth: int = 0
  quoted: bool = False
  escaped: bool = False
  for index in range(opening, len(text)):
    character: str = text[index]
    if quoted:
      if escaped:
        escaped = False
      elif character == "\\":
        escaped = True
      elif character == '"':
        quoted = False
    elif character == '"':
      quoted = True
    elif character == "{":
      depth += 1
    elif character == "}":
      depth -= 1
      if depth == 0:
        return index
  raise ValueError("Unbalanced braces in project.pbxproj")


def parse_objects(text: str) -> tuple[int, int, dict[str, tuple[int, int, str]]]:
  marker: re.Match[str] | None = re.search(r"\bobjects\s*=\s*\{", text)
  if marker is None:
    raise ValueError("PBXProject objects dictionary was not found")
  opening: int = marker.end() - 1
  closing: int = matching_brace(text, opening)
  objects: dict[str, tuple[int, int, str]] = {}
  pattern: re.Pattern[str] = re.compile(r"(?m)^([A-F0-9]{24})\s*=\s*\{")
  for match in pattern.finditer(text, opening + 1, closing):
    object_open: int = match.end() - 1
    object_close: int = matching_brace(text, object_open)
    objects[match.group(1)] = (object_open, object_close, text[object_open + 1:object_close])
  return opening, closing, objects


def property_value(body: str, key: str) -> str:
  match: re.Match[str] | None = re.search(rf"\b{re.escape(key)}\s*=\s*([^;]+);", body)
  if match is None:
    raise ValueError(f"Missing project property: {key}")
  return match.group(1).strip()


def append_list_value(body: str, key: str, value: str) -> str:
  pattern: re.Pattern[str] = re.compile(rf"\b{re.escape(key)}\s*=\s*\(([^)]*)\);")
  match: re.Match[str] | None = pattern.search(body)
  if match is None:
    raise ValueError(f"Missing project list property: {key}")
  raw: str = match.group(1).rstrip().rstrip(",").rstrip()
  values: list[str] = [item.strip() for item in match.group(1).split(",") if item.strip()]
  if value in values:
    return body
  separator: str = "" if not values else ","
  replacement: str = raw + separator + value + ","
  return body[:match.start(1)] + replacement + body[match.end(1):]


def is_target(body: str, name: str) -> bool:
  return "isa = PBXNativeTarget;" in body and re.search(rf"\bname\s*=\s*{re.escape(name)};", body) is not None


def object_for(objects: dict[str, tuple[int, int, str]], object_id: str, kind: str) -> str:
  if object_id not in objects:
    raise ValueError(f"Missing {kind} object {object_id}")
  return objects[object_id][2]


def build_configuration(object_id: str, name: str) -> str:
  settings: list[str] = [
    "ALWAYS_EMBED_SWIFT_STANDARD_LIBRARIES = YES;",
    "GENERATE_INFOPLIST_FILE = YES;",
    "IPHONEOS_DEPLOYMENT_TARGET = 16.0;",
    "PRODUCT_BUNDLE_IDENTIFIER = local.cubk.crabnative.uitests;",
    "PRODUCT_NAME = CrabNative-UI;",
    "SDKROOT = iphoneos;",
    'SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";',
    "SWIFT_VERSION = 5.0;",
    'TARGETED_DEVICE_FAMILY = "1,2";',
    "TEST_TARGET_NAME = CrabNative;",
    'LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks", "@loader_path/Frameworks");',
  ]
  return f"{object_id} = {{isa = XCBuildConfiguration; buildSettings = {{{' '.join(settings)}}}; name = {name}; }};"


def validate_ui_target(text: str, project_path: Path) -> None:
  objects: dict[str, tuple[int, int, str]] = parse_objects(text)[2]
  target: str = object_for(objects, IDS['target'], 'UI target')
  if not is_target(target, 'CrabNative-UI'):
    raise ValueError('UI target name or type is invalid')
  group: str = object_for(objects, IDS['group'], 'UI group')
  source: str = object_for(objects, IDS['source_ref'], 'UI source')
  source_build: str = object_for(objects, IDS['source_build'], 'UI source build')
  source_phase: str = object_for(objects, IDS['sources_phase'], 'UI source phase')
  if property_value(group, 'path').strip('"') != 'UITests':
    raise ValueError('UI group must be relative to the App project directory: UITests')
  if property_value(group, 'sourceTree').strip('"') != '<group>':
    raise ValueError('Unexpected UI group source tree')
  if IDS['source_ref'] not in property_value(group, 'children'):
    raise ValueError('UI source reference is not in its group')
  if property_value(source, 'path').strip('"') != 'NativeLauncherUITests.swift':
    raise ValueError('Unexpected UI test source path')
  if property_value(source_build, 'fileRef') != IDS['source_ref']:
    raise ValueError('UI source build does not reference the Swift test file')
  if IDS['source_build'] not in property_value(source_phase, 'files'):
    raise ValueError('Swift test file is not in the UI sources phase')
  if IDS['sources_phase'] not in property_value(target, 'buildPhases'):
    raise ValueError('UI sources phase is not in the UI target')
  projects: list[str] = [body for _, _, body in objects.values() if 'isa = PBXProject;' in body]
  if len(projects) != 1 or IDS['target'] not in property_value(projects[0], 'targets'):
    raise ValueError('UI target is missing from the PBXProject target list')
  root_group: str = object_for(objects, property_value(projects[0], 'mainGroup'), 'main group')
  if IDS['group'] not in property_value(root_group, 'children'):
    raise ValueError('UI group must be a direct child of the App root group')
  actual_source: Path = project_path.parent.parent / 'UITests' / 'NativeLauncherUITests.swift'
  if not actual_source.is_file():
    raise ValueError(f'UI test file does not exist: {actual_source}')
  if re.search(r',\s*,', text):
    raise ValueError('Project contains empty PBX list entries; remove them before running Xcode')
  scheme_path: Path = project_path.parent / 'xcshareddata/xcschemes/CrabNative-UI.xcscheme'
  if not scheme_path.is_file():
    raise ValueError(f'Shared UI scheme is missing: {scheme_path}')
  import xml.etree.ElementTree as ET
  scheme: ET.Element = ET.fromstring(scheme_path.read_text(encoding='utf-8'))
  blueprints: set[str] = {str(node.get('BlueprintIdentifier')) for node in scheme.iter('BuildableReference')}
  if IDS['target'] not in blueprints or any(identifier not in objects for identifier in blueprints):
    raise ValueError('Shared UI scheme references a missing or incorrect target')


def main() -> None:
  parser: argparse.ArgumentParser = argparse.ArgumentParser()
  parser.add_argument("--project", type=Path, default=PROJECT)
  arguments: argparse.Namespace = parser.parse_args()
  project_path: Path = arguments.project
  text: str = project_path.read_text(encoding="utf-8")
  for name, object_id in IDS.items():
    if object_id != identifier(name):
      raise ValueError(f"Unexpected deterministic identifier for {name}")
  _, _, objects = parse_objects(text)
  app_targets: list[tuple[str, str]] = [(object_id, body) for object_id, (_, _, body) in objects.items() if is_target(body, "CrabNative")]
  project_objects: list[tuple[str, str]] = [(object_id, body) for object_id, (_, _, body) in objects.items() if "isa = PBXProject;" in body]
  if len(app_targets) != 1 or len(project_objects) != 1:
    raise ValueError("Expected exactly one CrabNative app target and PBXProject")
  existing: list[str] = [object_id for object_id, (_, _, body) in objects.items() if is_target(body, "CrabNative-UI")]
  if existing:
    missing: list[str] = [object_id for object_id in IDS.values() if object_id not in objects]
    if missing:
      raise ValueError("Existing UI-test target is incomplete; regenerate the project before retrying")
    group_body: str = objects[IDS['group']][2]
    group_path: str = property_value(group_body, 'path').strip('"')
    if group_path == 'App/UITests':
      repaired_group: str = re.sub(r'\bpath\s*=\s*(?:App/UITests|"App/UITests");', 'path = UITests;', group_body, count=1)
      group_range: tuple[int, int, str] = objects[IDS['group']]
      text = text[:group_range[0] + 1] + repaired_group + text[group_range[1]:]
      validate_ui_target(text, project_path)
      project_path.write_text(text, encoding='utf-8')
      print('Repaired legacy UI group path; target references validated')
    else:
      validate_ui_target(text, project_path)
      print('CrabNative-UI target already exists; paths and references validated; no changes made')
    return
  collisions: list[str] = [object_id for object_id in IDS.values() if object_id in objects]
  if collisions:
    raise ValueError(f"Deterministic UI-test IDs collide with project objects: {collisions}")
  app_id: str = app_targets[0][0]
  project_id: str = project_objects[0][0]
  project_body: str = project_objects[0][1]
  root_group_id: str = property_value(project_body, "mainGroup")
  products_group_id: str = property_value(project_body, "productRefGroup")
  required_groups: list[str] = [root_group_id, products_group_id]
  for group_id in required_groups:
    body: str = object_for(objects, group_id, "PBXGroup")
    if "isa = PBXGroup;" not in body:
      raise ValueError(f"Object {group_id} is not a PBXGroup")
  modified: dict[str, str] = {}
  for object_id, key, value in [
    (project_id, "targets", IDS["target"]),
    (root_group_id, "children", IDS["group"]),
    (products_group_id, "children", IDS["product"]),
  ]:
    modified[object_id] = append_list_value(objects[object_id][2], key, value)
  edits: list[tuple[int, int, str]] = [(objects[object_id][0] + 1, objects[object_id][1], body) for object_id, body in modified.items()]
  for start, end, body in sorted(edits, reverse=True):
    text = text[:start] + body + text[end:]
  _, object_end, _ = parse_objects(text)
  test_id: str = IDS["target"]
  blocks: list[str] = [
    f'{IDS["source_ref"]} = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = NativeLauncherUITests.swift; sourceTree = "<group>"; }};',
    f'{IDS["source_build"]} = {{isa = PBXBuildFile; fileRef = {IDS["source_ref"]}; }};',
    f'{IDS["test_framework_build"]} = {{isa = PBXBuildFile; fileRef = {IDS["test_framework_ref"]}; }};',
    f'{IDS["test_framework_ref"]} = {{isa = PBXFileReference; lastKnownFileType = wrapper.framework; name = XCTest.framework; path = Developer/Library/Frameworks/XCTest.framework; sourceTree = DEVELOPER_DIR; }};',
    f'{IDS["product"]} = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = CrabNative-UI.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};',
    f'{IDS["group"]} = {{isa = PBXGroup; name = UITests; path = UITests; sourceTree = "<group>"; children = ({IDS["source_ref"]},); }};',
    f'{IDS["sources_phase"]} = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({IDS["source_build"]},); runOnlyForDeploymentPostprocessing = 0; }};',
    f'{IDS["frameworks_phase"]} = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = ({IDS["test_framework_build"]},); runOnlyForDeploymentPostprocessing = 0; }};',
    f'{IDS["resources_phase"]} = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};',
    f'{IDS["proxy"]} = {{isa = PBXContainerItemProxy; containerPortal = {project_id}; proxyType = 1; remoteGlobalIDString = {app_id}; remoteInfo = CrabNative; }};',
    f'{IDS["dependency"]} = {{isa = PBXTargetDependency; target = {app_id}; targetProxy = {IDS["proxy"]}; }};',
    f'{test_id} = {{isa = PBXNativeTarget; buildConfigurationList = {IDS["config_list"]}; buildPhases = ({IDS["sources_phase"]},{IDS["frameworks_phase"]},{IDS["resources_phase"]},); buildRules = (); dependencies = ({IDS["dependency"]},); name = CrabNative-UI; productName = CrabNative-UI; productReference = {IDS["product"]}; productType = "com.apple.product-type.bundle.ui-testing"; }};',
    build_configuration(IDS["debug_config"], "Debug"),
    build_configuration(IDS["release_config"], "Release"),
    f'{IDS["config_list"]} = {{isa = XCConfigurationList; buildConfigurations = ({IDS["debug_config"]},{IDS["release_config"]},); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};',
  ]
  text = text[:object_end] + "\n" + "\n".join(blocks) + "\n" + text[object_end:]
  validate_ui_target(text, project_path)
  project_path.write_text(text, encoding="utf-8")
  print(f"Added CrabNative-UI target ({test_id}) to {project_path}")


if __name__ == "__main__":
  main()
