import { describe, it, expect } from '@ohos/hypium';
import {
  ActionResult,
  ClueId,
  Flag,
  GameState,
  JudgeInput,
  Stage
} from '../main/ets/model/GameTypes';
import {
  acceptCase,
  canEnterJudgment,
  chooseOption,
  createNewState,
  deserializeState,
  enterJudgment,
  getAllDeductionStatuses,
  getOptionViews,
  getProgress,
  hasClue,
  hasFlag,
  isSceneUnlocked,
  serializeState,
  submitJudgment,
  verifyDeduction
} from '../main/ets/service/GameEngine';
import { getNodesByScene, NODES, SCENES, DEDUCTIONS, ENDINGS, CLUES } from '../main/ets/data/StoryData';

function step(state: GameState, nodeId: string, optionId: string, now: number): GameState {
  const result: ActionResult = chooseOption(state, nodeId, optionId, now);
  expect(result.ok).assertTrue();
  return result.state;
}

function accepted(now: number): GameState {
  const result = acceptCase(createNewState(now), now);
  expect(result.ok).assertTrue();
  return result.state;
}

function collectFullEvidence(now: number): GameState {
  let state = accepted(now);
  state = step(state, 'hall_duty', 'duty_read', now);
  state = step(state, 'hall_desk', 'desk_search', now);
  state = step(state, 'hall_lin', 'lin_ask_archive', now);
  state = step(state, 'lib_table', 'table_search', now);
  state = step(state, 'lib_literature', 'lit_read', now);
  state = step(state, 'lib_chen', 'chen_promise', now);
  state = step(state, 'lib_desk', 'borrow_read', now);
  state = step(state, 'arch_window', 'window_inspect', now);
  state = step(state, 'arch_locker', 'locker_search', now);
  state = step(state, 'tower_room', 'room_search', now);
  return state;
}

function correctInput(): JudgeInput {
  const input = new JudgeInput();
  input.suspectId = 'zhou';
  input.methodId = 'key_back_window';
  input.locationId = 'clock_tower';
  return input;
}

