import { appSettingsState } from '../common/AppSettingsState';
import { MiniPlayer } from '../components/MiniPlayer';
import { Song } from '../model/Song';
import { Theme } from '../common/Theme';
import { libraryViewModel } from '../viewmodel/LibraryViewModel';
import { SortButton } from '../components/SortButton';
import { NavArgs } from '../viewmodel/NavArgs';
import { playerController } from '../player/PlayerController';
import { SongItem } from '../components/SongItem';

@Builder
export function songGroupBuilder() {
  SongGroupPage()
}

/**
 * 分组歌曲页：专辑 / 歌手 / 文件夹 的歌曲列表。
 */
@ComponentV2
struct SongGroupPage {
  @Local pathStack: NavPathStack = new NavPathStack();
  @Local playlistId: number = 0;
  @Local groupName: string = '';
  @Local loading: boolean = true;

  private async loadSongs(): Promise<void> {
    const group = NavArgs.group;
    if (group === null) {
      this.loading = false;
      return;
    }
    this.groupName = group.name;
    this.playlistId = group.type === 'playlist' ? Number(group.key) : 0;
    try {
      await libraryViewModel.refreshGroup(group);
    } finally {
      this.loading = false;
    }
  }

  build() {
    NavDestination() {
      Column() {
        if (!this.loading && libraryViewModel.groupSongs.length > 0) {
          Row() {
            Row() {
              SymbolGlyph($r('sys.symbol.play_fill'))
                .fontSize(20)
                .fontColor([Theme.ACCENT])
              Text('播放全部')
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.TEXT)
                .margin({ left: 10 })
              Text(`${libraryViewModel.groupSongs.length} 首`)
                .fontSize(12)
                .fontColor(Theme.TEXT_SUB)
                .margin({ left: 8 })
            }
            .layoutWeight(1)
            .height(52)
            .padding({ left: 16, right: 16 })
            .alignItems(VerticalAlign.Center)
            .onClick(() => {
              const songs = libraryViewModel.groupSongs;
              const first = appSettingsState.onlineEnabled ? 0 : songs.findIndex((song: Song) => song.onlineMid === '');
              playerController.play(songs, Math.max(first, 0));
            })
            if (this.playlistId === 0) {
              SortButton()
            }
          }
          .padding({ right: 16 }).backgroundColor(Theme.CARD).margin({ top: 8 })
        }

        if (this.loading) {
          Column() {
            LoadingProgress()
              .width(32)
              .height(32)
              .color(Theme.ACCENT)
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
        } else if (libraryViewModel.groupSongs.length === 0) {
          Column() {
            SymbolGlyph($r('sys.symbol.music_note_list'))
              .fontSize(56)
              .fontColor([Theme.DIVIDER])
            Text('暂无歌曲')
              .fontSize(14)
              .fontColor(Theme.TEXT_SUB)
              .margin({ top: 16 })
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
        } else {
          List({ space: 0 }) {
            ForEach(libraryViewModel.groupSongs, (song: Song, index: number) => {
              ListItem() {
                SongItem({
                  song: song,
                  playlistId: this.playlistId,
                  onItemPlay: () => {
                    playerController.play(libraryViewModel.groupSongs, index);
                  }
                })
              }
            }, (song: Song, i: number) => `${i}_${song.id}_${song.mtime}_${song.size}_${song.title}`)
          }
          .layoutWeight(1)
          .width('100%')
          .scrollBar(BarState.Off)
          .cachedCount(6)
          .edgeEffect(EdgeEffect.Spring)
          .margin({ top: 4 })
        }
        if (playerController.current !== null) {
          MiniPlayer({ pathStack: this.pathStack })
            .margin({ top: 6, bottom: 10 })
        }
      }
      .width('100%')
      .height('100%')
    }
    .onDisAppear(() => { libraryViewModel.refreshGroup(null); })
    .title(this.groupName)
    .backgroundColor(Theme.BG)
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack;
      this.loadSongs();
    })
  }
}
