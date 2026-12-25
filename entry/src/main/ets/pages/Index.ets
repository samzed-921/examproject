import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { GameState, SlotInfo, Stage } from '../model/GameTypes';
import { createNewState } from '../service/GameEngine';
import { buildSlotSummary, formatTimestamp, SaveManager } from '../service/SaveManager';
import { createSaveManager } from '../service/PreferencesStore';
import { HomeView } from '../view/HomeView';
import { GameView } from '../view/GameView';
import { EndingView } from '../view/EndingView';
import { Theme } from '../common/Theme';

@Entry
@Component
struct Index {
  @State @Watch('onStateChanged') state: GameState = createNewState(0);
  @State ready: boolean = false;
  @State screen: string = 'home';
  @State hasAuto: boolean = false;
  @State autoSummary: string = '';
  @State autoTime: string = '';
  @State slots: SlotInfo[] = [];
  @State bootError: string = '';
  @State saveStatus: string = '自动存档已开启';
  private saveManager: SaveManager | null = null;
  private saving: boolean = false;
  private pendingSave: boolean = false;

  aboutToAppear(): void {
    this.init();
  }

  private async init(): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      this.saveManager = await createSaveManager(context);
      const auto = await this.saveManager.loadAuto();
      if (auto !== null) {
        this.state = auto;
        this.hasAuto = true;
        this.autoSummary = buildSlotSummary(auto);
        this.autoTime = formatTimestamp(auto.updatedAt);
      }
      await this.refreshSlots();
    } catch (e) {
      this.bootError = '本地存档初始化失败，将以内存模式运行';
    }
    this.ready = true;
  }

  private toast(message: string): void {
    promptAction.showToast({ message: message, duration: 1800 });
  }

  private onStateChanged(): void {
    if (!this.ready) {
      return;
    }
    this.persistAuto();
  }

  private async persistAuto(): Promise<void> {
    if (this.saveManager === null) {
      return;
    }
    if (this.saving) {
      this.pendingSave = true;
      return;
    }
    this.saving = true;
    try {
      do {
        this.pendingSave = false;
        const snapshot = this.state;
        const ok = await this.saveManager.saveAuto(snapshot);
        if (ok) {
          this.saveStatus = '已自动存档 ' + formatTimestamp(snapshot.updatedAt);
          this.hasAuto = true;
          this.autoSummary = buildSlotSummary(snapshot);
          this.autoTime = formatTimestamp(snapshot.updatedAt);
        } else {
          this.saveStatus = '自动存档失败，请检查存储空间';
        }
      } while (this.pendingSave);
    } catch (e) {
      this.saveStatus = '自动存档失败，请检查存储空间';
    }
    this.saving = false;
  }

  private async refreshSlots(): Promise<void> {
    if (this.saveManager === null) {
      this.slots = [];
      return;
    }
    try {
      this.slots = await this.saveManager.getSlots();
    } catch (e) {
      this.slots = [];
    }
  }

  private startNew(): void {
    const fresh = createNewState(Date.now());
    this.screen = 'game';
    this.state = fresh;
  }

  private async continueGame(): Promise<void> {
    if (this.saveManager === null) {
      return;
    }
    const auto = await this.saveManager.loadAuto();
    if (auto === null) {
      this.hasAuto = false;
      this.toast('自动存档已不存在，请开始新的调查');
      return;
    }
    this.state = auto;
    this.screen = 'game';
  }

  private async loadSlotFromHome(slot: number): Promise<void> {
    if (this.saveManager === null) {
      return;
    }
    const loaded = await this.saveManager.loadSlot(slot);
    if (loaded === null) {
      this.toast('该存档位为空，或存档数据已损坏');
      await this.refreshSlots();
      return;
    }
    this.state = loaded;
    this.screen = 'game';
    this.toast('已读取档案位 0' + slot.toString());
  }

  private async deleteSlotFromHome(slot: number): Promise<void> {
    if (this.saveManager === null) {
      return;
    }
    const ok = await this.saveManager.deleteSlot(slot);
    await this.refreshSlots();
    this.toast(ok ? '已删除档案位 0' + slot.toString() : '删除失败，请稍后重试');
  }

  private async gameSaveSlot(slot: number): Promise<boolean> {
    if (this.saveManager === null) {
      return false;
    }
    return await this.saveManager.saveSlot(slot, this.state);
  }

  private async gameLoadSlot(slot: number): Promise<GameState | null> {
    if (this.saveManager === null) {
      return null;
    }
    return await this.saveManager.loadSlot(slot);
  }

  private async gameDeleteSlot(slot: number): Promise<boolean> {
    if (this.saveManager === null) {
      return false;
    }
    return await this.saveManager.deleteSlot(slot);
  }

  private async gameListSlots(): Promise<SlotInfo[]> {
    if (this.saveManager === null) {
      return [];
    }
    return await this.saveManager.getSlots();
  }

  private goHome(): void {
    this.screen = 'home';
    this.refreshSlots();
  }

  build() {
    Stack() {
      if (!this.ready) {
        Column() {
          Stack() {
            Column()
              .width(76)
              .height(76)
              .borderRadius(38)
              .border({ width: 1.5, color: '#AAE2B65B' })
            Text('档')
              .fontSize(30)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.GOLD)
          }

          Text('迷雾档案')
            .fontSize(30)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.CREAM)
            .letterSpacing(5)
            .margin({ top: 16 })
          Text('正在读取本地档案…')
            .fontSize(12)
            .fontColor(Theme.TEXT_DIM)
            .margin({ top: 10 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .linearGradient({
          angle: 170,
          colors: [['#101B31', 0.0], [Theme.BG, 0.45], ['#04070E', 1.0]]
        })
      } else if (this.screen === 'home') {
        HomeView({
          hasAuto: this.hasAuto,
          autoSummary: this.autoSummary,
          autoTime: this.autoTime,
          slots: this.slots,
          bootError: this.bootError,
          onStartNew: (): void => {
            this.startNew();
          },
          onContinue: (): void => {
            this.continueGame();
          },
          onLoadSlot: (slot: number): void => {
            this.loadSlotFromHome(slot);
          },
          onDeleteSlot: (slot: number): void => {
            this.deleteSlotFromHome(slot);
          }
        })
      } else if (this.state.stage === Stage.ENDING) {
        EndingView({
          state: this.state,
          onRestart: (): void => {
            this.startNew();
          },
          onHome: (): void => {
            this.goHome();
          }
        })
      } else {
        GameView({
          state: this.state,
          saveStatus: this.saveStatus,
          onStateChange: (next: GameState): void => {
            this.state = next;
          },
          onBackHome: (): void => {
            this.goHome();
          },
          onSaveSlot: (slot: number): Promise<boolean> => this.gameSaveSlot(slot),
          onLoadSlot: (slot: number): Promise<GameState | null> => this.gameLoadSlot(slot),
          onDeleteSlot: (slot: number): Promise<boolean> => this.gameDeleteSlot(slot),
          onListSlots: (): Promise<SlotInfo[]> => this.gameListSlots()
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.BG)
  }
}
