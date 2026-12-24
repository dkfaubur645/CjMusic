import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { PlayerEngine } from './PlayerEngine';
import { MediaSessionService, SessionCommandReceiver } from './MediaSessionService';
import { SettingsStore } from '../data/SettingsStore';
import { Song } from '../model/Song';
import { PlayMode, PlayModeHelper } from '../model/PlayModels';
import { AppLog } from '../common/AppLog';

/**
 * 播放控制器：队列、播放模式、音量、系统媒体会话。
 * 全局唯一实例，由 UI 层通过 playerController 使用。
 */
@ObservedV2
export class PlayerController implements SessionCommandReceiver {
  @Trace current: Song | null = null;
  @Trace isPlaying: boolean = false;
  @Trace isLoading: boolean = false;
  @Trace positionMs: number = 0;
  @Trace durationMs: number = 0;
  @Trace mode: PlayMode = PlayMode.REPEAT_ALL;
  @Trace volume: number = 1.0;

  queue: Song[] = [];
  showToast: ((message: string) => void) | null = null;

  private order: number[] = [];
  private index: number = -1;
  private engine: PlayerEngine | null = null;
  private session: MediaSessionService = new MediaSessionService();
  private context: common.UIAbilityContext | null = null;
  private started: boolean = false;
  private lastSessionEmit: number = 0;
  private volumeSaveTimer: number = -1;

  init(context: common.UIAbilityContext): void {
    if (this.started) {
      return;
    }
    this.started = true;
    this.context = context;
    this.engine = new PlayerEngine({
      onPrepared: (durationMs: number) => {
        if (durationMs > 0) {
          this.durationMs = durationMs;
        }
        this.isLoading = false;
      },
      onPlayingChanged: (playing: boolean) => {
        this.isPlaying = playing;
        this.emitSessionState();
      },
      onCompleted: () => {
        this.handleCompleted();
      },
      onError: (message: string) => {
        this.isLoading = false;
        this.showToast?.(message);
      },
      onTimeUpdate: (positionMs: number) => {
        this.positionMs = positionMs;
        this.emitSessionState();
      }
    });
    this.session.init(context, this);
    this.loadSettings(context);
  }

  private async loadSettings(context: common.UIAbilityContext): Promise<void> {
    try {
      const settings = await SettingsStore.load(context);
      this.mode = settings.playMode;
      this.volume = settings.volume;
      this.engine?.setVolume(this.volume);
    } catch (error) {
      AppLog.warn('load settings failed');
    }
  }

  play(songs: Song[], startIndex: number): void {
    if (songs.length === 0) {
      return;
    }
    this.queue = songs;
    this.buildOrder(startIndex);
    this.playAt(startIndex);
  }

  toggle(): void {
    if (this.current === null) {
      return;
    }
    if (this.isPlaying) {
      this.engine?.pause();
    } else {
      this.engine?.play();
    }
  }

  next(): void {
    this.step(1, false);
  }

  previous(): void {
    this.step(-1, false);
  }

  seek(positionMs: number): void {
    const upper = this.durationMs > 0 ? this.durationMs : positionMs;
    const clamped = Math.max(0, Math.min(positionMs, upper));
    this.positionMs = clamped;
    this.engine?.seek(clamped);
    this.lastSessionEmit = 0;
    this.emitSessionState();
  }

  cycleMode(): void {
    this.applyMode(PlayModeHelper.fromNumber((this.mode + 1) % 4), true);
  }

  setMode(mode: PlayMode): void {
    this.applyMode(mode, false);
  }

  private applyMode(mode: PlayMode, toast: boolean): void {
    this.mode = mode;
    this.buildOrder(this.index);
    const context = this.context;
    if (context !== null) {
      SettingsStore.saveNumber(context, 'playMode', mode);
    }
    if (toast) {
      this.showToast?.(PlayModeHelper.label(mode));
    }
  }

