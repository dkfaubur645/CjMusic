import { Theme } from '../common/Theme';
import { FormatUtil } from '../common/FormatUtil';
import { PlayModeHelper } from '../model/PlayModels';
import { playerController } from '../player/PlayerController';

@Builder
export function nowPlayingBuilder() {
  NowPlayingPage()
}

/**
 * 正在播放页：大封面 + 进度条 + 播放控制（深色沉浸）。
 */
@ComponentV2
struct NowPlayingPage {
  @Local pathStack: NavPathStack = new NavPathStack();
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

  build() {
    NavDestination() {
      Column() {
        Row() {
          Stack() {
            SymbolGlyph($r('sys.symbol.chevron_down'))
              .fontSize(24)
              .fontColor([Color.White])
          }
          .width(44)
          .height(44)
          .borderRadius(22)
          .backgroundColor('#33FFFFFF')
          .onClick(() => {
            this.pathStack.pop();
          })

          Text('正在播放')
            .fontSize(16)
            .fontColor('#A9ADBB')
            .layoutWeight(1)
            .textAlign(TextAlign.Center)

          Row()
            .width(44)
            .height(44)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ left: 20, right: 20, top: 12 })

        if (playerController.current !== null && playerController.current.coverPath !== '') {
          Image('file://' + playerController.current.coverPath)
            .width(290)
            .height(290)
            .borderRadius(24)
            .objectFit(ImageFit.Cover)
            .backgroundColor('#313642')
            .margin({ top: 30 })
            .shadow({ radius: 30, color: '#66000000', offsetX: 0, offsetY: 12 })
        } else if (playerController.current !== null && playerController.current.artworkUrl !== '') {
          Image(playerController.current.artworkUrl)
            .width(290)
            .height(290)
            .borderRadius(24)
            .objectFit(ImageFit.Cover)
            .backgroundColor('#313642')
            .margin({ top: 30 })
            .shadow({ radius: 30, color: '#66000000', offsetX: 0, offsetY: 12 })
            .alt($r('sys.symbol.music'))
        } else {
          Stack() {
            SymbolGlyph($r('sys.symbol.music'))
              .fontSize(80)
              .fontColor(['#4A5060'])
          }
          .width(290)
          .height(290)
          .borderRadius(24)
          .backgroundColor('#313642')
          .margin({ top: 30 })
        }

        Column() {
          Text(playerController.current !== null ? playerController.current.title : '')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
          Text(playerController.current !== null
          ? (playerController.current.artist === '' ? '未知歌手' : playerController.current.artist) : '')
            .fontSize(14)
            .fontColor('#A9ADBB')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .margin({ top: 8 })
        }
        .width(290)
        .alignItems(HorizontalAlign.Start)
        .margin({ top: 28 })

        Column() {
          Slider({
            value: this.percentValue(),
            min: 0,
            max: 100,
            style: SliderStyle.OutSet
          })
            .selectedColor(Theme.ACCENT)
            .trackColor('#3A3F4B')
            .blockColor(Color.White)
            .trackThickness(3)
            .width('100%')
            .onChange((value: number, mode: SliderChangeMode) => {
              this.onSliderChange(value, mode);
            })
          Row() {
            Text(this.dragging
              ? FormatUtil.formatDuration(this.dragValue / 100 * playerController.durationMs)
              : FormatUtil.formatDuration(playerController.positionMs))
              .fontSize(12)
              .fontColor('#A9ADBB')
            Blank()
            Text(FormatUtil.formatDuration(playerController.durationMs))
              .fontSize(12)
              .fontColor('#A9ADBB')
          }
          .width('100%')
          .margin({ top: 6 })
        }
        .width(290)
        .margin({ top: 26 })

        Row() {
          Stack() {
            SymbolGlyph(PlayModeHelper.icon(playerController.mode))
              .fontSize(22)
              .fontColor(['#A9ADBB'])
          }
          .width(48)
          .height(48)
          .alignContent(Alignment.Center)
          .onClick(() => {
            playerController.cycleMode();
          })

          Stack() {
            SymbolGlyph($r('sys.symbol.backward_end_fill'))
              .fontSize(30)
              .fontColor([Color.White])
          }
          .width(56)
          .height(56)
          .alignContent(Alignment.Center)
          .onClick(() => {
            playerController.previous();
          })

          Stack() {
            if (playerController.isLoading) {
              LoadingProgress()
                .width(30)
                .height(30)
                .color(Color.White)
            } else {
              SymbolGlyph(playerController.isPlaying ? $r('sys.symbol.pause') : $r('sys.symbol.play_fill'))
                .fontSize(30)
                .fontColor([Color.White])
            }
          }
          .width(72)
          .height(72)
          .borderRadius(36)
          .backgroundColor(Theme.ACCENT)
          .shadow({ radius: 16, color: '#6634A853', offsetX: 0, offsetY: 6 })
          .alignContent(Alignment.Center)
          .onClick(() => {
            playerController.toggle();
          })

          Stack() {
            SymbolGlyph($r('sys.symbol.forward_end_fill'))
              .fontSize(30)
              .fontColor([Color.White])
          }
          .width(56)
          .height(56)
          .alignContent(Alignment.Center)
          .onClick(() => {
            playerController.next();
          })

          Stack() {
            SymbolGlyph($r('sys.symbol.music_note_list'))
              .fontSize(22)
              .fontColor(['#A9ADBB'])
          }
          .width(48)
          .height(48)
          .alignContent(Alignment.Center)
          .onClick(() => {
            playerController.showToast?.('播放列表将在后续版本提供');
          })
        }
        .width(290)
        .margin({ top: 24 })
        .justifyContent(FlexAlign.SpaceBetween)
        .alignItems(VerticalAlign.Center)

        Blank()
      }
      .width('100%')
      .height('100%')
      .padding({ bottom: 24 })
    }
    .hideTitleBar(true)
    .backgroundColor(Theme.PLAY_DARK)
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack;
    })
  }
}
