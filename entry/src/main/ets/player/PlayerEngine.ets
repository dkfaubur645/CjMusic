import { media } from '@kit.MediaKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppLog } from '../common/AppLog';

export interface EngineCallbacks {
  onPrepared: (durationMs: number) => void;
  onPlayingChanged: (playing: boolean) => void;
  onCompleted: () => void;
  onError: (message: string) => void;
  onTimeUpdate: (positionMs: number) => void;
}

/**
 * AVPlayer 封装：每首歌重建播放器实例，规避状态机竞态。
 */
export class PlayerEngine {
  private avPlayer: media.AVPlayer | null = null;
  private fd: number = -1;
  private callbacks: EngineCallbacks;
  private pendingPlay: boolean = true;
  private isHttp: boolean = false;

  constructor(callbacks: EngineCallbacks) {
    this.callbacks = callbacks;
  }

  async load(uri: string, autoplay: boolean): Promise<void> {
    this.pendingPlay = autoplay;
    this.isHttp = uri.startsWith('http://') || uri.startsWith('https://');
    await this.releaseInternal();
    const player = await media.createAVPlayer();
    this.avPlayer = player;
    this.wireEvents(player);
    if (uri.startsWith('http://') || uri.startsWith('https://')) {
      player.url = uri;
      return;
    }
    const file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
    this.fd = file.fd;
    player.url = `fd://${file.fd}`;
  }

  private failMessage(): string {
    return this.isHttp ? '在线播放失败，请稍后再试或换首歌' : '播放失败，文件可能已损坏或被移动';
  }

  private wireEvents(player: media.AVPlayer): void {
    player.on('stateChange', (state: string) => {
      this.handleState(state);
    });
    player.on('error', (error: BusinessError) => {
      AppLog.error(`engine error, code ${error.code}`);
      this.callbacks.onError(this.failMessage());
    });
    player.on('timeUpdate', (time: number) => {
      this.callbacks.onTimeUpdate(time);
    });
  }

  private handleState(state: string): void {
    const player = this.avPlayer;
    if (player === null) {
      return;
    }
    if (state === 'initialized') {
      player.prepare().catch((error: BusinessError) => {
        AppLog.error(`prepare failed, code ${error.code}`);
        this.callbacks.onError(this.failMessage());
      });
    } else if (state === 'prepared') {
      this.callbacks.onPrepared(player.duration);
      if (this.pendingPlay) {
        player.play().catch((error: BusinessError) => {
          AppLog.warn(`play failed, code ${error.code}`);
        });
      }
    } else if (state === 'playing') {
      this.callbacks.onPlayingChanged(true);
    } else if (state === 'paused') {
      this.callbacks.onPlayingChanged(false);
    } else if (state === 'completed') {
      this.callbacks.onPlayingChanged(false);
      this.callbacks.onCompleted();
    }
  }

  play(): void {
    const player = this.avPlayer;
    if (player !== null) {
      player.play().catch((error: BusinessError) => {
        AppLog.warn(`play failed, code ${error.code}`);
      });
    }
  }

  pause(): void {
    const player = this.avPlayer;
    if (player !== null) {
      player.pause().catch((error: BusinessError) => {
        AppLog.warn(`pause failed, code ${error.code}`);
      });
    }
  }

  seek(positionMs: number): void {
    const player = this.avPlayer;
    if (player !== null) {
      try {
        player.seek(positionMs);
      } catch (error) {
        AppLog.warn('seek failed');
      }
    }
  }

  setVolume(volume: number): void {
    const player = this.avPlayer;
    if (player !== null) {
      try {
        player.setVolume(volume);
      } catch (error) {
        AppLog.warn('set volume failed');
      }
    }
  }

  private async releaseInternal(): Promise<void> {
    const old = this.avPlayer;
    this.avPlayer = null;
    if (old !== null) {
      try {
        await old.release();
      } catch (error) {
        const err = error as BusinessError;
        AppLog.warn(`player release failed, code ${err.code}`);
      }
    }
    if (this.fd >= 0) {
      try {
        fs.closeSync(this.fd);
      } catch (error) {
        AppLog.warn('close fd failed');
      }
      this.fd = -1;
    }
  }

  async release(): Promise<void> {
    await this.releaseInternal();
  }
}
