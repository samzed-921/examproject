import {
  ActionResult,
  ClueDef,
  DeductionClueStatus,
  DeductionDef,
  DeductionStatus,
  FINAL_LOCATION_ID,
  FINAL_METHOD_ID,
  FINAL_SUSPECT_ID,
  Flag,
  GameState,
  GateCheckItem,
  JudgeGate,
  JudgeInput,
  JudgeOptionDef,
  NodeDef,
  OptionDef,
  OptionView,
  ProgressInfo,
  Stage,
  TOTAL_CLUES,
  TOTAL_DEDUCTIONS
} from '../model/GameTypes';
import {
  CLUES,
  clueTitleById,
  DEDUCTIONS,
  ENDINGS,
  findClue,
  findDeduction,
  findEnding,
  findJudgeOption,
  findNode,
  findOption,
  LOCATIONS,
  METHODS,
  nodeDoneTextById,
  SUSPECTS
} from '../data/StoryData';

export function createNewState(now: number): GameState {
  const state = new GameState();
  state.version = 1;
  state.stage = Stage.INTRO;
  state.currentSceneId = 'hall';
  state.clues = [];
  state.flags = [];
  state.verifiedDeductions = [];
  state.visitedNodes = [];
  state.usedOptions = [];
  state.chenTrust = 0;
  state.actionCount = 0;
  state.endingId = '';
  state.endingReason = '';
  state.startedAt = now;
  state.updatedAt = now;
  return state;
}

export function cloneState(state: GameState): GameState {
  const next = new GameState();
  next.version = state.version;
  next.stage = state.stage;
  next.currentSceneId = state.currentSceneId;
  next.clues = state.clues.slice();
  next.flags = state.flags.slice();
  next.verifiedDeductions = state.verifiedDeductions.slice();
  next.visitedNodes = state.visitedNodes.slice();
  next.usedOptions = state.usedOptions.slice();
  next.chenTrust = state.chenTrust;
  next.actionCount = state.actionCount;
  next.endingId = state.endingId;
  next.endingReason = state.endingReason;
  next.startedAt = state.startedAt;
  next.updatedAt = state.updatedAt;
  return next;
}

export function hasClue(state: GameState, clueId: string): boolean {
  return state.clues.includes(clueId);
}

export function hasFlag(state: GameState, flag: string): boolean {
  return state.flags.includes(flag);
}

export function isSceneUnlocked(state: GameState, sceneId: string): boolean {
  if (sceneId === 'hall' || sceneId === 'library') {
    return true;
  }
  if (sceneId === 'archive') {
    return state.flags.includes(Flag.ARCHIVE_UNLOCKED);
  }
  if (sceneId === 'clock_tower') {
    return state.flags.includes(Flag.TOWER_UNLOCKED);
  }
  return false;
}

export function getStageLabel(stage: string): string {
  switch (stage) {
    case Stage.INTRO:
      return '接案';
    case Stage.INVESTIGATE:
      return '勘查';
    case Stage.DEDUCE:
      return '推理';
    case Stage.JUDGE:
      return '终审';
    case Stage.ENDING:
      return '结局';
    default:
      return '未知';
  }
}

export function getStageIndex(stage: string): number {
  switch (stage) {
    case Stage.INTRO:
      return 0;
    case Stage.INVESTIGATE:
      return 1;
    case Stage.DEDUCE:
      return 2;
    case Stage.JUDGE:
      return 3;
    case Stage.ENDING:
      return 4;
    default:
      return 0;
  }
}

export function getProgress(state: GameState): ProgressInfo {
  const info = new ProgressInfo();
  info.stageIndex = getStageIndex(state.stage);
  info.stageLabel = getStageLabel(state.stage);
  info.clueCount = state.clues.length;
  info.totalClues = TOTAL_CLUES;
  info.deductionCount = state.verifiedDeductions.length;
  info.totalDeductions = TOTAL_DEDUCTIONS;
  info.actionCount = state.actionCount;
  return info;
}

export function setCurrentScene(state: GameState, sceneId: string, now: number): GameState {
  const next = cloneState(state);
  if (isSceneUnlocked(state, sceneId)) {
    next.currentSceneId = sceneId;
    next.updatedAt = now;
  }
  return next;
}

