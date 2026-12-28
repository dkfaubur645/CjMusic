import { ArtistInfo } from '../model/Song';
import { Theme } from '../common/Theme';
import { libraryViewModel } from '../viewmodel/LibraryViewModel';
import { GroupParam, NavArgs } from '../viewmodel/NavArgs';

/**
 * 歌手 Tab：歌手列表，点击进入歌手歌曲页。
 */
@ComponentV2
export struct ArtistsTab {
  @Param pathStack: NavPathStack = new NavPathStack();

  private openArtist(artist: ArtistInfo): void {
    const param = new GroupParam('artist', artist.name, artist.name);
    NavArgs.group = param;
    this.pathStack.pushPathByName('songGroup', param);
  }

  private initial(name: string): string {
    if (name.length === 0) {
      return '?';
    }
    return name.charAt(0);
  }

  build() {
    Column() {
      Row() {
        Text('歌手')
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT)
        Blank()
        Text(`${libraryViewModel.artists.length} 位`)
          .fontSize(13)
          .fontColor(Theme.TEXT_SUB)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 14, bottom: 10 })

      if (libraryViewModel.artists.length === 0) {
        Column() {
          SymbolGlyph($r('sys.symbol.person_2'))
            .fontSize(56)
            .fontColor([Theme.DIVIDER])
          Text(libraryViewModel.loading ? '正在加载…' : '暂无歌手')
            .fontSize(14)
            .fontColor(Theme.TEXT_SUB)
            .margin({ top: 16 })
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 0 }) {
          ForEach(libraryViewModel.artists, (artist: ArtistInfo) => {
            ListItem() {
              Row() {
                Text(this.initial(artist.name))
                  .fontSize(20)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Theme.ACCENT)
                  .textAlign(TextAlign.Center)
                  .width(48)
                  .height(48)
                  .borderRadius(24)
                  .backgroundColor(Theme.TINT)
                Column() {
                  Text(artist.name === '' ? '未知歌手' : artist.name)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.TEXT)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .width('100%')
                  Text(`${artist.songCount} 首歌曲 · ${artist.albumCount} 张专辑`)
                    .fontSize(12)
                    .fontColor(Theme.TEXT_SUB)
                    .margin({ top: 3 })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
                .margin({ left: 12 })

                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontSize(14)
                  .fontColor([Theme.DIVIDER])
              }
              .width('100%')
              .height(68)
              .padding({ left: 16, right: 16 })
              .alignItems(VerticalAlign.Center)
              .onClick(() => {
                this.openArtist(artist);
              })
            }
          }, (artist: ArtistInfo) => `${artist.name}_${artist.songCount}_${artist.albumCount}`)
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .cachedCount(6)
        .contentEndOffset(158)
        .edgeEffect(EdgeEffect.Spring)
        .divider({
          strokeWidth: 1,
          color: Theme.DIVIDER,
          startMargin: 76,
          endMargin: 16
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
