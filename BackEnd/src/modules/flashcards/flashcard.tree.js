/** Bài 28 › Từ vựng › Động từ. Sâu hơn thì trên điện thoại phải bấm qua quá nhiều trang mới tới thẻ. */
export const MAX_DEPTH = 3;

const key = (id) => String(id);

/**
 * Cây bộ thẻ dựng từ danh sách phẳng `{ _id, parent, total_cards, ... }`.
 *
 * Bộ có `parent` không nằm trong danh sách (đã xoá, hoặc người xem không được
 * thấy) được coi là bộ ngoài cùng, để không bộ nào biến mất khỏi mọi màn. Mọi
 * phép đi trên cây đều nhớ chỗ đã qua: hai lần chuyển bộ chạy cùng lúc có thể
 * tạo vòng, và vòng không được làm treo server.
 */
export const createDeckTree = (nodes) => {
  const byId = new Map(nodes.map((node) => [key(node._id), node]));
  const children = new Map();
  for (const node of nodes) {
    const parent = node.parent && byId.has(key(node.parent)) ? key(node.parent) : null;
    children.set(parent, [...(children.get(parent) ?? []), node]);
  }

  const childrenOf = (id) => children.get(key(id)) ?? [];

  /** Các bộ chứa bộ này, từ ngoài vào trong. */
  const ancestors = (id) => {
    const path = [];
    const seen = new Set([key(id)]);
    let parent = byId.get(key(id))?.parent;
    while (parent && byId.has(key(parent)) && !seen.has(key(parent))) {
      seen.add(key(parent));
      const node = byId.get(key(parent));
      path.unshift(node);
      parent = node.parent;
    }
    return path;
  };

  /** Mọi bộ nằm trong bộ này, cha trước con. */
  const descendants = (id) => {
    const seen = new Set([key(id)]);
    const walk = (current) => childrenOf(current).flatMap((node) => {
      if (seen.has(key(node._id))) return [];
      seen.add(key(node._id));
      return [node, ...walk(node._id)];
    });
    return walk(id);
  };

  const depth = (id) => ancestors(id).length + 1;

  /** Số tầng tính cả chính bộ này. */
  const height = (id) => {
    const own = depth(id);
    return Math.max(own, ...descendants(id).map((node) => depth(node._id))) - own + 1;
  };

  return {
    has: (id) => byId.has(key(id)),
    roots: () => children.get(null) ?? [],
    childrenOf,
    ancestors,
    descendants,
    depth,
    height,
    /** Số bộ con và tổng số thẻ kể cả trong bộ con. */
    totals(id) {
      const inside = descendants(id);
      const cards = [byId.get(key(id)), ...inside].reduce((sum, node) => sum + (node?.total_cards ?? 0), 0);
      return { deck_count: inside.length, tree_cards: cards };
    },
  };
};
