extends Node
## ناقل الأحداث — حافز الاتصال المركزي بين كل أنظمة اللعبة.
## قاعدة معمارية: لا نظام ينادي نظاماً مباشرة؛ كل شيء يمر من هنا.

# ---------------------------------------------------------------- الوقت
signal day_started(day: int, season: String)
signal day_ending(day: int)
signal day_ended(day: int, summary: Dictionary)
signal phase_changed(phase: String) # dawn | day | dusk | night
signal season_changed(season: String, year: int)
signal hour_tick(hour: float)

# ---------------------------------------------------------------- المزرعة
signal soil_tilled(cell: Vector2i)
signal crop_planted(cell: Vector2i, crop_id: String)
signal crop_grown(cell: Vector2i, crop_id: String)
signal crop_harvested(cell: Vector2i, crop_id: String, yield_amount: int)
signal crop_withered(cell: Vector2i, crop_id: String)
signal watered(cell: Vector2i)

# ---------------------------------------------------------------- الحيوانات
signal animal_fed(animal_id: String)
signal animal_product_ready(animal_id: String, product_id: String)
signal animal_product_collected(animal_id: String, product_id: String)
signal animal_mood_changed(animal_id: String, mood: int)
signal animal_bred(parent_a: String, parent_b: String, offspring_id: String)
signal egg_laid(animal_id: String, egg_data: Dictionary)

# ---------------------------------------------------------------- الصيد
signal fish_caught(fish_id: String, rarity: int)
signal hunt_zone_changed(zone_id: String)

# ---------------------------------------------------------------- المخزون
signal item_gained(item_id: String, amount: int)
signal item_removed(item_id: String, amount: int)
signal item_inspected(item_id: String)

# ---------------------------------------------------------------- التقدم
signal node_unlocked(tree_id: String, node_id: String)
signal tree_gate_opened(tree_id: String)
signal xp_gained(tree_id: String, amount: int)
signal level_up(tree_id: String, new_level: int)
signal feature_opened(feature_id: String)

# ---------------------------------------------------------------- اللغز (الصحون التسعة)
signal moon_symbol_discovered(symbol_id: String, source_system: String)
signal moon_fragment_decoded(symbol_id: String, lens_system: String)
signal cipher_progress_changed(decoded_count: int, total: int)
signal cipher_complete()

# ---------------------------------------------------------------- الحوار والقصة
signal dialogue_started(npc_id: String, dialogue_key: String)
signal dialogue_finished(npc_id: String, dialogue_key: String, choice: int)
signal story_flag_set(flag: String, value: Variant)
signal chapter_advanced(chapter: int)
signal lore_page_found(page_id: String)

# ---------------------------------------------------------------- المهام
signal quest_started(quest_id: String)
signal quest_objective_progress(quest_id: String, objective_id: String, progress: int)
signal quest_completed(quest_id: String, rewards: Dictionary)

# ---------------------------------------------------------------- العمق (الروغلايك)
signal depth_run_started(floor_index: int, seed: int)
signal depth_floor_generated(floor_index: int, room_count: int)
signal depth_floor_reached(floor_index: int)
signal depth_run_ended(result: String, summary: Dictionary) # escaped | died | retreated
signal boon_offered(boon_ids: Array)
signal boon_taken(boon_id: String)
signal weapon_changed(weapon_id: String)
signal enemy_defeated(enemy_id: String)
signal player_damaged(amount: int, hp_left: int)
signal player_healed(amount: int, hp_left: int)

# ---------------------------------------------------------------- المناطق
signal region_changed(region_id: String)
signal travel_blocked(region_id: String, reason: String)

# ---------------------------------------------------------------- عدسات اللغز والنهايات
signal milk_settled()
signal well_echo()
signal ending_choice_offered(endings: Array)
signal ending_chosen(ending_id: String)

# ---------------------------------------------------------------- الواجهة
signal ui_mode_requested(mode: String) # farm | depths | journal | menu | cutscene
signal notification(title: String, body: String, kind: String)
signal hint_displayed(hint_id: String, text: String)

# ---------------------------------------------------------------- الحفظ
signal game_saved(slot: int)
signal game_loaded(slot: int)
