import { database } from '../../shared/db/database.js';
import { users } from '../../shared/db/tables.js';

const SETTING_FIELDS = ['notificationsEnabled', 'soundEnabled', 'vibrateEnabled', 'language', 'theme'];

/** Cài đặt là năm cột của chính người dùng. `null` khi tài khoản không còn. */
export const createSettingsRepository = ({ db = database } = {}) => {
  const findSettings = async (userId) => {
    const row = await db.on()(users.name).select(users.columns(SETTING_FIELDS)).where({ id: userId }).first();
    if (!row) return null;
    const { _id, ...settings } = users.fromRow(row);
    return settings;
  };

  return {
    findSettings,

    async saveSettings({ userId, settings }) {
      await db.on()(users.name).where({ id: userId }).update(users.changes(settings));
      return findSettings(userId);
    },
  };
};

export const settingsRepository = createSettingsRepository();
