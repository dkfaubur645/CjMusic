import { SortButton } from './SortButton';
import { Song } from '../model/Song';
import { Theme } from '../common/Theme';
import { libraryViewModel } from '../viewmodel/LibraryViewModel';
import { playerController } from '../player/PlayerController';
import { SongItem } from './SongItem';

/**
 * 歌曲 Tab：搜索 + 歌曲列表。
 */
@ComponentV2
export struct SongsTab {
  @Local keyword: string = '';
  private searchTimer: number = -1;

  private onSearchChanged(value: string): void {
    this.keyword = value;
    if (this.searchTimer >= 0) {
      clearTimeout(this.searchTimer);
    }
    this.searchTimer = setTimeout(() => {
      libraryViewModel.search(this.keyword);
      this.searchTimer = -1;
    }, 250);
  }

  build() {
    Column() {
      Row() {
        Text('歌曲')
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT)
        Text(`${libraryViewModel.songs.length} 首`)
          .fontSize(13)
          .fontColor(Theme.TEXT_SUB)
          .margin({ left: 10 })
        Blank()
        SortButton()
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 14, bottom: 10 })

      Row() {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(16)
          .fontColor([Theme.TEXT_SUB])
        TextInput({ placeholder: '搜索歌曲 / 歌手 / 专辑', text: this.keyword })
          .layoutWeight(1)
          .fontSize(14)
          .fontColor(Theme.TEXT)
          .placeholderColor(Theme.TEXT_SUB)
          .placeholderFont({ size: 14 })
          .backgroundColor(Color.Transparent)
          .padding({ left: 8, right: 8 })
          .height(36)
          .onChange((value: string) => {
            this.onSearchChanged(value);
          })
      }
      .width('calc(100% - 32vp)')
      .height(38)
      .borderRadius(19)
      .backgroundColor(Theme.INPUT)
      .padding({ left: 12, right: 12 })
      .alignItems(VerticalAlign.Center)

      if (libraryViewModel.scanning) {
        Row() {
          Progress({
            value: libraryViewModel.progress !== null ? libraryViewModel.progress.done : 0,
            total: libraryViewModel.progress !== null && libraryViewModel.progress.total > 0
            ? libraryViewModel.progress.total : 100,
            type: ProgressType.Linear
          })
            .layoutWeight(1)
            .color(Theme.ACCENT)
          Text('扫描中')
            .fontSize(12)
            .fontColor(Theme.TEXT_SUB)
            .margin({ left: 8 })
        }
        .width('100%')
        .margin({ left: 16, right: 16, top: 8 })
      }

      if (libraryViewModel.songs.length === 0) {
        if (libraryViewModel.loading) {
          Column() {
            LoadingProgress()
              .width(32)
              .height(32)
              .color(Theme.ACCENT)
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
        } else {
          Column() {
            SymbolGlyph($r('sys.symbol.music_note_list'))
              .fontSize(56)
              .fontColor([Theme.DIVIDER])
            Text(this.keyword !== '' ? `未找到与“${this.keyword}”相关的音乐` : '还没有音乐')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT)
              .margin({ top: 20 })
            if (this.keyword === '') {
              Text('导入本地文件夹，自动识别标签与封面')
                .fontSize(13)
                .fontColor(Theme.TEXT_SUB)
                .margin({ top: 6 })
              Button('导入文件夹')
                .fontSize(14)
                .fontColor(Color.White)
                .backgroundColor(Theme.ACCENT)
                .height(38)
                .borderRadius(19)
                .padding({ left: 24, right: 24 })
                .margin({ top: 20 })
                .onClick(() => {
                  libraryViewModel.importFolders();
                })
            }
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
        }
      } else {
        List({ space: 0 }) {
          ForEach(libraryViewModel.songs, (song: Song, index: number) => {
            ListItem() {
              SongItem({
                song: song,
                onItemPlay: () => {
                  playerController.play(libraryViewModel.songs, index);
                }
              })
            }
          }, (song: Song, i: number) => `${i}_${song.id}_${song.mtime}_${song.size}_${song.title}`)
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .cachedCount(6)
        .contentEndOffset(playerController.current === null ? 84 : 158)
        .edgeEffect(EdgeEffect.Spring)
        .margin({ top: 4 })
      }
    }
    .width('100%')
    .height('100%')
  }
}