export function acceptCase(state: GameState, now: number): ActionResult {
  const result = new ActionResult(cloneState(state));
  if (state.stage === Stage.ENDING) {
    result.error = '案件已经结束，请重新开始调查。';
    return result;
  }
  if (state.stage !== Stage.INTRO) {
    result.error = '调查委托已经接受过了。';
    return result;
  }
  const next = result.state;
  next.stage = Stage.INVESTIGATE;
  next.actionCount += 1;
  next.updatedAt = now;
  result.ok = true;
  result.narrative = '你在委托书上签下名字。林老师把临时门禁卡推过来：「先去大厅和阅览室看看，别放过任何一张纸。」';
  return result;
}

function setFlag(next: GameState, result: ActionResult, flag: string): void {
  if (!next.flags.includes(flag)) {
    next.flags.push(flag);
    result.flagsAdded.push(flag);
  }
}

function grantClue(next: GameState, result: ActionResult, clueId: string): void {
  if (!next.clues.includes(clueId)) {
    next.clues.push(clueId);
    result.gainedClueIds.push(clueId);
  }
  if (clueId === 'C05') {
    setFlag(next, result, Flag.TOWER_UNLOCKED);
  }
}

function markVisited(next: GameState, nodeId: string, optionId: string, once: boolean): void {
  if (!next.visitedNodes.includes(nodeId)) {
    next.visitedNodes.push(nodeId);
  }
  if (once && !next.usedOptions.includes(optionId)) {
    next.usedOptions.push(optionId);
  }
}

export function getOptionViews(state: GameState, nodeId: string): OptionView[] {
  const views: OptionView[] = [];
  const node = findNode(nodeId);
  if (node === null) {
    return views;
  }
  for (let i = 0; i < node.options.length; i++) {
    const opt: OptionDef = node.options[i];
    if (opt.once && state.usedOptions.includes(opt.id)) {
      continue;
    }
    const view = new OptionView();
    view.id = opt.id;
    view.label = opt.label;
    view.subtext = opt.subtext;
    view.tag = opt.tag;
    view.risk = opt.risk;
    view.enabled = true;
    view.lockedReason = '';

    if (opt.requiresClue !== '' && !state.clues.includes(opt.requiresClue)) {
      view.enabled = false;
      view.lockedReason = '需要线索：' + clueTitleById(opt.requiresClue);
    } else if (opt.requiresFlag !== '' && !state.flags.includes(opt.requiresFlag)) {
      view.enabled = false;
      if (opt.requiresFlag === Flag.SU_ALIBI_CLAIMED) {
        view.lockedReason = '需要先询问她今晚的行踪';
      } else {
        view.lockedReason = '尚未满足前置条件：' + opt.subtext;
      }
    }

    if ((opt.id === 'chen_promise' || opt.id === 'chen_show_sketch') && state.flags.includes(Flag.CHEN_REFUSED)) {
      view.enabled = false;
      view.lockedReason = '陈屿已经不愿再与你交谈';
    }
    views.push(view);
  }
  return views;
}

export function hasRemainingOptions(state: GameState, nodeId: string): boolean {
  return getOptionViews(state, nodeId).length > 0;
}

