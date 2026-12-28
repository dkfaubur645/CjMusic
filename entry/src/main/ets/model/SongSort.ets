import { intl } from '@kit.LocalizationKit';
import { Song } from './Song';

export class SongSort {
  static readonly keys: string[] = ['title', 'artist', 'album', 'added', 'mtime', 'duration', 'fileName'];
  static readonly labels: string[] = ['歌名', '歌手', '专辑', '导入时间', '修改时间', '时长', '文件名'];
  private static collator: intl.Collator = new intl.Collator('zh-CN', { numeric: true, sensitivity: 'base' });

  static label(key: string): string {
    return SongSort.labels[Math.max(0, SongSort.keys.indexOf(key))];
  }

  static sorted(songs: Song[], key: string, descending: boolean): Song[] {
    const result = songs.slice();
    const direction = descending ? -1 : 1;
    return result.sort((a: Song, b: Song): number => {
      let cmp = 0;
      switch (key) {
        case 'artist':
          cmp = SongSort.collator.compare(a.artist, b.artist);
          break;
        case 'album':
          cmp = SongSort.collator.compare(a.album, b.album);
          break;
        case 'fileName':
          cmp = SongSort.collator.compare(a.fileName, b.fileName);
          break;
        case 'added':
          cmp = a.id - b.id;
          break;
        case 'mtime':
          cmp = a.mtime - b.mtime;
          break;
        case 'duration':
          if ((a.durationMs <= 0) !== (b.durationMs <= 0)) {
            return a.durationMs <= 0 ? 1 : -1;
          }
          cmp = a.durationMs - b.durationMs;
          break;
      }
      if (cmp === 0) {
        cmp = SongSort.collator.compare(a.title, b.title);
      }
      return cmp === 0 ? a.id - b.id : cmp * direction;
    });
  }
}
