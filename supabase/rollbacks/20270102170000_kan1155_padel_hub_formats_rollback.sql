-- Rollback of KAN-1155: gives the five courts their earlier format and capacity back.
UPDATE public.venue_spaces v SET sport_variant_keys = b.sport_variant_keys
  FROM backup_release182.kan1155_spaces b WHERE v.id = b.id;
UPDATE public.venue_spaces v SET capacity = b.capacity
  FROM backup_release182.kan1155_spaces b WHERE v.id = b.id AND v.capacity IS DISTINCT FROM b.capacity;
