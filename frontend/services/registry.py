"""In-memory data structures (OOP 1 Task 3).

A Registry keeps the objects that were loaded from PostgreSQL in a DICTIONARY
{id: object}.  It offers the four classic operations - add, update, delete,
display - plus searching and grouping with lists, dicts and tuples.
The GUI tables are filled from the registry, not directly from the database.
"""
from collections import Counter

from models.errors import RSAError


class Registry:
    def __init__(self, name="records"):
        self._name = name
        self._items = {}                       # dict: id -> entity object

    # ------------------------------------------------------------- add / update / delete
    def add(self, entity):
        if entity.id is None:
            raise RSAError("An object needs an id before it can be added to the registry.")
        if entity.id in self._items:
            raise RSAError(f"{self._name}: id {entity.id} already exists.")
        self._items[entity.id] = entity
        return entity

    def update(self, entity):
        if entity.id not in self._items:
            raise RSAError(f"{self._name}: id {entity.id} not found.")
        self._items[entity.id] = entity
        return entity

    def delete(self, entity_id):
        try:
            return self._items.pop(entity_id)
        except KeyError:
            raise RSAError(f"{self._name}: id {entity_id} not found.") from None

    def get(self, entity_id):
        return self._items.get(entity_id)

    def load(self, entities):
        """Replace the whole content (used after a database refresh)."""
        self._items = {e.id: e for e in entities}

    # ------------------------------------------------------------- display
    def display(self, keys):
        """LIST of TUPLES: one tuple of values per object, in the order of `keys`."""
        rows = []
        for entity in self._items.values():
            data = entity.to_dict()
            rows.append(tuple(data.get(k, "") for k in keys))
        return rows

    def describe_all(self):
        return [e.describe() for e in self._items.values()]

    # ------------------------------------------------------------- search / group / statistics
    def find(self, predicate):
        return [e for e in self._items.values() if predicate(e)]

    def search(self, text):
        needle = text.lower().strip()
        return [e for e in self._items.values()
                if needle in " ".join(str(v) for v in e.to_dict().values()).lower()]

    def group_by(self, key_func):
        groups = {}                            # dict of lists
        for entity in self._items.values():
            groups.setdefault(key_func(entity), []).append(entity)
        return groups

    def count_by(self, key_func):
        return Counter(key_func(e) for e in self._items.values())

    def sorted_by(self, key_func, reverse=False):
        return sorted(self._items.values(), key=key_func, reverse=reverse)

    # ------------------------------------------------------------- dunder methods
    def __len__(self):
        return len(self._items)

    def __iter__(self):
        return iter(self._items.values())

    def __contains__(self, entity_id):
        return entity_id in self._items


# Plain functions that work on any registry (procedural style, same four operations)
def add_record(registry, entity):
    return registry.add(entity)


def update_record(registry, entity):
    return registry.update(entity)


def delete_record(registry, entity_id):
    return registry.delete(entity_id)


def display_records(registry, keys):
    return registry.display(keys)
