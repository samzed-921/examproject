export enum Stage {
  INTRO = 'intro',
  INVESTIGATE = 'investigate',
  DEDUCE = 'deduce',
  JUDGE = 'judge',
  ENDING = 'ending'
}

export enum Flag {
  ARCHIVE_UNLOCKED = 'archive_unlocked',
  TOWER_UNLOCKED = 'tower_unlocked',
  ZHOU_ALERTED = 'zhou_alerted',
  ZHOU_CLAIMED_LEFT = 'zhou_claimed_left',
  ZHOU_OPENED_ARCHIVE = 'zhou_opened_archive',
  CAMERA_CHECKED = 'camera_checked',
  LIN_WATCH_INFO = 'lin_watch_info',
  LIN_KEY_CONFIRMED = 'lin_key_confirmed',
  LIN_INFORMED = 'lin_informed',
  NOTICE_READ = 'notice_read',
  CHEN_REFUSED = 'chen_refused',
  SKETCH_FOUND = 'sketch_found',
  SU_EXONERATED = 'su_exonerated',
  SU_ALIBI_CLAIMED = 'su_alibi_claimed',
  SU_TESTIMONY = 'su_testimony',
  SU_OFFENDED = 'su_offended',
  LOCKER_CLEARED = 'locker_cleared',
  BIN_CHECKED = 'bin_checked',
  CASE_CHECKED = 'case_checked',
  TOWER_GATE_CHECKED = 'tower_gate_checked',
  WATCH_FOUND = 'watch_found',
  HANDOVER_NOTE = 'handover_note'
}

export enum ClueId {
  C01 = 'C01',
  C02 = 'C02',
  C03 = 'C03',
  C04 = 'C04',
  C05 = 'C05',
  C06 = 'C06',
  C07 = 'C07',
  C08 = 'C08',
  C09 = 'C09'
}

export enum SceneId {
  HALL = 'hall',
  LIBRARY = 'library',
  ARCHIVE = 'archive',
  CLOCK_TOWER = 'clock_tower'
}

export interface ClueDef {
  id: string;
  code: string;
  title: string;
  category: string;
  summary: string;
  detail: string;
  core: boolean;
}

export interface SceneDef {
  id: string;
  name: string;
  location: string;
  tagline: string;
  description: string;
  glyph: string;
  colors: string[];
  accent: string;
  unlockHint: string;
}

export interface OptionDef {
  id: string;
  label: string;
  subtext: string;
  tag: string;
  requiresClue: string;
  requiresFlag: string;
  once: boolean;
  risk: boolean;
}

export interface NodeDef {
  id: string;
  sceneId: string;
  index: string;
  title: string;
  subtitle: string;
  teaser: string;
  intro: string;
  doneText: string;
  options: OptionDef[];
}

export interface DeductionDef {
  id: string;
  code: string;
  title: string;
  subtitle: string;
  requiredClues: string[];
  summary: string;
  conclusion: string;
}

export interface EndingDef {
  id: string;
  index: number;
  badge: string;
  title: string;
  subtitle: string;
  paragraphs: string[];
  accent: string;
  colors: string[];
  hint: string;
}

export interface JudgeOptionDef {
  id: string;
  label: string;
  subtext: string;
}

export class GameState {
  version: number = 1;
  stage: string = Stage.INTRO;
  currentSceneId: string = SceneId.HALL;
  clues: string[] = [];
  flags: string[] = [];
  verifiedDeductions: string[] = [];
  visitedNodes: string[] = [];
  usedOptions: string[] = [];
  chenTrust: number = 0;
  actionCount: number = 0;
  endingId: string = '';
  endingReason: string = '';
  startedAt: number = 0;
  updatedAt: number = 0;
}

export class JudgeInput {
  suspectId: string = '';
  methodId: string = '';
  locationId: string = '';
}

export class ActionResult {
  ok: boolean = false;
  state: GameState;
  narrative: string = '';
  gainedClueIds: string[] = [];
  flagsAdded: string[] = [];
  verifiedDeductionId: string = '';
  endingId: string = '';
  error: string = '';

  constructor(state: GameState) {
    this.state = state;
  }
}

export class SlotInfo {
  slot: number = 0;
  empty: boolean = true;
  summary: string = '';
  stageLabel: string = '';
  clueCount: number = 0;
  deductionCount: number = 0;
  updatedAt: number = 0;
}

export class ProgressInfo {
  stageIndex: number = 0;
  stageLabel: string = '';
  clueCount: number = 0;
  totalClues: number = 9;
  deductionCount: number = 0;
  totalDeductions: number = 3;
  actionCount: number = 0;
}

export class GateCheckItem {
  label: string = '';
  passed: boolean = false;
  hint: string = '';

  constructor(label: string, passed: boolean, hint: string) {
    this.label = label;
    this.passed = passed;
    this.hint = hint;
  }
}

export class JudgeGate {
  allowed: boolean = false;
  checks: GateCheckItem[] = [];
}

export class DeductionClueStatus {
  clueId: string = '';
  title: string = '';
  owned: boolean = false;

  constructor(clueId: string, title: string, owned: boolean) {
    this.clueId = clueId;
    this.title = title;
    this.owned = owned;
  }
}

export class DeductionStatus {
  id: string = '';
  code: string = '';
  title: string = '';
  subtitle: string = '';
  summary: string = '';
  conclusion: string = '';
  verified: boolean = false;
  ready: boolean = false;
  missingCount: number = 0;
  clueStatuses: DeductionClueStatus[] = [];
}

export class OptionView {
  id: string = '';
  label: string = '';
  subtext: string = '';
  tag: string = '';
  enabled: boolean = true;
  lockedReason: string = '';
  risk: boolean = false;
}

export class NodeCardInfo {
  id: string = '';
  index: string = '';
  title: string = '';
  subtitle: string = '';
  teaser: string = '';
  visited: boolean = false;

  constructor(node: NodeDef, visited: boolean) {
    this.id = node.id;
    this.index = node.index;
    this.title = node.title;
    this.subtitle = node.subtitle;
    this.teaser = node.teaser;
    this.visited = visited;
  }
}

export const TOTAL_CLUES: number = 9;
export const TOTAL_DEDUCTIONS: number = 3;
export const FINAL_SUSPECT_ID: string = 'zhou';
export const FINAL_METHOD_ID: string = 'key_back_window';
export const FINAL_LOCATION_ID: string = 'clock_tower';
