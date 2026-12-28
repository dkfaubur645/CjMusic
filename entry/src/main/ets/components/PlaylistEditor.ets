import { Theme } from '../common/Theme';
import { PlaylistInfo, Song } from '../model/Song';
import { PlaylistRepository } from '../data/PlaylistRepository';
import { libraryViewModel } from '../viewmodel/LibraryViewModel';
import { playerController } from '../player/PlayerController';

@ComponentV2
export struct PlaylistEditor {
  @Param playlist: PlaylistInfo | null = null;
  @Param song: Song | null = null;
  @Event onClose: () => void = () => {};
  @Local name: string = '';
  @Local busy: boolean = false;
  @Local confirmDelete: boolean = false;

  aboutToAppear(): void {
    this.name = this.playlist?.name ?? '';
  }

  private async submit(): Promise<void> {
    if (this.busy) {
      return;
    }
    const name = this.name.trim();
    const id = this.playlist?.id ?? 0;
    if (!this.confirmDelete) {
      if (name === '') {
        playerController.showToast?.('请输入歌单名称');
        return;
      }
      if (libraryViewModel.playlists.some((p: PlaylistInfo) => p.id !== id && p.name === name)) {
        playerController.showToast?.('已有同名歌单');
        return;
      }
    }
    this.busy = true;
    try {
      const context = getContext(this);
      if (this.confirmDelete) {
        await PlaylistRepository.deleteList(context, id);
      } else {
        const listId = await PlaylistRepository.save(context, name, id);
        if (this.song !== null) {
          await PlaylistRepository.add(context, listId, this.song);
          playerController.showToast?.('已加入「' + name + '」');
        }
      }
      await libraryViewModel.refreshPlaylists();
      this.onClose();
    } catch {
      playerController.showToast?.('歌单保存失败，请重试');
    } finally {
      this.busy = false;
    }
  }

  build() {
    Column({ space: 18 }) {
      Text(this.confirmDelete ? '删除歌单？' : (this.playlist === null ? '新建歌单' : '编辑歌单'))
        .fontSize(20).fontColor(Theme.TEXT).fontWeight(FontWeight.Bold)
      if (this.confirmDelete) {
        Text('将删除「' + (this.playlist?.name ?? '') + '」和歌单内的记录，原始音乐文件会保留。')
          .fontSize(15).fontColor(Theme.TEXT_SUB).width('100%')
      } else {
        TextInput({ text: this.name, placeholder: '输入歌单名称' })
          .backgroundColor(Theme.INPUT).fontColor(Theme.TEXT).maxLength(40)
          .onChange((value: string) => { this.name = value; })
          .onSubmit(() => { this.submit(); })
      }
      Row({ space: 12 }) {
        Button('取消').layoutWeight(1).backgroundColor(Theme.INPUT).fontColor(Theme.TEXT)
          .onClick(() => this.onClose())
        Button(this.confirmDelete ? '确认删除' : '保存').layoutWeight(1)
          .backgroundColor(this.confirmDelete ? Theme.DANGER : Theme.BRAND)
          .fontColor(Color.White).enabled(!this.busy)
          .onClick(() => { this.submit(); })
      }
      .width('100%')
      if (this.playlist !== null && !this.confirmDelete) {
        Text('删除歌单').fontSize(14).fontColor(Theme.DANGER).padding(8)
          .onClick(() => { this.confirmDelete = true; })
      }
    }
    .width('100%').padding(20)
  }
}
