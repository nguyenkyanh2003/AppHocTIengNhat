import { database } from '../../shared/db/database.js';
import { notebooks } from '../../shared/db/tables.js';

const SEARCHED_FIELDS = ['title', 'content'];
const NEWEST_FIRST = [{ column: 'created_at', order: 'desc' }, { column: 'id', order: 'desc' }];

/** Mọi truy vấn MySQL của sổ tay. */
export const createNotebookRepository = ({ db = database } = {}) => {
  const notes = () => db.on()(notebooks.name);

  /** Ghi chú luôn được tìm theo cặp (id, chủ sở hữu): không ai đọc hay sửa được sổ tay của người khác. */
  const owned = ({ id, userId }) => notes().where({ id, user_id: userId });
  const findOwned = async (key) => notebooks.fromRow(await owned(key).first());

  return {
    async findPage({ filter, skip, limit }) {
      const rows = await notes().where(notebooks.matching(filter, SEARCHED_FIELDS)).orderBy(NEWEST_FIRST).offset(skip).limit(limit);
      return rows.map(notebooks.fromRow);
    },

    async count(filter) {
      const [{ total }] = await notes().where(notebooks.matching(filter, SEARCHED_FIELDS)).count({ total: '*' });
      return total;
    },

    findOwned,

    async create(doc) {
      const row = notebooks.newRow(doc);
      await notes().insert(row);
      return findOwned({ id: row.id, userId: row.user_id });
    },

    async updateOwned({ set, ...key }) {
      return (await owned(key).update(notebooks.changes(set))) ? findOwned(key) : null;
    },

    async deleteOwned(key) {
      return (await owned(key).delete()) > 0;
    },
  };
};

export const notebookRepository = createNotebookRepository();
