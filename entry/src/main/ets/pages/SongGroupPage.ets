import { Song } from '../model/Song';
import { Theme } from '../common/Theme';
import { LibraryRepository } from '../data/LibraryRepository';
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
  @Local songs: Song[] = [];
  @Local groupName: string = '';
  @Local loading: boolean = true;

  private async loadSongs(): Promise<void> {
    const group = NavArgs.group;
    if (group === null) {
      this.loading = false;
      return;
    }
    this.groupName = group.name;
    const context = getContext(this);
    let list: Song[] = [];
    try {
      if (group.type === 'album') {
        list = await LibraryRepository.getSongsByAlbum(context, group.key);
      } else if (group.type === 'artist') {
        list = await LibraryRepository.getSongsByArtist(context, group.key);
      } else {
        list = await LibraryRepository.getSongsByFolder(context, group.key);
      }
    } catch (error) {
      list = [];
    }
    this.songs = list;
    this.loading = false;
  }

  build() {
    NavDestination() {
      Column() {
        if (this.songs.length > 0) {
          Row() {
            SymbolGlyph($r('sys.symbol.play_fill'))
              .fontSize(20)
              .fontColor([Theme.ACCENT])
            Text('播放全部')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT)
              .margin({ left: 10 })
            Text(`${this.songs.length} 首`)
              .fontSize(12)
              .fontColor(Theme.TEXT_SUB)
              .margin({ left: 8 })
          }
          .width('100%')
          .height(52)
          .padding({ left: 16, right: 16 })
          .alignItems(VerticalAlign.Center)
          .backgroundColor(Theme.CARD)
          .margin({ top: 8 })
          .onClick(() => {
            playerController.play(this.songs, 0);
          })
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
        } else if (this.songs.length === 0) {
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
            ForEach(this.songs, (song: Song, index: number) => {
              ListItem() {
                SongItem({
                  song: song,
                  onItemPlay: () => {
                    playerController.play(this.songs, index);
                  }
                })
              }
            }, (song: Song) => `${song.id}_${song.mtime}_${song.size}`)
          }
          .layoutWeight(1)
          .width('100%')
          .scrollBar(BarState.Off)
          .cachedCount(6)
          .edgeEffect(EdgeEffect.Spring)
          .margin({ top: 4 })
        }
      }
      .width('100%')
      .height('100%')
    }
    .title(this.groupName)
    .backgroundColor(Theme.BG)
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack;
      this.loadSongs();
    })
  }
}
