import { LyricPanel } from '../components/LyricPanel';
import { QueuePanel } from '../components/QueuePanel';
import { appSettingsState } from '../common/AppSettingsState';
import { Theme } from '../common/Theme';
import { FormatUtil } from '../common/FormatUtil';
import { PlayModeHelper } from '../model/PlayModels';
import { playerController } from '../player/PlayerController';

@Builder
export function nowPlayingBuilder() {
  NowPlayingPage()
}

/**
 * 正在播放页：大封面 + 进度条 + 播放控制。
 */
@ComponentV2
struct NowPlayingPage {
  @Local pathStack: NavPathStack = new NavPathStack();
  @Local showLyrics: boolean = false;
  @Local queueOpen: boolean = false;
  @Local artSize: number = 252;
  @Local dragging: boolean = false;
  @Local dragValue: number = 0;

  private percentValue(): number {
    if (this.dragging) {
      return this.dragValue;
    }
    const duration = playerController.durationMs;
    if (duration <= 0) {
      return 0;
    }
    return Math.min(100, playerController.positionMs / duration * 100);
  }

  private onSliderChange(value: number, mode: SliderChangeMode): void {
    if (mode === SliderChangeMode.Begin || mode === SliderChangeMode.Moving) {
      this.dragging = true;
      this.dragValue = value;
      return;
    }
    const duration = playerController.durationMs;
    if (duration > 0) {
      playerController.seek(Math.floor(value / 100 * duration));
    }
    this.dragging = false;
  }

  @Builder
  queueSheet() {
    QueuePanel({ closePanel: () => {
      this.queueOpen = false;
      if (playerController.current === null) {
        this.pathStack.pop();
      }
    } })
  }

  @Builder
  artwork() {
    Stack() {
      if (playerController.current !== null && playerController.current.coverPath !== '') {
        Image('file://' + playerController.current.coverPath)
          .width('100%').height('100%').objectFit(ImageFit.Cover)
      } else if (playerController.current?.artworkUrl) {
        Image(playerController.current.artworkUrl)
          .width('100%').height('100%').objectFit(ImageFit.Cover)
      } else {
        Image($r('app.media.foreground')).width('96%').height('96%').opacity(0.82)
      }
    }
    .width(this.artSize).height(this.artSize)
    .linearGradient({ angle: 140, colors: [['#37765A', 0], ['#1E3A34', 1]] })
    .borderRadius(24).clip(true)
    .shadow({ radius: 28, color: '#33020806', offsetY: 12 })
    .onClick(() => {
      if (appSettingsState.lyricEnabled) {
        this.showLyrics = true;
      }
    })
  }

  @Builder
  control(icon: Resource, size: number, label: string, click: () => void) {
    Stack() {
      SymbolGlyph(icon).fontSize(size).fontColor([size > 24 ? Theme.TEXT : Theme.TEXT_SUB])
    }
    .width(44).height(48).accessibilityText(label).onClick(click)
  }

