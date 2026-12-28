import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

export class Database {
  private static opening: Promise<relationalStore.RdbStore> | null = null;

  static async getStore(context: common.Context): Promise<relationalStore.RdbStore> {
    if (Database.opening === null) {
      Database.opening = Database.open(context);
    }
    try {
      return await Database.opening;
    } catch (error) {
      Database.opening = null;
      throw new Error('无法打开曲库数据库');
    }
  }

  private static async open(context: common.Context): Promise<relationalStore.RdbStore> {
    const config: relationalStore.StoreConfig = {
      name: 'harmonymusic.db',
      securityLevel: relationalStore.SecurityLevel.S1
    };
    const store = await relationalStore.getRdbStore(context, config);
    await Database.createTables(store);
    return store;
  }

  private static async createTables(store: relationalStore.RdbStore): Promise<void> {
    await store.executeSql(`CREATE TABLE IF NOT EXISTS folders (
      uri TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      added_at INTEGER NOT NULL
    )`);
    await store.executeSql(`CREATE TABLE IF NOT EXISTS songs (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      uri TEXT NOT NULL UNIQUE,
      folder_uri TEXT NOT NULL,
      file_name TEXT NOT NULL,
      title TEXT NOT NULL,
      artist TEXT NOT NULL DEFAULT '',
      album TEXT NOT NULL DEFAULT '',
      duration_ms INTEGER NOT NULL DEFAULT -1,
      size INTEGER NOT NULL DEFAULT 0,
      mtime INTEGER NOT NULL DEFAULT 0,
      suffix TEXT NOT NULL DEFAULT '',
      cover_path TEXT NOT NULL DEFAULT '',
      has_lyric INTEGER NOT NULL DEFAULT 0
    )`);
    // 独立字段保存显示名，标签重读只更新 title，升级时保留旧曲库和歌曲 ID。
    const columns = await store.querySql('PRAGMA table_info(songs)');
    let migrated = false;
    while (columns.goToNextRow()) {
      if (columns.getString(columns.getColumnIndex('name')) === 'custom_title') {
        migrated = true;
      }
    }
    columns.close();
    if (!migrated) {
      await store.executeSql("ALTER TABLE songs ADD COLUMN custom_title TEXT NOT NULL DEFAULT ''");
    }
    await store.executeSql(`CREATE INDEX IF NOT EXISTS idx_songs_folder ON songs(folder_uri)`);
    await store.executeSql(`CREATE INDEX IF NOT EXISTS idx_songs_album ON songs(album)`);
    await store.executeSql(`CREATE INDEX IF NOT EXISTS idx_songs_artist ON songs(artist)`);
    await store.executeSql(`CREATE TABLE IF NOT EXISTS playlists (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      created_at INTEGER NOT NULL
    )`);
    await store.executeSql(`CREATE TABLE IF NOT EXISTS playlist_songs (
      playlist_id INTEGER NOT NULL,
      song_id INTEGER NOT NULL,
      position INTEGER NOT NULL,
      PRIMARY KEY (playlist_id, song_id)
    )`);
    // 负 song_id 指向在线歌曲，保存元数据和 mid，不保存临时播放地址。
    await store.executeSql(`CREATE TABLE IF NOT EXISTS online_tracks (
      id INTEGER PRIMARY KEY AUTOINCREMENT, mid TEXT NOT NULL UNIQUE, metadata TEXT NOT NULL
    )`);
    await store.executeSql(`CREATE TRIGGER IF NOT EXISTS remove_song_links AFTER DELETE ON songs
      BEGIN DELETE FROM playlist_songs WHERE song_id = OLD.id; END`);
    await store.executeSql(`CREATE TRIGGER IF NOT EXISTS remove_playlist_links AFTER DELETE ON playlists
      BEGIN DELETE FROM playlist_songs WHERE playlist_id = OLD.id; END`);
    await store.executeSql(`CREATE TRIGGER IF NOT EXISTS remove_unused_tracks AFTER DELETE ON playlist_songs
      WHEN OLD.song_id < 0 BEGIN DELETE FROM online_tracks WHERE id = -OLD.song_id
      AND NOT EXISTS (SELECT 1 FROM playlist_songs WHERE song_id = OLD.song_id); END`);
  }
}
