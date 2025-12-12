-- PostgreSQL post-load optimizations for Lego database
-- This runs AFTER lego.sql has created tables and loaded data
-- We add indexes and constraints that weren't in the original schema

-- Set up connection parameters
\set ON_ERROR_STOP on

BEGIN;

-- Create indexes for common analytics query patterns
-- These optimize the queries we'll run from Go API

-- Color queries (e.g., "which colors are most popular?")
CREATE INDEX IF NOT EXISTS idx_colors_name ON lego_colors(name);
CREATE INDEX IF NOT EXISTS idx_colors_trans ON lego_colors(is_trans);

-- Inventory lookups
CREATE INDEX IF NOT EXISTS idx_inventories_set ON lego_inventories(set_num);
CREATE INDEX IF NOT EXISTS idx_inventory_parts_part ON lego_inventory_parts(part_num);
CREATE INDEX IF NOT EXISTS idx_inventory_parts_color ON lego_inventory_parts(color_id);
CREATE INDEX IF NOT EXISTS idx_inventory_parts_inventory ON lego_inventory_parts(inventory_id);

-- Part queries
CREATE INDEX IF NOT EXISTS idx_parts_category ON lego_parts(part_cat_id);
CREATE INDEX IF NOT EXISTS idx_parts_name ON lego_parts(name);

-- Set queries (e.g., "sets by year", "sets by theme")
CREATE INDEX IF NOT EXISTS idx_sets_year ON lego_sets(year);
CREATE INDEX IF NOT EXISTS idx_sets_theme ON lego_sets(theme_id);
CREATE INDEX IF NOT EXISTS idx_sets_parts ON lego_sets(num_parts);

-- Theme hierarchy queries
CREATE INDEX IF NOT EXISTS idx_themes_parent ON lego_themes(parent_id);
CREATE INDEX IF NOT EXISTS idx_themes_name ON lego_themes(name);

COMMIT;

-- Verify indexes were created
SELECT 
    'Indexes created successfully' as status,
    COUNT(*) as index_count
FROM pg_indexes 
WHERE schemaname = 'public' 
  AND tablename LIKE 'lego_%';