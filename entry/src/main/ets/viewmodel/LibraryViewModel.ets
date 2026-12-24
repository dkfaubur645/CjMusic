import { common } from '@kit.AbilityKit';
import { LibraryRepository } from '../data/LibraryRepository';
import { MusicScanner, ScanProgress } from '../media/MusicScanner';
import { Song, AlbumInfo, ArtistInfo, FolderInfo } from '../model/Song';
import { AppLog } from '../common/AppLog';

@ObservedV2
export class LibraryViewModel {
  @Trace songs: Song[] = [];
  @Trace albums: AlbumInfo[] = [];
  @Trace artists: ArtistInfo[] = [];
  @Trace folders: FolderInfo[] = [];
  @Trace loading: boolean = false;
  @Trace scanning: boolean = false;
  @Trace progress: ScanProgress | null = null;
  @Trace scanSummary: string = '';
  private context: common.Context | null = null;
  private keyword: string = '';
  private searchSeq: number = 0;
  private scanSeq: number = 0;

  init(context: common.Context): void {
    this.context = context;
  }

  async refresh(): Promise<void> {
    const context = this.context;
    if (context === null || this.loading) {
      return;
    }
    this.loading = true;
    try {
      this.songs = await LibraryRepository.getAllSongs(context, this.keyword);
      this.albums = await LibraryRepository.getAlbums(context);
      this.artists = await LibraryRepository.getArtists(context);
      this.folders = await LibraryRepository.getFolders(context);
    } finally {
      this.loading = false;
    }
  }

  async search(keyword: string): Promise<void> {
    const context = this.context;
    if (context === null) {
      return;
    }
    this.keyword = keyword.trim();
    this.searchSeq += 1;
    const seq = this.searchSeq;
    const songs = await LibraryRepository.getAllSongs(context, this.keyword);
    if (seq === this.searchSeq) {
      this.songs = songs;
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
