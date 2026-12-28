import { common } from '@kit.AbilityKit';
import { PlayerEngine } from './PlayerEngine';
import { MediaSessionService, SessionCommandReceiver } from './MediaSessionService';
import { SettingsStore } from '../data/SettingsStore';
import { Song } from '../model/Song';
import { PlayMode, PlayModeHelper } from '../model/PlayModels';
import { AppSettings } from '../model/AppSettings';
import { OnlineSource } from '../online/OnlineSource';
import { appSettingsState } from '../common/AppSettingsState';
import { AppLog } from '../common/AppLog';
import { QueueState } from './QueueState';

@ObservedV2
export class PlayerController implements SessionCommandReceiver {
  @Trace current: Song | null = null;
  @Trace isPlaying: boolean = false;
  @Trace isLoading: boolean = false;
  @Trace positionMs: number = 0;
  @Trace durationMs: number = 0;
  @Trace mode: PlayMode = PlayMode.REPEAT_ALL;
  @Trace volume: number = 1.0;
  @Trace queue: Song[] = [];
  @Trace index: number = -1;
  @Trace order: number[] = [];
  showToast: ((message: string) => void) | null = null;

  private engine: PlayerEngine | null = null;
  private session: MediaSessionService = new MediaSessionService();
  private context: common.UIAbilityContext | null = null;
  private lastSessionEmit: number = 0;
  private lastSave: number = 0;
  private volumeSaveTimer: number = -1;
  private request: number = 0;
  private loaded: boolean = false;
  private restored: boolean = false;

  init(context: common.UIAbilityContext): void {
    this.context = context;
    this.session.init(context, this);
    if (this.engine !== null) {
      return;
    }
    this.engine = new PlayerEngine({
      onPrepared: (durationMs: number) => {
        if (durationMs > 0) {
          this.durationMs = durationMs;
        }
        this.loaded = true;
        this.isLoading = false;
      },
      onPlayingChanged: (playing: boolean) => {
        this.isPlaying = playing;
        this.emitSessionState(true);
        if (!playing) {
          this.save();
        }
      },
      onCompleted: () => this.handleCompleted(),
      onError: (message: string) => this.fail(message),
      onTimeUpdate: (positionMs: number) => {
        this.positionMs = positionMs;
        this.emitSessionState(false);
        if (Date.now() - this.lastSave >= 5000) {
          this.save();
        }
      }
    });
  }

  async restore(settings: AppSettings, library: Song[]): Promise<void> {
    if (this.restored || this.context === null) {
      return;
    }
    this.restored = true;
    this.mode = settings.playMode;
    this.volume = settings.volume;
    this.engine?.setVolume(this.volume);
    try {
      const saved = await SettingsStore.readString(this.context, 'queueV1');
      if (this.request !== 0 || saved === '') {
        return;
      }
      const state = QueueState.restore(saved, library, settings.onlineEnabled);
      if (state.songs.length === 0) {
        return;
      }
      this.queue = state.songs;
      this.select(state.index);
      this.positionMs = this.durationMs > 0 && state.position >= this.durationMs ? 0 : state.position;
      if (state.order.length === this.queue.length && this.mode === PlayMode.SHUFFLE) {
        this.order = state.order;
      } else {
        this.buildOrder();
      }
    } catch {
      AppLog.warn('restore queue failed');
    }
  }

  save(): void {
    if (this.context === null || (this.current === null && this.request === 0)) {
      return;
    }
    this.lastSave = Date.now();
    const value = this.current === null ? '' :
      QueueState.snapshot(this.queue, this.order, this.index, this.positionMs);
    SettingsStore.saveString(this.context, 'queueV1', value).catch(() => AppLog.warn('save queue failed'));
  }

  play(songs: Song[], startIndex: number): void {
    if (startIndex < 0 || startIndex >= songs.length) {
      return;
    }
    if (songs[startIndex].onlineMid !== '' && !appSettingsState.onlineEnabled) {
      this.showToast?.('请在设置中启用在线音源');
      return;
    }
    // 离线使用混合歌单时，保留当前选择并跳过其中的在线歌曲。
    this.queue = appSettingsState.onlineEnabled ? songs.slice() :
      songs.filter((song: Song) => song.onlineMid === '');
    this.index = this.queue.length === songs.length ? startIndex : this.queue.indexOf(songs[startIndex]);
    this.buildOrder();
    this.playAt(this.index);
  }

