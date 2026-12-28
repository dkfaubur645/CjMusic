import { FolderInfo } from '../model/Song';
import { Theme } from '../common/Theme';
import { libraryViewModel } from '../viewmodel/LibraryViewModel';
import { GroupParam, NavArgs } from '../viewmodel/NavArgs';

/**
 * 文件夹 Tab：授权文件夹列表，点击进入文件夹歌曲页。
 */
@ComponentV2
export struct FoldersTab {
  @Param pathStack: NavPathStack = new NavPathStack();

  private openFolder(folder: FolderInfo): void {
    const param = new GroupParam('folder', folder.name, folder.uri);
    NavArgs.group = param;
    this.pathStack.pushPathByName('songGroup', param);
  }

  build() {
    Column() {
      Row() {
        Text('文件夹')
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT)
        Blank()
        Text(`${libraryViewModel.folders.length} 个`)
          .fontSize(13)
          .fontColor(Theme.TEXT_SUB)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 14, bottom: 10 })

      if (libraryViewModel.folders.length === 0) {
        Column() {
          SymbolGlyph($r('sys.symbol.folder'))
            .fontSize(56)
            .fontColor([Theme.DIVIDER])
          Text(libraryViewModel.loading ? '正在加载…' : '暂无文件夹')
            .fontSize(14)
            .fontColor(Theme.TEXT_SUB)
            .margin({ top: 16 })
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 0 }) {
          ForEach(libraryViewModel.folders, (folder: FolderInfo) => {
            ListItem() {
              Row() {
                Stack() {
                  SymbolGlyph($r('sys.symbol.folder'))
                    .fontSize(24)
                    .fontColor([Theme.ACCENT])
                }
                .width(48)
                .height(48)
                .borderRadius(10)
                .backgroundColor(Theme.TINT)
                Column() {
                  Text(folder.name)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.TEXT)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .width('100%')
                  Text(`${folder.songCount} 首`)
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
                this.openFolder(folder);
              })
            }
          }, (folder: FolderInfo) => `${folder.uri}_${folder.songCount}`)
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
