import { MiniPlayer } from '../components/MiniPlayer';
import { Theme } from '../common/Theme';
import { SongItem } from '../components/SongItem';
import { playerController } from '../player/PlayerController';
import { Song } from '../model/Song';
import { OnlineSong, OnlineSource } from '../online/OnlineSource';

@Builder
export function onlineSearchBuilder() {
  OnlineSearchPage()
}

/**
 * 在线搜索页：搜索框 + 结果列表；点击逐首解析播放地址后播放。
 */
@ComponentV2
struct OnlineSearchPage {
  @Local pathStack: NavPathStack = new NavPathStack();
  @Local keyword: string = '';
  @Local songs: Song[] = [];
  @Local searching: boolean = false;
  @Local searched: boolean = false;
  private sequence: number = 0;
  private searchTimer: number = -1;

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 2500 });
  }

  private onKeywordChanged(value: string): void {
    this.keyword = value;
    this.sequence++;
    if (this.searchTimer >= 0) {
      clearTimeout(this.searchTimer);
    }
    this.searchTimer = setTimeout(() => {
      this.searchTimer = -1;
      this.doSearch();
    }, 400);
  }

  private async doSearch(): Promise<void> {
    const kw = this.keyword.trim();
    if (kw === '') {
      this.songs = [];
      this.searching = false;
      this.searched = false;
      return;
    }
    const seq = this.sequence;
    this.searching = true;
    const result = await OnlineSource.search(kw);
    if (seq !== this.sequence) {
      return;
    }
    this.searching = false;
    this.searched = true;
    if (result.error !== '') {
      this.songs = [];
      this.toast(result.error);
      return;
    }
    const seen = new Set<string>();
    const songs: Song[] = [];
    for (const item of result.songs) {
      if (!seen.has(item.songMid)) {
        seen.add(item.songMid);
        songs.push(this.toSong(item));
      }
    }
    this.songs = songs;
  }

  aboutToDisappear(): void {
    this.sequence++;
    clearTimeout(this.searchTimer);
  }

  private toSong(item: OnlineSong): Song {
    const song = new Song();
    song.onlineMid = item.songMid;
    song.title = item.title;
    song.artist = item.artist;
    song.album = item.album;
    song.durationMs = item.durationMs;
    song.artworkUrl = item.artworkUrl;
    return song;
  }

  build() {
    NavDestination() {
      Column() {
        Search({ value: this.keyword, placeholder: '搜索歌曲 / 歌手' })
          .height(40)
          .textFont({ size: 14 })
          .fontColor(Theme.TEXT)
          .placeholderColor(Theme.TEXT_SUB)
          .placeholderFont({ size: 14 })
          .backgroundColor(Theme.INPUT)
          .width('calc(100% - 32vp)').margin({ top: 4 })
          .onChange((value: string) => {
            this.onKeywordChanged(value);
          })

        if (this.searching) {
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
            SymbolGlyph($r('sys.symbol.magnifyingglass'))
              .fontSize(56)
              .fontColor([Theme.DIVIDER])
            Text(this.searched ? '没有找到相关歌曲，换个关键词试试' : '输入关键词搜索在线歌曲')
              .fontSize(14)
              .fontColor(Theme.TEXT_SUB)
              .margin({ top: 16 })
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
        } else {
          List({ space: 0 }) {
            ForEach(this.songs, (item: Song, index: number) => {
              ListItem() {
                SongItem({ song: item, onItemPlay: () => {
                  playerController.play(this.songs, index);
                } })
              }
            }, (item: Song, i: number) => `${i}_${item.onlineMid}`)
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
    .title('在线搜索')
    .backgroundColor(Theme.BG)
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack;
    })
  }
}
