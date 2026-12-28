from __future__ import annotations
import importlib.util
import subprocess
import sys
import tempfile
from pathlib import Path

root: Path = Path(__file__).resolve().parents[1]
injector: Path = root / 'scripts/add_ui_test_target.py'
spec: importlib.machinery.ModuleSpec = importlib.util.spec_from_file_location('ui_target_injector', injector)
module: object = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
project: Path = root / 'App/CrabNative.xcodeproj/project.pbxproj'
text: str = project.read_text(encoding='utf-8')
objects: dict[str,tuple[int,int,str]] = module.parse_objects(text)[2]
group: str = objects[module.IDS['group']][2]
assert module.property_value(group, 'path').strip('"') == 'UITests', 'UI target must resolve under App/UITests, not App/App/UITests'
assert (project.parent.parent / module.property_value(group, 'path').strip('"') / 'NativeLauncherUITests.swift').is_file()
module.validate_ui_target(text, project)
with tempfile.TemporaryDirectory(prefix='crab-ui-injector-') as directory:
  base: Path = Path(directory)
  fake_project: Path = base / 'App/CrabNative.xcodeproj/project.pbxproj'
  fake_project.parent.mkdir(parents=True)
  fake_scheme: Path = fake_project.parent / 'xcshareddata/xcschemes/CrabNative-UI.xcscheme'
  fake_scheme.parent.mkdir(parents=True)
  fake_scheme.write_text((project.parent / 'xcshareddata/xcschemes/CrabNative-UI.xcscheme').read_text(encoding='utf-8'), encoding='utf-8')
  ui_directory: Path = base / 'App/UITests'
  ui_directory.mkdir(parents=True)
  (ui_directory / 'NativeLauncherUITests.swift').write_text('import XCTest\n', encoding='utf-8')
  wrong_text: str = text.replace('path = UITests;', 'path = App/UITests;')
  assert wrong_text != text
  fake_project.write_text(wrong_text, encoding='utf-8')
  repaired: subprocess.CompletedProcess[str] = subprocess.run([sys.executable, '-S', str(injector), '--project', str(fake_project)], capture_output=True, text=True)
  assert repaired.returncode == 0, repaired.stderr
  repaired_text: str = fake_project.read_text(encoding='utf-8')
  assert 'path = App/UITests;' not in repaired_text
  module.validate_ui_target(repaired_text, fake_project)
  repeated: subprocess.CompletedProcess[str] = subprocess.run([sys.executable, '-S', str(injector), '--project', str(fake_project)], capture_output=True, text=True)
  assert repeated.returncode == 0, repeated.stderr
  assert repaired_text == fake_project.read_text(encoding='utf-8')
  broken_text: str = repaired_text.replace('fileRef = '+module.IDS['source_ref']+';', 'fileRef = '+module.IDS['product']+';')
  fake_project.write_text(broken_text, encoding='utf-8')
  rejected: subprocess.CompletedProcess[str] = subprocess.run([sys.executable, '-S', str(injector), '--project', str(fake_project)], capture_output=True, text=True)
  assert rejected.returncode != 0
  assert fake_project.read_text(encoding='utf-8') == broken_text
print('UI target regression: actual file path, phase membership, legacy repair, idempotence and invalid-reference rejection passed')
