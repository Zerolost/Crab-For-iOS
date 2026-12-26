import argparse,json,re
from pathlib import Path

class Parser:
  def __init__(self,text):self.text=text;self.i=0
  def skip(self):
    while self.i<len(self.text):
      if self.text[self.i].isspace() or self.text[self.i]=="&":self.i+=1;continue
      if self.text.startswith('//',self.i):
        end=self.text.find('\n',self.i);self.i=len(self.text) if end<0 else end+1;continue
      if self.text.startswith('/*',self.i):
        end=self.text.find('*/',self.i+2);self.i=len(self.text) if end<0 else end+2;continue
      break
  def value(self):
    self.skip();c=self.text[self.i]
    if c=='"':
      x,self.i=json.JSONDecoder().raw_decode(self.text,self.i);return x
    if c=='[':
      self.i+=1;out=[]
      while True:
        self.skip()
        if self.text[self.i]==']':self.i+=1;return out
        out.append(self.value());self.skip()
        if self.text[self.i]==',':self.i+=1
    if c=='(':
      self.i+=1;out=[]
      while True:
        self.skip()
        if self.text[self.i]==')':self.i+=1;return out
        out.append(self.value());self.skip()
        if self.text[self.i]==',':self.i+=1
    m=re.match(r'[A-Za-z_][A-Za-z_0-9]*',self.text[self.i:])
    if m:
      name=m.group();self.i+=len(name);self.skip()
      if name=='true':return True
      if name=='false':return False
      if self.i<len(self.text) and self.text[self.i]=='{':
        self.i+=1;out={}
        while True:
          self.skip()
          if self.text[self.i]=='}':self.i+=1;return out
          key=re.match(r'[A-Za-z_][A-Za-z_0-9]*',self.text[self.i:]).group();self.i+=len(key);self.skip();assert self.text[self.i]==':';self.i+=1;out[key]=self.value();self.skip()
          if self.text[self.i]==',':self.i+=1
      return {'$ref':name}
    m=re.match(r'-?\d+',self.text[self.i:])
    if m:self.i+=len(m.group());return int(m.group())
    raise ValueError(f'unexpected syntax at {self.i}: {self.text[self.i:self.i+60]}')

def parse_static(text,name):
  m=re.search(r'(?:pub\s+)?static\s+'+re.escape(name)+r'\s*:[^=]*=\s*&',text);assert m,name
  p=Parser(text);p.i=m.end();return p.value()

def main():
  a=argparse.ArgumentParser();a.add_argument('source',type=Path);a.add_argument('output',type=Path);a.add_argument('--state',type=Path,required=True);x=a.parse_args();text=x.source.read_text();state_text=x.state.read_text()
  names=re.findall(r'static\s+(LINES_[A-Z_]+|MOVES_[A-Z_]+)\s*:',text)
  tables={n:parse_static(text,n) for n in names}
  keys=['STRINGS','CARDS','CRABS','AWARDS','SCENES','ENEMIES']
  data={name.lower():parse_static(text,name) for name in keys}
  for scene in data['scenes']:
    ref=scene['lines'].get('$ref');assert ref in tables,ref;scene['lines']=tables[ref]
  for enemy in data['enemies']:
    ref=enemy['moves'].get('$ref');assert ref in tables,ref;enemy['moves']=tables[ref]
  mapping=re.search(r'fn card_to_crab.*?fn shuffle',state_text,re.S).group()
  data['cardToCrab']=dict(re.findall(r'"([A-Za-z0-9_]+)"\s*=>\s*"([A-Za-z0-9_]+)"',mapping))
  data['schemaVersion']=1
  data['upstreamSource']='host/src/content.rt'
  data['upstreamCommit']='f0b230de1929520aff5f9ed4a2a231f0dcc32eea'
  data['counts']={k.lower():len(data[k.lower()]) for k in keys}
  x.output.parent.mkdir(parents=True,exist_ok=True);x.output.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':'))+'\n')
  assert len(data['cards'])==16 and len(data['scenes'])==8 and len(data['enemies'])==3
  print(data['counts'],x.output.stat().st_size)
if __name__=='__main__':main()
