import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

export class Database {
  private static store: relationalStore.RdbStore | null = null;

  static async getStore(context: common.Context): Promise<relationalStore.RdbStore> {
    if (Database.store !== null) {
      return Database.store;
    }
    const config: relationalStore.StoreConfig = {
      name: 'harmonymusic.db',
      securityLevel: relationalStore.SecurityLevel.S1
    };
    const store = await relationalStore.getRdbStore(context, config);
    await Database.createTables(store);
    Database.store = store;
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
  }
}
