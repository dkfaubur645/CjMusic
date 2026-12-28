import { common } from '@kit.AbilityKit';
import { LibraryRepository } from '../data/LibraryRepository';
import { MusicScanner, ScanProgress } from '../media/MusicScanner';
import { Song, AlbumInfo, ArtistInfo, FolderInfo } from '../model/Song';
import { SettingsStore } from '../data/SettingsStore';
import { PlaylistRepository } from '../data/PlaylistRepository';
import { SongSort } from '../model/SongSort';
import { PlaylistInfo } from '../model/Song';
import { GroupParam } from './NavArgs';
import { AppLog } from '../common/AppLog';

@ObservedV2
export class LibraryViewModel {
  @Trace songs: Song[] = [];
  @Trace albums: AlbumInfo[] = [];
  @Trace artists: ArtistInfo[] = [];
  @Trace folders: FolderInfo[] = [];
  @Trace playlists: PlaylistInfo[] = [];
  @Trace groupSongs: Song[] = [];
  @Trace sortKey: string = 'title';
  @Trace descending: boolean = false;
  @Trace total: number = 0;
  @Trace loading: boolean = false;
  @Trace scanning: boolean = false;
  @Trace progress: ScanProgress | null = null;
  @Trace scanSummary: string = '';
  private context: common.Context | null = null;
  private keyword: string = '';
  private scanSeq: number = 0;
  private group: GroupParam | null = null;
  private groupSeq: number = 0;
  private all: Song[] = [];

  init(context: common.Context): void {
    this.context = context;
  }

  async refresh(): Promise<void> {
    const context = this.context;
    if (context === null) {
      return;
    }
    this.loading = true;
    try {
      this.all = await LibraryRepository.getAllSongs(context, '');
      this.total = this.all.length;
      this.search(this.keyword);
      this.albums = await LibraryRepository.getAlbums(context);
      this.artists = await LibraryRepository.getArtists(context);
      this.folders = await LibraryRepository.getFolders(context);
      await this.refreshPlaylists();
      await this.refreshGroup();
    } finally {
      this.loading = false;
    }
  }

  async refreshPlaylists(): Promise<void> {
    if (this.context !== null) {
      this.playlists = await PlaylistRepository.list(this.context);
    }
  }

  async refreshGroup(group: GroupParam | null = this.group): Promise<void> {
    const context = this.context;
    this.group = group;
    const seq = ++this.groupSeq;
    if (group === null || context === null) {
      this.groupSongs = [];
      return;
    }
    if (group.type === 'playlist') {
      const songs = await PlaylistRepository.songs(context, Number(group.key));
      if (seq === this.groupSeq) {
        this.groupSongs = songs;
      }
      return;
    }
    const matches = this.all.filter((song: Song) => {
      if (group.type === 'album') {
        return song.album === group.key;
      }
      if (group.type === 'artist') {
        return song.artist === group.key;
      }
      return song.folderUri === group.key;
    });
    this.groupSongs = SongSort.sorted(matches, this.sortKey, this.descending);
  }

  findSong(id: number): Song | undefined {
    return this.all.find((song: Song) => song.id === id);
  }

  search(keyword: string): void {
    this.keyword = keyword.trim();
    const kw = this.keyword.toLowerCase();
    const result = kw === '' ? this.all : this.all.filter((song: Song) =>
      song.title.toLowerCase().includes(kw) || song.artist.toLowerCase().includes(kw) ||
      song.album.toLowerCase().includes(kw) || song.fileName.toLowerCase().includes(kw));
    this.songs = SongSort.sorted(result, this.sortKey, this.descending);
  }

  sort(key: string, descending: boolean): void {
    this.sortKey = key;
    this.descending = descending;
    this.search(this.keyword);
    this.refreshGroup();
    if (this.context !== null) {
      SettingsStore.saveString(this.context, 'sortKey', key);
      SettingsStore.saveBoolean(this.context, 'descending', descending);
    }
  }

  async importFolders(): Promise<void> {
    const context = this.context;
    if (context === null || this.scanning) {
      return;
    }
    let added = 0;
    try {
      const folders = await MusicScanner.pickAndAddFolders(context);
      added = folders.length;
    } catch (error) {
      return;
    }
    if (added > 0) {
      await this.rescan();
    }
  }

  async rescan(): Promise<void> {
    const context = this.context;
    if (context === null || this.scanning) {
      AppLog.warn(`rescan skipped, ctx ${context === null ? 'null' : 'ok'}, scanning ${this.scanning}`);
      return;
    }
    this.scanning = true;
    this.scanSeq += 1;
    const seq = this.scanSeq;
    this.progress = new ScanProgress();
    try {
      const result = await MusicScanner.scanAll(context, (progress: ScanProgress) => {
        if (seq === this.scanSeq) {
          this.progress = progress;
        }
      });
      if (seq !== this.scanSeq) {
        return;
      }
      const parts: string[] = [];
      if (result.added > 0) {
        parts.push(`新增 ${result.added} 首`);
      }
      if (result.updated > 0) {
        parts.push(`更新 ${result.updated} 首`);
      }
      if (result.duplicates > 0) {
        parts.push(`重复 ${result.duplicates} 首`);
      }
      if (result.failed > 0) {
        parts.push(`失败 ${result.failed} 首`);
      }
      this.scanSummary = parts.length > 0 ? parts.join('，') : '音乐库无变化';
      await this.refresh();
    } finally {
      if (seq === this.scanSeq) {
        this.scanning = false;
        this.progress = null;
      }
    }
  }
}

export const libraryViewModel = new LibraryViewModel();
