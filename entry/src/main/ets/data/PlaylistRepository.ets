import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { PlaylistInfo, Song } from '../model/Song';
import { Database } from './Database';
import { LibraryRepository } from './LibraryRepository';

export class PlaylistRepository {
  static async list(context: common.Context): Promise<PlaylistInfo[]> {
    const store = await Database.getStore(context);
    const rs = await store.querySql(`SELECT p.id, p.name, COUNT(l.song_id) AS cnt,
      MIN(NULLIF(s.cover_path,'')) AS cover FROM playlists p
      LEFT JOIN playlist_songs l ON l.playlist_id = p.id
      LEFT JOIN songs s ON l.song_id = s.id
      GROUP BY p.id ORDER BY p.id DESC`);
    const result: PlaylistInfo[] = [];
    try {
      while (rs.goToNextRow()) {
        const item = new PlaylistInfo();
        item.id = rs.getLong(0);
        item.name = rs.getString(1);
        item.songCount = rs.getLong(2);
        item.cover = rs.isColumnNull(3) ? '' : rs.getString(3);
        result.push(item);
      }
    } finally {
      rs.close();
    }
    return result;
  }

  static async songs(context: common.Context, playlistId: number): Promise<Song[]> {
    const store = await Database.getStore(context);
    const rs = await store.querySql(`SELECT s.*, l.song_id AS link_id, t.metadata AS metadata
      FROM playlist_songs l LEFT JOIN songs s ON l.song_id = s.id
      LEFT JOIN online_tracks t ON l.song_id = -t.id
      WHERE l.playlist_id = ? ORDER BY l.position, l.rowid`, [playlistId]);
    const result: Song[] = [];
    try {
      while (rs.goToNextRow()) {
        const id = rs.getLong(rs.getColumnIndex('link_id'));
        if (id > 0 && !rs.isColumnNull(rs.getColumnIndex('id'))) {
          result.push(LibraryRepository.songFromRow(rs));
        } else if (id < 0 && !rs.isColumnNull(rs.getColumnIndex('metadata'))) {
          const song = JSON.parse(rs.getString(rs.getColumnIndex('metadata'))) as Song;
          song.id = id;
          result.push(song);
        }
      }
    } finally {
      rs.close();
    }
    return result;
  }

  static async save(context: common.Context, name: string, id: number): Promise<number> {
    const store = await Database.getStore(context);
    if (id > 0) {
      const where = new relationalStore.RdbPredicates('playlists');
      where.equalTo('id', id);
      await store.update({ 'name': name }, where);
      return id;
    }
    return store.insert('playlists', { 'name': name, 'created_at': Date.now() });
  }

  static async deleteList(context: common.Context, id: number): Promise<void> {
    const store = await Database.getStore(context);
    await store.executeSql('DELETE FROM playlists WHERE id = ?', [id]);
  }

  static async add(context: common.Context, playlistId: number, song: Song): Promise<boolean> {
    const store = await Database.getStore(context);
    let songId = song.id;
    if (song.onlineMid !== '') {
      await store.executeSql('INSERT OR IGNORE INTO online_tracks(mid, metadata) VALUES (?, ?)',
        [song.onlineMid, JSON.stringify(song)]);
      const rs = await store.querySql('SELECT id FROM online_tracks WHERE mid = ?', [song.onlineMid]);
      try {
        if (!rs.goToNextRow()) {
          throw new Error('缺少歌曲信息');
        }
        songId = -rs.getLong(0);
      } finally {
        rs.close();
      }
    }
    const rs = await store.querySql(`SELECT MAX(position), MAX(CASE WHEN song_id = ? THEN 1 ELSE 0 END)
      FROM playlist_songs WHERE playlist_id = ?`, [songId, playlistId]);
    let position = 0;
    try {
      if (rs.goToNextRow() && !rs.isColumnNull(0)) {
        if (rs.getLong(1) === 1) {
          return false;
        }
        position = rs.getLong(0) + 1;
      }
    } finally {
      rs.close();
    }
    await store.insert('playlist_songs', { 'playlist_id': playlistId, 'song_id': songId, 'position': position });
    return true;
  }

  static async remove(context: common.Context, playlistId: number, songId: number): Promise<void> {
    const store = await Database.getStore(context);
    await store.executeSql('DELETE FROM playlist_songs WHERE playlist_id = ? AND song_id = ?', [playlistId, songId]);
  }
}
