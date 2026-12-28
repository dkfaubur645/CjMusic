import { Theme } from '../common/Theme';
import { SongSort } from '../model/SongSort';
import { libraryViewModel } from '../viewmodel/LibraryViewModel';

@ComponentV2
export struct SortButton {
  @Builder
  options() {
    Menu() {
      ForEach(SongSort.keys, (key: string) => {
        MenuItem({ content: SongSort.label(key), labelInfo: libraryViewModel.sortKey === key ? '✓' : '' })
          .onClick(() => {
            libraryViewModel.sort(key, key === 'added' || key === 'mtime');
          })
      })
      MenuItemGroup() {
        MenuItem({ content: libraryViewModel.descending ? '切换为升序 ↑' : '切换为降序 ↓' })
          .onClick(() => libraryViewModel.sort(libraryViewModel.sortKey, !libraryViewModel.descending))
      }
    }
  }

  build() {
    Text(SongSort.label(libraryViewModel.sortKey) + (libraryViewModel.descending ? ' ↓' : ' ↑'))
      .fontSize(13)
      .fontColor(Theme.ACCENT)
      .fontWeight(FontWeight.Medium)
      .padding({ left: 12, right: 12, top: 7, bottom: 7 })
      .backgroundColor(Theme.TINT)
      .borderRadius(18)
      .bindMenu(this.options())
      .accessibilityText('歌曲排序，当前按' + SongSort.label(libraryViewModel.sortKey) +
        (libraryViewModel.descending ? '降序' : '升序'))
  }
}
