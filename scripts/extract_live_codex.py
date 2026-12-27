from __future__ import annotations
import hashlib
import json
import re
import sys
from pathlib import Path
from typing import Any


class Scanner:
  def __init__(self, source: str, position: int):
    self.source: str = source
    self.position: int = position

  def whitespace(self) -> None:
    while self.position < len(self.source) and self.source[self.position].isspace():
      self.position += 1

  def expect(self, value: str) -> None:
    self.whitespace()
    if not self.source.startswith(value, self.position):
      raise ValueError(f'expected {value!r} at {self.position}')
    self.position += len(value)

  def identifier(self) -> str:
    self.whitespace()
    match: re.Match[str] | None = re.match(r'[A-Za-z0-9_$]+', self.source[self.position:])
    if match is None:
      raise ValueError(f'expected identifier at {self.position}')
    self.position += len(match.group(0))
    return match.group(0)

  def js_string(self) -> str:
    self.whitespace()
    quote: str = self.source[self.position]
    if quote not in ('`', '"', "'"):
      raise ValueError(f'expected string at {self.position}')
    self.position += 1
    result: list[str] = []
    escapes: dict[str, str] = {'n': '\n', 'r': '\r', 't': '\t', 'b': '\b', 'f': '\f', 'v': '\v', '0': '\0'}
    while self.position < len(self.source):
      character: str = self.source[self.position]
      self.position += 1
      if character == quote:
        return ''.join(result)
      if character != '\\':
        result.append(character)
        continue
      if self.position >= len(self.source):
        raise ValueError('unterminated escape')
      escaped: str = self.source[self.position]
      self.position += 1
      if escaped in ('u', 'x'):
        length: int = 4 if escaped == 'u' else 2
        digits: str = self.source[self.position:self.position + length]
        if not re.fullmatch(r'[0-9A-Fa-f]{' + str(length) + r'}', digits):
          result.append(escaped)
          continue
        result.append(chr(int(digits, 16)))
        self.position += length
      elif escaped in ('\n', '\r'):
        if escaped == '\r' and self.position < len(self.source) and self.source[self.position] == '\n':
          self.position += 1
      else:
        result.append(escapes.get(escaped, escaped))
    raise ValueError('unterminated string')

  def text_value(self) -> str:
    self.whitespace()
    if self.source.startswith('t(g(', self.position):
      self.position += 4
      value: str = self.js_string()
      self.expect(',')
      self.whitespace()
      match: re.Match[str] | None = re.match(r'\d+', self.source[self.position:])
      if match is None:
        raise ValueError(f'missing decoder offset at {self.position}')
      offset: int = int(match.group(0))
      self.position += len(match.group(0))
      self.expect('))')
      return decode(value, offset)
    if self.source.startswith('g(', self.position):
      self.position += 2
      value = self.js_string()
      self.expect(',')
      self.whitespace()
      match = re.match(r'\d+', self.source[self.position:])
      if match is None:
        raise ValueError(f'missing decoder offset at {self.position}')
      offset = int(match.group(0))
      self.position += len(match.group(0))
      self.expect(')')
      return decode(value, offset)
    return self.js_string()

  def table(self) -> dict[str, list[str]]:
    result: dict[str, list[str]] = {}
    self.expect('{')
    while True:
      self.whitespace()
      if self.source.startswith('}', self.position):
        self.position += 1
        return result
      key: str = self.identifier()
      self.expect(':')
      self.expect('[')
      values: list[str] = []
      while True:
        self.whitespace()
        if self.source.startswith(']', self.position):
          self.position += 1
          break
        values.append(self.text_value())
        self.whitespace()
        if self.source.startswith(',', self.position):
          self.position += 1
          continue
        self.expect(']')
        break
      if len(values) != 3:
        raise ValueError(f'{key} has {len(values)} fields')
      result[key] = values
      self.whitespace()
      if self.source.startswith(',', self.position):
        self.position += 1
        continue
      self.expect('}')
      return result


def decode(value: str, offset: int) -> str:
  result: list[str] = []
  for character in value:
    code: int = ord(character)
    if 19968 <= code <= 40869:
      code = 19968 + ((code - 19968 - offset) % 20902)
    elif 97 <= code <= 122:
      code = 97 + ((code - 97 - offset) % 26)
    elif 65 <= code <= 90:
      code = 65 + ((code - 65 - offset) % 26)
    result.append(chr(code))
  return ''.join(result)


def main(source_path: Path, output_path: Path) -> None:
  source: str = source_path.read_text()
  marker: int = source.find('ie={')
  end: int = source.find('},ae=', marker)
  if marker < 0 or end < 0:
    raise ValueError('live codex source boundaries not found')
  scanner: Scanner = Scanner(source, marker + 3)
  entries: dict[str, list[str]] = scanner.table()
  if scanner.position != end + 1:
    raise ValueError(f'codex table ended at {scanner.position}, expected {end + 1}')
  if len(entries) != 52:
    raise ValueError(f'expected 52 codex entries, found {len(entries)}')
  result: dict[str, Any] = {
    'source': 'cubk.cn live 2.6 game.js',
    'sourceBytes': source_path.stat().st_size,
    'sourceSha256': hashlib.sha256(source_path.read_bytes()).hexdigest(),
    'tableSymbol': 'ie',
    'tableOffsetBytes': len(source[:marker].encode()),
    'count': len(entries),
    'entries': [{'id': key, 'name': value[0], 'quote1': value[1], 'quote2': value[2], 'status': 'baseline-only-not-native-parity-verified'} for key, value in entries.items()]
  }
  output_path.parent.mkdir(parents=True, exist_ok=True)
  output_path.write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n')
  print(json.dumps({'count': result['count'], 'sourceSha256': result['sourceSha256'], 'tableOffsetBytes': result['tableOffsetBytes']}))


if __name__ == '__main__':
  main(Path(sys.argv[1]), Path(sys.argv[2]))
