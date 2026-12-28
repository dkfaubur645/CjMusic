import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Database } from './Database';
import { Song, AlbumInfo, ArtistInfo, FolderInfo } from '../model/Song';

export class SongFileMeta {
  uri: string = '';
  size: number = 0;
  mtime: number = 0;
}

export class LibraryRepository {
  static songFromRow(rs: relationalStore.ResultSet): Song {
    const song = new Song();
    song.id = rs.getLong(rs.getColumnIndex('id'));
    song.uri = rs.getString(rs.getColumnIndex('uri'));
    song.folderUri = rs.getString(rs.getColumnIndex('folder_uri'));
    song.fileName = rs.getString(rs.getColumnIndex('file_name'));
    song.originalTitle = rs.getString(rs.getColumnIndex('title'));
    const custom = rs.getString(rs.getColumnIndex('custom_title'));
    song.title = custom === '' ? song.originalTitle : custom;
    song.artist = rs.getString(rs.getColumnIndex('artist'));
    song.album = rs.getString(rs.getColumnIndex('album'));
    song.durationMs = rs.getLong(rs.getColumnIndex('duration_ms'));
    song.size = rs.getLong(rs.getColumnIndex('size'));
    song.mtime = rs.getLong(rs.getColumnIndex('mtime'));
    song.suffix = rs.getString(rs.getColumnIndex('suffix'));
    song.coverPath = rs.getString(rs.getColumnIndex('cover_path'));
    song.hasLyric = rs.getLong(rs.getColumnIndex('has_lyric')) !== 0;
    return song;
  }

  private static songToBucket(song: Song): relationalStore.ValuesBucket {
    const bucket: relationalStore.ValuesBucket = {
      'uri': song.uri,
      'folder_uri': song.folderUri,
      'file_name': song.fileName,
      'title': song.title,
      'artist': song.artist,
      'album': song.album,
      'duration_ms': song.durationMs,
      'size': song.size,
      'mtime': song.mtime,
      'suffix': song.suffix,
      'cover_path': song.coverPath,
      'has_lyric': song.hasLyric ? 1 : 0
    };
    return bucket;
  }

  static async upsertSong(context: common.Context, song: Song): Promise<number> {
    const store = await Database.getStore(context);
    const predicates = new relationalStore.RdbPredicates('songs');
    predicates.equalTo('uri', song.uri);
    const updated = await store.update(LibraryRepository.songToBucket(song), predicates);
    if (updated > 0) {
      return -1;
    }
    return await store.insert('songs', LibraryRepository.songToBucket(song));
  }

  private static async querySongs(context: common.Context, sql: string, args: Array<string>): Promise<Song[]> {
    const store = await Database.getStore(context);
    const result: Song[] = [];
    const rs = await store.querySql(sql, args);
    while (rs.goToNextRow()) {
      result.push(LibraryRepository.songFromRow(rs));
    }
    rs.close();
    return result;
  }

  static async getAllSongs(context: common.Context, keyword: string): Promise<Song[]> {
    const kw = keyword.trim();
    if (kw === '') {
      return LibraryRepository.querySongs(context, 'SELECT * FROM songs ORDER BY title COLLATE NOCASE', []);
    }
    const like = `%${kw}%`;
    return LibraryRepository.querySongs(context,
      'SELECT * FROM songs WHERE COALESCE(NULLIF(custom_title,\'\'),title) LIKE ? OR artist LIKE ? OR album LIKE ? OR file_name LIKE ? ORDER BY title COLLATE NOCASE',
      [like, like, like, like]);
  }

  static async renameSong(context: common.Context, id: number, name: string): Promise<void> {
    const store = await Database.getStore(context);
    const predicates = new relationalStore.RdbPredicates('songs');
    predicates.equalTo('id', id);
    const changed = await store.update({ 'custom_title': name.trim() }, predicates);
    if (changed === 0) {
      throw new Error('歌曲已移除');
    }
  }

  static async getSongsByAlbum(context: common.Context, album: string): Promise<Song[]> {
    return LibraryRepository.querySongs(context,
      'SELECT * FROM songs WHERE album = ? ORDER BY title COLLATE NOCASE', [album]);
  }

  static async getSongsByArtist(context: common.Context, artist: string): Promise<Song[]> {
    return LibraryRepository.querySongs(context,
      'SELECT * FROM songs WHERE artist = ? ORDER BY album COLLATE NOCASE, title COLLATE NOCASE', [artist]);
  }

  static async getSongsByFolder(context: common.Context, folderUri: string): Promise<Song[]> {
    return LibraryRepository.querySongs(context,
      'SELECT * FROM songs WHERE folder_uri = ? ORDER BY title COLLATE NOCASE', [folderUri]);
  }

  static async getAlbums(context: common.Context): Promise<AlbumInfo[]> {
    const store = await Database.getStore(context);
    const result: AlbumInfo[] = [];
    const rs = await store.querySql(`SELECT album AS name, MIN(artist) AS artist, COUNT(*) AS cnt,
      MIN(CASE WHEN cover_path != '' THEN cover_path END) AS cover
      FROM songs GROUP BY album ORDER BY album COLLATE NOCASE`);
    while (rs.goToNextRow()) {
      const album = new AlbumInfo();
      album.name = rs.getString(rs.getColumnIndex('name'));
      album.artist = rs.getString(rs.getColumnIndex('artist'));
      album.songCount = rs.getLong(rs.getColumnIndex('cnt'));
      const coverIdx = rs.getColumnIndex('cover');
      if (!rs.isColumnNull(coverIdx)) {
        album.coverPath = rs.getString(coverIdx);
      }
      result.push(album);
    }
    rs.close();
    return result;
  }