export function chooseOption(state: GameState, nodeId: string, optionId: string, now: number): ActionResult {
  const result = new ActionResult(cloneState(state));
  if (state.stage === Stage.ENDING) {
    result.error = '案件已经结束，请重新开始调查。';
    return result;
  }
  if (state.stage === Stage.INTRO) {
    result.error = '请先接受调查委托。';
    return result;
  }
  const node: NodeDef | null = findNode(nodeId);
  if (node === null) {
    result.error = '未知的事件节点：' + nodeId;
    return result;
  }
  if (!isSceneUnlocked(state, node.sceneId)) {
    result.error = '场景尚未解锁：' + node.sceneId;
    return result;
  }
  const opt: OptionDef | null = findOption(node, optionId);
  if (opt === null) {
    result.error = '未知的选项：' + optionId;
    return result;
  }
  if (opt.once && state.usedOptions.includes(optionId)) {
    result.error = '该选项已经执行过，不能重复选择。';
    return result;
  }
  if (opt.requiresClue !== '' && !state.clues.includes(opt.requiresClue)) {
    result.error = '条件不满足：需要线索「' + clueTitleById(opt.requiresClue) + '」。';
    return result;
  }
  if (opt.requiresFlag !== '' && !state.flags.includes(opt.requiresFlag)) {
    result.error = '条件不满足：尚未满足前置条件。';
    return result;
  }
  if ((optionId === 'chen_promise' || optionId === 'chen_show_sketch') && state.flags.includes(Flag.CHEN_REFUSED)) {
    result.error = '陈屿已经不愿再与你交谈。';
    return result;
  }

  const next = result.state;
  switch (optionId) {
    case 'desk_search':
      if (!hasFlag(next, Flag.ZHOU_ALERTED)) {
        grantClue(next, result, 'C01');
        result.narrative = '你翻开值班登记簿，发现 21:10 的借阅记录被撕掉了。你在台面下方找到半张残页：\n「21:10　周明远　借走档案室备用钥匙」\n奇怪的是，签名处的墨迹比前面的记录更新——像是事后补上的。';
      } else {
        result.narrative = '你翻开值班登记簿，21:10 附近的那一页已经被人抽走，只剩下参差的装订痕。有人在你之前处理了这里——也许你打草惊蛇了。';
      }
      break;
    case 'desk_lamp':
      if (hasFlag(next, Flag.ZHOU_CLAIMED_LEFT)) {
        result.narrative = '台灯还留着余温，交班表上 21:30 之后没有签退记录的只有周明远。他刚才说自己 21:30 就下班回家了——至少有一句是假话。';
      } else {
        result.narrative = '台灯还留着余温，交班表上 21:30 之后没有签退记录的只有周明远。作为档案管理员，他今晚显然在大厅停留得比平时更久。';
      }
      break;
    case 'duty_read':
      grantClue(next, result, 'C08');
      result.narrative = '值班记录本上写着：\n「21:30　林老师因临时会议离馆，档案室备用钥匙交由周明远代管。22:40　林老师返回。」\n也就是说，整个闭馆后的空档期，只有周明远能合法打开档案室。';
      break;
    case 'camera_inspect':
      setFlag(next, result, Flag.CAMERA_CHECKED);
      if (hasClue(next, 'C04')) {
        result.narrative = '侧廊的探头正对着校史馆正门，后窗和侧廊转角恰好在画面边缘之外。你摊开陈屿的监控盲区草图——后窗到侧廊的路线，正好完整落在盲区里。';
      } else {
        result.narrative = '侧廊的探头正对着校史馆正门，后窗和侧廊转角恰好在画面边缘之外。如果有人熟悉探头的朝向，完全可以在不留下影像的情况下接近后窗。';
      }
      break;
    case 'lin_ask_archive':
      if (!hasFlag(next, Flag.ARCHIVE_UNLOCKED)) {
        setFlag(next, result, Flag.ARCHIVE_UNLOCKED);
        result.narrative = '林老师从抽屉里取出一张临时门禁卡：「档案室保持原样，别乱动东西。你只有这一晚的时间。」';
      } else {
        result.narrative = '林老师点点头：「门禁卡不是已经给你了吗？注意时间，天亮前我需要一个结论。」';
      }
      break;
    case 'lin_ask_watch':
      setFlag(next, result, Flag.LIN_WATCH_INFO);
      result.narrative = '林老师回忆：「闭馆前 21:00 我还巡过展柜，怀表好好躺在里面。21:30 我去开会，22:40 回来时展柜已经空了。」';
      break;
    case 'lin_ask_key':
      if (hasClue(next, 'C08')) {
        setFlag(next, result, Flag.LIN_KEY_CONFIRMED);
        result.narrative = '你把值班记录递给她。林老师沉默片刻：「是我亲手交给周明远的。他做了三年档案管理员，我从没怀疑过他。」';
      } else {
        result.narrative = '林老师有些迟疑：「钥匙的事……我记在值班记录里了，你先去值班台看看。」';
      }
      break;
    case 'lin_accuse_zhou':
      if (hasClue(next, 'C01') && (hasClue(next, 'C07') || hasClue(next, 'C03') || next.verifiedDeductions.length > 0)) {
        setFlag(next, result, Flag.LIN_INFORMED);
        result.narrative = '林老师神情凝重：「如果你有证据，我陪你把这件事查到底。先别声张，我在值班室等你的结论。」';
      } else {
        result.narrative = '林老师摇摇头：「怀疑要有依据。先去找能站得住脚的证据，别打草惊蛇。」';
      }
      break;
    case 'zhou_ask_routine':
      setFlag(next, result, Flag.ZHOU_CLAIMED_LEFT);
      result.narrative = '周明远摊开手，笑得有些勉强：「我 21:30 就下班回家了，怀表的事跟我没关系。」——他说得太快了，像提前准备好的答案。';
      break;
    case 'zhou_ask_archive':
      if (hasFlag(next, Flag.ZHOU_ALERTED)) {
        result.narrative = '周明远皱着眉：「林老师刚交代过，档案室现在不能随便进。你找林老师申请吧。」他抱着档案盒快步走开了。';
      } else if (hasFlag(next, Flag.ARCHIVE_UNLOCKED)) {
        result.narrative = '周明远看了眼你手里的门禁卡，笑容僵了一下，没再多说什么。';
      } else {
        setFlag(next, result, Flag.ARCHIVE_UNLOCKED);
        setFlag(next, result, Flag.ZHOU_OPENED_ARCHIVE);
        result.narrative = '周明远从腰间的钥匙串里挑出一把黄铜钥匙，替你打开了档案室的门：「看快点，我一会儿还得去巡楼。」——他居然随身带着档案室备用钥匙。';
      }
      break;
    case 'zhou_accuse':
      setFlag(next, result, Flag.ZHOU_ALERTED);
      if (hasClue(next, 'C07')) {
        result.narrative = '周明远的笑容僵了一瞬，随即恢复镇定：「没证据的话可别乱说。」他借口巡楼匆匆离开——好在估价单已经在你手里。';
      } else {
        result.narrative = '周明远的脸色明显变了，丢下一句「我去巡楼」就匆匆离开。你隐约觉得，有些还没来得及查看的东西，可能已经被他处理掉了。';
      }
      break;
    case 'notice_read':
      setFlag(next, result, Flag.NOTICE_READ);
      result.narrative = '公告栏贴着校庆流程与社团安排：校史馆明早 8:00 举行捐赠文物展；文学社今晚在图书馆旧报刊阅览室赶制特刊；摄影社成员陈屿负责校史馆影像记录；钟楼旧广播室夜间封闭，钥匙由值班人员登记借用。';
      break;
    case 'chen_promise':
      next.chenTrust += 1;
      if (!hasClue(next, 'C03')) {
        grantClue(next, result, 'C03');
        result.narrative = '陈屿松了口气，从相机包里抽出一张取景记录条：「21:26 我试拍校史馆外景，没注意到反光里拍到了……你看看这个。」\n取景条上，21:26 的反光里映出周明远的侧脸，以及他手里绒布上露出的一角银色表链。「别写我的名字，行吗？」你点了点头。';
      } else {
        result.narrative = '陈屿摆摆手：「该给的我都给你了，别把我扯进去就行。」';
      }
      break;
    case 'chen_pressure':
      setFlag(next, result, Flag.CHEN_REFUSED);
      next.chenTrust -= 2;
      result.narrative = '你的语气变得强硬。陈屿抿紧嘴唇，把相机往身后藏了藏：「我什么都不知道。你自己去查吧。」——他把话说死了。';
      break;
    case 'chen_show_sketch':
      next.chenTrust += 1;
      if (!hasClue(next, 'C03')) {
        grantClue(next, result, 'C03');
        result.narrative = '你把草图放在桌上：「我不是来查摄影社的，我只想还原那 26 分钟。」陈屿盯着自己画的后窗盲区看了很久，终于交出取景条：「21:26 那张照片……反光里是周明远。」';
      } else {
        result.narrative = '陈屿看着草图点点头：「对，这就是我画的那张。该说的我都说了。」';
      }
      break;
    case 'lit_read':
      grantClue(next, result, 'C06');
      setFlag(next, result, Flag.SU_EXONERATED);
      result.narrative = '专架上夹着一张文学社截稿单：21:30—22:10，苏晚晴在文学社编辑部主持截稿会，五名社员签到作证，期间无人离场。原来她今晚根本不在校史馆——至少 22:10 之前不在。';
      break;
    case 'table_search':
      grantClue(next, result, 'C04');
      setFlag(next, result, Flag.SKETCH_FOUND);
      result.narrative = '阅览桌角落压着一张折起来的草图，署名「摄影社 陈屿」。图上用红笔圈出了校史馆后窗与侧廊转角——那里恰好是监控拍不到的地方。';
      break;
    case 'su_ask_alibi':
      setFlag(next, result, Flag.SU_ALIBI_CLAIMED);
      result.narrative = '苏晚晴头也不抬：「21:30 到 22:10 我一直和社员在文学社编辑部开截稿会。不信的话，编辑部有签到表。」她顿了顿，「你该去问真正进过档案室的人。」';
      break;
    case 'su_ask_zhou':
      setFlag(next, result, Flag.SU_TESTIMONY);
      result.narrative = '苏晚晴想了想：「21:40 左右我去接水，看见周明远从校史馆侧门出来，手里提着个黑色布袋。他前阵子还向我打听过钟楼旧广播室的钥匙，说是要借地方放旧档案。」她补了一句：「对了，他最近好像很缺钱。」';
      break;
    case 'su_accuse':
      setFlag(next, result, Flag.SU_OFFENDED);
      result.narrative = '苏晚晴愣住，随即冷下脸：「你连签到表都没看就来质问我？」她收起稿纸起身离开。你让她成了怀疑对象——但愿证据能证明你看错了。';
      break;
    case 'borrow_read':
      grantClue(next, result, 'C05');
      result.narrative = '借还登记簿上有一行格外扎眼：\n「22:30　周明远　借用钟楼旧广播室钥匙（未归还）」\n钟楼晚上从不开放，他借钥匙做什么？钟楼侧梯的夜间门禁记录，应该会有线索。';
      break;
    case 'case_inspect':
      setFlag(next, result, Flag.CASE_CHECKED);
      result.narrative = '展柜玻璃完好，锁孔周围没有撬压划痕，展柜底座也没有被移动的痕迹。怀表是被人用钥匙从容取走的——这不是一桩「外部入侵」。';
      break;
    case 'window_inspect':
      grantClue(next, result, 'C02');
      result.narrative = '后窗的窗栓是从内侧松开的，窗台上挂着几根灰色纤维，还留着半枚湿鞋印。你探头看向窗外：泥地上没有任何攀爬或踩踏痕迹。有人从里面伪造了「从外入侵」的现场。';
      break;
    case 'locker_search':
      if (!hasFlag(next, Flag.ZHOU_ALERTED)) {
        grantClue(next, result, 'C07');
        result.narrative = '储物柜没有上锁。最里面的旧外套口袋中，你找到一张钟表行估价单：\n「星轨怀表　估价：80,000 元　联系人：老K　备注：今夜可交货」\n估价单背面还夹着催款短信的打印件——欠款 12 万元，最后期限是今天。';
      } else {
        setFlag(next, result, Flag.LOCKER_CLEARED);
        result.narrative = '储物柜被人匆忙清空过，隔板上只剩一小角撕碎的估价单残片，关键的金额和联系人都不见了。你惊动了他——这份证据已经来迟一步。';
      }
      break;
    case 'bin_check':
      setFlag(next, result, Flag.BIN_CHECKED);
      if (hasClue(next, 'C01')) {
        result.narrative = '废纸篓里有几缕被撕断的装订线和纸屑，纸屑与《借阅登记残页》的边缘严丝合缝。被撕掉的那页，确实来自值班登记簿。';
      } else if (hasFlag(next, Flag.ZHOU_ALERTED)) {
        result.narrative = '废纸篓里有几缕被撕断的装订线，旁边还有一小块被水浸过的纸角，字迹已经化开了。有人抢先清理过这里。';
      } else {
        result.narrative = '废纸篓里有几缕被撕断的装订线，看纸张质地，像是从某本值班登记簿上撕下来的。也许你该去大厅值班台看看那本登记簿。';
      }
      break;
    case 'gate_inspect':
      setFlag(next, result, Flag.TOWER_GATE_CHECKED);
      result.narrative = '钟楼侧梯的铁门锁芯上有新鲜的钥匙划痕，门边的登记牌写着：「夜间借用须登记，22:30 后仅登记一次开门」。门轴还留着刚被推开过的余温。';
      break;
    case 'room_search':
      grantClue(next, result, 'C09');
      setFlag(next, result, Flag.WATCH_FOUND);
      result.narrative = '旧广播室的播音台积着薄灰，唯有一只抽屉的拉手被擦得发亮。你拉开抽屉，在夹层里摸到一块绒布——里面正是「星轨怀表」。表盘上的指针停在 21:26，和取景条上的时间一模一样。';
      break;
    case 'board_read':
      setFlag(next, result, Flag.HANDOVER_NOTE);
      result.narrative = '交接板上用粉笔写着一行小字：「凌晨 1 点，钟楼侧门——老K」，旁边钉着一张钟表行名片。看来偷表的人还没来得及完成这桩交易。';
      break;
    default:
      result.error = '未知的选项：' + optionId;
      return result;
  }

  markVisited(next, nodeId, optionId, opt.once);
  next.actionCount += 1;
  next.updatedAt = now;
  result.ok = true;
  return result;
}

