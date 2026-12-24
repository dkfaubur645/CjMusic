import { uiMaterial } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { libraryViewModel } from '../viewmodel/LibraryViewModel';
import { playerController } from '../player/PlayerController';
import { SettingsStore } from '../data/SettingsStore';
import { appSettingsState } from '../common/AppSettingsState';
import { SongsTab } from '../components/SongsTab';
import { AlbumsTab } from '../components/AlbumsTab';
import { ArtistsTab } from '../components/ArtistsTab';
import { FoldersTab } from '../components/FoldersTab';
import { MineTab } from '../components/MineTab';
import { MiniPlayer } from '../components/MiniPlayer';

@Entry
@ComponentV2
struct Index {
  @Local pathStack: NavPathStack = new NavPathStack();
  @Local activeTab: number = 0;
  private tabMaterial: uiMaterial.ImmersiveMaterial =
    new uiMaterial.ImmersiveMaterial({ style: uiMaterial.ImmersiveStyle.THIN });

  aboutToAppear(): void {
    libraryViewModel.init(getContext(this));
    libraryViewModel.refresh();
    playerController.showToast = (message: string) => {
      this.getUIContext().getPromptAction().showToast({ message: message, duration: 2500 });
    };
    SettingsStore.load(getContext(this)).then((settings) => {
      appSettingsState.onlineEnabled = settings.onlineEnabled;
    }).catch(() => {
    });
  }

  @Builder
  tabBarItem(index: number, icon: Resource, label: string) {
    Column() {
      SymbolGlyph(icon)
        .fontSize(22)
        .fontColor([this.activeTab === index ? Theme.ACCENT : Theme.TEXT_SUB])
      Text(label)
        .fontSize(10)
        .fontColor(this.activeTab === index ? Theme.ACCENT : Theme.TEXT_SUB)
        .margin({ top: 3 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Navigation(this.pathStack) {
      Stack({ alignContent: Alignment.Bottom }) {
        Tabs({
          index: this.activeTab,
          barPosition: BarPosition.End
        }) {
          TabContent() {
            SongsTab()
          }
          .tabBar(this.tabBarItem(0, $r('sys.symbol.music_note_list'), '歌曲'))

          TabContent() {
            AlbumsTab({ pathStack: this.pathStack })
          }
          .tabBar(this.tabBarItem(1, $r('sys.symbol.square_grid_2x2'), '专辑'))

          TabContent() {
            ArtistsTab({ pathStack: this.pathStack })
          }
          .tabBar(this.tabBarItem(2, $r('sys.symbol.person_2'), '歌手'))

          TabContent() {
            FoldersTab({ pathStack: this.pathStack })
          }
          .tabBar(this.tabBarItem(3, $r('sys.symbol.folder'), '文件夹'))

          TabContent() {
            MineTab({ pathStack: this.pathStack })
          }
          .tabBar(this.tabBarItem(4, $r('sys.symbol.heart'), '我的'))
        }
        .barMode(BarMode.Fixed)
        .barHeight(56)
        .barOverlap(true)
        .barFloatingStyle({
          barBottomMargin: 8,
          systemMaterial: this.tabMaterial
        })
        .scrollable(false)
        .width('100%')
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
        .onChange((index: number) => {
          this.activeTab = index;
        })

        MiniPlayer({ pathStack: this.pathStack })
          .margin({ bottom: 72 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Theme.BG)
    }
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .backgroundColor(Theme.BG)
  }
}
