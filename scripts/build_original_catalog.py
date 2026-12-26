import hashlib,json,sys
from pathlib import Path

root=Path(sys.argv[1]);dest=Path(sys.argv[2]);files=['cards','crabs','scenes','achievements','strings','flags']
data={name:json.loads((root/(name+'.json')).read_text()) for name in files}
assert len(data['cards'])==335 and len(data['crabs'])==140 and len(data['scenes'])==129 and len(data['achievements'])==17 and len(data['strings'])==7877 and len(data['flags'])==4
assert all('id' in x for x in data['cards'].values())
assert all('id' in x for x in data['crabs'].values())
assert all(x.get('id') and isinstance(x.get('lines'),list) for x in data['scenes'])
assert all(isinstance(x.get('play'),str) for x in data['cards'].values() if 'play' in x)
canonical={name:hashlib.sha256((root/(name+'.json')).read_bytes()).hexdigest() for name in files}
combined={'schemaVersion':1,'sourceCommit':'f0b230de1929520aff5f9ed4a2a231f0dcc32eea','source':'reference JSON extracted from the supplied upstream repository','counts':{'cards':335,'cardsWithEffect':271,'crabs':140,'scenes':129,'achievements':17,'strings':7877,'flags':4},'sourceHashes':canonical,**data}
dest.parent.mkdir(parents=True,exist_ok=True);dest.write_text(json.dumps(combined,ensure_ascii=False,separators=(',',':'))+'\n')
print(combined['counts'],dest.stat().st_size)