export function getDeductionStatus(state: GameState, deductionId: string): DeductionStatus {
  const status = new DeductionStatus();
  const def: DeductionDef | null = findDeduction(deductionId);
  if (def === null) {
    return status;
  }
  status.id = def.id;
  status.code = def.code;
  status.title = def.title;
  status.subtitle = def.subtitle;
  status.summary = def.summary;
  status.conclusion = def.conclusion;
  status.verified = state.verifiedDeductions.includes(def.id);
  let missing = 0;
  for (let i = 0; i < def.requiredClues.length; i++) {
    const clueId = def.requiredClues[i];
    const owned = state.clues.includes(clueId);
    if (!owned) {
      missing += 1;
    }
    status.clueStatuses.push(new DeductionClueStatus(clueId, clueTitleById(clueId), owned));
  }
  status.missingCount = missing;
  status.ready = missing === 0 && !status.verified;
  return status;
}

export function getAllDeductionStatuses(state: GameState): DeductionStatus[] {
  const list: DeductionStatus[] = [];
  for (let i = 0; i < DEDUCTIONS.length; i++) {
    list.push(getDeductionStatus(state, DEDUCTIONS[i].id));
  }
  return list;
}

export function verifyDeduction(state: GameState, deductionId: string, now: number): ActionResult {
  const result = new ActionResult(cloneState(state));
  if (state.stage === Stage.ENDING) {
    result.error = '案件已经结束，请重新开始调查。';
    return result;
  }
  if (state.stage === Stage.INTRO) {
    result.error = '请先接受调查委托。';
    return result;
  }
  const def = findDeduction(deductionId);
  if (def === null) {
    result.error = '未知的推理条目：' + deductionId;
    return result;
  }
  if (state.verifiedDeductions.includes(deductionId)) {
    result.error = '这条推理已经验证过了。';
    return result;
  }
  const missing: string[] = [];
  for (let i = 0; i < def.requiredClues.length; i++) {
    if (!state.clues.includes(def.requiredClues[i])) {
      missing.push('「' + clueTitleById(def.requiredClues[i]) + '」');
    }
  }
  if (missing.length > 0) {
    result.error = '线索仍不完整，缺少：' + missing.join('、');
    return result;
  }
  const next = result.state;
  next.verifiedDeductions.push(deductionId);
  if (next.stage === Stage.INVESTIGATE) {
    next.stage = Stage.DEDUCE;
  }
  next.actionCount += 1;
  next.updatedAt = now;
  result.ok = true;
  result.verifiedDeductionId = deductionId;
  result.narrative = def.conclusion;
  return result;
}

