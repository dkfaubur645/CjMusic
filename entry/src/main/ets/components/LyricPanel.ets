import { Theme } from '../common/Theme';
import { FrameCallback } from '@kit.ArkUI';
import { AppSettingsState, appSettingsState } from '../common/AppSettingsState';
import { LyricReader } from '../media/LyricReader';
import { LyricLine, Lyrics } from '../media/Lyrics';
import { PlayerController, playerController } from '../player/PlayerController';

@ComponentV2
export struct LyricPanel {
  @Local player: PlayerController = playerController;
  @Local settings: AppSettingsState = appSettingsState;
  @Local lines: LyricLine[] = [];
  @Local active: number = -1;
  @Local loading: boolean = true;
  @Local heightVp: number = 0;
  private scroller: Scroller = new Scroller();
  private sequence: number = 0;

  aboutToAppear(): void {
    this.load();
  }

  aboutToDisappear(): void {
    this.sequence++;
  }

  @Monitor('player.current')
  load(): void {
    this.readLyrics();
  }

  private async readLyrics(): Promise<void> {
    const id = ++this.sequence;
    const song = this.player.current;
    this.active = -1;
    this.lines = [];
    this.loading = true;
    try {
      const lines = song === null ? [] : await LyricReader.read(song);
      if (id === this.sequence) {
        this.lines = lines;
      }
    } catch {
      // 文件授权或歌词读取异常时显示空状态。
    } finally {
      if (id === this.sequence) {
        this.loading = false;
        this.sync();
      }
    }
  }

  @Monitor('player.positionMs', 'settings.lyricOffsetMs')
  sync(): void {
    const next = Lyrics.active(this.lines, this.player.positionMs + this.settings.lyricOffsetMs);
    if (next === this.active) {
      return;
    }
    this.active = next;
    const id = this.sequence;
    this.getUIContext().postFrameCallback(new LyricsScroll(this.scroller, () =>
      id === this.sequence && this.active >= 0 ? this.active : -1));
  }

  build() {
    Column() {
      if (this.loading) {
        LoadingProgress().width(30).height(30).color(Theme.ACCENT)
      } else if (this.lines.length === 0) {
        Text(this.player.current?.onlineMid ? '此音源未提供歌词' : '暂无歌词')
          .fontColor(Theme.TEXT_SUB).fontSize(16)
        if (!this.player.current?.onlineMid) {
          Text('可将同名 .lrc 文件放在歌曲旁')
            .fontColor(Theme.TEXT_SUB).fontSize(13).margin({ top: 8 })
        }
      } else {
        List({ scroller: this.scroller, space: 2 }) {
          ForEach(this.lines, (line: LyricLine, index: number) => {
            ListItem() {
              Text(line.text).width('100%').textAlign(TextAlign.Center)
                .fontSize(this.active === index ? 21 : 17)
                .fontWeight(this.active === index ? FontWeight.Bold : FontWeight.Medium)
                .fontColor(this.active === index ? Theme.PLAYER_ACTIVE : Theme.TEXT_SUB)
                .padding({ top: 10, bottom: 10 })
                .onClick(() => {
                  if (line.time >= 0) {
                    this.player.seek(line.time - this.settings.lyricOffsetMs);
                  }
                })
            }
          }, (line: LyricLine, index: number) => `${index}_${line.time}_${line.text}`)
        }
        .width('100%').height('100%').scrollBar(BarState.Off)
        .onAreaChange((_old: Area, area: Area) => {
          this.heightVp = Number(area.height);
          if (this.active >= 0) {
            this.scroller.scrollToIndex(this.active, false, ScrollAlign.CENTER);
          }
        })
        .contentStartOffset(this.lines[0].time < 0 ? 8 : Math.max(0, this.heightVp / 2 - 24))
        .contentEndOffset(this.lines[0].time < 0 ? 8 : Math.max(0, this.heightVp / 2 - 24))
      }
    }
    .width('100%').height('100%').justifyContent(FlexAlign.Center)
  }
}

// 列表挂载并完成布局后再定位，避免从断点恢复时丢失首次滚动。
class LyricsScroll extends FrameCallback {
  private scroller: Scroller;
  private getIndex: () => number;

  constructor(scroller: Scroller, getIndex: () => number) {
    super();
    this.scroller = scroller;
    this.getIndex = getIndex;
  }

  onFrame(): void {
    const index = this.getIndex();
    if (index >= 0) {
      this.scroller.scrollToIndex(index, true, ScrollAlign.CENTER);
    }
  }
}
