from __future__ import annotations
import re
from pathlib import Path
root=Path(__file__).resolve().parents[1]
s=(root/'App/Sources/NativeHomeChrome.m').read_text()
expected=['CGRectMake(54.84,54.84,1256.31,677.5)','CGRectMake(484.14,94.81,397.72,87.49)','CGRectMake(484.14,y,397.72,65.8125)','CGRectMake(910.69,617.95,384,97.94)','CGRectMake(54.84,595.2,1256.31,137.14)','CGRectMake(0,732.34,1366,35.66)']
for value in expected:
  assert value in s,value
assert 'CGAffineTransformMakeScale(_scaleValue,_scaleValue)' in s
assert 'CADisplayLink' in s
assert 'verticalVelocity-=1250*dt' in s
print('native title geometry, scaling and crab animation anchors verified')