export function canEnterJudgment(state: GameState): JudgeGate {
  const gate = new JudgeGate();
  const accepted = state.stage !== Stage.INTRO && state.stage !== Stage.ENDING;
  gate.checks.push(new GateCheckItem('已接受调查委托', accepted, '请先在首页开始或继续调查'));
  const clueEnough = state.clues.length >= 4;
  gate.checks.push(new GateCheckItem('至少收集 4 条线索（当前 ' + state.clues.length + '/9）', clueEnough, '继续探索场景与人物'));
  const deducedEnough = state.verifiedDeductions.length >= 1;
  gate.checks.push(new GateCheckItem('至少验证 1 条推理（当前 ' + state.verifiedDeductions.length + '/3）', deducedEnough, '在线索板提交推理验证'));
  gate.allowed = accepted && clueEnough && deducedEnough;
  return gate;
}

export function enterJudgment(state: GameState, now: number): ActionResult {
  const result = new ActionResult(cloneState(state));
  if (state.stage === Stage.ENDING) {
    result.error = '案件已经结束，请重新开始调查。';
    return result;
  }
  const gate = canEnterJudgment(state);
  if (!gate.allowed) {
    const failed: string[] = [];
    for (let i = 0; i < gate.checks.length; i++) {
      if (!gate.checks[i].passed) {
        failed.push(gate.checks[i].label);
      }
    }
    result.error = '尚未满足终审条件：' + failed.join('；');
    return result;
  }
  if (state.stage === Stage.JUDGE) {
    result.ok = true;
    result.narrative = '已经进入终审阶段。请完成嫌疑人、手法与去向三项判断。';
    return result;
  }
  const next = result.state;
  next.stage = Stage.JUDGE;
  next.actionCount += 1;
  next.updatedAt = now;
  result.ok = true;
  result.narrative = '你把卷宗翻到最后一页。是时候作出最终判断了。';
  return result;
}

