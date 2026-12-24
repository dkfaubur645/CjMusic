import { Theme } from '../common/Theme';
import { FormatUtil } from '../common/FormatUtil';
import { SettingsStore } from '../data/SettingsStore';
import { playerController } from '../player/PlayerController';
import { AppSettings } from '../model/AppSettings';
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
  @Local songs: OnlineSong[] = [];
  @Local searching: boolean = false;
  @Local searched: boolean = false;
  @Local resolvingMid: string = '';
  private searchTimer: number = -1;

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 2500 });
  }

  private onKeywordChanged(value: string): void {
    this.keyword = value;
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
      this.searched = false;
      return;
    }
    if (this.searching) {
      return;
    }
    this.searching = true;
    const result = await OnlineSource.search(kw);
    this.searching = false;
    this.searched = true;
    if (result.error !== '') {
      this.songs = [];
      this.toast(result.error);
      return;
    }
    this.songs = result.songs;
  }

  private async playSong(item: OnlineSong): Promise<void> {
    if (this.resolvingMid !== '') {
      return;
    }
    this.resolvingMid = item.songMid;
    let settings: AppSettings;
    try {
      settings = await SettingsStore.load(getContext(this));
    } catch (error) {
      this.resolvingMid = '';
      this.toast('读取设置失败，请重试');
      return;
    }
    if (settings.onlineApiUrl.trim() === '') {
      this.resolvingMid = '';
      this.toast('未配置音源地址：请先在 设置 中填写您自有的 API 地址');
      return;
    }
    const result = await OnlineSource.resolvePlayUrl(settings.onlineApiUrl, settings.onlineApiKey,
      item.songMid, settings.onlineQuality);
    this.resolvingMid = '';
    if (result.error !== '') {
      this.toast(result.error);
      return;
    }
    const song = new Song();
    song.id = -new Date().getTime();
    song.uri = result.url;
    song.title = item.title;
    song.artist = item.artist;
    song.album = item.album;
    song.durationMs = item.durationMs;
    song.artworkUrl = item.artworkUrl;
    playerController.play([song], 0);
  }

  private subtitle(item: OnlineSong): string {
    const artist = item.artist === '' ? '未知歌手' : item.artist;
    return `${artist} · ${item.album === '' ? '未知专辑' : item.album} · ${FormatUtil.formatDuration(item.durationMs)}`;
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
          .backgroundColor('#EBEDF2')
          .margin({ left: 16, right: 16, top: 4 })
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
            ForEach(this.songs, (item: OnlineSong, index: number) => {
              ListItem() {
                Row() {
                  if (item.artworkUrl !== '') {
                    Image(item.artworkUrl)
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
                    Text(item.title)
                      .fontSize(15)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(Theme.TEXT)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .width('100%')
                    Text(this.subtitle(item))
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

                  if (this.resolvingMid === item.songMid) {
                    LoadingProgress()
                      .width(20)
                      .height(20)
                      .color(Theme.ACCENT)
                      .margin({ left: 8 })
                  }
                }
                .width('100%')
                .height(64)
                .padding({ left: 16, right: 16 })
                .alignItems(VerticalAlign.Center)
                .onClick(() => {
                  this.playSong(item);
                })
              }
            }, (item: OnlineSong, index: number) => `${item.songMid}_${index}`)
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
    .title('在线搜索')
    .backgroundColor(Theme.BG)
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack;
    })
  }
}
