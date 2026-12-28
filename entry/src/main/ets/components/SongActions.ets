import { Theme } from '../common/Theme';
import { PlaylistInfo, Song } from '../model/Song';
import { LibraryRepository } from '../data/LibraryRepository';
import { PlaylistRepository } from '../data/PlaylistRepository';
import { libraryViewModel } from '../viewmodel/LibraryViewModel';
import { playerController } from '../player/PlayerController';
import { PlaylistEditor } from './PlaylistEditor';

@ComponentV2
export struct SongActions {
  @Param @Require song: Song;
  @Param playlistId: number = 0;
  @Local visible: boolean = false;
  @Local screen: string = 'actions';
  @Local draft: string = '';
  @Local busy: boolean = false;

  private async rename(reset: boolean): Promise<void> {
    if (this.busy) {
      return;
    }
    const value = this.draft.trim();
    if (!reset && value === '') {
      playerController.showToast?.('歌名不能为空');
      return;
    }
    const song = this.song;
    this.busy = true;
    try {
      const title = reset || value === song.originalTitle ? '' : value;
      await LibraryRepository.renameSong(getContext(this), song.id, title);
      this.visible = false;
      await libraryViewModel.refresh();
      const changed = libraryViewModel.findSong(song.id);
      if (changed !== undefined) {
        playerController.updateSong(changed);
      }
      playerController.showToast?.(reset ? '已恢复原名' : '歌名已保存');
    } catch {
      playerController.showToast?.('歌名保存失败，请重试');
    } finally {
      this.busy = false;
    }
  }

  private async changeList(list: PlaylistInfo | null): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    try {
      const context = getContext(this);
      if (list === null) {
        await PlaylistRepository.remove(context, this.playlistId, this.song.id);
        playerController.showToast?.('已从歌单移除');
      } else {
        const added = await PlaylistRepository.add(context, list.id, this.song);
        playerController.showToast?.(added ? '已加入「' + list.name + '」' : '歌单中已有这首歌');
      }
      this.visible = false;
      await libraryViewModel.refreshPlaylists();
      if (this.playlistId > 0) {
        await libraryViewModel.refreshGroup();
      }
    } catch {
      playerController.showToast?.('歌单更新失败，请重试');
    } finally {
      this.busy = false;
    }
  }

  @Builder
  action(label: string, danger: boolean = false) {
    Text(label).fontSize(16).fontColor(danger ? Theme.DANGER : Theme.TEXT)
      .width('100%').height(52).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
  }

  @Builder
  content() {
    if (this.screen === 'new') {
      PlaylistEditor({ song: this.song, onClose: () => { this.visible = false; } })
    } else {
      Column({ space: 8 }) {
        Text(this.screen === 'edit' ? '编辑歌名' : (this.screen === 'lists' ? '添加到歌单' : this.song.title))
          .fontColor(Theme.TEXT).fontWeight(FontWeight.Bold).fontSize(19)
          .width('100%').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.screen === 'edit') {
          Text(this.song.fileName).fontSize(13).fontColor(Theme.TEXT_SUB)
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
          TextInput({ text: this.draft, placeholder: '输入正确的歌名' })
            .fontColor(Theme.TEXT).backgroundColor(Theme.INPUT).maxLength(160)
            .cancelButton({ style: CancelButtonStyle.INPUT })
            .onChange((value: string) => { this.draft = value; })
            .onSubmit(() => { this.rename(false); })
          Text('只修改曲库显示名，原文件和标签保持不变。').fontSize(12)
            .width('100%').fontColor(Theme.TEXT_SUB)
          Row({ space: 12 }) {
            Button('恢复原名').layoutWeight(1).backgroundColor(Theme.INPUT).fontColor(Theme.TEXT)
              .onClick(() => { this.rename(true); })
            Button('保存').layoutWeight(1).backgroundColor(Theme.BRAND).fontColor(Color.White)
              .onClick(() => { this.rename(false); })
          }
          .width('100%').margin({ top: 12 }).enabled(!this.busy)
        } else if (this.screen === 'lists') {
          Text('＋ 新建歌单').fontSize(16).fontColor(Theme.ACCENT).width('100%').height(44)
            .onClick(() => { this.screen = 'new'; })
          List() {
            ForEach(libraryViewModel.playlists, (list: PlaylistInfo) => {
              ListItem() {
                this.action(list.name)
              }
              .onClick(() => { this.changeList(list); })
            }, (list: PlaylistInfo) => String(list.id))
          }
          .width('100%').height(156)
        } else {
          Text(this.song.artist).fontColor(Theme.TEXT_SUB).fontSize(13).width('100%').maxLines(1)
          Divider().color(Theme.DIVIDER)
          Row() {
            this.action('添加到歌单')
          }.onClick(() => { this.screen = 'lists'; })
          if (this.song.onlineMid === '') {
            Row() {
              this.action('编辑歌名')
            }.onClick(() => { this.screen = 'edit'; })
          }
          if (this.playlistId > 0) {
            Row() {
              this.action('从歌单移除', true)
            }.onClick(() => { this.changeList(null); })
          }
        }
      }
      .padding({ left: 24, right: 24, top: 22, bottom: 12 }).width('100%')
    }
  }

  build() {
    Text('···').fontSize(20).fontWeight(FontWeight.Bold).fontColor(Theme.TEXT_SUB)
      .height(44).width(40).textAlign(TextAlign.Center).accessibilityText('更多歌曲操作')
      .onClick(() => {
        this.screen = 'actions';
        this.draft = this.song.title;
        this.visible = true;
      })
      .bindSheet($$this.visible, this.content(), { height: 340, backgroundColor: Theme.CARD, showClose: false })
  }
}