function allCoreCluesMissing(state: GameState): string[] {
  const missing: string[] = [];
  for (let i = 0; i < CLUES.length; i++) {
    if (CLUES[i].core && !state.clues.includes(CLUES[i].id)) {
      missing.push(CLUES[i].id);
    }
  }
  return missing;
}

export function submitJudgment(state: GameState, input: JudgeInput, now: number): ActionResult {
  const result = new ActionResult(cloneState(state));
  if (state.stage !== Stage.JUDGE) {
    result.error = '请先进入终审阶段，再提交最终判断。';
    return result;
  }
  if (input.suspectId === '' || input.methodId === '' || input.locationId === '') {
    result.error = '请完整选择嫌疑人、作案手法与怀表去向。';
    return result;
  }
  if (findJudgeOption(SUSPECTS, input.suspectId) === null) {
    result.error = '无效的嫌疑人选项：' + input.suspectId;
    return result;
  }
  if (findJudgeOption(METHODS, input.methodId) === null) {
    result.error = '无效的手法选项：' + input.methodId;
    return result;
  }
  if (findJudgeOption(LOCATIONS, input.locationId) === null) {
    result.error = '无效的去向选项：' + input.locationId;
    return result;
  }

  let endingId = 'mist';
  let reason = '';
  if (input.suspectId !== FINAL_SUSPECT_ID) {
    endingId = 'wrong';
    const suspect = findJudgeOption(SUSPECTS, input.suspectId);
    const suspectName = suspect === null ? input.suspectId : suspect.label;
    reason = '指认对象错误：「' + suspectName + '」并非真凶。';
    if (input.suspectId === 'su' && hasFlag(state, Flag.SU_OFFENDED)) {
      reason += '你先前对她的无端质问，让这场误会更深了一层。';
    }
  } else {
    const missingCore = allCoreCluesMissing(state);
    if (state.verifiedDeductions.length < TOTAL_DEDUCTIONS) {
      reason = '推理链尚未完成（已验证 ' + state.verifiedDeductions.length + '/3）。';
    } else if (missingCore.length > 0) {
      reason = '关键证据仍有缺失（线索 ' + state.clues.length + '/9）。';
    } else if (input.methodId !== FINAL_METHOD_ID) {
      reason = '作案手法判断有误：后窗入侵只是伪造的假象。';
    } else if (input.locationId !== FINAL_LOCATION_ID) {
      reason = '赃物去向判断有误：旧广播室里已经找到了怀表。';
    } else {
      endingId = 'truth';
      reason = '证据链完整闭合，指控成立。';
    }
  }

  const next = result.state;
  next.stage = Stage.ENDING;
  next.endingId = endingId;
  next.endingReason = reason;
  next.actionCount += 1;
  next.updatedAt = now;
  result.ok = true;
  result.endingId = endingId;
  const ending = findEnding(endingId);
  result.narrative = ending === null ? '' : ending.title;
  return result;
}

