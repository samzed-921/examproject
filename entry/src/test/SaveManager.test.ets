import { describe, it, expect } from '@ohos/hypium';
import { GameState, Stage } from '../main/ets/model/GameTypes';
import {
  acceptCase,
  chooseOption,
  createNewState
} from '../main/ets/service/GameEngine';
import {
  AUTO_SAVE_KEY,
  buildSlotSummary,
  formatTimestamp,
  isValidSlot,
  KeyValueStore,
  SaveManager,
  slotStorageKey
} from '../main/ets/service/SaveManager';

class FakeStore implements KeyValueStore {
  data: Map<string, string> = new Map<string, string>();
  failGet: boolean = false;
  failSet: boolean = false;
  failRemove: boolean = false;
  flushCount: number = 0;

  async get(key: string): Promise<string> {
    if (this.failGet) {
      throw new Error('mock get failure');
    }
    const value = this.data.get(key);
    return value === undefined ? '' : value;
  }

  async set(key: string, value: string): Promise<void> {
    if (this.failSet) {
      throw new Error('mock set failure');
    }
    this.data.set(key, value);
  }

  async remove(key: string): Promise<void> {
    if (this.failRemove) {
      throw new Error('mock remove failure');
    }
    this.data.delete(key);
  }

  async flush(): Promise<void> {
    if (this.failSet || this.failRemove) {
      throw new Error('mock flush failure');
    }
    this.flushCount += 1;
  }
}

function sampleState(now: number): GameState {
  let state = acceptCase(createNewState(now), now + 1).state;
  state = chooseOption(state, 'hall_duty', 'duty_read', now + 2).state;
  state = chooseOption(state, 'hall_desk', 'desk_search', now + 3).state;
  state = chooseOption(state, 'hall_lin', 'lin_ask_archive', now + 4).state;
  return state;
}

export default function saveManagerTest() {
  describe('SaveManager', () => {
    it('normal_auto_save_and_load', 0, async () => {
      const store = new FakeStore();
      const manager = new SaveManager(store);
      const state = sampleState(1000);
      expect(await manager.hasAuto()).assertFalse();
      const saved = await manager.saveAuto(state);
      expect(saved).assertTrue();
      expect(await manager.hasAuto()).assertTrue();
      expect(store.data.has(AUTO_SAVE_KEY)).assertTrue();
      expect(store.flushCount).assertEqual(1);

      const restored = await manager.loadAuto();
      expect(restored !== null).assertTrue();
      if (restored !== null) {
        expect(restored.stage).assertEqual(Stage.INVESTIGATE);
        expect(restored.clues.length).assertEqual(2);
        expect(restored.flags.includes('archive_unlocked')).assertTrue();
        expect(restored.actionCount).assertEqual(state.actionCount);
        expect(restored.updatedAt).assertEqual(state.updatedAt);
      }
    });

    it('normal_clear_auto_save', 0, async () => {
      const store = new FakeStore();
      const manager = new SaveManager(store);
      await manager.saveAuto(sampleState(1000));
      expect(await manager.clearAuto()).assertTrue();
      expect(await manager.hasAuto()).assertFalse();
      expect(store.data.has(AUTO_SAVE_KEY)).assertFalse();
      expect(await manager.loadAuto() === null).assertTrue();
    });

    it('normal_slot_save_load_delete_and_summary', 0, async () => {
      const store = new FakeStore();
      const manager = new SaveManager(store);
      const state = sampleState(5000);
      expect(await manager.saveSlot(1, state)).assertTrue();
      expect(store.data.has(slotStorageKey(1))).assertTrue();

      const loaded = await manager.loadSlot(1);
      expect(loaded !== null).assertTrue();
      if (loaded !== null) {
        expect(loaded.clues.length).assertEqual(2);
        expect(loaded.stage).assertEqual(Stage.INVESTIGATE);
      }

      const slots = await manager.getSlots();
      expect(slots.length).assertEqual(3);
      expect(slots[0].empty).assertFalse();
      expect(slots[0].clueCount).assertEqual(2);
      expect(slots[0].stageLabel).assertEqual('勘查');
      expect(slots[0].summary).assertContain('线索 2/9');
      expect(slots[0].updatedAt).assertEqual(state.updatedAt);
      expect(slots[1].empty).assertTrue();
      expect(slots[2].empty).assertTrue();

      expect(await manager.deleteSlot(1)).assertTrue();
      expect(await manager.loadSlot(1) === null).assertTrue();
      const afterDelete = await manager.getSlotInfo(1);
      expect(afterDelete.empty).assertTrue();
    });

    it('boundary_slot_range_validation', 0, async () => {
      const store = new FakeStore();
      const manager = new SaveManager(store);
      const state = sampleState(1000);
      expect(isValidSlot(1)).assertTrue();
      expect(isValidSlot(3)).assertTrue();
      expect(isValidSlot(0)).assertFalse();
      expect(isValidSlot(4)).assertFalse();
      expect(await manager.saveSlot(0, state)).assertFalse();
      expect(await manager.saveSlot(4, state)).assertFalse();
      expect(await manager.loadSlot(0) === null).assertTrue();
      expect(await manager.deleteSlot(99)).assertFalse();
      const invalidInfo = await manager.getSlotInfo(0);
      expect(invalidInfo.summary).assertContain('无效');
      expect(await manager.saveSlot(3, state)).assertTrue();
      const slots = await manager.getSlots();
      expect(slots[2].empty).assertFalse();
    });

    it('boundary_corrupted_slot_reported_and_deletable', 0, async () => {
      const store = new FakeStore();
      const manager = new SaveManager(store);
      store.data.set(slotStorageKey(2), '{broken-json');
      const info = await manager.getSlotInfo(2);
      expect(info.empty).assertFalse();
      expect(info.stageLabel).assertEqual('存档损坏');
      expect(info.summary).assertContain('损坏');
      expect(await manager.loadSlot(2) === null).assertTrue();
      expect(await manager.deleteSlot(2)).assertTrue();
      expect(await manager.loadSlot(2) === null).assertTrue();
      expect((await manager.getSlotInfo(2)).empty).assertTrue();
    });

    it('exception_store_failures_are_handled_gracefully', 0, async () => {
      const store = new FakeStore();
      const manager = new SaveManager(store);
      const state = sampleState(1000);

      store.failSet = true;
      expect(await manager.saveAuto(state)).assertFalse();
      expect(await manager.saveSlot(1, state)).assertFalse();
      store.failSet = false;

      store.failGet = true;
      expect(await manager.loadAuto() === null).assertTrue();
      expect(await manager.loadSlot(1) === null).assertTrue();
      const failedInfo = await manager.getSlotInfo(1);
      expect(failedInfo.empty).assertFalse();
      expect(failedInfo.stageLabel).assertEqual('读取失败');
      store.failGet = false;

      store.failRemove = true;
      expect(await manager.clearAuto()).assertFalse();
      expect(await manager.deleteSlot(1)).assertFalse();
      store.failRemove = false;
      expect(await manager.clearAuto()).assertTrue();
    });

    it('normal_summary_and_timestamp_helpers', 0, () => {
      const state = sampleState(1000);
      expect(buildSlotSummary(state)).assertContain('勘查');
      expect(buildSlotSummary(state)).assertContain('线索 2/9');
      expect(buildSlotSummary(state)).assertContain('推理 0/3');
      expect(formatTimestamp(0)).assertEqual('—');
      const text = formatTimestamp(1000);
      expect(text.length).assertEqual(11);
      expect(text.includes(':')).assertTrue();
    });
  });
}