export default function gameEngineTest() {
  describe('GameEngine', () => {
    it('content_has_required_scale', 0, () => {
      expect(SCENES.length).assertEqual(4);
      expect(NODES.length).assertEqual(18);
      expect(CLUES.length).assertEqual(9);
      expect(DEDUCTIONS.length).assertEqual(3);
      expect(ENDINGS.length).assertEqual(3);
      expect(getNodesByScene('hall').length).assertEqual(6);
      expect(getNodesByScene('library').length).assertEqual(5);
      expect(getNodesByScene('archive').length).assertEqual(4);
      expect(getNodesByScene('clock_tower').length).assertEqual(3);
    });

    it('normal_accept_case_advances_stage', 0, () => {
      const fresh = createNewState(1000);
      expect(fresh.stage).assertEqual(Stage.INTRO);
      expect(fresh.clues.length).assertEqual(0);
      expect(isSceneUnlocked(fresh, 'hall')).assertTrue();
      expect(isSceneUnlocked(fresh, 'library')).assertTrue();
      expect(isSceneUnlocked(fresh, 'archive')).assertFalse();
      expect(isSceneUnlocked(fresh, 'clock_tower')).assertFalse();

      const result = acceptCase(fresh, 2000);
      expect(result.ok).assertTrue();
      expect(result.state.stage).assertEqual(Stage.INVESTIGATE);
      expect(result.state.actionCount).assertEqual(1);
      expect(result.state.updatedAt).assertEqual(2000);
      const again = acceptCase(result.state, 3000);
      expect(again.ok).assertFalse();
      expect(again.error).assertContain('已经接受');
    });

    it('normal_clue_collection_and_scene_unlock', 0, () => {
      let state = accepted(1000);
      const duty = chooseOption(state, 'hall_duty', 'duty_read', 1100);
      expect(duty.ok).assertTrue();
      expect(duty.gainedClueIds.includes(ClueId.C08)).assertTrue();
      state = duty.state;
      expect(hasClue(state, ClueId.C08)).assertTrue();

      const lin = chooseOption(state, 'hall_lin', 'lin_ask_archive', 1200);
      expect(lin.ok).assertTrue();
      expect(lin.flagsAdded.includes(Flag.ARCHIVE_UNLOCKED)).assertTrue();
      state = lin.state;
      expect(isSceneUnlocked(state, 'archive')).assertTrue();

      const win = chooseOption(state, 'arch_window', 'window_inspect', 1300);
      expect(win.ok).assertTrue();
      expect(win.gainedClueIds.includes(ClueId.C02)).assertTrue();
      state = win.state;

      const borrow = chooseOption(state, 'lib_desk', 'borrow_read', 1400);
      expect(borrow.ok).assertTrue();
      expect(borrow.gainedClueIds.includes(ClueId.C05)).assertTrue();
      expect(borrow.flagsAdded.includes(Flag.TOWER_UNLOCKED)).assertTrue();
      state = borrow.state;
      expect(isSceneUnlocked(state, 'clock_tower')).assertTrue();

      const room = chooseOption(state, 'tower_room', 'room_search', 1500);
      expect(room.ok).assertTrue();
      expect(room.gainedClueIds.includes(ClueId.C09)).assertTrue();
      expect(hasFlag(room.state, Flag.WATCH_FOUND)).assertTrue();
    });

    it('normal_full_flow_reaches_truth_ending', 0, () => {
      let state = collectFullEvidence(1000);
      expect(state.clues.length).assertEqual(9);

      const d1 = verifyDeduction(state, 'D1', 2000);
      expect(d1.ok).assertTrue();
      expect(d1.state.stage).assertEqual(Stage.DEDUCE);
      expect(d1.narrative).assertContain('备用钥匙');
      state = d1.state;
      const d2 = verifyDeduction(state, 'D2', 2100);
      expect(d2.ok).assertTrue();
      state = d2.state;
      const d3 = verifyDeduction(state, 'D3', 2200);
      expect(d3.ok).assertTrue();
      state = d3.state;
      expect(state.verifiedDeductions.length).assertEqual(3);

      const statuses = getAllDeductionStatuses(state);
      for (let i = 0; i < statuses.length; i++) {
        expect(statuses[i].verified).assertTrue();
        expect(statuses[i].ready).assertFalse();
      }

      const gate = canEnterJudgment(state);
      expect(gate.allowed).assertTrue();
      const entered = enterJudgment(state, 2300);
      expect(entered.ok).assertTrue();
      expect(entered.state.stage).assertEqual(Stage.JUDGE);
      state = entered.state;

      const judged = submitJudgment(state, correctInput(), 2400);
      expect(judged.ok).assertTrue();
      expect(judged.endingId).assertEqual('truth');
      expect(judged.state.stage).assertEqual(Stage.ENDING);
      expect(judged.state.endingId).assertEqual('truth');
      expect(judged.state.endingReason).assertContain('证据链完整');
      const progress = getProgress(judged.state);
      expect(progress.stageIndex).assertEqual(4);
      expect(progress.stageLabel).assertEqual('结局');
      expect(progress.clueCount).assertEqual(9);
      expect(progress.deductionCount).assertEqual(3);
    });

    it('normal_insufficient_deduction_leads_to_mist_ending', 0, () => {
      let state = accepted(1000);
      state = step(state, 'hall_duty', 'duty_read', 1000);
      state = step(state, 'hall_desk', 'desk_search', 1000);
      state = step(state, 'hall_lin', 'lin_ask_archive', 1000);
      state = step(state, 'arch_window', 'window_inspect', 1000);
      state = step(state, 'lib_table', 'table_search', 1000);
      expect(state.clues.length).assertEqual(4);

      const d1 = verifyDeduction(state, 'D1', 1100);
      expect(d1.ok).assertTrue();
      state = d1.state;
      const gate = canEnterJudgment(state);
      expect(gate.allowed).assertTrue();
      state = enterJudgment(state, 1200).state;

      const judged = submitJudgment(state, correctInput(), 1300);
      expect(judged.ok).assertTrue();
      expect(judged.endingId).assertEqual('mist');
      expect(judged.state.endingReason).assertContain('推理链尚未完成');
    });

    it('normal_wrong_suspect_leads_to_wrong_ending', 0, () => {
      let state = collectFullEvidence(1000);
      state = verifyDeduction(state, 'D1', 1100).state;
      state = verifyDeduction(state, 'D2', 1100).state;
      state = verifyDeduction(state, 'D3', 1100).state;
      state = enterJudgment(state, 1200).state;
      const input = correctInput();
      input.suspectId = 'su';
      const judged = submitJudgment(state, input, 1300);
      expect(judged.ok).assertTrue();
      expect(judged.endingId).assertEqual('wrong');
      expect(judged.state.endingReason).assertContain('苏晚晴');
    });

    it('normal_wrong_method_or_location_with_complete_evidence_is_mist', 0, () => {
      let state = collectFullEvidence(1000);
      state = verifyDeduction(state, 'D1', 1100).state;
      state = verifyDeduction(state, 'D2', 1100).state;
      state = verifyDeduction(state, 'D3', 1100).state;
      state = enterJudgment(state, 1200).state;

      const wrongMethod = correctInput();
      wrongMethod.methodId = 'pry_lock';
      const judgedMethod = submitJudgment(state, wrongMethod, 1300);
      expect(judgedMethod.ok).assertTrue();
      expect(judgedMethod.endingId).assertEqual('mist');
      expect(judgedMethod.state.endingReason).assertContain('手法');

      const wrongLocation = correctInput();
      wrongLocation.locationId = 'library';
      const judgedLocation = submitJudgment(state, wrongLocation, 1300);
      expect(judgedLocation.ok).assertTrue();
      expect(judgedLocation.endingId).assertEqual('mist');
      expect(judgedLocation.state.endingReason).assertContain('去向');
    });

    it('boundary_gate_requires_four_clues_and_one_deduction', 0, () => {
      let state = accepted(1000);
      const emptyGate = canEnterJudgment(state);
      expect(emptyGate.allowed).assertFalse();
      const failed = enterJudgment(state, 1050);
      expect(failed.ok).assertFalse();
      expect(failed.error).assertContain('尚未满足终审条件');

      state = step(state, 'hall_duty', 'duty_read', 1000);
      state = step(state, 'hall_desk', 'desk_search', 1000);
      state = step(state, 'hall_lin', 'lin_ask_archive', 1000);
      state = step(state, 'lib_table', 'table_search', 1000);
      state = step(state, 'arch_window', 'window_inspect', 1000);
      expect(state.clues.length).assertEqual(4);
      expect(canEnterJudgment(state).allowed).assertFalse();

      const verify = verifyDeduction(state, 'D1', 1100);
      expect(verify.ok).assertTrue();
      state = verify.state;
      const boundaryGate = canEnterJudgment(state);
      expect(boundaryGate.allowed).assertTrue();
      expect(boundaryGate.checks.length).assertEqual(3);
    });

    it('boundary_duplicate_verify_and_repeat_once_option_rejected', 0, () => {
      let state = accepted(1000);
      state = step(state, 'hall_desk', 'desk_search', 1100);
      const repeat = chooseOption(state, 'hall_desk', 'desk_search', 1150);
      expect(repeat.ok).assertFalse();
      expect(repeat.error).assertContain('已经执行过');
      expect(repeat.state.usedOptions.length).assertEqual(1);

      state = step(state, 'hall_duty', 'duty_read', 1200);
      state = step(state, 'hall_lin', 'lin_ask_archive', 1250);
      state = step(state, 'arch_window', 'window_inspect', 1300);
      state = step(state, 'lib_table', 'table_search', 1350);
      const first = verifyDeduction(state, 'D1', 1400);
      expect(first.ok).assertTrue();
      const second = verifyDeduction(first.state, 'D1', 1500);
      expect(second.ok).assertFalse();
      expect(second.error).assertContain('已经验证过');
      expect(second.state.verifiedDeductions.length).assertEqual(1);
    });

    it('normal_risk_branch_zhou_alerted_blocks_clues', 0, () => {
      let state = accepted(1000);
      const accuse = chooseOption(state, 'hall_zhou', 'zhou_accuse', 1100);
      expect(accuse.ok).assertTrue();
      expect(hasFlag(accuse.state, Flag.ZHOU_ALERTED)).assertTrue();
      state = accuse.state;

      const desk = chooseOption(state, 'hall_desk', 'desk_search', 1200);
      expect(desk.ok).assertTrue();
      expect(desk.gainedClueIds.length).assertEqual(0);
      expect(hasClue(desk.state, ClueId.C01)).assertFalse();
      state = desk.state;

      state = step(state, 'hall_lin', 'lin_ask_archive', 1300);
      const locker = chooseOption(state, 'arch_locker', 'locker_search', 1400);
      expect(locker.ok).assertTrue();
      expect(locker.gainedClueIds.length).assertEqual(0);
      expect(hasFlag(locker.state, Flag.LOCKER_CLEARED)).assertTrue();
      expect(hasClue(locker.state, ClueId.C07)).assertFalse();

      const archiveByZhou = chooseOption(accuse.state, 'hall_zhou', 'zhou_ask_archive', 1500);
      expect(archiveByZhou.ok).assertTrue();
      expect(isSceneUnlocked(archiveByZhou.state, 'archive')).assertFalse();
    });

    it('normal_risk_branch_chen_refused_blocks_photo_clue', 0, () => {
      let state = accepted(1000);
      const pressure = chooseOption(state, 'lib_chen', 'chen_pressure', 1100);
      expect(pressure.ok).assertTrue();
      expect(hasFlag(pressure.state, Flag.CHEN_REFUSED)).assertTrue();
      expect(pressure.state.chenTrust).assertEqual(-2);
      state = pressure.state;

      const promise = chooseOption(state, 'lib_chen', 'chen_promise', 1200);
      expect(promise.ok).assertFalse();
      expect(promise.error).assertContain('不愿再与你交谈');
      expect(hasClue(promise.state, ClueId.C03)).assertFalse();

      state = step(state, 'lib_table', 'table_search', 1300);
      const sketch = chooseOption(state, 'lib_chen', 'chen_show_sketch', 1400);
      expect(sketch.ok).assertFalse();
      expect(hasClue(sketch.state, ClueId.C03)).assertFalse();
      const views = getOptionViews(state, 'lib_chen');
      const promiseView = views.find((item) => item.id === 'chen_promise');
      expect(promiseView !== undefined).assertTrue();
      if (promiseView !== undefined) {
        expect(promiseView.enabled).assertFalse();
      }
    });

    it('normal_chen_trust_route_via_sketch', 0, () => {
      let state = accepted(1000);
      state = step(state, 'lib_table', 'table_search', 1100);
      expect(hasClue(state, ClueId.C04)).assertTrue();
      const show = chooseOption(state, 'lib_chen', 'chen_show_sketch', 1200);
      expect(show.ok).assertTrue();
      expect(show.gainedClueIds.includes(ClueId.C03)).assertTrue();
      expect(show.state.chenTrust).assertEqual(1);
    });

    it('normal_archive_can_be_opened_by_zhou_when_not_alerted', 0, () => {
      let state = accepted(1000);
      const opened = chooseOption(state, 'hall_zhou', 'zhou_ask_archive', 1100);
      expect(opened.ok).assertTrue();
      expect(isSceneUnlocked(opened.state, 'archive')).assertTrue();
      expect(hasFlag(opened.state, Flag.ZHOU_OPENED_ARCHIVE)).assertTrue();
      expect(hasFlag(opened.state, Flag.ARCHIVE_UNLOCKED)).assertTrue();
    });

    it('exception_invalid_inputs_are_rejected_without_side_effects', 0, () => {
      const fresh = createNewState(1000);
      const beforeAccept = chooseOption(fresh, 'hall_duty', 'duty_read', 1100);
      expect(beforeAccept.ok).assertFalse();
      expect(beforeAccept.error).assertContain('接受调查委托');
      const verifyBefore = verifyDeduction(fresh, 'D1', 1100);
      expect(verifyBefore.ok).assertFalse();

      let state = accepted(1000);
      const unknownNode = chooseOption(state, 'not_a_node', 'x', 1100);
      expect(unknownNode.ok).assertFalse();
      expect(unknownNode.error).assertContain('未知的事件节点');
      const unknownOption = chooseOption(state, 'hall_duty', 'not_an_option', 1100);
      expect(unknownOption.ok).assertFalse();
      expect(unknownOption.error).assertContain('未知的选项');
      const lockedScene = chooseOption(state, 'arch_window', 'window_inspect', 1100);
      expect(lockedScene.ok).assertFalse();
      expect(lockedScene.error).assertContain('场景尚未解锁');
      const missingClue = chooseOption(state, 'lib_chen', 'chen_show_sketch', 1100);
      expect(missingClue.ok).assertFalse();
      expect(missingClue.error).assertContain('需要线索');
      const missingFlag = chooseOption(state, 'lib_su', 'su_ask_zhou', 1100);
      expect(missingFlag.ok).assertFalse();
      expect(missingFlag.error).assertContain('前置条件');
      const unknownDeduction = verifyDeduction(state, 'D9', 1100);
      expect(unknownDeduction.ok).assertFalse();
      expect(unknownDeduction.error).assertContain('未知的推理');
      const incomplete = verifyDeduction(state, 'D1', 1100);
      expect(incomplete.ok).assertFalse();
      expect(incomplete.error).assertContain('线索仍不完整');
      expect(state.actionCount).assertEqual(1);
    });

    it('exception_judgment_validation', 0, () => {
      let state = collectFullEvidence(1000);
      state = verifyDeduction(state, 'D1', 1100).state;
      state = verifyDeduction(state, 'D2', 1100).state;
      state = verifyDeduction(state, 'D3', 1100).state;

      const tooEarly = submitJudgment(state, correctInput(), 1200);
      expect(tooEarly.ok).assertFalse();
      expect(tooEarly.error).assertContain('先进入终审');

      state = enterJudgment(state, 1300).state;
      const empty = new JudgeInput();
      const emptyResult = submitJudgment(state, empty, 1400);
      expect(emptyResult.ok).assertFalse();
      expect(emptyResult.error).assertContain('完整选择');

      const badSuspect = correctInput();
      badSuspect.suspectId = 'nobody';
      const badSuspectResult = submitJudgment(state, badSuspect, 1400);
      expect(badSuspectResult.ok).assertFalse();
      expect(badSuspectResult.error).assertContain('无效的嫌疑人');

      const badMethod = correctInput();
      badMethod.methodId = 'teleport';
      const badMethodResult = submitJudgment(state, badMethod, 1400);
      expect(badMethodResult.ok).assertFalse();
      expect(badMethodResult.error).assertContain('无效的手法');

      const badLocation = correctInput();
      badLocation.locationId = 'moon';
      const badLocationResult = submitJudgment(state, badLocation, 1400);
      expect(badLocationResult.ok).assertFalse();
      expect(badLocationResult.error).assertContain('无效的去向');

      const afterFinish = submitJudgment(state, correctInput(), 1500);
      expect(afterFinish.ok).assertTrue();
      const chooseAfterEnd = chooseOption(afterFinish.state, 'hall_duty', 'duty_read', 1600);
      expect(chooseAfterEnd.ok).assertFalse();
      expect(chooseAfterEnd.error).assertContain('案件已经结束');
      const judgeAfterEnd = submitJudgment(afterFinish.state, correctInput(), 1600);
      expect(judgeAfterEnd.ok).assertFalse();
    });

    it('normal_state_serialization_roundtrip', 0, () => {
      let state = collectFullEvidence(1000);
      state = verifyDeduction(state, 'D1', 1100).state;
      state = verifyDeduction(state, 'D2', 1100).state;
      state = verifyDeduction(state, 'D3', 1100).state;
      state = enterJudgment(state, 1200).state;
      state = submitJudgment(state, correctInput(), 1300).state;

      const raw = serializeState(state);
      const restored = deserializeState(raw);
      expect(restored !== null).assertTrue();
      if (restored !== null) {
        expect(restored.stage).assertEqual(state.stage);
        expect(restored.endingId).assertEqual('truth');
        expect(restored.endingReason).assertEqual(state.endingReason);
        expect(restored.clues.length).assertEqual(9);
        expect(restored.verifiedDeductions.length).assertEqual(3);
        expect(restored.visitedNodes.length).assertEqual(state.visitedNodes.length);
        expect(restored.usedOptions.length).assertEqual(state.usedOptions.length);
        expect(restored.actionCount).assertEqual(state.actionCount);
        expect(restored.startedAt).assertEqual(1000);
        expect(restored.updatedAt).assertEqual(1300);
      }
    });

    it('boundary_deserialize_rejects_corruption', 0, () => {
      expect(deserializeState('') === null).assertTrue();
      expect(deserializeState('{bad json') === null).assertTrue();
      expect(deserializeState('null') === null).assertTrue();
      expect(deserializeState('{"stage":"investigate"}') === null).assertTrue();
      expect(deserializeState('{"stage":"unknown","clues":[],"flags":[],"verifiedDeductions":[],"visitedNodes":[],"usedOptions":[]}') === null).assertTrue();

      const raw = '{"stage":"investigate","currentSceneId":"hall","clues":["C01","C99","C01",123],"flags":["archive_unlocked"],"verifiedDeductions":["D1","D9"],"visitedNodes":["hall_desk"],"usedOptions":["desk_search"],"chenTrust":1,"actionCount":2,"endingId":"","endingReason":"","startedAt":10,"updatedAt":20}';
      const cleaned = deserializeState(raw);
      expect(cleaned !== null).assertTrue();
      if (cleaned !== null) {
        expect(cleaned.clues.length).assertEqual(1);
        expect(cleaned.clues[0]).assertEqual('C01');
        expect(cleaned.verifiedDeductions.length).assertEqual(1);
        expect(cleaned.flags[0]).assertEqual('archive_unlocked');
      }

      const badEnding = deserializeState('{"stage":"ending","endingId":"nope","clues":[],"flags":[],"verifiedDeductions":[],"visitedNodes":[],"usedOptions":[]}');
      expect(badEnding !== null).assertTrue();
      if (badEnding !== null) {
        expect(badEnding.endingId).assertEqual('mist');
      }
    });

    it('boundary_stage_progression_and_progress_info', 0, () => {
      let state = createNewState(500);
      let p = getProgress(state);
      expect(p.stageIndex).assertEqual(0);
      expect(p.stageLabel).assertEqual('接案');
      state = accepted(600);
      p = getProgress(state);
      expect(p.stageIndex).assertEqual(1);
      expect(p.stageLabel).assertEqual('勘查');
      expect(p.totalClues).assertEqual(9);
      expect(p.totalDeductions).assertEqual(3);
      expect(p.actionCount).assertEqual(1);
    });
  });
}
