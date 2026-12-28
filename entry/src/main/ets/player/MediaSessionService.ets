import { avSession as AVSessionManager } from '@kit.AVSessionKit';
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { wantAgent, common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Song } from '../model/Song';
import { AppLog } from '../common/AppLog';

export interface SessionCommandReceiver {
  onSessionPlay(): void;
  onSessionPause(): void;
  onSessionNext(): void;
  onSessionPrevious(): void;
  onSessionStop(): void;
}

/**
 * AVSession 媒体会话 + audioPlayback 长时任务：
 * 支持系统播控中心 / 锁屏 / 通知栏控制。
 */
export class MediaSessionService {
  private session: AVSessionManager.AVSession | null = null;
  private receiver: SessionCommandReceiver | null = null;
  private context: common.UIAbilityContext | null = null;
  private running: boolean = false;
  private opening: Promise<AVSessionManager.AVSession | null> | null = null;

  init(context: common.UIAbilityContext, receiver: SessionCommandReceiver): void {
    this.context = context;
    this.receiver = receiver;
  }

  private async ensureSession(): Promise<AVSessionManager.AVSession | null> {
    if (this.session !== null) {
      return this.session;
    }
    if (this.opening === null) {
      this.opening = this.createSession();
    }
    const session = await this.opening;
    this.opening = null;
    return session;
  }

  private async createSession(): Promise<AVSessionManager.AVSession | null> {
    const context = this.context;
    if (context === null) {
      return null;
    }
    try {
      const session = await AVSessionManager.createAVSession(context, 'HarmonyMusic', 'audio');
      session.on('play', () => {
        this.receiver?.onSessionPlay();
      });
      session.on('pause', () => {
        this.receiver?.onSessionPause();
      });
      session.on('playNext', () => {
        this.receiver?.onSessionNext();
      });
      session.on('playPrevious', () => {
        this.receiver?.onSessionPrevious();
      });
      session.on('stop', () => {
        this.receiver?.onSessionStop();
      });
      await session.activate();
      this.session = session;
      return session;
    } catch (error) {
      const err = error as BusinessError;
      AppLog.warn(`create avsession failed, code ${err.code}`);
      return null;
    }
  }

  async updateMetadata(song: Song): Promise<void> {
    const session = await this.ensureSession();
    if (session === null) {
      return;
    }
    const metadata: AVSessionManager.AVMetadata = {
      assetId: song.onlineMid || `${song.id}`,
      title: song.title,
      artist: song.artist,
      album: song.album,
      duration: song.durationMs > 0 ? song.durationMs : 0
    };
    if (song.coverPath !== '') {
      metadata.mediaImage = `file://${song.coverPath}`;
    } else if (song.artworkUrl !== '') {
      metadata.mediaImage = song.artworkUrl;
    }
    try {
      await session.setAVMetadata(metadata);
    } catch (error) {
      const err = error as BusinessError;
      AppLog.warn(`set metadata failed, code ${err.code}`);
    }
  }

  async updatePlaybackState(playing: boolean, positionMs: number, durationMs: number): Promise<void> {
    const session = this.session;
    if (session === null) {
      return;
    }
    const pos: AVSessionManager.PlaybackPosition = {
      elapsedTime: positionMs,
      updateTime: new Date().getTime()
    };
    const state: AVSessionManager.AVPlaybackState = {
      state: playing
        ? AVSessionManager.PlaybackState.PLAYBACK_STATE_PLAY
        : AVSessionManager.PlaybackState.PLAYBACK_STATE_PAUSE,
      position: pos
    };
    try {
      await session.setAVPlaybackState(state);
    } catch (error) {
      const err = error as BusinessError;
      AppLog.warn(`set playback state failed, code ${err.code}`);
    }
  }

  async clear(): Promise<void> {
    await this.stopBackground();
    const session = this.session;
    this.session = null;
    if (session !== null) {
      await session.destroy();
    }
  }

  async startBackground(): Promise<void> {
    if (this.running || this.context === null) {
      return;
    }
    try {
      const wantAgentInfo: wantAgent.WantAgentInfo = {
        wants: [
          {
            bundleName: this.context.abilityInfo.bundleName,
            abilityName: this.context.abilityInfo.name
          }
        ],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: 0,
        actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
      };
      const agent = await wantAgent.getWantAgent(wantAgentInfo);
      await backgroundTaskManager.startBackgroundRunning(this.context,
        backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK, agent);
      this.running = true;
    } catch (error) {
      const err = error as BusinessError;
      AppLog.warn(`start background task failed, code ${err.code}`);
    }
  }

  async stopBackground(): Promise<void> {
    if (!this.running) {
      return;
    }
    try {
      await backgroundTaskManager.stopBackgroundRunning(this.context);
      this.running = false;
    } catch (error) {
      const err = error as BusinessError;
      AppLog.warn(`stop background task failed, code ${err.code}`);
    }
  }
}
