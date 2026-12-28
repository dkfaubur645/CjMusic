import { Theme } from '../common/Theme';
import { PlaylistInfo } from '../model/Song';
import { GroupParam, NavArgs } from '../viewmodel/NavArgs';
import { libraryViewModel } from '../viewmodel/LibraryViewModel';
import { PlaylistEditor } from './PlaylistEditor';

@ComponentV2
export struct PlaylistSection {
  @Param pathStack: NavPathStack = new NavPathStack();
  @Local visible: boolean = false;
  @Local selected: PlaylistInfo | null = null;

  @Builder
  editor() {
    PlaylistEditor({ playlist: this.selected, onClose: () => { this.visible = false; } })
  }

  build() {
    Column() {
      Row() {
        Text('我的歌单').fontSize(17).fontWeight(FontWeight.Bold).fontColor(Theme.TEXT)
        Blank()
        Text('＋ 新建').fontSize(14).fontColor(Theme.ACCENT).fontWeight(FontWeight.Medium)
          .padding({ left: 10, right: 10, top: 7, bottom: 7 }).borderRadius(18)
          .backgroundColor(Theme.TINT)
          .onClick(() => {
            this.selected = null;
            this.visible = true;
          })
      }
      .width('100%').height(56)
      if (libraryViewModel.playlists.length === 0) {
        Text('点击歌曲旁的「···」即可收藏到歌单')
          .fontColor(Theme.TEXT_SUB).fontSize(13).width('100%').margin({ bottom: 16 })
      }
      ForEach(libraryViewModel.playlists, (list: PlaylistInfo) => {
        Row() {
          Row({ space: 12 }) {
            if (list.cover !== '') {
              Image('file://' + list.cover).width(44).height(44).borderRadius(10).objectFit(ImageFit.Cover)
            } else {
              SymbolGlyph($r('sys.symbol.music_note_list')).fontSize(22).fontColor([Theme.ACCENT])
                .padding(11).backgroundColor(Theme.TINT).borderRadius(10)
            }
            Column({ space: 4 }) {
              Text(list.name).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                .fontSize(15).fontColor(Theme.TEXT)
              Text(`${list.songCount} 首`).fontSize(12).fontColor(Theme.TEXT_SUB)
            }
            .layoutWeight(1).alignItems(HorizontalAlign.Start)
          }
          .layoutWeight(1).height(64)
          .onClick(() => {
            NavArgs.group = new GroupParam('playlist', list.name, String(list.id));
            this.pathStack.pushPathByName('songGroup', NavArgs.group);
          })
          Text('···').fontSize(20).fontWeight(FontWeight.Bold).fontColor(Theme.TEXT_SUB)
            .width(42).height(44).textAlign(TextAlign.Center).accessibilityText('编辑歌单')
            .onClick(() => {
              this.selected = list;
              this.visible = true;
            })
        }
        .width('100%')
      }, (list: PlaylistInfo) => `${list.id}_${list.name}_${list.songCount}_${list.cover}`)
    }
    .width('100%').padding({ left: 16, right: 16, bottom: 6 })
    .borderRadius(16).backgroundColor(Theme.CARD)
    .bindSheet($$this.visible, this.editor(), { height: 326, backgroundColor: Theme.CARD, showClose: false })
  }
}