export function isValidStage(stage: string): boolean {
  return stage === Stage.INTRO || stage === Stage.INVESTIGATE || stage === Stage.DEDUCE ||
    stage === Stage.JUDGE || stage === Stage.ENDING;
}

function copyStringArray(src: string[]): string[] {
  const out: string[] = [];
  for (let i = 0; i < src.length; i++) {
    if (typeof src[i] === 'string') {
      out.push(src[i]);
    }
  }
  return out;
}

function filterKnownClues(ids: string[]): string[] {
  const out: string[] = [];
  for (let i = 0; i < ids.length; i++) {
    if (findClue(ids[i]) !== null && !out.includes(ids[i])) {
      out.push(ids[i]);
    }
  }
  return out;
}

function filterKnownDeductions(ids: string[]): string[] {
  const out: string[] = [];
  for (let i = 0; i < ids.length; i++) {
    if (findDeduction(ids[i]) !== null && !out.includes(ids[i])) {
      out.push(ids[i]);
    }
  }
  return out;
}

export function serializeState(state: GameState): string {
  return JSON.stringify(state);
}

export function deserializeState(raw: string): GameState | null {
  if (raw === null || raw === undefined || raw.length === 0) {
    return null;
  }
  let parsed: GameState;
  try {
    parsed = JSON.parse(raw) as GameState;
  } catch (e) {
    return null;
  }
  if (parsed === null || parsed === undefined || typeof parsed !== 'object') {
    return null;
  }
  if (typeof parsed.stage !== 'string' || !isValidStage(parsed.stage)) {
    return null;
  }
  if (!Array.isArray(parsed.clues) || !Array.isArray(parsed.flags) ||
    !Array.isArray(parsed.verifiedDeductions) || !Array.isArray(parsed.visitedNodes) ||
    !Array.isArray(parsed.usedOptions)) {
    return null;
  }
  const state = new GameState();
  state.version = 1;
  state.stage = parsed.stage;
  state.currentSceneId = typeof parsed.currentSceneId === 'string' && parsed.currentSceneId !== ''
    ? parsed.currentSceneId : 'hall';
  state.clues = filterKnownClues(copyStringArray(parsed.clues));
  state.flags = copyStringArray(parsed.flags);
  state.verifiedDeductions = filterKnownDeductions(copyStringArray(parsed.verifiedDeductions));
  state.visitedNodes = copyStringArray(parsed.visitedNodes);
  state.usedOptions = copyStringArray(parsed.usedOptions);
  state.chenTrust = typeof parsed.chenTrust === 'number' && !Number.isNaN(parsed.chenTrust) ? parsed.chenTrust : 0;
  state.actionCount = typeof parsed.actionCount === 'number' && parsed.actionCount >= 0 ? parsed.actionCount : 0;
  state.endingId = typeof parsed.endingId === 'string' ? parsed.endingId : '';
  state.endingReason = typeof parsed.endingReason === 'string' ? parsed.endingReason : '';
  state.startedAt = typeof parsed.startedAt === 'number' ? parsed.startedAt : 0;
  state.updatedAt = typeof parsed.updatedAt === 'number' ? parsed.updatedAt : 0;
  if (state.stage === Stage.ENDING) {
    if (findEnding(state.endingId) === null) {
      state.endingId = 'mist';
    }
  } else {
    state.endingId = '';
    state.endingReason = '';
  }
  return state;
}

export function endingCount(): number {
  return ENDINGS.length;
}

export function nodeSummary(state: GameState, nodeId: string): string {
  if (hasRemainingOptions(state, nodeId)) {
    return state.visitedNodes.includes(nodeId) ? nodeDoneTextById(nodeId) : nodeDoneTextById(nodeId);
  }
  return nodeDoneTextById(nodeId);
}

export function getVisibleClueCount(state: GameState): number {
  let count = 0;
  for (let i = 0; i < CLUES.length; i++) {
    if (state.clues.includes(CLUES[i].id)) {
      count += 1;
    }
  }
  return count;
}

export function getClueDef(id: string): ClueDef | null {
  return findClue(id);
}