  build() {
    NavDestination() {
      Column() {
        Row() {
          this.control($r('sys.symbol.chevron_down'), 22, '收起', () => { this.pathStack.pop(); })
          Blank()
          Text('正在播放').fontSize(15).fontColor(Theme.TEXT).fontWeight(FontWeight.Medium)
          Blank()
          if (appSettingsState.lyricEnabled) {
            Text(this.showLyrics ? '封面' : '歌词')
              .fontSize(14).fontColor(this.showLyrics ? Theme.PLAYER_ACTIVE : Theme.TEXT)
              .textAlign(TextAlign.Center).width(44).height(44)
              .onClick(() => { this.showLyrics = !this.showLyrics; })
          } else {
            Row().width(44)
          }
        }
        .width('100%').height(54)

        Stack() {
          if (this.showLyrics && appSettingsState.lyricEnabled) {
            LyricPanel()
          } else {
            this.artwork()
          }
        }
        .width('100%').layoutWeight(1)
        .onAreaChange((_old: Area, area: Area) => {
          this.artSize = Math.max(0, Math.min(Number(area.height) - 32, Number(area.width) - 16, 348));
        })

        Column({ space: 6 }) {
          Text(playerController.current?.title ?? '')
            .fontSize(23).fontWeight(FontWeight.Bold).fontColor(Theme.TEXT)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(playerController.current?.artist || '未知歌手')
            .fontSize(14).fontColor(Theme.TEXT_SUB)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%').alignItems(HorizontalAlign.Start).margin({ top: 12, bottom: 12 })

        Slider({ value: this.percentValue(), min: 0, max: 100, step: 0.1, style: SliderStyle.OutSet })
          .selectedColor(Theme.ACCENT).trackColor(Theme.PLAYER_TRACK).blockColor(Theme.ACCENT)
          .trackThickness(4).width('100%').height(32).enabled(!playerController.isLoading)
          .onChange((value: number, mode: SliderChangeMode) => this.onSliderChange(value, mode))
        Row() {
          Text(this.dragging ? FormatUtil.formatDuration(this.dragValue / 100 * playerController.durationMs)
            : FormatUtil.formatDuration(playerController.positionMs))
            .fontSize(12).fontColor(Theme.TEXT_SUB)
          Blank()
          Text(FormatUtil.formatDuration(playerController.durationMs)).fontSize(12).fontColor(Theme.TEXT_SUB)
        }.width('100%')

        Row() {
          this.control(PlayModeHelper.icon(playerController.mode), 21, PlayModeHelper.label(playerController.mode),
            () => playerController.cycleMode())
          this.control($r('sys.symbol.backward_end_fill'), 29, '上一首', () => playerController.previous())
          Stack() {
            if (playerController.isLoading) {
              LoadingProgress().width(30).height(30).color(Color.White)
            } else {
              SymbolGlyph(playerController.isPlaying ? $r('sys.symbol.pause') : $r('sys.symbol.play_fill'))
                .fontSize(29).fontColor([Color.White])
            }
          }
          .width(68).height(68).borderRadius(34).backgroundColor(Theme.BRAND)
          .shadow({ radius: 15, color: '#4434A853', offsetY: 5 })
          .accessibilityText(playerController.isPlaying ? '暂停' : '播放')
          .onClick(() => playerController.toggle())
          this.control($r('sys.symbol.forward_end_fill'), 29, '下一首', () => playerController.next())
          this.control($r('sys.symbol.music_note_list'), 22, '播放队列', () => { this.queueOpen = true; })
        }
        .width('100%').justifyContent(FlexAlign.SpaceBetween).margin({ top: 14, bottom: 12 })

        Row({ space: 8 }) {
          Text('音量').fontSize(12).fontColor(Theme.TEXT_SUB)
          Slider({ value: playerController.volume * 100, min: 0, max: 100, step: 1 })
            .layoutWeight(1).height(40).trackThickness(3).blockSize({ width: 12, height: 12 })
            .selectedColor(Theme.TEXT_SUB).trackColor(Theme.PLAYER_TRACK).blockColor(Theme.TEXT_SUB)
            .onChange((value: number) => playerController.setVolume(value / 100))
          Text(`${Math.round(playerController.volume * 100)}%`).width(36).textAlign(TextAlign.End)
            .fontSize(12).fontColor(Theme.TEXT_SUB)
        }
        .width('100%')
      }
      .width('100%').height('100%').padding({ left: 26, right: 26, bottom: 14 })
      .constraintSize({ maxWidth: 540 })
      .bindSheet($$this.queueOpen, this.queueSheet(), { height: '68%', backgroundColor: Theme.CARD, showClose: false })
    }
    .hideTitleBar(true)
    .backgroundColor(Theme.PLAYER_BG)
    .onReady((context: NavDestinationContext) => { this.pathStack = context.pathStack; })
  }
}
