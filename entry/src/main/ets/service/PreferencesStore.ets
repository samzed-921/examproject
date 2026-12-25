import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { KeyValueStore, SaveManager } from './SaveManager';

export const PREFERENCES_NAME: string = 'misty_files_store';

export class PreferencesStore implements KeyValueStore {
  private pref: preferences.Preferences;

  constructor(pref: preferences.Preferences) {
    this.pref = pref;
  }

  async get(key: string): Promise<string> {
    const value: preferences.ValueType = await this.pref.get(key, '');
    return typeof value === 'string' ? value : '';
  }

  async set(key: string, value: string): Promise<void> {
    await this.pref.put(key, value);
  }

  async remove(key: string): Promise<void> {
    await this.pref.delete(key);
  }

  async flush(): Promise<void> {
    await this.pref.flush();
  }
}

export async function createSaveManager(context: common.UIAbilityContext): Promise<SaveManager> {
  const pref = await preferences.getPreferences(context, { name: PREFERENCES_NAME });
  return new SaveManager(new PreferencesStore(pref));
}
