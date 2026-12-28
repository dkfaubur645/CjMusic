import { Theme } from '../common/Theme';
import { playerController } from '../player/PlayerController';
import { PlayModeHelper } from '../model/PlayModels';
import { Song } from '../model/Song';

@ComponentV2
export struct QueuePanel {
  @Event closePanel: () => void = () => {};
  @Local confirming: boolean = false;

  @Builder
  track(song: Song, index: number) {
    Row({ space: 8 }) {
      if (playerController.index === index) {
        SymbolGlyph($r('sys.symbol.music')).fontSize(18).fontColor([Theme.ACCENT])
      }
      Column({ space: 4 }) {
        Text(song.title).fontSize(16).fontWeight(FontWeight.Medium)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor(playerController.index === index ? Theme.ACCENT : Theme.TEXT)
        Text(song.artist || '未知歌手').fontSize(13).fontColor(Theme.TEXT_SUB)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start).layoutWeight(1).height(60).justifyContent(FlexAlign.Center)
      .onClick(() => {
        playerController.playAt(index);
        this.closePanel();
      })
      Text('×').fontSize(22).fontColor(Theme.TEXT_SUB).height(44).width(44)
        .textAlign(TextAlign.Center).accessibilityText('从队列移除' + song.title)
        .onClick(() => {
          playerController.removeAt(index);
          if (playerController.queue.length === 0) {
            this.closePanel();
          }
        })
    }.width('100%')
  }

  build() {
    Column() {
      Row() {
        Text('播放队列').fontWeight(FontWeight.Bold).fontColor(Theme.TEXT).fontSize(20)
        Text(`  ${playerController.queue.length} 首`).fontSize(13).fontColor(Theme.TEXT_SUB)
        Blank()
        Text(this.confirming ? '取消' : '清空').fontSize(14).fontColor(Theme.TEXT_SUB)
          .padding(10).onClick(() => { this.confirming = !this.confirming; })
      }.width('100%').height(52)
      if (this.confirming) {
        Button('停止播放并清空队列').width('100%').fontColor(Theme.DANGER)
          .backgroundColor(Theme.INPUT).onClick(() => {
            playerController.clear();
            this.closePanel();
          })
      } else {
        Text(PlayModeHelper.label(playerController.mode)).fontSize(13).fontColor(Theme.ACCENT)
          .width('100%').height(32).onClick(() => playerController.cycleMode())
      }
      List({ initialIndex: Math.max(0, playerController.order.indexOf(playerController.index) - 1) }) {
        ForEach(playerController.order, (index: number) => {
          ListItem() {
            if (playerController.queue[index] !== undefined) {
              this.track(playerController.queue[index], index)
            }
          }
        }, (index: number) => `${index}-${playerController.queue[index]?.id}-${playerController.queue[index]?.onlineMid}`)
      }
      .width('100%').layoutWeight(1).divider({ strokeWidth: 0.5, color: Theme.DIVIDER })
    }
    .width('100%').height('100%').padding({ left: 22, right: 14, top: 8, bottom: 16 })
  }
}
