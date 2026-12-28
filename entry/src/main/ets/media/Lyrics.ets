export class LyricLine {
  time: number;
  text: string;

  constructor(time: number, text: string) {
    this.time = time;
    this.text = text;
  }
}

export class Lyrics {
  static parse(source: string): LyricLine[] {
    const lines: LyricLine[] = [];
    const plain: LyricLine[] = [];
    let offset = 0;
    for (const raw of source.replace(/^\uFEFF/, '').split(/\r\n|\r|\n/)) {
      const line = raw.trim();
      if (!line) {
        continue;
      }
      const shift = /^\[offset:\s*([+-]?\d+)\]/i.exec(line);
      if (shift !== null) {
        offset = Number(shift[1]);
        continue;
      }
      const pattern = /\[(\d+):(\d{1,2})(?:[.:](\d{1,3}))?\]/g;
      const text = line.replace(pattern, '').trim();
      if (text === '') {
        continue;
      }
      let match = pattern.exec(line);
      if (match === null && !/^\[[a-z]+:/i.test(line)) {
        plain.push(new LyricLine(-1, text));
      }
      while (match !== null) {
        const ms = Number(((match[3] ?? '') + '000').substring(0, 3));
        lines.push(new LyricLine((Number(match[1]) * 60 + Number(match[2])) * 1000 + ms, text));
        match = pattern.exec(line);
      }
    }
    if (lines.length === 0) {
      return plain;
    }
    for (const item of lines) {
      item.time = Math.max(0, item.time - offset);
    }
    return lines.sort((a: LyricLine, b: LyricLine) => a.time - b.time);
  }

  static active(lines: LyricLine[], positionMs: number): number {
    if (lines.length === 0 || lines[0].time < 0) {
      return -1;
    }
    let lo = 0;
    let hi = lines.length;
    while (lo < hi) {
      const mid = Math.floor((lo + hi) / 2);
      if (lines[mid].time <= positionMs) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo - 1;
  }
}