  private select(index: number): void {
    this.index = index;
    this.current = this.queue[index];
    this.positionMs = 0;
    this.durationMs = Math.max(0, this.queue[index].durationMs);
    this.loaded = false;
  }

  playAt(index: number): void {
    if (index < 0 || index >= this.queue.length) {
      return;
    }
    this.select(index);
    this.save();
    this.loadCurrent();
  }

  private async loadCurrent(): Promise<void> {
    const song = this.current;
    const engine = this.engine;
    const context = this.context;
    if (song === null || context === null || engine === null) {
      return;
    }
    const request = ++this.request;
    this.isPlaying = false;
    this.isLoading = true;
    this.loaded = false;
    try {
      let uri = song.uri;
      if (song.onlineMid !== '') {
        await engine.release();
        if (request !== this.request) {
          return;
        }
        if (!appSettingsState.onlineEnabled) {
          this.fail('请在设置中启用在线音源');
          return;
        }
        const settings = await SettingsStore.load(context);
        if (request !== this.request) {
          return;
        }
        const result = await OnlineSource.resolvePlayUrl(settings.onlineApiUrl.trim(),
          settings.onlineApiKey.trim(), song.onlineMid, settings.onlineQuality);
        if (request !== this.request) {
          return;
        }
        if (result.error !== '' || !/^https?:\/\//.test(result.url)) {
          this.fail(result.error || '音源未返回有效的播放地址');
          return;
        }
        uri = result.url;
      }
      this.session.updateMetadata(song);
      this.session.startBackground();
      await engine.load(uri, true, this.positionMs);
    } catch {
      if (request === this.request) {
        this.fail(song.onlineMid !== '' ? '在线播放失败，请检查音源设置' : '无法播放，请检查文件和文件夹授权');
      }
    }
  }

  private fail(message: string): void {
    this.isLoading = false;
    this.isPlaying = false;
    this.loaded = false;
    this.engine?.release();
    this.session.stopBackground();
    this.emitSessionState(true);
    if (this.current?.onlineMid) {
      OnlineSource.clearCache();
    }
    this.showToast?.(message);
  }

  toggle(): void {
    if (this.isPlaying || this.isLoading) {
      this.onSessionPause();
    } else {
      this.onSessionPlay();
    }
  }

  onSessionPlay(): void {
    if (this.current === null || this.isLoading || this.isPlaying) {
      return;
    }
    if (!this.loaded) {
      this.loadCurrent();
    } else {
      this.session.startBackground();
      this.engine?.play();
    }
  }

  onSessionPause(): void {
    if (this.isLoading) {
      this.request++;
      this.engine?.release();
      this.isLoading = false;
      this.loaded = false;
      this.session.stopBackground();
      this.emitSessionState(true);
    } else if (this.isPlaying) {
      this.engine?.pause();
    }
    this.save();
  }

  onSessionStop(): void {
    this.onSessionPause();
    this.session.stopBackground();
  }

  next(): void {
    this.step(1);
  }

  previous(): void {
    this.step(-1);
  }

  onSessionNext(): void {
    this.next();
  }

  onSessionPrevious(): void {
    this.previous();
  }

  seek(positionMs: number): void {
    const upper = this.durationMs > 0 ? this.durationMs : positionMs;
    this.positionMs = Math.floor(Math.max(0, Math.min(positionMs, upper)));
    if (this.loaded) {
      this.engine?.seek(this.positionMs);
    }
    this.emitSessionState(true);
    this.save();
  }

  cycleMode(): void {
    this.mode = PlayModeHelper.fromNumber((this.mode + 1) % 4);
    this.buildOrder();
    if (this.context !== null) {
      SettingsStore.saveNumber(this.context, 'playMode', this.mode);
    }
    this.save();
    this.showToast?.(PlayModeHelper.label(this.mode));
  }

