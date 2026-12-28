import { PlaylistSection } from './PlaylistSection';
import { Theme } from '../common/Theme';
import { libraryViewModel } from '../viewmodel/LibraryViewModel';
import { appSettingsState } from '../common/AppSettingsState';

/**
 * 我的 Tab：统计卡片 + 扫描导入 + 设置入口。
 */
@ComponentV2
export struct MineTab {
  @Param pathStack: NavPathStack = new NavPathStack();

  build() {
    Column() {
      Row() {
        Text('我的')
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 14, bottom: 10 })

      Scroll() {
        Column() {
          Row() {
            Column() {
              Text(`${libraryViewModel.total}`)
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT)
              Text('歌曲')
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
                .margin({ top: 4 })
            }
            .layoutWeight(1)
            Column() {
              Text(`${libraryViewModel.albums.length}`)
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT)
              Text('专辑')
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
                .margin({ top: 4 })
            }
            .layoutWeight(1)
            Column() {
              Text(`${libraryViewModel.artists.length}`)
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT)
              Text('歌手')
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
                .margin({ top: 4 })
            }
            .layoutWeight(1)
            Column() {
              Text(`${libraryViewModel.folders.length}`)
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT)
              Text('文件夹')
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
                .margin({ top: 4 })
            }
            .layoutWeight(1)
          }
          .width('100%')
          .padding({ top: 18, bottom: 18 })
          .borderRadius(16)
          .backgroundColor(Theme.CARD)

          if (libraryViewModel.scanning) {
            Column() {
              Row() {
                Progress({
                  value: libraryViewModel.progress !== null ? libraryViewModel.progress.done : 0,
                  total: libraryViewModel.progress !== null && libraryViewModel.progress.total > 0
                  ? libraryViewModel.progress.total : 100,
                  type: ProgressType.Linear
                })
                  .layoutWeight(1)
                  .color(Theme.ACCENT)
                Text(libraryViewModel.progress !== null
                ? `${libraryViewModel.progress.done}/${libraryViewModel.progress.total}` : '')
                  .fontSize(12)
                  .fontColor(Theme.TEXT_SUB)
                  .margin({ left: 8 })
              }
              .width('100%')
              Text('正在扫描本地音乐…')
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
                .margin({ top: 6 })
            }
            .width('100%')
            .padding(16)
            .borderRadius(16)
            .backgroundColor(Theme.CARD)
            .margin({ top: 12 })
            .alignItems(HorizontalAlign.Start)
          } else if (libraryViewModel.scanSummary !== '') {
            Text(`上次扫描：${libraryViewModel.scanSummary}`)
              .fontSize(12)
              .fontColor(Theme.TEXT_SUB)
              .margin({ left: 20, top: 12 })
          }

          Column() {
            Row() {
              SymbolGlyph($r('sys.symbol.folder_badge_plus'))
                .fontSize(20)
                .fontColor([Theme.ACCENT])
              Text('导入文件夹')
                .fontSize(15)
                .fontColor(Theme.TEXT)
                .margin({ left: 12 })
              Blank()
              SymbolGlyph($r('sys.symbol.chevron_right'))
                .fontSize(14)
                .fontColor([Theme.DIVIDER])
            }
            .width('100%')
            .height(52)
            .padding({ left: 16, right: 16 })
            .alignItems(VerticalAlign.Center)
            .onClick(() => {
              libraryViewModel.importFolders();
            })

            Divider()
              .color(Theme.DIVIDER)
              .margin({ left: 48 })

            Row() {
              SymbolGlyph($r('sys.symbol.arrow_clockwise'))
                .fontSize(20)
                .fontColor([Theme.ACCENT])
              Text('重新扫描音乐库')
                .fontSize(15)
                .fontColor(Theme.TEXT)
                .margin({ left: 12 })
              Blank()
              SymbolGlyph($r('sys.symbol.chevron_right'))
                .fontSize(14)
                .fontColor([Theme.DIVIDER])
            }
            .width('100%')
            .height(52)
            .padding({ left: 16, right: 16 })
            .alignItems(VerticalAlign.Center)
            .onClick(() => {
              libraryViewModel.rescan();
            })

            if (appSettingsState.onlineEnabled) {
              Divider()
                .color(Theme.DIVIDER)
                .margin({ left: 48 })

              Row() {
                SymbolGlyph($r('sys.symbol.magnifyingglass'))
                  .fontSize(20)
                  .fontColor([Theme.ACCENT])
                Text('在线搜索')
                  .fontSize(15)
                  .fontColor(Theme.TEXT)
                  .margin({ left: 12 })
                Blank()
                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontSize(14)
                  .fontColor([Theme.DIVIDER])
              }
              .width('100%')
              .height(52)
              .padding({ left: 16, right: 16 })
              .alignItems(VerticalAlign.Center)
              .onClick(() => {
                this.pathStack.pushPathByName('onlineSearch', null);
              })
            }

            Divider()
              .color(Theme.DIVIDER)
              .margin({ left: 48 })

            Row() {
              SymbolGlyph($r('sys.symbol.gearshape'))
                .fontSize(20)
                .fontColor([Theme.ACCENT])
              Text('设置')
                .fontSize(15)
                .fontColor(Theme.TEXT)
                .margin({ left: 12 })
              Blank()
              SymbolGlyph($r('sys.symbol.chevron_right'))
                .fontSize(14)
                .fontColor([Theme.DIVIDER])
            }
            .width('100%')
            .height(52)
            .padding({ left: 16, right: 16 })
            .alignItems(VerticalAlign.Center)
            .onClick(() => {
              this.pathStack.pushPathByName('settings', null);
            })
          }
          .width('100%')
          .borderRadius(16)
          .backgroundColor(Theme.CARD)
          .margin({ top: 12 })

          PlaylistSection({ pathStack: this.pathStack })
            .margin({ top: 12 })

          Text('纯净音乐 · 曲库保存在本机')
            .fontSize(12)
            .fontColor(Theme.TEXT_SUB)
            .margin({ top: 24, bottom: 168 })
        }
        .width('100%').padding({ left: 16, right: 16 })
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
  }
}
