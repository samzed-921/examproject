import { promptAction } from '@kit.ArkUI';
import {
  ActionResult,
  ClueDef,
  DeductionClueStatus,
  DeductionStatus,
  Flag,
  GameState,
  GateCheckItem,
  JudgeInput,
  JudgeOptionDef,
  NodeCardInfo,
  OptionView,
  SceneDef,
  SlotInfo,
  Stage
} from '../model/GameTypes';
import {
  CLUES,
  clueTitleById,
  DEDUCTIONS,
  findClue,
  findDeduction,
  findScene,
  flagLabel,
  getNodesByScene,
  LOCATIONS,
  METHODS,
  NODES,
  nodeDoneTextById,
  nodeIntroById,
  nodeSubtitleById,
  nodeTitleById,
  SCENES,
  SUSPECTS
} from '../data/StoryData';
import {
  acceptCase,
  canEnterJudgment,
  chooseOption,
  createNewState,
  enterJudgment,
  getAllDeductionStatuses,
  getOptionViews,
  getProgress,
  getStageIndex,
  getStageLabel,
  hasFlag,
  isSceneUnlocked,
  setCurrentScene,
  submitJudgment,
  verifyDeduction
} from '../service/GameEngine';
import { formatTimestamp } from '../service/SaveManager';
import { Theme } from '../common/Theme';

const STAGE_STEPS: string[] = ['接案', '勘查', '推理', '终审', '结局'];
const TAB_LABELS: string[] = ['现场', '线索板', '推理', '终审'];
const TAB_IDS: string[] = ['scene', 'clue', 'deduce', 'judge'];

@Component
export struct GameView {
  @Prop state: GameState = new GameState();
  @Prop saveStatus: string = '';
  onStateChange: (next: GameState) => void = () => {};
  onBackHome: () => void = () => {};
  onSaveSlot: (slot: number) => Promise<boolean> = (slot: number): Promise<boolean> => Promise.resolve(false);
  onLoadSlot: (slot: number) => Promise<GameState | null> = (slot: number): Promise<GameState | null> => Promise.resolve(null);
  onDeleteSlot: (slot: number) => Promise<boolean> = (slot: number): Promise<boolean> => Promise.resolve(false);
  onListSlots: () => Promise<SlotInfo[]> = (): Promise<SlotInfo[]> => Promise.resolve([]);

