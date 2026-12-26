from pathlib import Path
import plistlib,struct,sys,zipfile
app=Path(sys.argv[1]).resolve()
out=Path(sys.argv[2]).resolve()
assert (app/'CrabNative').is_file()
info=plistlib.loads((app/'Info.plist').read_bytes())
assert info['CFBundleIdentifier']=='local.cubk.crabnative'
assert info['CFBundleExecutable']=='CrabNative'
assert not (app/'embedded.mobileprovision').exists()
assert not (app/'_CodeSignature').exists()
binary=(app/'CrabNative').read_bytes()
magic,cpu,_,filetype,count=struct.unpack_from('<5I',binary)
assert magic==0xfeedfacf and cpu==0x100000c and filetype==2
out.parent.mkdir(parents=True,exist_ok=True)
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
  for p in sorted(app.rglob('*')):
    if p.is_file():
      z.write(p,'Payload/CrabNative.app/'+p.relative_to(app).as_posix())
with zipfile.ZipFile(out) as z:
  assert z.testzip() is None
  assert 'Payload/CrabNative.app/CrabNative' in z.namelist()
  assert 'Payload/CrabNative.app/embedded.mobileprovision' not in z.namelist()
print('unsigned IPA verified',out.stat().st_size)
