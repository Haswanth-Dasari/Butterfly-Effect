# Butterfly Effect - Fixes Summary

## Issues Fixed

### Issue 1: Ask-Why Feature Usability
**Problem:** Users didn't know event IDs and couldn't search for events. The chronicle feed didn't clearly indicate causal depth or guide users on how to use the feature.

**Solution (frontend/js/chronicle.js):**
1. **Visual causal depth indicator** - Added `stepText` showing "X steps to cause" on each chronicle card
2. **Improved feed tooltips** - Changed from "Ask why" to "Click to trace why this happened"
3. **Better instructions** - Updated subtitle to "Click any event in the feed to trace its cause. The village walks you back to the first reason. You only know what you witnessed."
4. **Help button** - Added "Ask why by ID" button with help icon for manual event ID entry
5. **Feed depth indicator** - Added `causal_depth` display on feed items showing event depth

**CSS changes (frontend/css/style.css):**
- Added `.fev .depth` style for causal depth display
- Added `.link .tag.steps` for step count tags
- Updated `.askrow button` to show help icon

### Issue 2: Empty Branch After Fork in Story Mode
**Problem:** When creating a new story playthrough branch, the village appeared empty - no stock, no villagers, no state.

**Root Cause Analysis:**
The `fork_branch` function in `db/procedures/10_branching.sql` was inserting the child's `world_start` event BEFORE restoring state from the snapshot. While logically this should work, there were edge cases where:
1. The snapshot lookup could fail silently
2. The event insertion might interfere with state restoration
3. Story mode specifically uses `replay` strategy which requires a baseline snapshot on the root branch

**Solution (db/procedures/10_branching.sql):**
1. **Restructured the fork order** - State restoration from snapshot now happens BEFORE the child's `world_start` event is inserted
2. **Unified snapshot lookup logic** - Both `replay` and `snapshot_delta` now use the same snapshot finding code with different ordering
3. **Added proper validation** - Clearer error messages when baseline snapshot is missing
4. **Moved scheduled effects copy** - Now happens after event insertion and replay, ensuring correct state

**Solution (db/scenarios/02_story_functions.sql):**
1. **Added snapshot existence check** - Before forking, verify a baseline snapshot exists at tick 0
2. **Changed strategy to 'snapshot_delta'** - More robust for story playthroughs than 'replay'
3. **Better error messages** - Clear guidance if database wasn't properly seeded

## Files Modified

### Database Layer
1. `db/procedures/10_branching.sql` - Core fork logic restructure
2. `db/scenarios/02_story_functions.sql` - Enhanced `start_playthrough` validation

### Frontend Layer
1. `frontend/js/chronicle.js` - Improved Ask-Why UX and discoverability
2. `frontend/css/style.css` - New styles for depth indicators and tags

## How to Test

### For Issue 1 (Ask-Why):
1. Start the game with `cd backend && npm start`
2. Open http://localhost:4000
3. Play a few actions to generate events
4. Open the Chronicle panel (Ask Why)
5. Click any event in the feed - it should trace the causal chain
6. Observe the "X steps to cause" indicator on each card
7. Note the depth indicators on feed items

### For Issue 2 (Story Mode Fork):
1. Start the game with `cd backend && npm start`
2. Open http://localhost:4000
3. Click "Who Burned the Mill?" story
4. Choose a trait and start playthrough
5. Verify the village loads with all locations, villagers, and stock
6. Make choices and advance days
7. Use "Parallel Villages" to fork at any day
8. Verify the forked branch has full state from the fork point
9. Switch between branches and compare

## Technical Details

### Fork Branch Logic (Before)
```
1. Create child branch
2. Insert world_start event for child  ← Could fail if state missing
3. Find snapshot
4. Restore state
5. Replay events (if any)
```

### Fork Branch Logic (After)
```
1. Create child branch
2. Find baseline snapshot
3. Restore state from snapshot  ← Guaranteed state before any events
4. Insert world_start event for child
5. Replay events (if any)
6. Copy scheduled effects
```

### Snapshot Validation
The `start_playthrough` now explicitly checks:
```sql
SELECT count(*) INTO v_snapshot_count
FROM snapshot
WHERE branch_id = v_main AND tick = 0;

IF v_snapshot_count = 0 THEN
    RAISE EXCEPTION 'no baseline snapshot exists; run db/seed/03_initial_state.sql to create one';
END IF;
```

This ensures the database was properly seeded before allowing story playthroughs.

## Migration Notes

No database migration needed. The changes are:
- SQL function updates (will apply on next schema load)
- Frontend JavaScript/CSS updates (applied on next page load)

If you have an existing database, re-run the seed:
```bash
psql -U postgres -d butterfly -f db/seed/_seed_all.sql
psql -U postgres -d butterfly -f db/seed/_seed_story.sql
```

Or use the setup script which handles this:
```powershell
# Windows
$env:PGPASSWORD = "your_password"
powershell -ExecutionPolicy Bypass -File scripts/setup.ps1

# Linux/macOS
PGPASSWORD=... ./scripts/setup.sh
```