  setVolume(volume: number): void {
    const clamped = Math.max(0, Math.min(1, volume));
    this.volume = clamped;
    this.engine?.setVolume(clamped);
    if (this.volumeSaveTimer >= 0) {
      clearTimeout(this.volumeSaveTimer);
    }
    this.volumeSaveTimer = setTimeout(() => {
      const context = this.context;
      if (context !== null) {
        SettingsStore.saveNumber(context, 'volume', this.volume);
      }
      this.volumeSaveTimer = -1;
    }, 500);
  }

  onSessionPlay(): void {
    this.engine?.play();
  }

  onSessionPause(): void {
    this.engine?.pause();
  }

  onSessionNext(): void {
    this.step(1, false);
  }

  onSessionPrevious(): void {
    this.step(-1, false);
  }

  onSessionStop(): void {
    this.engine?.pause();
    this.session.stopBackground();
  }

  private buildOrder(startIndex: number): void {
    const n = this.queue.length;
    this.order = [];
    if (n === 0) {
      return;
    }
    if (this.mode !== PlayMode.SHUFFLE) {
      for (let i = 0; i < n; i++) {
        this.order.push(i);
      }
      return;
    }
    const rest: number[] = [];
    for (let i = 0; i < n; i++) {
      if (i !== startIndex) {
        rest.push(i);
      }
    }
    for (let i = rest.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      const tmp = rest[i];
      rest[i] = rest[j];
      rest[j] = tmp;
    }
    this.order.push(startIndex);
    for (const r of rest) {
      this.order.push(r);
    }
  }

  private playAt(queueIndex: number): void {
    if (queueIndex < 0 || queueIndex >= this.queue.length) {
      return;
    }
    this.index = queueIndex;
    const song = this.queue[queueIndex];
    this.current = song;
    this.positionMs = 0;
    this.durationMs = song.durationMs > 0 ? song.durationMs : 0;
    this.isLoading = true;
    this.session.updateMetadata(song);
    this.session.startBackground();
    const engine = this.engine;
    if (engine === null) {
      return;
    }
    engine.load(song.uri, true).catch((error: BusinessError) => {
      AppLog.warn(`load song failed, code ${error.code}`);
      this.isLoading = false;
      const message = song.uri.startsWith('http')
        ? '在线播放失败，请检查音源设置或稍后再试'
        : '无法播放，请检查文件是否仍在授权文件夹中';
      this.showToast?.(message);
    });
  }

  private step(direction: number, auto: boolean): void {
    if (this.queue.length === 0 || this.index < 0) {
      return;
    }
    if (this.mode === PlayMode.REPEAT_ONE && auto) {
      this.playAt(this.index);
      return;
    }
    let nextIndex = -1;
    if (this.mode === PlayMode.SHUFFLE) {
      const pos = this.order.indexOf(this.index);
      const nextPos = (pos + direction + this.order.length) % this.order.length;
      nextIndex = this.order[nextPos];
    } else if (this.mode === PlayMode.REPEAT_ALL) {
      nextIndex = (this.index + direction + this.queue.length) % this.queue.length;
    } else {
      nextIndex = this.index + direction;
      if (nextIndex < 0 || nextIndex >= this.queue.length) {
        return;
      }
    }
    this.playAt(nextIndex);
  }

  private handleCompleted(): void {
    if (this.mode === PlayMode.REPEAT_ONE) {
      this.engine?.seek(0);
      this.engine?.play();
      return;
    }
    if (this.mode === PlayMode.SEQUENCE && this.index >= this.queue.length - 1) {
      this.session.stopBackground();
      return;
    }
    this.step(1, true);
  }

  private emitSessionState(): void {
    const now = new Date().getTime();
    if (now - this.lastSessionEmit < 900) {
      return;
    }
    this.lastSessionEmit = now;
    this.session.updatePlaybackState(this.isPlaying, this.positionMs, this.durationMs);
  }
}

export const playerController = new PlayerController();