  static async getArtists(context: common.Context): Promise<ArtistInfo[]> {
    const store = await Database.getStore(context);
    const result: ArtistInfo[] = [];
    const rs = await store.querySql(
      'SELECT artist AS name, COUNT(*) AS cnt, COUNT(DISTINCT album) AS albums FROM songs GROUP BY artist ORDER BY artist COLLATE NOCASE');
    while (rs.goToNextRow()) {
      const artist = new ArtistInfo();
      artist.name = rs.getString(rs.getColumnIndex('name'));
      artist.songCount = rs.getLong(rs.getColumnIndex('cnt'));
      artist.albumCount = rs.getLong(rs.getColumnIndex('albums'));
      result.push(artist);
    }
    rs.close();
    return result;
  }

  static async getFolders(context: common.Context): Promise<FolderInfo[]> {
    const store = await Database.getStore(context);
    const result: FolderInfo[] = [];
    const rs = await store.querySql(`SELECT f.uri AS uri, f.name AS name, COUNT(s.id) AS cnt
      FROM folders f LEFT JOIN songs s ON s.folder_uri = f.uri
      GROUP BY f.uri, f.name ORDER BY f.name COLLATE NOCASE`);
    while (rs.goToNextRow()) {
      const folder = new FolderInfo();
      folder.uri = rs.getString(rs.getColumnIndex('uri'));
      folder.name = rs.getString(rs.getColumnIndex('name'));
      folder.songCount = rs.getLong(rs.getColumnIndex('cnt'));
      result.push(folder);
    }
    rs.close();
    return result;
  }

  static async getFolderUris(context: common.Context): Promise<string[]> {
    const store = await Database.getStore(context);
    const result: string[] = [];
    const rs = await store.querySql('SELECT uri FROM folders');
    while (rs.goToNextRow()) {
      result.push(rs.getString(rs.getColumnIndex('uri')));
    }
    rs.close();
    return result;
  }

  static async addFolder(context: common.Context, uri: string, name: string): Promise<void> {
    const store = await Database.getStore(context);
    const predicates = new relationalStore.RdbPredicates('folders');
    predicates.equalTo('uri', uri);
    const updateBucket: relationalStore.ValuesBucket = { 'name': name };
    const updated = await store.update(updateBucket, predicates);
    if (updated === 0) {
      const insertBucket: relationalStore.ValuesBucket = {
        'uri': uri,
        'name': name,
        'added_at': new Date().getTime()
      };
      await store.insert('folders', insertBucket);
    }
  }

  static async removeFolder(context: common.Context, uri: string): Promise<void> {
    const store = await Database.getStore(context);
    const songPredicates = new relationalStore.RdbPredicates('songs');
    songPredicates.equalTo('folder_uri', uri);
    await store.delete(songPredicates);
    const folderPredicates = new relationalStore.RdbPredicates('folders');
    folderPredicates.equalTo('uri', uri);
    await store.delete(folderPredicates);
  }

  static async deleteSongByUri(context: common.Context, uri: string): Promise<void> {
    const store = await Database.getStore(context);
    const predicates = new relationalStore.RdbPredicates('songs');
    predicates.equalTo('uri', uri);
    await store.delete(predicates);
  }

  static async deleteFolderSongsExcept(context: common.Context, folderUri: string, keepUris: string[]): Promise<void> {
    const store = await Database.getStore(context);
    const keepSet = new Set<string>();
    for (const keep of keepUris) {
      keepSet.add(keep);
    }
    const rs = await store.querySql('SELECT uri FROM songs WHERE folder_uri = ?', [folderUri]);
    const toDelete: string[] = [];
    while (rs.goToNextRow()) {
      const uri = rs.getString(rs.getColumnIndex('uri'));
      if (!keepSet.has(uri)) {
        toDelete.push(uri);
      }
    }
    rs.close();
    for (const uri of toDelete) {
      const predicates = new relationalStore.RdbPredicates('songs');
      predicates.equalTo('uri', uri);
      await store.delete(predicates);
    }
  }

  static async getAllSongMetas(context: common.Context): Promise<Map<string, SongFileMeta>> {
    const store = await Database.getStore(context);
    const map = new Map<string, SongFileMeta>();
    const rs = await store.querySql('SELECT uri, size, mtime FROM songs');
    while (rs.goToNextRow()) {
      const meta = new SongFileMeta();
      meta.uri = rs.getString(rs.getColumnIndex('uri'));
      meta.size = rs.getLong(rs.getColumnIndex('size'));
      meta.mtime = rs.getLong(rs.getColumnIndex('mtime'));
      map.set(meta.uri, meta);
    }
    rs.close();
    return map;
  }

  static async getSongCount(context: common.Context): Promise<number> {
    const store = await Database.getStore(context);
    const rs = await store.querySql('SELECT COUNT(*) AS c FROM songs');
    let count = 0;
    while (rs.goToNextRow()) {
      count = rs.getLong(rs.getColumnIndex('c'));
    }
    rs.close();
    return count;
  }
}
