import { GameState, SlotInfo } from '../model/GameTypes';
import { deserializeState, getProgress, serializeState } from './GameEngine';

export const AUTO_SAVE_KEY: string = 'misty_files_auto_save';
export const SLOT_COUNT: number = 3;

export function slotStorageKey(slot: number): string {
  return 'misty_files_slot_' + slot.toString();
}

export interface KeyValueStore {
  get(key: string): Promise<string>;
  set(key: string, value: string): Promise<void>;
  remove(key: string): Promise<void>;
  flush(): Promise<void>;
}

export function isValidSlot(slot: number): boolean {
  return slot >= 1 && slot <= SLOT_COUNT;
}

export function formatTimestamp(ts: number): string {
  if (ts <= 0) {
    return '—';
  }
  const d = new Date(ts);
  const month = d.getMonth() + 1;
  const date = d.getDate();
  const hour = d.getHours();
  const minute = d.getMinutes();
  const pad2 = (value: number): string => value < 10 ? '0' + value.toString() : value.toString();
  return pad2(month) + '-' + pad2(date) + ' ' + pad2(hour) + ':' + pad2(minute);
}

export function buildSlotSummary(state: GameState): string {
  const progress = getProgress(state);
  return progress.stageLabel + ' · 线索 ' + state.clues.length.toString() + '/' + progress.totalClues.toString() +
    ' · 推理 ' + state.verifiedDeductions.length.toString() + '/' + progress.totalDeductions.toString();
}

export class SaveManager {
  private store: KeyValueStore;

  constructor(store: KeyValueStore) {
    this.store = store;
  }

  async saveAuto(state: GameState): Promise<boolean> {
    try {
      await this.store.set(AUTO_SAVE_KEY, serializeState(state));
      await this.store.flush();
      return true;
    } catch (e) {
      return false;
    }
  }

  async loadAuto(): Promise<GameState | null> {
    try {
      const raw = await this.store.get(AUTO_SAVE_KEY);
      return deserializeState(raw);
    } catch (e) {
      return null;
    }
  }

  async hasAuto(): Promise<boolean> {
    const state = await this.loadAuto();
    return state !== null;
  }

  async clearAuto(): Promise<boolean> {
    try {
      await this.store.remove(AUTO_SAVE_KEY);
      await this.store.flush();
      return true;
    } catch (e) {
      return false;
    }
  }

  async saveSlot(slot: number, state: GameState): Promise<boolean> {
    if (!isValidSlot(slot)) {
      return false;
    }
    try {
      await this.store.set(slotStorageKey(slot), serializeState(state));
      await this.store.flush();
      return true;
    } catch (e) {
      return false;
    }
  }

  async loadSlot(slot: number): Promise<GameState | null> {
    if (!isValidSlot(slot)) {
      return null;
    }
    try {
      const raw = await this.store.get(slotStorageKey(slot));
      return deserializeState(raw);
    } catch (e) {
      return null;
    }
  }

  async deleteSlot(slot: number): Promise<boolean> {
    if (!isValidSlot(slot)) {
      return false;
    }
    try {
      await this.store.remove(slotStorageKey(slot));
      await this.store.flush();
      return true;
    } catch (e) {
      return false;
    }
  }

  async getSlotInfo(slot: number): Promise<SlotInfo> {
    const info = new SlotInfo();
    info.slot = slot;
    info.empty = true;
    if (!isValidSlot(slot)) {
      info.summary = '无效的存档位';
      return info;
    }
    try {
      const raw = await this.store.get(slotStorageKey(slot));
      if (raw === '') {
        return info;
      }
      const state = deserializeState(raw);
      if (state === null) {
        info.empty = false;
        info.stageLabel = '存档损坏';
        info.summary = '存档数据损坏，建议删除';
        return info;
      }
      info.empty = false;
      info.summary = buildSlotSummary(state);
      info.stageLabel = getProgress(state).stageLabel;
      info.clueCount = state.clues.length;
      info.deductionCount = state.verifiedDeductions.length;
      info.updatedAt = state.updatedAt;
      return info;
    } catch (e) {
      info.empty = false;
      info.stageLabel = '读取失败';
      info.summary = '读取存档失败，请稍后重试';
      return info;
    }
  }

  async getSlots(): Promise<SlotInfo[]> {
    const slots: SlotInfo[] = [];
    for (let slot = 1; slot <= SLOT_COUNT; slot++) {
      slots.push(await this.getSlotInfo(slot));
    }
    return slots;
  }
}