  setVolume(value: number): void {
    this.volume = Math.max(0, Math.min(1, value));
    this.engine?.setVolume(this.volume);
    if (this.volumeSaveTimer >= 0) {
      clearTimeout(this.volumeSaveTimer);
    }
    this.volumeSaveTimer = setTimeout(() => {
      if (this.context !== null) {
        SettingsStore.saveNumber(this.context, 'volume', this.volume);
      }
      this.volumeSaveTimer = -1;
    }, 250);
  }

  private buildOrder(): void {
    const indices = this.queue.map((_song: Song, index: number) => index);
    if (this.mode === PlayMode.SHUFFLE && this.index >= 0) {
      indices.splice(this.index, 1);
      for (let i = indices.length - 1; i > 0; i--) {
        const j = Math.floor(Math.random() * (i + 1));
        const swap = indices[i];
        indices[i] = indices[j];
        indices[j] = swap;
      }
      indices.unshift(this.index);
    }
    this.order = indices;
  }

  private step(direction: number): void {
    if (this.index < 0 || this.order.length === 0) {
      return;
    }
    let pos = this.order.indexOf(this.index) + direction;
    if (this.mode !== PlayMode.SEQUENCE) {
      pos = (pos + this.order.length) % this.order.length;
    }
    if (pos >= 0 && pos < this.order.length) {
      this.playAt(this.order[pos]);
    }
  }

  private handleCompleted(): void {
    if (this.mode === PlayMode.REPEAT_ONE) {
      this.seek(0);
      this.engine?.play();
    } else if (this.mode === PlayMode.SEQUENCE && this.index === this.queue.length - 1) {
      this.session.stopBackground();
      this.positionMs = 0;
      this.loaded = false;
      this.save();
    } else {
      this.step(1);
    }
  }

  removeAt(index: number): void {
    if (index < 0 || index >= this.queue.length) {
      return;
    }
    if (this.queue.length === 1) {
      this.clear();
      return;
    }
    const pos = this.order.indexOf(index);
    this.order = this.order.filter((id: number) => id !== index).map((id: number) => id > index ? id - 1 : id);
    this.queue = this.queue.filter((_song: Song, i: number) => i !== index);
    if (this.index === index) {
      const next = this.order[pos % this.order.length];
      if (this.isPlaying || this.isLoading) {
        this.playAt(next);
        return;
      }
      this.request++;
      this.engine?.release();
      this.select(next);
      this.session.updateMetadata(this.queue[next]);
      this.emitSessionState(true);
    } else if (this.index > index) {
      this.index--;
    }
    this.save();
  }

  clear(): void {
    this.request++;
    this.engine?.release();
    this.session.clear();
    this.current = null;
    this.index = -1;
    this.isPlaying = false;
    this.loaded = false;
    this.isLoading = false;
    this.positionMs = 0;
    this.durationMs = 0;
    this.queue = [];
    this.order = [];
    this.save();
  }

  disableOnline(): void {
    OnlineSource.clearCache();
    const remaining = this.queue.filter((song: Song) => song.onlineMid === '');
    if (remaining.length === this.queue.length) {
      return;
    }
    if (remaining.length === 0) {
      this.clear();
      return;
    }
    if (this.current?.onlineMid) {
      this.clear();
      this.queue = remaining;
      this.select(0);
    } else {
      this.queue = remaining;
      this.index = remaining.findIndex((song: Song) => song.id === this.current?.id);
    }
    this.buildOrder();
    this.save();
  }

  updateSong(song: Song): void {
    if (song.id < 0) {
      return;
    }
    this.queue = this.queue.map((s: Song) => s.id === song.id ? song : s);
    if (this.current?.id === song.id) {
      this.current = song;
      this.session.updateMetadata(song);
    }
  }

  private emitSessionState(force: boolean): void {
    const now = Date.now();
    if (!force && now - this.lastSessionEmit < 900) {
      return;
    }
    this.lastSessionEmit = now;
    this.session.updatePlaybackState(this.isPlaying, this.positionMs, this.durationMs);
  }
}

export const playerController = new PlayerController();
