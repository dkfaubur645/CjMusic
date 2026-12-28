import { AlbumInfo } from '../model/Song';
import { Theme } from '../common/Theme';
import { libraryViewModel } from '../viewmodel/LibraryViewModel';
import { GroupParam, NavArgs } from '../viewmodel/NavArgs';

/**
 * 专辑 Tab：专辑列表，点击进入专辑歌曲页。
 */
@ComponentV2
export struct AlbumsTab {
  @Param pathStack: NavPathStack = new NavPathStack();

  private openAlbum(album: AlbumInfo): void {
    const param = new GroupParam('album', album.name, album.name);
    NavArgs.group = param;
    this.pathStack.pushPathByName('songGroup', param);
  }

  build() {
    Column() {
      Row() {
        Text('专辑')
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT)
        Blank()
        Text(`${libraryViewModel.albums.length} 张`)
          .fontSize(13)
          .fontColor(Theme.TEXT_SUB)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 14, bottom: 10 })

      if (libraryViewModel.albums.length === 0) {
        Column() {
          SymbolGlyph($r('sys.symbol.square_grid_2x2'))
            .fontSize(56)
            .fontColor([Theme.DIVIDER])
          Text(libraryViewModel.loading ? '正在加载…' : '暂无专辑')
            .fontSize(14)
            .fontColor(Theme.TEXT_SUB)
            .margin({ top: 16 })
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 0 }) {
          ForEach(libraryViewModel.albums, (album: AlbumInfo) => {
            ListItem() {
              Row() {
                if (album.coverPath !== '') {
                  Image('file://' + album.coverPath)
                    .width(56)
                    .height(56)
                    .borderRadius(10)
                    .objectFit(ImageFit.Cover)
                    .backgroundColor(Theme.COVER_BG)
                } else {
                  Stack() {
                    SymbolGlyph($r('sys.symbol.music'))
                      .fontSize(24)
                      .fontColor([Theme.TEXT_SUB])
                  }
                  .width(56)
                  .height(56)
                  .borderRadius(10)
                  .backgroundColor(Theme.COVER_BG)
                }
                Column() {
                  Text(album.name)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.TEXT)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .width('100%')
                  Text(album.artist === '' ? '未知歌手' : album.artist)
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

                Text(`${album.songCount} 首`)
                  .fontSize(12)
                  .fontColor(Theme.TEXT_SUB)
                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontSize(14)
                  .fontColor([Theme.DIVIDER])
                  .margin({ left: 6 })
              }
              .width('100%')
              .height(72)
              .padding({ left: 16, right: 16 })
              .alignItems(VerticalAlign.Center)
              .onClick(() => {
                this.openAlbum(album);
              })
            }
          }, (album: AlbumInfo) => `${album.name}_${album.artist}_${album.songCount}`)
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
          startMargin: 84,
          endMargin: 16
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
