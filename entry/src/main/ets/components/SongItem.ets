import { Song } from '../model/Song';
import { FormatUtil } from '../common/FormatUtil';
import { Theme } from '../common/Theme';
import { playerController } from '../player/PlayerController';

/**
 * 歌曲列表行：封面 + 标题/歌手·时长 + 正在播放指示。
 */
@ComponentV2
export struct SongItem {
  @Param @Require song: Song;
  @Event onItemPlay: () => void = () => {
  };

  private isCurrent(): boolean {
    const current = playerController.current;
    return current !== null && current.id === this.song.id;
  }

  private subtitle(): string {
    const artist = this.song.artist === '' ? '未知歌手' : this.song.artist;
    return `${artist} · ${FormatUtil.formatDuration(this.song.durationMs)}`;
  }

  build() {
    Row() {
      if (this.song.coverPath !== '') {
        Image('file://' + this.song.coverPath)
          .width(48)
          .height(48)
          .borderRadius(8)
          .objectFit(ImageFit.Cover)
          .backgroundColor(Theme.COVER_BG)
      } else if (this.song.artworkUrl !== '') {
        Image(this.song.artworkUrl)
          .width(48)
          .height(48)
          .borderRadius(8)
          .objectFit(ImageFit.Cover)
          .backgroundColor(Theme.COVER_BG)
          .alt($r('sys.symbol.music'))
      } else {
        Stack() {
          SymbolGlyph($r('sys.symbol.music'))
            .fontSize(22)
            .fontColor([Theme.TEXT_SUB])
        }
        .width(48)
        .height(48)
        .borderRadius(8)
        .backgroundColor(Theme.COVER_BG)
      }
      Column() {
        Text(this.song.title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.isCurrent() ? Theme.ACCENT : Theme.TEXT)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        Text(this.subtitle())
          .fontSize(12)
          .fontColor(Theme.TEXT_SUB)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .margin({ top: 3 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 })

      if (this.isCurrent()) {
        SymbolGlyph($r('sys.symbol.music'))
          .fontSize(16)
          .fontColor([Theme.ACCENT])
          .margin({ left: 8 })
      }
    }
    .width('100%')
    .height(64)
    .padding({ left: 16, right: 16 })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.onItemPlay();
    })
  }
}
