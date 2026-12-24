import { Theme } from '../common/Theme';
import { playerController } from '../player/PlayerController';

/**
 * 底部迷你播放条：封面 + 标题/歌手 + 播放/暂停 + 下一首，点击进入正在播放页。
 */
@ComponentV2
export struct MiniPlayer {
  @Param pathStack: NavPathStack = new NavPathStack();

  build() {
    if (playerController.current !== null) {
      Column() {
        Row() {
          if (playerController.current !== null && playerController.current.coverPath !== '') {
            Image('file://' + playerController.current.coverPath)
              .width(44)
              .height(44)
              .borderRadius(10)
              .objectFit(ImageFit.Cover)
              .backgroundColor(Theme.COVER_BG)
          } else if (playerController.current !== null && playerController.current.artworkUrl !== '') {
            Image(playerController.current.artworkUrl)
              .width(44)
              .height(44)
              .borderRadius(10)
              .objectFit(ImageFit.Cover)
              .backgroundColor(Theme.COVER_BG)
              .alt($r('sys.symbol.music'))
          } else {
            Stack() {
              SymbolGlyph($r('sys.symbol.music'))
                .fontSize(20)
                .fontColor([Theme.TEXT_SUB])
            }
            .width(44)
            .height(44)
            .borderRadius(10)
            .backgroundColor(Theme.COVER_BG)
          }
          Column() {
            Text(playerController.current !== null ? playerController.current.title : '')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
            Text(playerController.current !== null ? playerController.current.artist : '')
              .fontSize(11)
              .fontColor(Theme.TEXT_SUB)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
              .margin({ top: 2 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
          .margin({ left: 10 })

          Stack() {
            if (playerController.isLoading) {
              LoadingProgress()
                .width(20)
                .height(20)
                .color(Theme.TEXT)
            } else {
              SymbolGlyph(playerController.isPlaying ? $r('sys.symbol.pause') : $r('sys.symbol.play_fill'))
                .fontSize(22)
                .fontColor([Theme.TEXT])
            }
          }
          .width(40)
          .height(40)
          .onClick(() => {
            playerController.toggle();
          })

          SymbolGlyph($r('sys.symbol.forward_end_fill'))
            .fontSize(20)
            .fontColor([Theme.TEXT])
            .margin({ left: 8 })
            .onClick(() => {
              playerController.next();
            })
        }
        .width('100%')
        .height(64)
        .padding({ left: 10, right: 16 })
        .alignItems(VerticalAlign.Center)
        .borderRadius(16)
        .backgroundColor(Theme.CARD)
        .shadow({ radius: 16, color: '#1A000000', offsetX: 0, offsetY: 4 })
        .onClick(() => {
          this.pathStack.pushPathByName('nowPlaying', null);
        })
      }
      .width('100%')
      .padding({ left: 12, right: 12 })
    }
  }
}