  @State activeTab: string = 'scene';
  @State selectedSceneId: string = 'hall';
  @State activeNodeId: string = '';
  @State sheetStage: string = 'choices';
  @State sheetNarrative: string = '';
  @State sheetClueTitles: string[] = [];
  @State sheetFlagLabels: string[] = [];
  @State selectedClueId: string = '';
  @State showArchive: boolean = false;
  @State slotInfos: SlotInfo[] = [];
  @State showRestartConfirm: boolean = false;
  @State showSubmitConfirm: boolean = false;
  @State judgeSuspect: string = '';
  @State judgeMethod: string = '';
  @State judgeLocation: string = '';
  private contentScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.selectedSceneId = isSceneUnlocked(this.state, this.state.currentSceneId) ? this.state.currentSceneId : 'hall';
  }

  private scrollContentToTop(): void {
    try {
      this.contentScroller.scrollTo({ xOffset: 0, yOffset: 0, animation: false });
    } catch (e) {
      // The scroller may not be attached during the first render; ignoring keeps UI safe.
    }
  }

  private toast(message: string): void {
    promptAction.showToast({ message: message, duration: 1800 });
  }

  private updateState(next: GameState): void {
    this.state = next;
    this.onStateChange(next);
  }

  private resetUi(sceneId: string): void {
    this.activeTab = 'scene';
    this.activeNodeId = '';
    this.sheetStage = 'choices';
    this.sheetNarrative = '';
    this.sheetClueTitles = [];
    this.sheetFlagLabels = [];
    this.selectedClueId = '';
    this.showArchive = false;
    this.showRestartConfirm = false;
    this.showSubmitConfirm = false;
    this.judgeSuspect = '';
    this.judgeMethod = '';
    this.judgeLocation = '';
    this.selectedSceneId = sceneId === 'library' || sceneId === 'archive' || sceneId === 'clock_tower'
      ? sceneId : 'hall';
    this.scrollContentToTop();
  }

  private stageIdx(): number {
    return getStageIndex(this.state.stage);
  }

  private progressWidth(): string {
    return ((this.stageIdx() + 1) * 20).toString() + '%';
  }

  private clueProgressWidth(): string {
    return (Math.round(this.state.clues.length * 100 / 9)).toString() + '%';
  }

  private deductionProgressWidth(): string {
    return (Math.round(this.state.verifiedDeductions.length * 100 / 3)).toString() + '%';
  }

  private currentSceneDef(): SceneDef {
    const scene = findScene(this.selectedSceneId);
    if (scene !== null) {
      return scene;
    }
    return SCENES[0];
  }

  private sceneNodes(): NodeCardInfo[] {
    const nodes = getNodesByScene(this.selectedSceneId);
    const list: NodeCardInfo[] = [];
    for (let i = 0; i < nodes.length; i++) {
      list.push(new NodeCardInfo(nodes[i], this.state.visitedNodes.includes(nodes[i].id)));
    }
    return list;
  }

  private visitedInScene(): number {
    const nodes = getNodesByScene(this.selectedSceneId);
    let count = 0;
    for (let i = 0; i < nodes.length; i++) {
      if (this.state.visitedNodes.includes(nodes[i].id)) {
        count += 1;
      }
    }
    return count;
  }

  private isOwnedClue(id: string): boolean {
    return this.state.clues.includes(id);
  }

  private selectedClueCode(): string {
    const clue = findClue(this.selectedClueId);
    return clue === null ? '' : clue.code;
  }

  private selectedClueCategory(): string {
    const clue = findClue(this.selectedClueId);
    return clue === null ? '' : clue.category;
  }

  private selectedClueTitle(): string {
    const clue = findClue(this.selectedClueId);
    return clue === null ? '' : clue.title;
  }

  private selectedClueDetail(): string {
    const clue = findClue(this.selectedClueId);
    return clue === null ? '' : clue.detail;
  }

  private selectScene(sceneId: string): void {
    const scene = findScene(sceneId);
    if (!isSceneUnlocked(this.state, sceneId)) {
      this.toast(scene === null ? '该场景尚未解锁。' : scene.unlockHint);
      return;
    }
    this.selectedSceneId = sceneId;
    this.updateState(setCurrentScene(this.state, sceneId, Date.now()));
  }

  private selectTab(tabId: string): void {
    this.activeTab = tabId;
    this.selectedClueId = '';
    this.scrollContentToTop();
  }

  private tapClue(clueId: string): void {
    if (!this.isOwnedClue(clueId)) {
      this.toast('这条线索尚未发现，继续探索场景与人物。');
      return;
    }
    this.selectedClueId = this.selectedClueId === clueId ? '' : clueId;
  }

  private handleAccept(): void {
    const result: ActionResult = acceptCase(this.state, Date.now());
    if (!result.ok) {
      this.toast(result.error);
      return;
    }
    this.updateState(result.state);
    this.toast('调查开始：善用线索板与推理验证。');
  }

  private openNode(nodeId: string): void {
    this.activeNodeId = nodeId;
    this.sheetStage = 'choices';
    this.sheetNarrative = '';
    this.sheetClueTitles = [];
    this.sheetFlagLabels = [];
  }

  private closeNode(): void {
    this.activeNodeId = '';
  }

  private handleOption(optionId: string): void {
    const result: ActionResult = chooseOption(this.state, this.activeNodeId, optionId, Date.now());
    if (!result.ok) {
      this.toast(result.error);
      return;
    }
    this.updateState(result.state);
    this.sheetStage = 'result';
    this.sheetNarrative = result.narrative;
    const titles: string[] = [];
    for (let i = 0; i < result.gainedClueIds.length; i++) {
      titles.push(clueTitleById(result.gainedClueIds[i]));
    }
    this.sheetClueTitles = titles;
    const labels: string[] = [];
    for (let i = 0; i < result.flagsAdded.length; i++) {
      const label = flagLabel(result.flagsAdded[i]);
      if (label !== '') {
        labels.push(label);
      }
    }
    this.sheetFlagLabels = labels;
    if (titles.length > 0) {
      this.toast('线索已归档：' + titles.join('、'));
    } else if (labels.length > 0) {
      this.toast('关键状态已更新：' + labels.join('、'));
    }
  }

  private handleVerify(deductionId: string): void {
    const result: ActionResult = verifyDeduction(this.state, deductionId, Date.now());
    if (!result.ok) {
      this.toast(result.error);
      return;
    }
    this.updateState(result.state);
    const def = findDeduction(deductionId);
    this.toast('推理验证成功：' + (def === null ? deductionId : def.title));
  }

  private handleEnterJudge(): void {
    if (this.state.stage !== Stage.JUDGE) {
      const result: ActionResult = enterJudgment(this.state, Date.now());
      if (!result.ok) {
        this.toast(result.error);
        return;
      }
      this.updateState(result.state);
    }
    this.activeTab = 'judge';
    this.scrollContentToTop();
  }

  private submitClicked(): void {
    if (this.judgeSuspect === '' || this.judgeMethod === '' || this.judgeLocation === '') {
      this.toast('请完整选择嫌疑人、作案手法与怀表去向。');
      return;
    }
    this.showSubmitConfirm = true;
  }

  private confirmSubmit(): void {
    const input = new JudgeInput();
    input.suspectId = this.judgeSuspect;
    input.methodId = this.judgeMethod;
    input.locationId = this.judgeLocation;
    const result: ActionResult = submitJudgment(this.state, input, Date.now());
    this.showSubmitConfirm = false;
    if (!result.ok) {
      this.toast(result.error);
      return;
    }
    this.updateState(result.state);
  }

  private optionLabel(list: JudgeOptionDef[], id: string): string {
    for (let i = 0; i < list.length; i++) {
      if (list[i].id === id) {
        return list[i].label;
      }
    }
    return '';
  }

  private async refreshSlots(): Promise<void> {
    try {
      this.slotInfos = await this.onListSlots();
    } catch (e) {
      this.slotInfos = [];
    }
  }

  private openArchive(): void {
    this.showArchive = true;
    this.refreshSlots();
  }

  private async saveToSlot(slot: number): Promise<void> {
    const ok = await this.onSaveSlot(slot);
    await this.refreshSlots();
    this.toast(ok ? '已保存到档案位 0' + slot.toString() : '保存失败，请稍后重试');
  }

  private async loadFromSlot(slot: number): Promise<void> {
    const loaded = await this.onLoadSlot(slot);
    if (loaded === null) {
      this.toast('该存档位为空，或存档数据已损坏');
      return;
    }
    this.state = loaded;
    this.onStateChange(loaded);
    this.resetUi(loaded.currentSceneId);
    this.toast('已读取档案位 0' + slot.toString());
  }

  private async deleteSlot(slot: number): Promise<void> {
    const ok = await this.onDeleteSlot(slot);
    await this.refreshSlots();
    this.toast(ok ? '已删除档案位 0' + slot.toString() : '删除失败，请稍后重试');
  }

  private confirmRestart(): void {
    const fresh = createNewState(Date.now());
    this.showArchive = false;
    this.showRestartConfirm = false;
    this.updateState(fresh);
    this.resetUi('hall');
    this.toast('已重新开始调查，旧自动存档已被覆盖');
  }

  private backHome(): void {
    this.activeNodeId = '';
    this.showArchive = false;
    this.showSubmitConfirm = false;
    this.showRestartConfirm = false;
    this.onBackHome();
  }

  @Builder
  Header() {
    Row() {
      Column() {
        Text('迷雾档案')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.CREAM)
          .letterSpacing(3)
        Text('CASE 1107 · ' + getStageLabel(this.state.stage))
          .fontSize(10)
          .fontColor(Theme.GOLD_SOFT)
          .letterSpacing(1)
          .margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      Row({ space: 8 }) {
        Text('存档')
          .fontSize(12)
          .fontColor(Theme.GOLD)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor('#15213A')
          .border({ width: 1, color: Theme.PANEL_BORDER })
          .borderRadius(14)
          .onClick(() => {
            this.openArchive();
          })
        Text('首页')
          .fontSize(12)
          .fontColor(Theme.TEXT_DIM)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor('#15213A')
          .border({ width: 1, color: '#2AFFFFFF' })
          .borderRadius(14)
          .onClick(() => {
            this.backHome();
          })
      }
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 14, bottom: 6 })
  }

  @Builder
  Stepper() {
    Column({ space: 8 }) {
      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(4)
          .backgroundColor(Theme.TRACK)
          .borderRadius(2)
        Row()
          .width(this.progressWidth())
          .height(4)
          .backgroundColor(Theme.GOLD)
          .borderRadius(2)
          .animation({ duration: 400, curve: Curve.EaseOut })
      }
      .width('100%')
      .height(4)

      Row() {
        ForEach(STAGE_STEPS, (label: string, index: number) => {
          Text(label)
            .fontSize(11)
            .fontWeight(index === this.stageIdx() ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(index <= this.stageIdx() ? Theme.GOLD : Theme.TEXT_FAINT)
            .layoutWeight(1)
            .textAlign(index === 0 ? TextAlign.Start : (index === 4 ? TextAlign.End : TextAlign.Center))
        }, (label: string, index: number) => index.toString() + label)
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 4, bottom: 8 })
  }

  @Builder
  StatusStrip() {
    Scroll() {
      Row({ space: 8 }) {
        Text('线索 ' + this.state.clues.length.toString() + '/9')
          .fontSize(11)
          .fontColor(Theme.GOLD)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor('#121C2E')
          .border({ width: 1, color: '#2EFFFFFF' })
          .borderRadius(12)
        Text('推理 ' + this.state.verifiedDeductions.length.toString() + '/3')
          .fontSize(11)
          .fontColor(Theme.GREEN)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor('#121C2E')
          .border({ width: 1, color: '#2EFFFFFF' })
          .borderRadius(12)
        Text('档案室 · ' + (hasFlag(this.state, Flag.ARCHIVE_UNLOCKED) ? '已解锁' : '上锁'))
          .fontSize(11)
          .fontColor(hasFlag(this.state, Flag.ARCHIVE_UNLOCKED) ? Theme.GREEN : Theme.TEXT_DIM)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor('#121C2E')
          .border({ width: 1, color: '#2EFFFFFF' })
          .borderRadius(12)
        Text('钟楼 · ' + (hasFlag(this.state, Flag.TOWER_UNLOCKED) ? '已解锁' : '上锁'))
          .fontSize(11)
          .fontColor(hasFlag(this.state, Flag.TOWER_UNLOCKED) ? Theme.GREEN : Theme.TEXT_DIM)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor('#121C2E')
          .border({ width: 1, color: '#2EFFFFFF' })
          .borderRadius(12)
        Text('周明远 · ' + (hasFlag(this.state, Flag.ZHOU_ALERTED) ? '已警觉' : '未惊动'))
          .fontSize(11)
          .fontColor(hasFlag(this.state, Flag.ZHOU_ALERTED) ? Theme.RED : Theme.TEXT_DIM)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor('#121C2E')
          .border({ width: 1, color: '#2EFFFFFF' })
          .borderRadius(12)
        if (hasFlag(this.state, Flag.CHEN_REFUSED)) {
          Text('陈屿 · 拒绝配合')
            .fontSize(11)
            .fontColor(Theme.RED)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            .backgroundColor('#121C2E')
            .border({ width: 1, color: '#2EFFFFFF' })
            .borderRadius(12)
        }
        if (hasFlag(this.state, Flag.LIN_INFORMED)) {
          Text('林老师 · 已通气')
            .fontSize(11)
            .fontColor(Theme.GREEN)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            .backgroundColor('#121C2E')
            .border({ width: 1, color: '#2EFFFFFF' })
            .borderRadius(12)
        }
      }
      .padding({ left: 20, right: 20 })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .height(32)
    .width('100%')
  }

  @Builder
  TabBar() {
    Row() {
      ForEach(TAB_LABELS, (label: string, index: number) => {
        Column() {
          Text(label)
            .fontSize(14)
            .fontWeight(this.activeTab === TAB_IDS[index] ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.activeTab === TAB_IDS[index] ? Theme.GOLD : Theme.TEXT_DIM)
          Row()
            .width(20)
            .height(2)
            .borderRadius(1)
            .backgroundColor(this.activeTab === TAB_IDS[index] ? Theme.GOLD : '#00000000')
            .margin({ top: 6 })
        }
        .layoutWeight(1)
        .padding({ top: 8, bottom: 2 })
        .onClick(() => {
          this.selectTab(TAB_IDS[index]);
        })
      }, (label: string, index: number) => label + (this.activeTab === TAB_IDS[index] ? '_a' : '_n'))
    }
    .width('100%')
    .padding({ left: 12, right: 12 })
    .border({ width: { bottom: 1 }, color: { bottom: '#1FFFFFFF' } })
  }

  @Builder
  SceneCard(scene: SceneDef) {
    Stack({ alignContent: Alignment.TopEnd }) {
      Column() {
        Text(scene.glyph)
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(scene.accent)
        Text(scene.name)
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.CREAM)
          .margin({ top: 6 })
        Text(isSceneUnlocked(this.state, scene.id) ? '可探索' : '未解锁')
          .fontSize(10)
          .fontColor(isSceneUnlocked(this.state, scene.id) ? Theme.GREEN : Theme.TEXT_FAINT)
          .margin({ top: 3 })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 12, right: 12 })

      Text(scene.glyph)
        .fontSize(54)
        .fontWeight(FontWeight.Bold)
        .fontColor(scene.accent)
        .opacity(0.10)
        .margin({ right: 2, top: 2 })
    }
    .width(124)
    .height(88)
    .borderRadius(16)
    .backgroundColor(this.selectedSceneId === scene.id ? '#1B2942' : Theme.PANEL)
    .border({
      width: this.selectedSceneId === scene.id ? 1.5 : 1,
      color: this.selectedSceneId === scene.id ? Theme.GOLD : '#1FFFFFFF'
    })
    .clip(true)
    .onClick(() => {
      this.selectScene(scene.id);
    })
  }

  @Builder
  SceneHero() {
    Stack({ alignContent: Alignment.TopEnd }) {
      Column() {
        Text(this.currentSceneDef().location)
          .fontSize(10)
          .fontColor(this.currentSceneDef().accent)
          .letterSpacing(2)
        Text(this.currentSceneDef().name)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.CREAM)
          .letterSpacing(2)
          .margin({ top: 6 })
        Text(this.currentSceneDef().tagline)
          .fontSize(12)
          .fontColor(this.currentSceneDef().accent)
          .margin({ top: 4 })
        Text(this.currentSceneDef().description)
          .fontSize(13)
          .lineHeight(22)
          .fontColor(Theme.TEXT_DIM)
          .margin({ top: 10 })
      }
      .width('100%')
      .padding(18)
      .alignItems(HorizontalAlign.Start)

      Text(this.currentSceneDef().glyph)
        .fontSize(104)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.currentSceneDef().accent)
        .opacity(0.12)
        .margin({ right: 6, top: 4 })
    }
    .width('100%')
    .margin({ top: 14, bottom: 16 })
    .borderRadius(20)
    .linearGradient({
      angle: 150,
      colors: [[this.currentSceneDef().colors[0], 0.0], [this.currentSceneDef().colors[1], 1.0]]
    })
    .border({ width: 1, color: '#26FFFFFF' })
    .clip(true)
  }

  @Builder
  NodeCard(node: NodeCardInfo) {
    Row() {
      Text(node.index)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(node.visited ? Theme.TEXT_FAINT : Theme.GOLD)
        .width(40)

      Column() {
        Row({ space: 8 }) {
          Text(node.title)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.CREAM)
          if (node.visited) {
            Text('已调查')
              .fontSize(9)
              .fontColor(Theme.GREEN)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor('#1F3A34')
              .borderRadius(8)
          }
        }
        Text(node.subtitle)
          .fontSize(11)
          .fontColor(Theme.TEXT_FAINT)
          .margin({ top: 3 })
        Text(node.teaser)
          .fontSize(12)
          .lineHeight(19)
          .fontColor(Theme.TEXT_DIM)
          .margin({ top: 5 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Text(node.visited ? '回看 ›' : '调查 ›')
        .fontSize(12)
        .fontColor(node.visited ? Theme.TEXT_DIM : Theme.GOLD)
        .margin({ left: 8 })
    }
    .width('100%')
    .padding(14)
    .margin({ bottom: 10 })
    .backgroundColor(Theme.PANEL)
    .borderRadius(16)
    .border({ width: 1, color: node.visited ? '#14FFFFFF' : Theme.PANEL_BORDER })
    .onClick(() => {
      this.openNode(node.id);
    })
  }

  @Builder
  SceneTab() {
    Column() {
      Text('现场勘查')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(Theme.CREAM)
        .letterSpacing(1)
      Text('选择地点并点击事件节点。线索与选择会改变后续可调查的内容。')
        .fontSize(12)
        .lineHeight(19)
        .fontColor(Theme.TEXT_DIM)
        .margin({ top: 5 })

      Scroll() {
        Row({ space: 10 }) {
          ForEach(SCENES, (scene: SceneDef) => {
            this.SceneCard(scene)
          }, (scene: SceneDef) => scene.id + (isSceneUnlocked(this.state, scene.id) ? '_u' : '_l') +
            (this.selectedSceneId === scene.id ? '_s' : '_n'))
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .margin({ top: 14 })

      this.SceneHero()

      Row() {
        Text('可调查事件')
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.CREAM)
          .letterSpacing(1)
        Blank()
        Text('已调查 ' + this.visitedInScene().toString() + '/' + getNodesByScene(this.selectedSceneId).length.toString())
          .fontSize(11)
          .fontColor(Theme.TEXT_DIM)
      }
      .width('100%')
      .margin({ bottom: 10 })

      ForEach(this.sceneNodes(), (node: NodeCardInfo) => {
        this.NodeCard(node)
      }, (node: NodeCardInfo) => node.id + (node.visited ? '_v' : '_u'))
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 14, bottom: 32 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  ClueTab() {
    Column() {
      Row() {
        Column() {
          Text('线索板')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.CREAM)
            .letterSpacing(1)
          Text('已归档 ' + this.state.clues.length.toString() + '/9 · 点击已归档线索查看详情')
            .fontSize(12)
            .fontColor(Theme.TEXT_DIM)
            .margin({ top: 5 })
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Text(this.state.clues.length.toString() + '/9')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.GOLD)
      }
      .width('100%')

      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(4)
          .backgroundColor(Theme.TRACK)
          .borderRadius(2)
        Row()
          .width(this.clueProgressWidth())
          .height(4)
          .backgroundColor(Theme.GOLD)
          .borderRadius(2)
          .animation({ duration: 300, curve: Curve.EaseOut })
      }
      .width('100%')
      .height(4)
      .margin({ top: 12 })

      if (this.selectedClueId !== '') {
        Column() {
          Row() {
            Text(this.selectedClueCode())
              .fontSize(10)
              .fontColor(Theme.GOLD)
              .letterSpacing(1)
            Text(this.selectedClueCategory())
              .fontSize(10)
              .fontColor(Theme.TEXT_DIM)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor('#1B2942')
              .borderRadius(8)
              .margin({ left: 8 })
            Blank()
            Text('收起')
              .fontSize(12)
              .fontColor(Theme.GOLD)
              .onClick(() => {
                this.selectedClueId = '';
              })
          }
          .width('100%')

          Text(this.selectedClueTitle())
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.CREAM)
            .margin({ top: 8 })
          Text(this.selectedClueDetail())
            .fontSize(13)
            .lineHeight(22)
            .fontColor(Theme.TEXT)
            .margin({ top: 8 })
        }
        .width('100%')
        .padding(16)
        .margin({ top: 12, bottom: 12 })
        .backgroundColor('#152139')
        .borderRadius(16)
        .border({ width: 1, color: '#55E2B65B' })
        .alignItems(HorizontalAlign.Start)
      } else {
        Row().height(12)
      }

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        ForEach(CLUES, (clue: ClueDef) => {
          Column() {
            if (this.isOwnedClue(clue.id)) {
              Row() {
                Text(clue.code)
                  .fontSize(10)
                  .fontColor(Theme.GOLD)
                  .letterSpacing(1)
                Blank()
                Text(clue.category)
                  .fontSize(10)
                  .fontColor(Theme.TEXT_DIM)
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .backgroundColor('#1B2942')
                  .borderRadius(8)
              }
              .width('100%')
              Text(clue.title)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.CREAM)
                .margin({ top: 8 })
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(clue.summary)
                .fontSize(11)
                .lineHeight(17)
                .fontColor(Theme.TEXT_DIM)
                .margin({ top: 5 })
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            } else {
              Row() {
                Text(clue.code)
                  .fontSize(10)
                  .fontColor(Theme.TEXT_FAINT)
                  .letterSpacing(1)
                Blank()
                Text('未归档')
                  .fontSize(10)
                  .fontColor(Theme.TEXT_FAINT)
              }
              .width('100%')
              Row() {
                Text('？')
                  .fontSize(24)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#2FFFFFFF')
                Column() {
                  Text('未发现线索')
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.TEXT_FAINT)
                  Text('继续探索场景与人物')
                    .fontSize(10)
                    .fontColor(Theme.TEXT_FAINT)
                    .margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start)
                .margin({ left: 8 })
              }
              .margin({ top: 10 })
            }
          }
          .width('48.5%')
          .height(112)
          .padding(12)
          .margin({ bottom: 10 })
          .borderRadius(16)
          .backgroundColor(this.isOwnedClue(clue.id) ? (this.selectedClueId === clue.id ? '#1B2942' : Theme.PANEL) : '#0C1422')
          .border({
            width: 1,
            color: this.isOwnedClue(clue.id)
              ? (this.selectedClueId === clue.id ? Theme.GOLD : Theme.PANEL_BORDER)
              : '#14FFFFFF'
          })
          .alignItems(HorizontalAlign.Start)
          .onClick(() => {
            this.tapClue(clue.id);
          })
        }, (clue: ClueDef) => clue.id + (this.isOwnedClue(clue.id) ? '_o' : '_l') +
          (this.selectedClueId === clue.id ? '_s' : '_n'))
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 14, bottom: 32 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  DeduceTab() {
    Column() {
      Row() {
        Column() {
          Text('推理验证')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.CREAM)
            .letterSpacing(1)
          Text('集齐对应线索后提交验证，推理条件会真实影响终审与结局。')
            .fontSize(12)
            .fontColor(Theme.TEXT_DIM)
            .margin({ top: 5 })
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Text(this.state.verifiedDeductions.length.toString() + '/3')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.GREEN)
      }
      .width('100%')

      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(4)
          .backgroundColor(Theme.TRACK)
          .borderRadius(2)
        Row()
          .width(this.deductionProgressWidth())
          .height(4)
          .backgroundColor(Theme.GREEN)
          .borderRadius(2)
          .animation({ duration: 300, curve: Curve.EaseOut })
      }
      .width('100%')
      .height(4)
      .margin({ top: 12, bottom: 14 })

      ForEach(getAllDeductionStatuses(this.state), (st: DeductionStatus) => {
        Column() {
          Row() {
            Text(st.code)
              .fontSize(10)
              .fontColor(Theme.GOLD)
              .letterSpacing(1)
            Blank()
            if (st.verified) {
              Text('已验证')
                .fontSize(10)
                .fontColor(Theme.GREEN)
                .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                .backgroundColor('#1F3A34')
                .borderRadius(10)
                .border({ width: 1, color: '#667FB7A6' })
            } else if (st.ready) {
              Text('可提交验证')
                .fontSize(10)
                .fontColor(Theme.GOLD)
                .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                .backgroundColor('#2B2418')
                .borderRadius(10)
                .border({ width: 1, color: '#66E2B65B' })
            } else {
              Text('还缺 ' + st.missingCount.toString() + ' 条线索')
                .fontSize(10)
                .fontColor(Theme.TEXT_FAINT)
                .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                .backgroundColor('#141D2E')
                .borderRadius(10)
            }
          }
          .width('100%')

          Text(st.title)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.CREAM)
            .margin({ top: 8 })
          Text(st.subtitle)
            .fontSize(12)
            .fontColor(Theme.TEXT_DIM)
            .margin({ top: 3 })
          Text(st.summary)
            .fontSize(12)
            .lineHeight(19)
            .fontColor(Theme.TEXT_FAINT)
            .margin({ top: 5 })

          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(st.clueStatuses, (cs: DeductionClueStatus) => {
              Text((cs.owned ? '◆ ' : '◇ ') + cs.title)
                .fontSize(11)
                .fontColor(cs.owned ? Theme.GOLD : Theme.TEXT_FAINT)
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .margin({ right: 6, bottom: 6 })
                .backgroundColor(cs.owned ? '#241F14' : '#101827')
                .border({ width: 1, color: cs.owned ? '#55E2B65B' : '#1AFFFFFF' })
                .borderRadius(10)
            }, (cs: DeductionClueStatus) => cs.clueId)
          }
          .width('100%')
          .margin({ top: 8 })

          if (st.verified) {
            Row() {
              Row()
                .width(3)
                .height(20)
                .backgroundColor(Theme.GREEN)
                .borderRadius(2)
                .margin({ right: 10 })
              Column() {
                Text('验证结论')
                  .fontSize(10)
                  .fontColor(Theme.GREEN)
                  .letterSpacing(1)
                Text(st.conclusion)
                  .fontSize(12)
                  .lineHeight(20)
                  .fontColor(Theme.CREAM)
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .padding(12)
            .margin({ top: 6 })
            .backgroundColor('#11241F')
            .borderRadius(12)
            .border({ width: 1, color: '#337FB7A6' })
          } else {
            Row() {
              Text(st.ready ? '提交验证' : '线索尚未集齐')
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(st.ready ? '#151006' : Theme.TEXT_FAINT)
            }
            .width('100%')
            .height(40)
            .justifyContent(FlexAlign.Center)
            .margin({ top: 6 })
            .backgroundColor(st.ready ? Theme.GOLD : '#162033')
            .borderRadius(20)
            .onClick(() => {
              if (st.ready) {
                this.handleVerify(st.id);
              } else {
                this.toast('线索尚未集齐，无法提交这条推理。');
              }
            })
          }
        }
        .width('100%')
        .padding(16)
        .margin({ bottom: 12 })
        .backgroundColor(Theme.PANEL)
        .borderRadius(18)
        .border({ width: 1, color: st.verified ? '#337FB7A6' : (st.ready ? Theme.PANEL_BORDER : '#1FFFFFFF') })
        .alignItems(HorizontalAlign.Start)
      }, (st: DeductionStatus) => st.id + (st.verified ? '_v' : '_n') + (st.ready ? '_r' : '_w') +
        '_' + st.missingCount.toString())

      Column() {
        Row() {
          Text('最终判断')
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.GOLD)
            .letterSpacing(1)
          Blank()
          Text(this.state.stage === Stage.JUDGE ? '已进入终审' : '进入终审')
            .fontSize(11)
            .fontColor(Theme.TEXT_DIM)
        }
        .width('100%')

        Text('至少收集 4 条线索并验证 1 条推理即可进入终审；证据越完整，越接近真相。')
          .fontSize(12)
          .lineHeight(19)
          .fontColor(Theme.TEXT_DIM)
          .margin({ top: 6 })

        ForEach(canEnterJudgment(this.state).checks, (item: GateCheckItem) => {
          Row() {
            Text(item.passed ? '✓' : '○')
              .fontSize(12)
              .fontColor(item.passed ? Theme.GREEN : Theme.TEXT_FAINT)
              .width(18)
            Text(item.label)
              .fontSize(12)
              .fontColor(item.passed ? Theme.CREAM : Theme.TEXT_FAINT)
          }
          .width('100%')
          .margin({ top: 6 })
        }, (item: GateCheckItem) => item.label + (item.passed ? '_p' : '_f'))

        Row() {
          Text(this.state.stage === Stage.JUDGE ? '前往终审表' : '进入终审')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor(canEnterJudgment(this.state).allowed ? '#151006' : Theme.TEXT_FAINT)
        }
        .width('100%')
        .height(44)
        .justifyContent(FlexAlign.Center)
        .margin({ top: 12 })
        .backgroundColor(canEnterJudgment(this.state).allowed ? Theme.GOLD : '#162033')
        .borderRadius(22)
        .onClick(() => {
          this.handleEnterJudge();
        })
      }
      .width('100%')
      .padding(16)
      .backgroundColor('#131D31')
      .borderRadius(18)
      .border({ width: 1, color: Theme.PANEL_BORDER })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 14, bottom: 32 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  RadioCard(opt: JudgeOptionDef, group: string) {
    Row() {
      Stack() {
        Column()
          .width(20)
          .height(20)
          .borderRadius(10)
          .border({
            width: 1.5,
            color: ((group === 'suspect' && this.judgeSuspect === opt.id) ||
              (group === 'method' && this.judgeMethod === opt.id) ||
              (group === 'location' && this.judgeLocation === opt.id)) ? Theme.GOLD : '#4AFFFFFF'
          })
        if ((group === 'suspect' && this.judgeSuspect === opt.id) ||
          (group === 'method' && this.judgeMethod === opt.id) ||
          (group === 'location' && this.judgeLocation === opt.id)) {
          Column()
            .width(10)
            .height(10)
            .borderRadius(5)
            .backgroundColor(Theme.GOLD)
        }
      }
      .width(20)
      .height(20)

      Column() {
        Text(opt.label)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.CREAM)
        Text(opt.subtext)
          .fontSize(11)
          .fontColor(Theme.TEXT_DIM)
          .margin({ top: 3 })
      }
      .layoutWeight(1)
      .margin({ left: 12 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(12)
    .margin({ bottom: 8 })
    .borderRadius(14)
    .backgroundColor(((group === 'suspect' && this.judgeSuspect === opt.id) ||
      (group === 'method' && this.judgeMethod === opt.id) ||
      (group === 'location' && this.judgeLocation === opt.id)) ? '#1B2942' : Theme.PANEL)
    .border({
      width: 1,
      color: ((group === 'suspect' && this.judgeSuspect === opt.id) ||
        (group === 'method' && this.judgeMethod === opt.id) ||
        (group === 'location' && this.judgeLocation === opt.id)) ? Theme.GOLD : '#1FFFFFFF'
    })
    .onClick(() => {
      if (group === 'suspect') {
        this.judgeSuspect = opt.id;
      } else if (group === 'method') {
        this.judgeMethod = opt.id;
      } else {
        this.judgeLocation = opt.id;
      }
    })
  }

  @Builder
  JudgeSectionTitle(text: string) {
    Text(text)
      .fontSize(14)
      .fontWeight(FontWeight.Bold)
      .fontColor(Theme.GOLD)
      .margin({ top: 8, bottom: 8 })
  }

  @Builder
  JudgeTab() {
    Column() {
      if (!canEnterJudgment(this.state).allowed) {
        Column() {
          Text('终审尚未解锁')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.CREAM)
          Text('请先完成以下条件，再回到终审作出判断。')
            .fontSize(12)
            .fontColor(Theme.TEXT_DIM)
            .margin({ top: 6 })
          ForEach(canEnterJudgment(this.state).checks, (item: GateCheckItem) => {
            Row() {
              Text(item.passed ? '✓' : '○')
                .fontSize(12)
                .fontColor(item.passed ? Theme.GREEN : Theme.TEXT_FAINT)
                .width(18)
              Column() {
                Text(item.label)
                  .fontSize(13)
                  .fontColor(item.passed ? Theme.CREAM : Theme.TEXT_FAINT)
                if (!item.passed) {
                  Text(item.hint)
                    .fontSize(10)
                    .fontColor(Theme.TEXT_FAINT)
                    .margin({ top: 2 })
                }
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .margin({ top: 10 })
          }, (item: GateCheckItem) => item.label + (item.passed ? '_p' : '_f'))
        }
        .width('100%')
        .padding(18)
        .backgroundColor(Theme.PANEL)
        .borderRadius(18)
        .border({ width: 1, color: '#1FFFFFFF' })
        .alignItems(HorizontalAlign.Start)
      } else {
        Text('最终判断')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.CREAM)
          .letterSpacing(1)
        Text('选择你认定的嫌疑人、作案手法与怀表去向。提交后将直接进入对应结局，无法更改。')
          .fontSize(12)
          .lineHeight(19)
          .fontColor(Theme.TEXT_DIM)
          .margin({ top: 5, bottom: 10 })

        if (this.state.verifiedDeductions.length < 3 || this.state.clues.length < 9) {
          Column() {
            Text('证据链尚未完整')
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.GOLD)
            Text('当前线索 ' + this.state.clues.length.toString() + '/9、推理 ' + this.state.verifiedDeductions.length.toString() +
              '/3。此时提交，即使指认了正确的人，也可能进入「迷雾未散」结局。')
              .fontSize(12)
              .lineHeight(19)
              .fontColor(Theme.TEXT_DIM)
              .margin({ top: 4 })
          }
          .width('100%')
          .padding(12)
          .margin({ bottom: 8 })
          .backgroundColor('#2B2418')
          .borderRadius(12)
          .border({ width: 1, color: '#66E2B65B' })
          .alignItems(HorizontalAlign.Start)
        }

        this.JudgeSectionTitle('一、谁拿走了星轨怀表？')
        ForEach(SUSPECTS, (opt: JudgeOptionDef) => {
          this.RadioCard(opt, 'suspect')
        }, (opt: JudgeOptionDef) => opt.id + (this.judgeSuspect === opt.id ? '_s' : '_n'))

        this.JudgeSectionTitle('二、怀表是如何被带出档案室的？')
        ForEach(METHODS, (opt: JudgeOptionDef) => {
          this.RadioCard(opt, 'method')
        }, (opt: JudgeOptionDef) => opt.id + (this.judgeMethod === opt.id ? '_s' : '_n'))

        this.JudgeSectionTitle('三、怀表现在在哪里？')
        ForEach(LOCATIONS, (opt: JudgeOptionDef) => {
          this.RadioCard(opt, 'location')
        }, (opt: JudgeOptionDef) => opt.id + (this.judgeLocation === opt.id ? '_s' : '_n'))

        Row() {
          Text('作出最终判断')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor((this.judgeSuspect !== '' && this.judgeMethod !== '' && this.judgeLocation !== '')
              ? '#151006' : Theme.TEXT_FAINT)
        }
        .width('100%')
        .height(52)
        .justifyContent(FlexAlign.Center)
        .margin({ top: 12 })
        .backgroundColor((this.judgeSuspect !== '' && this.judgeMethod !== '' && this.judgeLocation !== '')
          ? Theme.GOLD : '#162033')
        .borderRadius(26)
        .onClick(() => {
          this.submitClicked();
        })
      }
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 14, bottom: 32 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  TabContent() {
    if (this.activeTab === 'scene') {
      this.SceneTab()
    } else if (this.activeTab === 'clue') {
      this.ClueTab()
    } else if (this.activeTab === 'deduce') {
      this.DeduceTab()
    } else {
      this.JudgeTab()
    }
  }

  @Builder
  IntroScreen() {
    Column() {
      Row() {
        Text('CASE 1107 · 委托阶段')
          .fontSize(10)
          .fontColor(Theme.GOLD)
          .letterSpacing(2)
        Blank()
        Text('返回首页')
          .fontSize(12)
          .fontColor(Theme.TEXT_DIM)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor('#15213A')
          .border({ width: 1, color: '#2AFFFFFF' })
          .borderRadius(14)
          .onClick(() => {
            this.backHome();
          })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 14, bottom: 4 })

      Scroll() {
        Column() {
          Stack() {
            Column()
              .width(76)
              .height(76)
              .borderRadius(38)
              .border({ width: 1.5, color: '#AAE2B65B' })
            Text('委')
              .fontSize(30)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.GOLD)
          }
          .margin({ top: 22 })

          Text('调查委托书')
            .fontSize(12)
            .fontColor(Theme.GOLD_SOFT)
            .letterSpacing(4)
            .margin({ top: 14 })
          Text('迷雾档案')
            .fontSize(36)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.CREAM)
            .letterSpacing(5)
            .margin({ top: 4 })
          Text('凌晨 00:10 · 校史馆临时办公区')
            .fontSize(12)
            .fontColor(Theme.TEXT_DIM)
            .margin({ top: 6 })

          Column() {
            Text('委托人：林老师（校史馆负责老师）')
              .fontSize(13)
              .fontColor(Theme.GOLD)
              .width('100%')
            Text('受托人：你（校园调查员）')
              .fontSize(13)
              .fontColor(Theme.TEXT)
              .width('100%')
              .margin({ top: 6 })
            Divider()
              .color('#1FFFFFFF')
              .margin({ top: 12, bottom: 12 })
            Text('校庆前夜，镇馆之宝「星轨怀表」在校史馆档案室失窃。校庆仪式早上 8:00 开始，怀表必须在那之前回到展柜。')
              .fontSize(14)
              .lineHeight(24)
              .fontColor(Theme.TEXT)
              .width('100%')
            Text('你可以调查 4 个场景、18 个事件节点，收集 9 条线索，完成 3 条推理验证，并在终审中作出最终判断——不同的推理与选择会通向 3 种结局。')
              .fontSize(13)
              .lineHeight(22)
              .fontColor(Theme.TEXT_DIM)
              .width('100%')
              .margin({ top: 10 })
            Divider()
              .color('#1FFFFFFF')
              .margin({ top: 12, bottom: 12 })
            Text('◆ 线索与选择会真实改变后续事件：有些话一旦说出口，证据就会消失。')
              .fontSize(12)
              .lineHeight(20)
              .fontColor(Theme.GOLD_SOFT)
              .width('100%')
            Text('◆ 每次操作都会自动存档；关闭应用进程后重新打开，可以从原处继续。')
              .fontSize(12)
              .lineHeight(20)
              .fontColor(Theme.TEXT_DIM)
              .width('100%')
              .margin({ top: 6 })
          }
          .width('100%')
          .padding(18)
          .margin({ top: 18 })
          .backgroundColor('#131D31')
          .borderRadius(18)
          .border({ width: 1, color: Theme.PANEL_BORDER })
          .alignItems(HorizontalAlign.Start)

          Button('接受调查 · 签下名字')
            .width('100%')
            .height(52)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#151006')
            .backgroundColor(Theme.GOLD)
            .borderRadius(26)
            .margin({ top: 20, bottom: 34 })
            .onClick(() => {
              this.handleAccept();
            })
        }
        .width('100%')
        .padding({ left: 24, right: 24 })
        .alignItems(HorizontalAlign.Center)
      }
      .scrollBar(BarState.Off)
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  EventSheet() {
    Column() {
      Column() {
        Row()
          .width(40)
          .height(4)
          .borderRadius(2)
          .backgroundColor('#33FFFFFF')
          .margin({ top: 4, bottom: 12 })

        Row() {
          Column() {
            Text(nodeTitleById(this.activeNodeId))
              .fontSize(19)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.CREAM)
            Text(nodeSubtitleById(this.activeNodeId))
              .fontSize(11)
              .fontColor(Theme.GOLD_SOFT)
              .margin({ top: 3 })
          }
          .alignItems(HorizontalAlign.Start)
          Blank()
          Text('关闭')
            .fontSize(12)
            .fontColor(Theme.TEXT_DIM)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .backgroundColor('#16213A')
            .borderRadius(14)
            .onClick(() => {
              this.closeNode();
            })
        }
        .width('100%')

        Divider()
          .color('#1FFFFFFF')
          .margin({ top: 12, bottom: 12 })

        Scroll() {
          Column() {
            if (this.sheetStage === 'result') {
              Text('调查记录')
                .fontSize(10)
                .fontColor(Theme.GOLD)
                .letterSpacing(2)
                .width('100%')
              Text(this.sheetNarrative)
                .fontSize(15)
                .lineHeight(26)
                .fontColor(Theme.CREAM)
                .width('100%')
                .margin({ top: 8 })

              if (this.sheetClueTitles.length > 0) {
                Column() {
                  Text('获得线索')
                    .fontSize(10)
                    .fontColor(Theme.GOLD)
                    .letterSpacing(2)
                    .width('100%')
                  ForEach(this.sheetClueTitles, (title: string) => {
                    Row() {
                      Text('◆')
                        .fontSize(11)
                        .fontColor(Theme.GOLD)
                      Text(title)
                        .fontSize(14)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(Theme.CREAM)
                        .margin({ left: 8 })
                    }
                    .width('100%')
                    .padding({ left: 12, right: 12, top: 9, bottom: 9 })
                    .margin({ top: 6 })
                    .backgroundColor('#241F14')
                    .borderRadius(12)
                    .border({ width: 1, color: '#55E2B65B' })
                  }, (title: string) => title)
                }
                .width('100%')
                .margin({ top: 14 })
              }

              if (this.sheetFlagLabels.length > 0) {
                Column() {
                  Text('关键状态')
                    .fontSize(10)
                    .fontColor(Theme.GREEN)
                    .letterSpacing(2)
                    .width('100%')
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(this.sheetFlagLabels, (label: string) => {
                      Text('● ' + label)
                        .fontSize(11)
                        .fontColor(Theme.GREEN)
                        .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                        .margin({ right: 6, bottom: 6 })
                        .backgroundColor('#11241F')
                        .borderRadius(10)
                    }, (label: string) => label)
                  }
                  .width('100%')
                  .margin({ top: 6 })
                }
                .width('100%')
                .margin({ top: 12 })
              }

              Button('收起记录')
                .width('100%')
                .height(46)
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor('#151006')
                .backgroundColor(Theme.GOLD)
                .borderRadius(23)
                .margin({ top: 18, bottom: 6 })
                .onClick(() => {
                  this.closeNode();
                })
            } else {
              Text(nodeIntroById(this.activeNodeId))
                .fontSize(15)
                .lineHeight(26)
                .fontColor(Theme.TEXT)
                .width('100%')

              Text('选择行动')
                .fontSize(10)
                .fontColor(Theme.GOLD)
                .letterSpacing(2)
                .width('100%')
                .margin({ top: 16, bottom: 2 })

              ForEach(getOptionViews(this.state, this.activeNodeId), (opt: OptionView) => {
                Column() {
                  Row() {
                    Text(opt.tag)
                      .fontSize(10)
                      .fontColor(opt.risk ? Theme.RED : Theme.GOLD)
                      .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                      .backgroundColor(opt.risk ? '#2E1A1C' : '#241F14')
                      .borderRadius(8)
                    if (opt.risk) {
                      Text('可能改变后续证据')
                        .fontSize(9)
                        .fontColor(Theme.RED)
                        .margin({ left: 6 })
                    }
                  }
                  .width('100%')

                  Text(opt.label)
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(opt.enabled ? Theme.CREAM : Theme.TEXT_FAINT)
                    .width('100%')
                    .margin({ top: 6 })
                  Text(opt.enabled ? opt.subtext : opt.lockedReason)
                    .fontSize(12)
                    .lineHeight(18)
                    .fontColor(opt.enabled ? Theme.TEXT_DIM : Theme.GOLD_SOFT)
                    .width('100%')
                    .margin({ top: 4 })
                }
                .width('100%')
                .padding(13)
                .margin({ bottom: 9 })
                .backgroundColor(opt.enabled ? Theme.PANEL : '#0E1626')
                .borderRadius(14)
                .border({ width: 1, color: opt.enabled ? (opt.risk ? '#55D07A72' : Theme.PANEL_BORDER) : '#14FFFFFF' })
                .alignItems(HorizontalAlign.Start)
                .opacity(opt.enabled ? 1 : 0.68)
                .onClick(() => {
                  if (opt.enabled) {
                    this.handleOption(opt.id);
                  } else {
                    this.toast(opt.lockedReason);
                  }
                })
              }, (opt: OptionView) => opt.id)

              if (getOptionViews(this.state, this.activeNodeId).length === 0) {
                Text(nodeDoneTextById(this.activeNodeId))
                  .fontSize(14)
                  .lineHeight(24)
                  .fontColor(Theme.TEXT_DIM)
                  .width('100%')
                  .margin({ top: 10 })
                Button('收起')
                  .width('100%')
                  .height(44)
                  .fontSize(14)
                  .fontColor(Theme.CREAM)
                  .backgroundColor('#1B2942')
                  .border({ width: 1, color: Theme.PANEL_BORDER })
                  .borderRadius(22)
                  .margin({ top: 14 })
                  .onClick(() => {
                    this.closeNode();
                  })
              }
            }
          }
          .width('100%')
          .padding({ bottom: 8 })
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
        .align(Alignment.TopStart)
        .scrollBar(BarState.Off)
      }
      .width('100%')
      .height('82%')
      .padding({ left: 20, right: 20, top: 8, bottom: 16 })
      .backgroundColor('#101827')
      .borderRadius({ topLeft: 24, topRight: 24 })
      .border({ width: { top: 1 }, color: { top: Theme.PANEL_BORDER } })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.SCRIM)
    .justifyContent(FlexAlign.End)
  }

  @Builder
  ArchiveDialog() {
    Column() {
      Column() {
        Row() {
          Column() {
            Text('档案柜 · 存档管理')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.CREAM)
            Text('自动存档 · 每次行动后实时保存')
              .fontSize(11)
              .fontColor(Theme.TEXT_DIM)
              .margin({ top: 4 })
          }
          .alignItems(HorizontalAlign.Start)
          Blank()
          Text('关闭')
            .fontSize(12)
            .fontColor(Theme.TEXT_DIM)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .backgroundColor('#16213A')
            .borderRadius(14)
            .onClick(() => {
              this.showArchive = false;
            })
        }
        .width('100%')

        Row() {
          Text('● ')
            .fontSize(10)
            .fontColor(Theme.GREEN)
          Text(this.saveStatus === '' ? '自动存档已开启' : this.saveStatus)
            .fontSize(11)
            .fontColor(Theme.GREEN)
        }
        .width('100%')
        .padding({ left: 10, right: 10, top: 7, bottom: 7 })
        .margin({ top: 12 })
        .backgroundColor('#11241F')
        .borderRadius(10)

        Scroll() {
          Column() {
            ForEach(this.slotInfos, (item: SlotInfo) => {
              Column() {
                Row() {
                  Column() {
                    Text('档案位 0' + item.slot.toString())
                      .fontSize(10)
                      .fontColor(Theme.GOLD_SOFT)
                      .letterSpacing(1)
                    Text(item.empty ? '空存档位' : item.summary)
                      .fontSize(13)
                      .fontColor(item.empty ? Theme.TEXT_FAINT : Theme.CREAM)
                      .margin({ top: 4 })
                    if (!item.empty) {
                      Text('更新于 ' + formatTimestamp(item.updatedAt))
                        .fontSize(10)
                        .fontColor(Theme.TEXT_FAINT)
                        .margin({ top: 3 })
                    }
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Column({ space: 6 }) {
                    Row({ space: 6 }) {
                      Text('存入')
                        .fontSize(11)
                        .fontColor(Theme.GOLD)
                        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                        .backgroundColor('#1B2942')
                        .borderRadius(10)
                        .border({ width: 1, color: Theme.PANEL_BORDER })
                        .onClick(() => {
                          this.saveToSlot(item.slot);
                        })
                      Text('读取')
                        .fontSize(11)
                        .fontColor(item.empty ? Theme.TEXT_FAINT : Theme.GREEN)
                        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                        .backgroundColor('#1B2942')
                        .borderRadius(10)
                        .border({ width: 1, color: item.empty ? '#1FFFFFFF' : '#337FB7A6' })
                        .onClick(() => {
                          if (item.empty) {
                            this.toast('该存档位为空');
                          } else {
                            this.loadFromSlot(item.slot);
                          }
                        })
                    }

                    Text('删除')
                      .fontSize(11)
                      .fontColor(item.empty ? Theme.TEXT_FAINT : Theme.RED)
                      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                      .backgroundColor('#1B2942')
                      .borderRadius(10)
                      .border({ width: 1, color: item.empty ? '#1FFFFFFF' : '#4DD07A72' })
                      .onClick(() => {
                        if (item.empty) {
                          this.toast('该存档位为空');
                        } else {
                          this.deleteSlot(item.slot);
                        }
                      })
                  }
                }
                .width('100%')
              }
              .width('100%')
              .padding(12)
              .margin({ bottom: 8 })
              .backgroundColor(Theme.PANEL)
              .borderRadius(14)
              .border({ width: 1, color: '#1FFFFFFF' })
            }, (item: SlotInfo) => item.slot.toString() + '_' + item.empty.toString() + '_' +
              item.updatedAt.toString() + '_' + item.summary)
          }
          .width('100%')
        }
        .layoutWeight(1)
        .margin({ top: 12 })
        .align(Alignment.TopStart)
        .scrollBar(BarState.Off)

        Row({ space: 10 }) {
          Text('重新开始调查')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.RED)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .height(44)
            .padding({ top: 12 })
            .backgroundColor('#241A1C')
            .borderRadius(22)
            .border({ width: 1, color: '#4DD07A72' })
            .onClick(() => {
              this.showArchive = false;
              this.showRestartConfirm = true;
            })
          Text('继续调查')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor('#151006')
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .height(44)
            .padding({ top: 12 })
            .backgroundColor(Theme.GOLD)
            .borderRadius(22)
            .onClick(() => {
              this.showArchive = false;
            })
        }
        .width('100%')
        .margin({ top: 8 })
      }
      .width('88%')
      .height('72%')
      .padding(18)
      .backgroundColor('#121B2D')
      .borderRadius(22)
      .border({ width: 1, color: Theme.PANEL_BORDER })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.SCRIM)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  SubmitConfirm() {
    Column() {
      Column() {
        Text('确认提交最终判断？')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.CREAM)
        Column() {
          Text('嫌疑人：' + this.optionLabel(SUSPECTS, this.judgeSuspect))
            .fontSize(13)
            .fontColor(Theme.CREAM)
            .width('100%')
          Text('手法：' + this.optionLabel(METHODS, this.judgeMethod))
            .fontSize(13)
            .lineHeight(20)
            .fontColor(Theme.CREAM)
            .width('100%')
            .margin({ top: 8 })
          Text('去向：' + this.optionLabel(LOCATIONS, this.judgeLocation))
            .fontSize(13)
            .fontColor(Theme.CREAM)
            .width('100%')
            .margin({ top: 8 })
        }
        .width('100%')
        .padding(12)
        .margin({ top: 12 })
        .backgroundColor(Theme.PANEL)
        .borderRadius(12)
        .alignItems(HorizontalAlign.Start)

        Text('提交后案件将进入结局，无法更改。')
          .fontSize(12)
          .fontColor(Theme.GOLD_SOFT)
          .margin({ top: 10 })

        Row({ space: 12 }) {
          Button('再想想')
            .layoutWeight(1)
            .height(44)
            .fontSize(14)
            .fontColor(Theme.CREAM)
            .backgroundColor('#1B2942')
            .border({ width: 1, color: Theme.PANEL_BORDER })
            .borderRadius(22)
            .onClick(() => {
              this.showSubmitConfirm = false;
            })
          Button('确认提交')
            .layoutWeight(1)
            .height(44)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#151006')
            .backgroundColor(Theme.GOLD)
            .borderRadius(22)
            .onClick(() => {
              this.confirmSubmit();
            })
        }
        .width('100%')
        .margin({ top: 16 })
      }
      .width('86%')
      .padding(20)
      .backgroundColor('#121B2D')
      .borderRadius(20)
      .border({ width: 1, color: Theme.PANEL_BORDER })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.SCRIM)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  RestartConfirm() {
    Column() {
      Column() {
        Text('重新开始调查？')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.CREAM)
        Text('当前自动存档将被新的调查覆盖，线索、推理与关键状态都会清空；手动存档位不受影响。')
          .fontSize(13)
          .lineHeight(22)
          .fontColor(Theme.TEXT_DIM)
          .margin({ top: 10 })
          .textAlign(TextAlign.Center)
        Row({ space: 12 }) {
          Button('取消')
            .layoutWeight(1)
            .height(44)
            .fontSize(14)
            .fontColor(Theme.CREAM)
            .backgroundColor('#1B2942')
            .border({ width: 1, color: Theme.PANEL_BORDER })
            .borderRadius(22)
            .onClick(() => {
              this.showRestartConfirm = false;
            })
          Button('确认重开')
            .layoutWeight(1)
            .height(44)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#151006')
            .backgroundColor(Theme.GOLD)
            .borderRadius(22)
            .onClick(() => {
              this.confirmRestart();
            })
        }
        .width('100%')
        .margin({ top: 16 })
      }
      .width('86%')
      .padding(20)
      .backgroundColor('#121B2D')
      .borderRadius(20)
      .border({ width: 1, color: Theme.PANEL_BORDER })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.SCRIM)
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Stack() {
      if (this.state.stage === Stage.INTRO) {
        this.IntroScreen()
      } else {
        Column() {
          this.Header()
          this.Stepper()
          this.StatusStrip()
          this.TabBar()
          Scroll(this.contentScroller) {
            this.TabContent()
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
        }
        .width('100%')
        .height('100%')
      }

      if (this.activeNodeId !== '') {
        this.EventSheet()
      }
      if (this.showArchive) {
        this.ArchiveDialog()
      }
      if (this.showSubmitConfirm) {
        this.SubmitConfirm()
      }
      if (this.showRestartConfirm) {
        this.RestartConfirm()
      }
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 170,
      colors: [['#0E1729', 0.0], [Theme.BG, 0.42], ['#04070E', 1.0]]
    })
  }
}
