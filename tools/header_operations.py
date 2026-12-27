# Names and numbers of engine operations (Warband Module System 1.171 and WSE2 SDK), read by WSE2 for game.name(...) in Lua.
call_script = 1
end_try = 3
try_end = 3
try_begin = 4
else_try_begin = 5
else_try = 5
try_for_range = 6
try_for_range_backwards = 7
try_for_parties = 11
try_for_agents = 12
try_for_prop_instances = 16
try_for_players = 17
store_script_param_1 = 21
store_script_param_2 = 22
store_script_param = 23
ge = 30
eq = 31
gt = 32
is_between = 33
entering_town = 36
map_free = 37
encountered_party_is_attacker = 39
conversation_screen_is_active = 42
in_meta_mission = 44
set_player_troop = 47
store_repeat_object = 50
get_operation_set_version = 55
set_physics_delta_time = 58
set_result_string = 60
is_camera_in_first_person = 61
set_camera_in_first_person = 62
game_key_get_mapped_key_name = 65
key_is_down = 70
key_clicked = 71
game_key_is_down = 72
game_key_clicked = 73
mouse_get_position = 75
omit_key_once = 77
clear_omitted_keys = 78
get_global_cloud_amount = 90
set_global_cloud_amount = 91
get_global_haze_amount = 92
set_global_haze_amount = 93
hero_can_join = 101
hero_can_join_as_prisoner = 102
party_can_join = 103
party_can_join_as_prisoner = 104
troops_can_join = 105
troops_can_join_as_prisoner = 106
party_can_join_party = 107
party_end_battle = 108
main_party_has_troop = 110
party_is_in_town = 130
party_is_in_any_town = 131
party_is_active = 132
player_has_item = 150
troop_has_item_equipped = 151
troop_is_mounted = 152
troop_is_guarantee_ranged = 153
troop_is_guarantee_horse = 154
check_quest_active = 200
check_quest_finished = 201
check_quest_succeeded = 202
check_quest_failed = 203
check_quest_concluded = 204
is_trial_version = 250
is_edit_mode_enabled = 255
options_get_damage_to_player = 260
options_set_damage_to_player = 261
options_get_damage_to_friends = 262
options_set_damage_to_friends = 263
options_get_combat_ai = 264
options_set_combat_ai = 265
options_get_campaign_ai = 266
options_set_campaign_ai = 267
options_get_combat_speed = 268
options_set_combat_speed = 269
options_get_battle_size = 270
options_set_battle_size = 271
profile_get_banner_id = 350
profile_set_banner_id = 351
get_achievement_stat = 370
set_achievement_stat = 371
unlock_achievement = 372
send_message_to_url = 380
multiplayer_send_message_to_server = 388
multiplayer_send_int_to_server = 389
multiplayer_send_2_int_to_server = 390
multiplayer_send_3_int_to_server = 391
multiplayer_send_4_int_to_server = 392
multiplayer_send_string_to_server = 393
multiplayer_send_message_to_player = 394
multiplayer_send_int_to_player = 395
multiplayer_send_2_int_to_player = 396
multiplayer_send_3_int_to_player = 397
multiplayer_send_4_int_to_player = 398
multiplayer_send_string_to_player = 399
get_max_players = 400
player_is_active = 401
player_get_team_no = 402
player_set_team_no = 403
player_get_troop_id = 404
player_set_troop_id = 405
player_get_agent_id = 406
player_get_gold = 407
player_set_gold = 408
player_spawn_new_agent = 409
player_add_spawn_item = 410
multiplayer_get_my_team = 411
multiplayer_get_my_troop = 412
multiplayer_set_my_troop = 413
multiplayer_get_my_gold = 414
multiplayer_get_my_player = 415
multiplayer_clear_scene = 416
multiplayer_is_server = 417
multiplayer_is_dedicated_server = 418
game_in_multiplayer_mode = 419
multiplayer_make_everyone_enemy = 420
player_control_agent = 421
player_get_item_id = 422
player_get_banner_id = 423
game_get_reduce_campaign_ai = 424
multiplayer_find_spawn_point = 425
set_spawn_effector_scene_prop_kind = 426
set_spawn_effector_scene_prop_id = 427
player_set_is_admin = 429
player_is_admin = 430
player_get_score = 431
player_set_score = 432
player_get_kill_count = 433
player_set_kill_count = 434
player_get_death_count = 435
player_set_death_count = 436
player_get_ping = 437
player_is_busy_with_menus = 438
player_get_is_muted = 439
player_set_is_muted = 440
player_get_unique_id = 441
player_get_gender = 442
team_get_bot_kill_count = 450
team_set_bot_kill_count = 451
team_get_bot_death_count = 452
team_set_bot_death_count = 453
team_get_kill_count = 454
team_get_score = 455
team_set_score = 456
team_set_faction = 457
team_get_faction = 458
player_save_picked_up_items_for_next_spawn = 459
player_get_value_of_original_items = 460
player_item_slot_is_picked_up = 461
kick_player = 465
ban_player = 466
save_ban_info_of_player = 467
ban_player_using_saved_ban_info = 468
start_multiplayer_mission = 470
server_add_message_to_log = 473
server_get_renaming_server_allowed = 475
server_get_changing_game_type_allowed = 476
server_get_combat_speed = 478
server_set_combat_speed = 479
server_get_friendly_fire = 480
server_set_friendly_fire = 481
server_get_control_block_dir = 482
server_set_control_block_dir = 483
server_set_password = 484
server_get_add_to_game_servers_list = 485
server_set_add_to_game_servers_list = 486
server_get_ghost_mode = 487
server_set_ghost_mode = 488
server_set_name = 489
server_get_max_num_players = 490
server_set_max_num_players = 491
server_set_welcome_message = 492
server_get_melee_friendly_fire = 493
server_set_melee_friendly_fire = 494
server_get_friendly_fire_damage_self_ratio = 495
server_set_friendly_fire_damage_self_ratio = 496
server_get_friendly_fire_damage_friend_ratio = 497
server_set_friendly_fire_damage_friend_ratio = 498
server_get_anti_cheat = 499
server_set_anti_cheat = 477
troop_set_slot = 500
party_set_slot = 501
faction_set_slot = 502
scene_set_slot = 503
party_template_set_slot = 504
agent_set_slot = 505
quest_set_slot = 506
item_set_slot = 507
player_set_slot = 508
team_set_slot = 509
scene_prop_set_slot = 510
troop_get_slot = 520
party_get_slot = 521
faction_get_slot = 522
scene_get_slot = 523
party_template_get_slot = 524
agent_get_slot = 525
quest_get_slot = 526
item_get_slot = 527
player_get_slot = 528
team_get_slot = 529
scene_prop_get_slot = 530
troop_slot_eq = 540
party_slot_eq = 541
faction_slot_eq = 542
scene_slot_eq = 543
party_template_slot_eq = 544
agent_slot_eq = 545
quest_slot_eq = 546
item_slot_eq = 547
player_slot_eq = 548
team_slot_eq = 549
scene_prop_slot_eq = 550
troop_slot_ge = 560
party_slot_ge = 561
faction_slot_ge = 562
scene_slot_ge = 563
party_template_slot_ge = 564
agent_slot_ge = 565
quest_slot_ge = 566
item_slot_ge = 567
player_slot_ge = 568
team_slot_ge = 569
scene_prop_slot_ge = 570
play_sound_at_position = 599
play_sound = 600
play_track = 601
play_cue_track = 602
music_set_situation = 603
music_set_culture = 604
stop_all_sounds = 609
store_last_sound_channel = 615
stop_sound_channel = 616
copy_position = 700
init_position = 701
get_trigger_object_position = 702
get_angle_between_positions = 705
position_has_line_of_sight_to_position = 707
get_distance_between_positions = 710
get_distance_between_positions_in_meters = 711
get_sq_distance_between_positions = 712
get_sq_distance_between_positions_in_meters = 713
position_is_behind_position = 714
get_sq_distance_between_position_heights = 715
position_transform_position_to_parent = 716
position_transform_position_to_local = 717
position_copy_rotation = 718
position_copy_origin = 719
position_move_x = 720
position_move_y = 721
position_move_z = 722
position_rotate_x = 723
position_rotate_y = 724
position_rotate_z = 725
position_get_x = 726
position_get_y = 727
position_get_z = 728
position_set_x = 729
position_set_y = 730
position_set_z = 731
position_get_scale_x = 735
position_get_scale_y = 736
position_get_scale_z = 737
position_rotate_x_floating = 738
position_rotate_y_floating = 739
position_rotate_z_floating = 734
position_get_rotation_around_z = 740
position_normalize_origin = 741
position_get_rotation_around_x = 742
position_get_rotation_around_y = 743
position_set_scale_x = 744
position_set_scale_y = 745
position_set_scale_z = 746
position_get_screen_projection = 750
mouse_get_world_projection = 751
position_set_z_to_ground_level = 791
position_get_distance_to_terrain = 792
position_get_distance_to_ground_level = 793
start_presentation = 900
start_background_presentation = 901
presentation_set_duration = 902
is_presentation_active = 903
create_text_overlay = 910
create_mesh_overlay = 911
create_button_overlay = 912
create_image_button_overlay = 913
create_slider_overlay = 914
create_progress_overlay = 915
create_combo_button_overlay = 916
create_text_box_overlay = 917
create_check_box_overlay = 918
create_simple_text_box_overlay = 919
overlay_set_text = 920
overlay_set_color = 921
overlay_set_alpha = 922
overlay_set_hilight_color = 923
overlay_set_hilight_alpha = 924
overlay_set_size = 925
overlay_set_position = 926
overlay_set_val = 927
overlay_set_boundaries = 928
overlay_set_area_size = 929
overlay_set_mesh_rotation = 930
overlay_add_item = 931
overlay_animate_to_color = 932
overlay_animate_to_alpha = 933
overlay_animate_to_highlight_color = 934
overlay_animate_to_highlight_alpha = 935
overlay_animate_to_size = 936
overlay_animate_to_position = 937
create_image_button_overlay_with_tableau_material = 938
create_mesh_overlay_with_tableau_material = 939
create_game_button_overlay = 940
create_in_game_button_overlay = 941
create_number_box_overlay = 942
create_listbox_overlay = 943
create_mesh_overlay_with_item_id = 944
set_container_overlay = 945
overlay_get_position = 946
overlay_set_display = 947
create_combo_label_overlay = 948
overlay_obtain_focus = 949
overlay_set_tooltip = 950
overlay_set_container_overlay = 951
overlay_set_additional_render_height = 952
overlay_set_material = 956
show_object_details_overlay = 960
show_item_details = 970
close_item_details = 971
show_item_details_with_modifier = 972
context_menu_add_item = 980
auto_save = 985
allow_ironman = 988
get_average_game_difficulty = 990
get_level_boundary = 991
all_enemies_defeated = 1003
race_completed_by_player = 1004
num_active_teams_le = 1005
main_hero_fallen = 1006
finish_party_battle_mode = 1019
set_party_battle_mode = 1020
set_camera_follow_party = 1021
start_map_conversation = 1025
rest_for_hours = 1030
rest_for_hours_interactive = 1031
add_xp_to_troop = 1062
add_gold_as_xp = 1063
add_xp_as_reward = 1064
add_gold_to_party = 1070
set_party_creation_random_limits = 1080
troop_set_note_available = 1095
faction_set_note_available = 1096
party_set_note_available = 1097
quest_set_note_available = 1098
spawn_around_party = 1100
set_spawn_radius = 1103
display_debug_message = 1104
display_log_message = 1105
display_message = 1106
set_show_messages = 1107
add_troop_note_tableau_mesh = 1108
add_faction_note_tableau_mesh = 1109
add_party_note_tableau_mesh = 1110
add_quest_note_tableau_mesh = 1111
add_info_page_note_tableau_mesh = 1090
add_troop_note_from_dialog = 1114
add_faction_note_from_dialog = 1115
add_party_note_from_dialog = 1116
add_quest_note_from_dialog = 1112
add_info_page_note_from_dialog = 1091
add_troop_note_from_sreg = 1117
add_faction_note_from_sreg = 1118
add_party_note_from_sreg = 1119
add_quest_note_from_sreg = 1113
add_info_page_note_from_sreg = 1092
tutorial_box = 1120
dialog_box = 1120
question_box = 1121
tutorial_message = 1122
tutorial_message_set_position = 1123
tutorial_message_set_size = 1124
tutorial_message_set_center_justify = 1125
tutorial_message_set_background = 1126
set_tooltip_text = 1130
reset_price_rates = 1170
set_price_rate_for_item = 1171
set_price_rate_for_item_type = 1172
party_join = 1201
party_join_as_prisoner = 1202
troop_join = 1203
troop_join_as_prisoner = 1204
remove_member_from_party = 1210
remove_regular_prisoners = 1211
remove_troops_from_companions = 1215
remove_troops_from_prisoners = 1216
heal_party = 1225
disable_party = 1230
enable_party = 1231
remove_party = 1232
add_companion_party = 1233
add_troop_to_site = 1250
remove_troop_from_site = 1251
modify_visitors_at_site = 1261
reset_visitors = 1262
set_visitor = 1263
set_visitors = 1264
add_visitors_to_current_scene = 1265
scene_set_day_time = 1266
set_relation = 1270
faction_set_name = 1275
faction_set_color = 1276
faction_get_color = 1277
start_quest = 1280
complete_quest = 1281
succeed_quest = 1282
fail_quest = 1283
cancel_quest = 1284
set_quest_progression = 1285
conclude_quest = 1286
setup_quest_text = 1290
setup_quest_giver = 1291
start_encounter = 1300
leave_encounter = 1301
encounter_attack = 1302
select_enemy = 1303
set_passage_menu = 1304
auto_set_meta_mission_at_end_commited = 1305
end_current_battle = 1307
set_mercenary_source_party = 1320
set_merchandise_modifier_quality = 1490
set_merchandise_max_value = 1491
reset_item_probabilities = 1492
set_item_probability_in_merchandise = 1493
troop_set_name = 1501
troop_set_plural_name = 1502
troop_set_face_key_from_current_profile = 1503
troop_set_type = 1505
troop_get_type = 1506
troop_is_hero = 1507
troop_is_wounded = 1508
troop_set_auto_equip = 1509
troop_ensure_inventory_space = 1510
troop_sort_inventory = 1511
troop_add_merchandise = 1512
troop_add_merchandise_with_faction = 1513
troop_get_xp = 1515
troop_get_class = 1516
troop_set_class = 1517
troop_raise_attribute = 1520
troop_raise_skill = 1521
troop_raise_proficiency = 1522
troop_raise_proficiency_linear = 1523
troop_add_proficiency_points = 1525
troop_add_gold = 1528
troop_remove_gold = 1529
troop_add_item = 1530
troop_remove_item = 1531
troop_clear_inventory = 1532
troop_equip_items = 1533
troop_inventory_slot_set_item_amount = 1534
troop_inventory_slot_get_item_amount = 1537
troop_inventory_slot_get_item_max_amount = 1538
troop_add_items = 1535
troop_remove_items = 1536
troop_loot_troop = 1539
troop_get_inventory_capacity = 1540
troop_get_inventory_slot = 1541
troop_get_inventory_slot_modifier = 1542
troop_set_inventory_slot = 1543
troop_set_inventory_slot_modifier = 1544
troop_set_faction = 1550
troop_set_age = 1555
troop_set_health = 1560
troop_get_upgrade_troop = 1561
item_get_type = 1570
party_get_num_companions = 1601
party_get_num_prisoners = 1602
party_set_flags = 1603
party_set_marshall = 1604
party_set_extra_text = 1605
party_set_aggressiveness = 1606
party_set_courage = 1607
party_get_current_terrain = 1608
party_get_template_id = 1609
party_add_members = 1610
party_add_prisoners = 1611
party_add_leader = 1612
party_force_add_members = 1613
party_force_add_prisoners = 1614
party_remove_members = 1615
party_remove_prisoners = 1616
party_clear = 1617
party_wound_members = 1618
party_remove_members_wounded_first = 1619
party_set_faction = 1620
party_relocate_near_party = 1623
party_get_position = 1625
party_set_position = 1626
map_get_random_position_around_position = 1627
map_get_land_position_around_position = 1628
map_get_water_position_around_position = 1629
party_count_members_of_type = 1630
party_count_companions_of_type = 1631
party_count_prisoners_of_type = 1632
party_get_free_companions_capacity = 1633
party_get_free_prisoners_capacity = 1634
party_get_ai_initiative = 1638
party_set_ai_initiative = 1639
party_set_ai_behavior = 1640
party_set_ai_object = 1641
party_set_ai_target_position = 1642
party_set_ai_patrol_radius = 1643
party_ignore_player = 1644
party_set_bandit_attraction = 1645
party_get_helpfulness = 1646
party_set_helpfulness = 1647
party_set_ignore_with_player_party = 1648
party_get_ignore_with_player_party = 1649
party_get_num_companion_stacks = 1650
party_get_num_prisoner_stacks = 1651
party_stack_get_troop_id = 1652
party_stack_get_size = 1653
party_stack_get_num_wounded = 1654
party_stack_get_troop_dna = 1655
party_prisoner_stack_get_troop_id = 1656
party_prisoner_stack_get_size = 1657
party_prisoner_stack_get_troop_dna = 1658
party_attach_to_party = 1660
party_detach = 1661
party_collect_attachments_to_party = 1662
party_quick_attach_to_current_battle = 1663
party_get_cur_town = 1665
party_leave_cur_battle = 1666
party_set_next_battle_simulation_time = 1667
party_set_name = 1669
party_add_xp_to_stack = 1670
party_get_morale = 1671
party_set_morale = 1672
party_upgrade_with_xp = 1673
party_add_xp = 1674
party_add_template = 1675
party_set_icon = 1676
party_set_banner_icon = 1677
party_add_particle_system = 1678
party_clear_particle_systems = 1679
party_get_battle_opponent = 1680
party_get_icon = 1681
party_set_extra_icon = 1682
party_get_skill_level = 1685
agent_get_speed = 1689
get_battle_advantage = 1690
set_battle_advantage = 1691
agent_refill_wielded_shield_hit_points = 1692
agent_is_in_special_mode = 1693
party_get_attached_to = 1694
party_get_num_attached_parties = 1695
party_get_attached_party_with_rank = 1696
inflict_casualties_to_party_group = 1697
distribute_party_among_party_group = 1698
agent_is_routed = 1699
get_player_agent_no = 1700
get_player_agent_kill_count = 1701
agent_is_alive = 1702
agent_is_wounded = 1703
agent_is_human = 1704
get_player_agent_own_troop_kill_count = 1705
agent_is_ally = 1706
agent_is_non_player = 1707
agent_is_defender = 1708
agent_is_active = 1712
agent_get_look_position = 1709
agent_get_position = 1710
agent_set_position = 1711
agent_set_look_target_agent = 1713
agent_get_horse = 1714
agent_get_rider = 1715
agent_get_party_id = 1716
agent_get_entry_no = 1717
agent_get_troop_id = 1718
agent_get_item_id = 1719
store_agent_hit_points = 1720
agent_set_hit_points = 1721
agent_deliver_damage_to_agent = 1722
agent_get_kill_count = 1723
agent_get_player_id = 1724
agent_set_invulnerable_shield = 1725
agent_get_wielded_item = 1726
agent_get_ammo = 1727
agent_refill_ammo = 1728
agent_has_item_equipped = 1729
agent_set_scripted_destination = 1730
agent_get_scripted_destination = 1731
agent_force_rethink = 1732
agent_set_no_death_knock_down_only = 1733
agent_set_horse_speed_factor = 1734
agent_clear_scripted_mode = 1735
agent_set_speed_limit = 1736
agent_ai_set_always_attack_in_melee = 1737
agent_get_simple_behavior = 1738
agent_get_combat_state = 1739
agent_set_animation = 1740
agent_set_stand_animation = 1741
agent_set_walk_forward_animation = 1742
agent_set_animation_progress = 1743
agent_set_look_target_position = 1744
agent_set_attack_action = 1745
agent_set_defend_action = 1746
agent_set_wielded_item = 1747
agent_set_scripted_destination_no_attack = 1748
agent_fade_out = 1749
agent_play_sound = 1750
agent_start_running_away = 1751
agent_stop_running_away = 1752
agent_ai_set_aggressiveness = 1753
agent_set_kick_allowed = 1754
remove_agent = 1755
agent_get_attached_scene_prop = 1756
agent_set_attached_scene_prop = 1757
agent_set_attached_scene_prop_x = 1758
agent_set_attached_scene_prop_z = 1759
agent_get_time_elapsed_since_removed = 1760
agent_get_number_of_enemies_following = 1761
agent_set_no_dynamics = 1762
agent_get_attack_action = 1763
agent_get_defend_action = 1764
agent_get_group = 1765
agent_set_group = 1766
agent_get_action_dir = 1767
agent_get_animation = 1768
agent_is_in_parried_animation = 1769
agent_get_team = 1770
agent_set_team = 1771
agent_get_class = 1772
agent_get_division = 1773
agent_unequip_item = 1774
class_is_listening_order = 1775
agent_set_ammo = 1776
agent_add_offer_with_timeout = 1777
agent_check_offer_from_agent = 1778
agent_equip_item = 1779
entry_point_get_position = 1780
entry_point_set_position = 1781
entry_point_is_auto_generated = 1782
agent_set_division = 1783
team_get_hold_fire_order = 1784
team_get_movement_order = 1785
team_get_riding_order = 1786
team_get_weapon_usage_order = 1787
teams_are_enemies = 1788
team_give_order = 1790
team_set_order_position = 1791
team_get_leader = 1792
team_set_leader = 1793
team_get_order_position = 1794
team_set_order_listener = 1795
team_set_relation = 1796
close_order_menu = 1789
set_rain = 1797
set_fog_distance = 1798
get_scene_boundaries = 1799
scene_prop_enable_after_time = 1800
scene_prop_has_agent_on_it = 1801
agent_clear_relations_with_agents = 1802
agent_add_relation_with_agent = 1803
agent_get_item_slot = 1804
ai_mesh_face_group_show_hide = 1805
agent_is_alarmed = 1806
agent_set_is_alarmed = 1807
agent_stop_sound = 1808
agent_set_attached_scene_prop_y = 1809
scene_prop_get_num_instances = 1810
scene_prop_get_instance = 1811
scene_prop_get_visibility = 1812
scene_prop_set_visibility = 1813
scene_prop_set_hit_points = 1814
scene_prop_get_hit_points = 1815
scene_prop_get_max_hit_points = 1816
scene_prop_get_team = 1817
scene_prop_set_team = 1818
scene_prop_set_prune_time = 1819
scene_prop_set_cur_hit_points = 1820
scene_prop_fade_out = 1822
scene_prop_fade_in = 1823
agent_get_ammo_for_slot = 1825
agent_is_in_line_of_sight = 1826
agent_deliver_damage_to_agent_advanced = 1827
team_get_gap_distance = 1828
add_missile = 1829
scene_item_get_num_instances = 1830
scene_item_get_instance = 1831
scene_spawned_item_get_num_instances = 1832
scene_spawned_item_get_instance = 1833
scene_allows_mounted_units = 1834
class_set_name = 1837
prop_instance_is_valid = 1838
prop_instance_get_variation_id = 1840
prop_instance_get_variation_id_2 = 1841
prop_instance_get_position = 1850
prop_instance_get_starting_position = 1851
prop_instance_get_scale = 1852
prop_instance_get_scene_prop_kind = 1853
prop_instance_set_scale = 1854
prop_instance_set_position = 1855
prop_instance_animate_to_position = 1860
prop_instance_stop_animating = 1861
prop_instance_is_animating = 1862
prop_instance_get_animation_target_position = 1863
prop_instance_enable_physics = 1864
prop_instance_rotate_to_position = 1865
prop_instance_initialize_rotation_angles = 1866
prop_instance_refill_hit_points = 1870
prop_instance_dynamics_set_properties = 1871
prop_instance_dynamics_set_velocity = 1872
prop_instance_dynamics_set_omega = 1873
prop_instance_dynamics_apply_impulse = 1874
prop_instance_receive_damage = 1877
prop_instance_intersects_with_prop_instance = 1880
prop_instance_play_sound = 1881
prop_instance_stop_sound = 1882
prop_instance_clear_attached_missiles = 1885
prop_instance_add_particle_system = 1886
prop_instance_stop_all_particle_systems = 1887
replace_prop_instance = 1889
replace_scene_props = 1890
replace_scene_items_with_scene_props = 1891
cast_ray = 1900
set_mission_result = 1906
finish_mission = 1907
jump_to_scene = 1910
set_jump_mission = 1911
set_jump_entry = 1912
start_mission_conversation = 1920
add_reinforcements_to_entry = 1930
mission_enable_talk = 1935
mission_disable_talk = 1936
mission_tpl_entry_set_override_flags = 1940
mission_tpl_entry_clear_override_items = 1941
mission_tpl_entry_add_override_item = 1942
mission_tpl_are_all_agents_spawned = 1943
set_current_color = 1950
set_position_delta = 1955
add_point_light = 1960
add_point_light_to_entity = 1961
particle_system_add_new = 1965
particle_system_emit = 1968
particle_system_burst = 1969
set_spawn_position = 1970
spawn_item = 1971
spawn_agent = 1972
spawn_horse = 1973
spawn_scene_prop = 1974
particle_system_burst_no_sync = 1975
spawn_item_without_refill = 1976
agent_get_item_cur_ammo = 1977
cur_item_add_mesh = 1964
cur_item_set_material = 1978
cur_tableau_add_tableau_mesh = 1980
cur_item_set_tableau_material = 1981
cur_scene_prop_set_tableau_material = 1982
cur_map_icon_set_tableau_material = 1983
cur_tableau_render_as_alpha_mask = 1984
cur_tableau_set_background_color = 1985
cur_agent_set_banner_tableau_material = 1986
cur_tableau_set_ambient_light = 1987
cur_tableau_set_camera_position = 1988
cur_tableau_set_camera_parameters = 1989
cur_tableau_add_point_light = 1990
cur_tableau_add_sun_light = 1991
cur_tableau_add_mesh = 1992
cur_tableau_add_mesh_with_vertex_color = 1993
cur_tableau_add_map_icon = 1994
cur_tableau_add_troop = 1995
cur_tableau_add_horse = 1996
cur_tableau_set_override_flags = 1997
cur_tableau_clear_override_items = 1998
cur_tableau_add_override_item = 1999
cur_tableau_add_mesh_with_scale_and_vertex_color = 2000
mission_cam_set_mode = 2001
mission_get_time_speed = 2002
mission_set_time_speed = 2003
mission_time_speed_move_to_value = 2004
mission_set_duel_mode = 2006
mission_cam_set_screen_color = 2008
mission_cam_animate_to_screen_color = 2009
mission_cam_get_position = 2010
mission_cam_set_position = 2011
mission_cam_animate_to_position = 2012
mission_cam_get_aperture = 2013
mission_cam_set_aperture = 2014
mission_cam_animate_to_aperture = 2015
mission_cam_animate_to_position_and_aperture = 2016
mission_cam_set_target_agent = 2017
mission_cam_clear_target_agent = 2018
mission_cam_set_animation = 2019
talk_info_show = 2020
talk_info_set_relation_bar = 2021
talk_info_set_line = 2022
set_background_mesh = 2031
set_game_menu_tableau_mesh = 2032
change_screen_return = 2040
change_screen_loot = 2041
change_screen_trade = 2042
change_screen_exchange_members = 2043
change_screen_trade_prisoners = 2044
change_screen_buy_mercenaries = 2045
change_screen_view_character = 2046
change_screen_training = 2047
change_screen_mission = 2048
change_screen_map_conversation = 2049
change_screen_exchange_with_party = 2050
change_screen_equip_other = 2051
change_screen_map = 2052
change_screen_notes = 2053
change_screen_quit = 2055
change_screen_give_members = 2056
change_screen_controls = 2057
change_screen_options = 2058
jump_to_menu = 2060
disable_menu_option = 2061
agent_get_damage_modifier = 2065
agent_get_accuracy_modifier = 2066
agent_get_speed_modifier = 2067
agent_get_reload_speed_modifier = 2068
agent_get_use_speed_modifier = 2069
store_trigger_param = 2070
store_trigger_param_1 = 2071
store_trigger_param_2 = 2072
store_trigger_param_3 = 2073
set_trigger_result = 2075
agent_get_bone_position = 2076
agent_ai_set_interact_with_player = 2077
agent_ai_get_look_target = 2080
agent_ai_get_move_target = 2081
agent_ai_get_behavior_target = 2082
agent_ai_set_can_crouch = 2083
agent_set_max_hit_points = 2090
agent_set_damage_modifier = 2091
agent_set_accuracy_modifier = 2092
agent_set_speed_modifier = 2093
agent_set_reload_speed_modifier = 2094
agent_set_use_speed_modifier = 2095
agent_set_visibility = 2096
agent_get_crouch_mode = 2097
agent_set_crouch_mode = 2098
agent_set_ranged_damage_modifier = 2099
val_lshift = 2100
val_rshift = 2101
val_add = 2105
val_sub = 2106
val_mul = 2107
val_div = 2108
val_mod = 2109
val_min = 2110
val_max = 2111
val_clamp = 2112
val_abs = 2113
val_or = 2114
val_and = 2115
store_or = 2116
store_and = 2117
store_mod = 2119
store_add = 2120
store_sub = 2121
store_mul = 2122
store_div = 2123
set_fixed_point_multiplier = 2124
store_sqrt = 2125
store_pow = 2126
store_sin = 2127
store_cos = 2128
store_tan = 2129
convert_to_fixed_point = 2130
convert_from_fixed_point = 2131
assign = 2133
shuffle_range = 2134
store_random = 2135
store_random_in_range = 2136
store_asin = 2140
store_acos = 2141
store_atan = 2142
store_atan2 = 2143
store_troop_gold = 2149
store_num_free_stacks = 2154
store_num_free_prisoner_stacks = 2155
store_party_size = 2156
store_party_size_wo_prisoners = 2157
store_troop_kind_count = 2158
store_num_regular_prisoners = 2159
store_troop_count_companions = 2160
store_troop_count_prisoners = 2161
store_item_kind_count = 2165
store_free_inventory_capacity = 2167
store_skill_level = 2170
store_character_level = 2171
store_attribute_level = 2172
store_troop_faction = 2173
store_faction_of_troop = 2173
store_troop_health = 2175
store_proficiency_level = 2176
store_relation = 2190
set_conversation_speaker_troop = 2197
set_conversation_speaker_agent = 2198
store_conversation_agent = 2199
store_conversation_troop = 2200
store_partner_faction = 2201
store_encountered_party = 2202
store_encountered_party2 = 2203
store_faction_of_party = 2204
set_encountered_party = 2205
store_current_scene = 2211
store_zoom_amount = 2220
set_zoom_amount = 2221
is_zoom_disabled = 2222
store_item_value = 2230
store_troop_value = 2231
store_partner_quest = 2240
store_random_quest_in_range = 2250
store_random_troop_to_raise = 2251
store_random_troop_to_capture = 2252
store_random_party_in_range = 2254
store01_random_parties_in_range = 2255
store_random_horse = 2257
store_random_equipment = 2258
store_random_armor = 2259
store_quest_number = 2261
store_quest_item = 2262
store_quest_troop = 2263
store_current_hours = 2270
store_time_of_day = 2271
store_current_day = 2272
is_currently_night = 2273
store_distance_to_party_from_party = 2281
get_party_ai_behavior = 2290
get_party_ai_object = 2291
party_get_ai_target_position = 2292
get_party_ai_current_behavior = 2293
get_party_ai_current_object = 2294
store_num_parties_created = 2300
store_num_parties_destroyed = 2301
store_num_parties_destroyed_by_player = 2302
store_num_parties_of_template = 2310
store_random_party_of_template = 2311
str_is_empty = 2318
str_clear = 2319
str_store_string = 2320
str_store_string_reg = 2321
str_store_troop_name = 2322
str_store_troop_name_plural = 2323
str_store_troop_name_by_count = 2324
str_store_item_name = 2325
str_store_item_name_plural = 2326
str_store_item_name_by_count = 2327
str_store_party_name = 2330
str_store_agent_name = 2332
str_store_faction_name = 2335
str_store_quest_name = 2336
str_store_info_page_name = 2337
str_store_date = 2340
str_store_troop_name_link = 2341
str_store_party_name_link = 2342
str_store_faction_name_link = 2343
str_store_quest_name_link = 2344
str_store_info_page_name_link = 2345
str_store_class_name = 2346
str_store_player_username = 2350
str_store_server_password = 2351
str_store_server_name = 2352
str_store_welcome_message = 2353
str_encode_url = 2355
store_remaining_team_no = 2360
store_mission_timer_a_msec = 2365
store_mission_timer_b_msec = 2366
store_mission_timer_c_msec = 2367
store_mission_timer_a = 2370
store_mission_timer_b = 2371
store_mission_timer_c = 2372
reset_mission_timer_a = 2375
reset_mission_timer_b = 2376
reset_mission_timer_c = 2377
set_cheer_at_no_enemy = 2379
store_enemy_count = 2380
store_friend_count = 2381
store_ally_count = 2382
store_defender_count = 2383
store_attacker_count = 2384
store_normalized_team_count = 2385
set_postfx = 2386
set_river_shader_to_mud = 2387
show_troop_details = 2388
set_skybox = 2389
set_startup_sun_light = 2390
set_startup_ambient_light = 2391
set_startup_ground_ambient_light = 2392
rebuild_shadow_map = 2393
get_startup_sun_light = 2394
get_startup_ambient_light = 2395
get_startup_ground_ambient_light = 2396
set_shader_param_int = 2400
set_shader_param_float = 2401
set_shader_param_float4 = 2402
set_shader_param_float4x4 = 2403
prop_instance_deform_to_time = 2610
prop_instance_deform_in_range = 2611
prop_instance_deform_in_cycle_loop = 2612
prop_instance_get_current_deform_progress = 2615
prop_instance_get_current_deform_frame = 2616
prop_instance_set_material = 2617
agent_ai_get_num_cached_enemies = 2670
agent_ai_get_cached_enemy = 2671
item_get_weight = 2700
item_get_value = 2701
item_get_difficulty = 2702
item_get_head_armor = 2703
item_get_body_armor = 2704
item_get_leg_armor = 2705
item_get_hit_points = 2706
item_get_weapon_length = 2707
item_get_speed_rating = 2708
item_get_missile_speed = 2709
item_get_max_ammo = 2710
item_get_accuracy = 2711
item_get_shield_height = 2712
item_get_horse_scale = 2713
item_get_horse_speed = 2714
item_get_horse_maneuver = 2715
item_get_food_quality = 2716
item_get_abundance = 2717
item_get_thrust_damage = 2718
item_get_thrust_damage_type = 2719
item_get_swing_damage = 2720
item_get_swing_damage_type = 2721
item_get_horse_charge_damage = 2722
item_has_property = 2723
item_has_capability = 2724
item_has_modifier = 2725
item_has_faction = 2726
str_store_player_face_keys = 2747
player_set_face_keys = 2748
str_store_troop_face_keys = 2750
troop_set_face_keys = 2751
face_keys_get_hair = 2752
face_keys_set_hair = 2753
face_keys_get_beard = 2754
face_keys_set_beard = 2755
face_keys_get_face_texture = 2756
face_keys_set_face_texture = 2757
face_keys_get_hair_texture = 2758
face_keys_set_hair_texture = 2759
face_keys_get_hair_color = 2760
face_keys_set_hair_color = 2761
face_keys_get_age = 2762
face_keys_set_age = 2763
face_keys_get_skin_color = 2764
face_keys_set_skin_color = 2765
face_keys_get_morph_key = 2766
face_keys_set_morph_key = 2767
break_loop = 8
continue_loop = 9
try_for_dict_keys = 18
is_vanilla_warband = 1004
val_shr = 2800
store_shr = 2801
val_lshr = 2802
store_lshr = 2803
val_shl = 2804
store_shl = 2805
val_xor = 2806
store_xor = 2807
val_not = 2808
store_not = 2809
player_set_skin = 2900
player_stop_controlling_agent = 2901
player_set_banner_id = 2902
player_set_username = 2903
player_temp_ban = 2904
player_get_wse2_version = 2905
player_get_party_id = 2906
player_set_party_id = 2907
player_get_anticheat_stat = 2908
player_anticheat_report = 2909
register_get = 3000
register_set = 3001
store_wse_version = 3002
item_slot_gt = 3003
party_template_slot_gt = 3004
troop_slot_gt = 3005
faction_slot_gt = 3006
quest_slot_gt = 3007
scene_slot_gt = 3008
party_slot_gt = 3009
player_slot_gt = 3010
team_slot_gt = 3011
agent_slot_gt = 3012
scene_prop_slot_gt = 3013
store_current_trigger = 3014
return_values = 3015
store_num_return_values = 3016
store_return_value = 3017
set_forced_lod = 3018
send_message_to_url_advanced = 3019
mtsrand = 3020
mtrand = 3021
get_time = 3022
order_flag_is_active = 3023
play_bink_file = 3024
process_advanced_url_messages = 3025
sleep_ms = 3026
timer_reset = 3027
timer_get_elapsed_time = 3028
shell_open_url = 3029
set_main_party = 3030
get_main_party = 3031
make_screenshot = 3032
send_post_message_to_url_advanced = 3033
set_random_seed = 3034
store_application_time = 3035
is_party_skill = 3036
get_campaign_time = 3037
set_campaign_time = 3038
get_mouse_map_coordinates = 3039
profiler_start = 3040
profiler_stop = 3041
profiler_is_recording = 3042
profiler_mark = 3043
conversation_screen_auto_update_choice = 3044
show_hud = 3045
game_key_get_key = 3100
key_released = 3101
game_key_released = 3102
game_key_set_disabled = 3103
game_key_is_disabled = 3104
dict_create = 3200
dict_free = 3201
dict_load_file = 3202
dict_load_dict = 3203
dict_save = 3204
dict_clear = 3205
dict_is_empty = 3206
dict_has_key = 3207
dict_get_size = 3208
dict_delete_file = 3209
dict_get_str = 3210
dict_get_int = 3211
dict_set_str = 3212
dict_set_int = 3213
dict_get_key_by_iterator = 3214
dict_get_pos = 3215
dict_set_pos = 3216
dict_load_file_json = 3217
dict_save_json = 3218
dict_from_url_encoded_json = 3219
dict_to_url_encoded_json = 3220
dict_erase = 3221
dict_delete_file_json = 3222
agent_get_item_modifier = 3300
agent_get_item_slot_modifier = 3301
agent_get_animation_progress = 3302
agent_get_dna = 3303
agent_get_ground_scene_prop = 3304
agent_set_item_slot_ammo = 3305
agent_get_item_slot_hit_points = 3306
agent_set_item_slot_hit_points = 3307
agent_get_wielded_item_slot_no = 3308
agent_get_scale = 3309
agent_set_forced_lod = 3310
agent_get_item_slot_flags = 3311
agent_ai_get_move_target_position = 3312
agent_set_horse = 3313
agent_ai_set_simple_behavior = 3314
agent_accelerate = 3315
agent_set_item_slot_modifier = 3316
agent_body_meta_mesh_set_vertex_keys_time_point = 3317
agent_body_meta_mesh_set_visibility = 3318
agent_set_personal_animation = 3319
agent_get_personal_animation = 3320
agent_set_default_animations = 3321
agent_cancel_current_animation = 3322
agent_get_ranged_damage_modifier = 3323
agent_add_stun = 3324
agent_body_meta_mesh_deform_in_range = 3325
agent_body_meta_mesh_deform_in_cycle_loop = 3326
agent_body_meta_mesh_get_current_deform_progress = 3327
agent_body_meta_mesh_get_current_deform_frame = 3328
agent_set_footstep_sound = 3329
agent_get_horse_rotation_velocity = 3330
agent_get_current_vertical_speed = 3331
agent_set_current_vertical_speed = 3332
agent_get_position_in_group = 3333
agent_get_current_ai_mesh_face_group = 3334
agent_set_time_speed_multiplier = 3335
agent_get_time_speed_multiplier = 3336
agent_kick = 3337
agent_set_dropped_items_prune_time = 3338
agent_set_missile_items_prune_time = 3339
agent_set_action_speed_modifier = 3340
agent_get_action_speed_modifier = 3341
agent_set_left_hand_weapon_collision = 3342
agent_ai_set_can_weapon_switch = 3343
agent_ai_set_can_fight = 3344
agent_fade_out_advanced = 3345
agent_fade_in_advanced = 3346
agent_set_voice_sound = 3347
agent_set_enable_tilt = 3348
agent_set_rider_rotation_angles = 3349
agent_get_rider_rotation_angles = 3350
agent_set_default_rider_rotation_angles = 3351
agent_ai_set_can_aim = 3352
agent_set_can_multihit = 3353
agent_has_multihit = 3354
agent_set_crush_through = 3355
agent_get_crush_through = 3356
agent_set_trigger_disabled = 3357
agent_is_trigger_disabled = 3358
agent_set_can_piercing = 3359
agent_has_piercing = 3360
agent_set_bone_rotation = 3361
agent_clear_bone_rotations = 3362
agent_add_view_rotation = 3363
multiplayer_send_chat_message_to_player = 3400
multiplayer_send_composite_message_to_player = 3401
multiplayer_send_composite_message_to_server = 3402
multiplayer_get_cur_profile = 3403
multiplayer_get_num_profiles = 3404
multiplayer_message_init = 3405
multiplayer_message_put_string = 3406
multiplayer_message_put_int = 3407
multiplayer_message_put_position = 3408
multiplayer_message_put_coordinate = 3409
multiplayer_cur_message_get_string = 3410
multiplayer_cur_message_get_int = 3411
multiplayer_cur_message_get_position = 3412
multiplayer_cur_message_get_coordinate = 3413
multiplayer_cur_profile_get_skin = 3414
multiplayer_connect_to_server = 3415
multiplayer_is_campaign = 3416
server_set_password_admin = 3500
server_set_password_private = 3501
server_map_rotation_get_count = 3502
server_map_rotation_get_index = 3503
server_map_rotation_set_index = 3504
server_map_rotation_get_map = 3505
server_map_rotation_add_map = 3506
server_map_rotation_remove_map = 3507
server_get_horse_friendly_fire = 3508
server_set_horse_friendly_fire = 3509
server_get_show_crosshair = 3510
server_set_show_crosshair = 3511
get_server_option_at_connect = 3512
server_set_password_rcon = 3513
execute_server_console_command = 3514
add_anonymous_player = 3515
remove_anonymous_player = 3516
clear_anonymous_players = 3517
server_set_ghost_mode_advanced = 3518
server_set_anticheat_option = 3519
server_get_anticheat_option = 3520
store_cur_mission_template_no = 3600
set_show_use_tooltip = 3601
set_ally_collision_threshold = 3602
particle_system_remove = 3603
get_spectated_agent_no = 3604
prop_instance_set_forced_lod = 3605
prop_instance_set_variation_id = 3606
prop_instance_set_variation_id_2 = 3607
stop_time = 3608
missile_get_path_point_position = 3609
get_water_level = 3610
missile_remove_on_hit = 3611
missile_is_valid = 3612
missile_get_cur_position = 3613
set_prop_collision_threshold = 3614
get_camera_position = 3615
prop_instance_remove_particle_system = 3616
prop_instance_remove_light = 3617
prop_instance_get_sound_progress = 3618
set_horse_friendly_fire = 3619
cast_ray_agents = 3620
ai_mesh_face_group_translate = 3621
set_show_crosshair = 3622
shift_entry_point = 3623
missile_remove = 3624
scene_prop_remove = 3625
troop_get_skill_points = 3700
troop_set_skill_points = 3701
troop_get_attribute_points = 3702
troop_set_attribute_points = 3703
troop_get_proficiency_points = 3704
troop_set_proficiency_points = 3705
troop_has_flag = 3706
troop_set_skill = 3707
troop_set_attribute = 3708
troop_set_proficiency = 3709
item_set_thrust_damage = 3800
item_set_thrust_damage_type = 3801
item_set_swing_damage = 3802
item_set_swing_damage_type = 3803
item_set_head_armor = 3804
item_set_body_armor = 3805
item_set_leg_armor = 3806
item_set_speed_rating = 3807
item_set_missile_speed = 3808
item_set_horse_blood_particles = 3809
item_set_horse_blood_color = 3810
cur_item_mesh_set_color = 3811
cur_item_add_mesh_with_material = 3812
item_set_horse_skeleton_model = 3813
party_stack_get_experience = 3900
party_stack_get_num_upgradeable = 3901
party_has_flag = 3902
party_heal_members = 3903
party_switch_stacks = 3904
party_stack_upgrade = 3905
party_stack_set_num_upgradeable = 3906
party_get_banner_icon = 3907
party_get_extra_icon = 3908
party_get_player_id = 3909
party_is_non_player = 3910
party_get_current_terrain_variant = 3911
position_get_vector_to_position = 4100
position_align_to_ground = 4101
position_get_length = 4102
get_dot_product_of_positions = 4103
get_cross_product_of_positions = 4104
str_equals = 4200
str_contains = 4201
str_starts_with = 4202
str_ends_with = 4203
str_is_alpha = 4204
str_is_digit = 4205
str_is_whitespace = 4206
str_length = 4207
str_index_of = 4208
str_last_index_of = 4209
str_get_char = 4210
str_to_num = 4211
str_compare = 4212
str_split = 4213
str_sort = 4214
str_store_lower = 4215
str_store_upper = 4216
str_store_trim = 4217
str_store_replace = 4218
str_store_md5 = 4219
str_store_substring = 4220
str_store_reverse = 4221
str_store_join = 4222
str_store_replace_spaces_with_underscores = 4223
str_store_replace_underscores_with_spaces = 4224
str_store_multiplayer_profile_name = 4225
str_store_module_setting = 4226
str_store_server_password_admin = 4227
str_store_server_password_private = 4228
str_store_overlay_text = 4229
str_store_player_ip = 4230
str_store_game_variable = 4231
str_store_skill_name = 4232
str_store_float = 4233
str_sanitize = 4234
str_store_item_id = 4235
str_is_integer = 4236
str_store_multiplayer_profile_face_keys = 4237
str_store_server_password_rcon = 4238
str_store_item_mesh_name = 4239
str_regex_match = 4240
str_regex_search = 4241
str_regex_get_matches = 4242
str_store_regex_replace = 4243
str_decode_url = 4244
str_store_skill_desc = 4245
str_store_savegame_md5 = 4246
options_get_verbose_casualties = 4300
options_set_verbose_casualties = 4301
options_get_cheat_mode = 4302
options_set_cheat_mode = 4303
options_get_realistic_headshots = 4304
options_set_realistic_headshots = 4305
fld = 4400
fld_str = 4401
fld_pos_x = 4402
fld_pos_y = 4403
fld_pos_z = 4404
fst = 4405
fcpy = 4406
feq = 4407
fgt = 4408
flt = 4409
fge = 4410
fle = 4411
fsub = 4412
fmul = 4413
fdiv = 4414
fmin = 4415
fmax = 4416
fclamp = 4417
fsqrt = 4418
fabs = 4419
fceil = 4420
ffloor = 4421
fexp = 4422
fpow = 4423
fln = 4424
flog = 4425
fmod = 4426
fsin = 4427
fcos = 4428
ftan = 4429
fsinh = 4430
fcosh = 4431
ftanh = 4432
fasin = 4433
facos = 4434
fatan = 4435
fatan2 = 4436
feval = 4437
fadd = 4438
scene_set_flags = 4500
scene_set_water_level = 4501
scene_set_bounds = 4502
scene_set_outer_terrain = 4503
scene_set_terrain_seed = 4504
scene_set_river_seed = 4505
scene_set_flora_seed = 4506
scene_set_deep_water = 4507
scene_set_place_river = 4508
scene_set_disable_grass = 4509
scene_set_valley_size = 4510
scene_set_hill_height = 4511
scene_set_ruggedness = 4512
scene_set_vegetation = 4513
scene_set_size = 4514
scene_set_region_type = 4515
scene_set_region_detail = 4516
scene_set_region_variant = 4517
scene_set_height_fog = 4518
scene_set_water_waves = 4519
scene_set_flora_wind = 4520
scene_rebake_sky_cube = 4521
scene_set_weather_direction = 4522
edit_mode_get_num_selected_prop_instances = 4600
edit_mode_get_selected_prop_instance = 4601
edit_mode_select_prop_instance = 4602
edit_mode_deselect_prop_instance = 4603
edit_mode_get_highlighted_prop_instance = 4604
edit_mode_set_highlighted_prop_instance = 4605
edit_mode_set_enabled = 4606
edit_mode_in_edit_objects_mode = 4607
edit_mode_get_mode = 4608
edit_mode_window_open = 4609
update_material = 4700
reload_item_kinds = 4701
reload_troops = 4702
reload_parties = 4703
menu_create_new = 4800
menu_add_item = 4801
menu_clear_items = 4802
menu_clear_generated = 4803
overlay_get_val = 4900
presentation_activate = 4901
overlay_button_set_type = 4902
overlay_get_scroll_pos = 4903
overlay_set_scroll_pos = 4904
overlay_enable = 4905
overlay_item_set_text = 4906
start_conversation_presentation = 4907
array_create = 5000
array_free = 5001
array_copy = 5002
array_save_file = 5003
array_load_file = 5004
array_delete_file = 5005
array_set_val = 5006
array_set_val_all = 5007
array_get_val = 5008
array_push = 5009
array_pop = 5010
array_resize_dim = 5011
array_get_dim_size = 5012
array_get_dim_count = 5013
array_get_type_id = 5014
array_sort = 5015
array_sort_custom = 5016
array_eq = 5017
array_neq = 5018
array_gt = 5019
array_ge = 5020
array_lt = 5021
array_le = 5022
lua_get_top = 5100
lua_set_top = 5101
lua_insert = 5102
lua_remove = 5103
lua_pop = 5104
lua_to_int = 5105
lua_to_str = 5106
lua_to_pos = 5107
lua_push_int = 5108
lua_push_str = 5109
lua_push_pos = 5110
lua_get_type = 5111
lua_call = 5112
lua_triggerCallback = 5113
lua_test = 5114
skin_set_blood_color = 5200
skeleton_model_set_bone_body_section = 5201
skeleton_model_clean_body_sections = 5202

lhs_operations = [
	try_for_range,
	try_for_range_backwards,
	try_for_parties,
	try_for_agents,
	try_for_prop_instances,
	try_for_players,
	store_script_param_1,
	store_script_param_2,
	store_script_param,
	store_repeat_object,
	get_operation_set_version,
	get_global_cloud_amount,
	get_global_haze_amount,
	options_get_damage_to_player,
	options_get_damage_to_friends,
	options_get_combat_ai,
	options_get_campaign_ai,
	options_get_combat_speed,
	options_get_battle_size,
	profile_get_banner_id,
	get_achievement_stat,
	get_max_players,
	player_get_team_no,
	player_get_troop_id,
	player_get_agent_id,
	player_get_gold,
	multiplayer_get_my_team,
	multiplayer_get_my_troop,
	multiplayer_get_my_gold,
	multiplayer_get_my_player,
	player_get_score,
	player_get_kill_count,
	player_get_death_count,
	player_get_ping,
	player_get_is_muted,
	player_get_unique_id,
	player_get_gender,
	player_get_item_id,
	player_get_banner_id,
	game_get_reduce_campaign_ai,
	multiplayer_find_spawn_point,
	team_get_bot_kill_count,
	team_get_bot_death_count,
	team_get_kill_count,
	team_get_score,
	team_get_faction,
	player_get_value_of_original_items,
	server_get_renaming_server_allowed,
	server_get_changing_game_type_allowed,
	server_get_friendly_fire,
	server_get_control_block_dir,
	server_get_combat_speed,
	server_get_add_to_game_servers_list,
	server_get_ghost_mode,
	server_get_max_num_players,
	server_get_melee_friendly_fire,
	server_get_friendly_fire_damage_self_ratio,
	server_get_friendly_fire_damage_friend_ratio,
	server_get_anti_cheat,
	troop_get_slot,
	party_get_slot,
	faction_get_slot,
	scene_get_slot,
	party_template_get_slot,
	agent_get_slot,
	quest_get_slot,
	item_get_slot,
	player_get_slot,
	team_get_slot,
	scene_prop_get_slot,
	store_last_sound_channel,
	get_angle_between_positions,
	get_distance_between_positions,
	get_distance_between_positions_in_meters,
	get_sq_distance_between_positions,
	get_sq_distance_between_positions_in_meters,
	get_sq_distance_between_position_heights,
	position_get_x,
	position_get_y,
	position_get_z,
	position_get_scale_x,
	position_get_scale_y,
	position_get_scale_z,
	position_get_rotation_around_z,
	position_normalize_origin,
	position_get_rotation_around_x,
	position_get_rotation_around_y,
	position_get_distance_to_terrain,
	position_get_distance_to_ground_level,
	create_text_overlay,
	create_mesh_overlay,
	create_button_overlay,
	create_image_button_overlay,
	create_slider_overlay,
	create_progress_overlay,
	create_combo_button_overlay,
	create_text_box_overlay,
	create_check_box_overlay,
	create_simple_text_box_overlay,
	create_image_button_overlay_with_tableau_material,
	create_mesh_overlay_with_tableau_material,
	create_game_button_overlay,
	create_in_game_button_overlay,
	create_number_box_overlay,
	create_listbox_overlay,
	create_mesh_overlay_with_item_id,
	overlay_get_position,
	create_combo_label_overlay,
	get_average_game_difficulty,
	get_level_boundary,
	faction_get_color,
	troop_get_type,
	troop_get_xp,
	troop_get_class,
	troop_inventory_slot_get_item_amount,
	troop_inventory_slot_get_item_max_amount,
	troop_get_inventory_capacity,
	troop_get_inventory_slot,
	troop_get_inventory_slot_modifier,
	troop_get_upgrade_troop,
	item_get_type,
	item_get_missile_speed,
	party_get_num_companions,
	party_get_num_prisoners,
	party_get_current_terrain,
	party_get_template_id,
	party_count_members_of_type,
	party_count_companions_of_type,
	party_count_prisoners_of_type,
	party_get_free_companions_capacity,
	party_get_free_prisoners_capacity,
	party_get_helpfulness,
	party_get_ignore_with_player_party,
	party_get_ai_initiative,
	party_get_num_companion_stacks,
	party_get_num_prisoner_stacks,
	party_stack_get_troop_id,
	party_stack_get_size,
	party_stack_get_num_wounded,
	party_stack_get_troop_dna,
	party_prisoner_stack_get_troop_id,
	party_prisoner_stack_get_size,
	party_prisoner_stack_get_troop_dna,
	party_get_cur_town,
	party_get_morale,
	party_get_battle_opponent,
	party_get_icon,
	party_get_skill_level,
	get_battle_advantage,
	party_get_attached_to,
	party_get_num_attached_parties,
	party_get_attached_party_with_rank,
	get_player_agent_no,
	get_player_agent_kill_count,
	get_player_agent_own_troop_kill_count,
	agent_get_horse,
	agent_get_rider,
	agent_get_party_id,
	agent_get_entry_no,
	agent_get_troop_id,
	agent_get_item_id,
	store_agent_hit_points,
	agent_get_kill_count,
	agent_get_player_id,
	agent_get_wielded_item,
	agent_get_ammo,
	agent_get_simple_behavior,
	agent_get_combat_state,
	agent_get_attached_scene_prop,
	agent_get_time_elapsed_since_removed,
	agent_get_number_of_enemies_following,
	agent_get_attack_action,
	agent_get_defend_action,
	agent_get_group,
	agent_get_action_dir,
	agent_get_animation,
	agent_get_team,
	agent_get_class,
	agent_get_division,
	team_get_hold_fire_order,
	team_get_movement_order,
	team_get_riding_order,
	team_get_weapon_usage_order,
	team_get_leader,
	agent_get_item_slot,
	scene_prop_get_num_instances,
	scene_prop_get_instance,
	scene_prop_get_visibility,
	scene_prop_get_hit_points,
	scene_prop_get_max_hit_points,
	scene_prop_get_team,
	agent_get_ammo_for_slot,
	agent_deliver_damage_to_agent_advanced,
	team_get_gap_distance,
	scene_item_get_num_instances,
	scene_item_get_instance,
	scene_spawned_item_get_num_instances,
	scene_spawned_item_get_instance,
	prop_instance_get_variation_id,
	prop_instance_get_variation_id_2,
	prop_instance_get_position,
	prop_instance_get_starting_position,
	prop_instance_get_scale,
	prop_instance_get_scene_prop_kind,
	prop_instance_is_animating,
	prop_instance_get_animation_target_position,
	cast_ray,
	agent_get_item_cur_ammo,
	mission_get_time_speed,
	mission_cam_get_aperture,
	agent_get_damage_modifier,
	agent_get_accuracy_modifier,
	agent_get_speed_modifier,
	agent_get_reload_speed_modifier,
	agent_get_use_speed_modifier,
	store_trigger_param,
	store_trigger_param_1,
	store_trigger_param_2,
	store_trigger_param_3,
	agent_ai_get_look_target,
	agent_ai_get_move_target,
	agent_ai_get_behavior_target,
	agent_get_crouch_mode,
	store_or,
	store_and,
	store_mod,
	store_add,
	store_sub,
	store_mul,
	store_div,
	store_sqrt,
	store_pow,
	store_sin,
	store_cos,
	store_tan,
	assign,
	store_random,
	store_random_in_range,
	store_asin,
	store_acos,
	store_atan,
	store_atan2,
	store_troop_gold,
	store_num_free_stacks,
	store_num_free_prisoner_stacks,
	store_party_size,
	store_party_size_wo_prisoners,
	store_troop_kind_count,
	store_num_regular_prisoners,
	store_troop_count_companions,
	store_troop_count_prisoners,
	store_item_kind_count,
	store_free_inventory_capacity,
	store_skill_level,
	store_character_level,
	store_attribute_level,
	store_troop_faction,
	store_troop_health,
	store_proficiency_level,
	store_relation,
	store_conversation_agent,
	store_conversation_troop,
	store_partner_faction,
	store_encountered_party,
	store_encountered_party2,
	store_faction_of_party,
	store_current_scene,
	store_zoom_amount,
	store_item_value,
	store_troop_value,
	store_partner_quest,
	store_random_quest_in_range,
	store_random_troop_to_raise,
	store_random_troop_to_capture,
	store_random_party_in_range,
	store_random_horse,
	store_random_equipment,
	store_random_armor,
	store_quest_number,
	store_quest_item,
	store_quest_troop,
	store_current_hours,
	store_time_of_day,
	store_current_day,
	store_distance_to_party_from_party,
	get_party_ai_behavior,
	get_party_ai_object,
	get_party_ai_current_behavior,
	get_party_ai_current_object,
	store_num_parties_created,
	store_num_parties_destroyed,
	store_num_parties_destroyed_by_player,
	store_num_parties_of_template,
	store_random_party_of_template,
	store_remaining_team_no,
	store_mission_timer_a_msec,
	store_mission_timer_b_msec,
	store_mission_timer_c_msec,
	store_mission_timer_a,
	store_mission_timer_b,
	store_mission_timer_c,
	store_enemy_count,
	store_friend_count,
	store_ally_count,
	store_defender_count,
	store_attacker_count,
	store_normalized_team_count,
	prop_instance_get_current_deform_progress,
	prop_instance_get_current_deform_frame,
	agent_ai_get_num_cached_enemies,
	agent_ai_get_cached_enemy,
	item_get_weight,
	item_get_value,
	item_get_difficulty,
	item_get_head_armor,
	item_get_body_armor,
	item_get_leg_armor,
	item_get_hit_points,
	item_get_weapon_length,
	item_get_speed_rating,
	item_get_max_ammo,
	item_get_accuracy,
	item_get_shield_height,
	item_get_horse_scale,
	item_get_horse_speed,
	item_get_horse_maneuver,
	item_get_food_quality,
	item_get_abundance,
	item_get_thrust_damage,
	item_get_thrust_damage_type,
	item_get_swing_damage,
	item_get_swing_damage_type,
	item_get_horse_charge_damage,
	get_startup_sun_light,
	get_startup_ambient_light,
	get_startup_ground_ambient_light,
	face_keys_get_hair,
	face_keys_get_beard,
	face_keys_get_face_texture,
	face_keys_get_hair_texture,
	face_keys_get_hair_color,
	face_keys_get_age,
	face_keys_get_skin_color,
	face_keys_get_morph_key,
	val_shr,
	store_shr,
	val_lshr,
	store_lshr,
	val_shl,
	store_shl,
	val_xor,
	store_xor,
	val_not,
	store_not,
	player_get_wse2_version,
	player_get_party_id,
	player_get_anticheat_stat,
	register_get,
	store_wse_version,
	store_current_trigger,
	store_num_return_values,
	store_return_value,
	mtrand,
	get_time,
	timer_get_elapsed_time,
	get_main_party,
	store_application_time,
	get_campaign_time,
	game_key_get_key,
	dict_create,
	dict_get_size,
	dict_get_int,
	agent_get_item_modifier,
	agent_get_item_slot_modifier,
	agent_get_animation_progress,
	agent_get_dna,
	agent_get_ground_scene_prop,
	agent_get_item_slot_hit_points,
	agent_get_wielded_item_slot_no,
	agent_get_scale,
	agent_get_item_slot_flags,
	agent_get_personal_animation,
	agent_get_ranged_damage_modifier,
	agent_body_meta_mesh_get_current_deform_progress,
	agent_body_meta_mesh_get_current_deform_frame,
	agent_get_horse_rotation_velocity,
	agent_get_current_vertical_speed,
	agent_get_current_ai_mesh_face_group,
	agent_get_time_speed_multiplier,
	agent_get_action_speed_modifier,
	agent_get_rider_rotation_angles,
	agent_get_crush_through,
	multiplayer_get_cur_profile,
	multiplayer_get_num_profiles,
	multiplayer_cur_message_get_int,
	multiplayer_cur_profile_get_skin,
	server_map_rotation_get_count,
	server_map_rotation_get_index,
	server_map_rotation_get_map,
	server_get_horse_friendly_fire,
	server_get_show_crosshair,
	get_server_option_at_connect,
	server_get_anticheat_option,
	store_cur_mission_template_no,
	get_spectated_agent_no,
	get_water_level,
	prop_instance_get_sound_progress,
	cast_ray_agents,
	troop_get_skill_points,
	troop_get_attribute_points,
	troop_get_proficiency_points,
	party_stack_get_experience,
	party_stack_get_num_upgradeable,
	party_get_banner_icon,
	party_get_extra_icon,
	party_get_player_id,
	party_get_current_terrain_variant,
	position_get_vector_to_position,
	position_get_length,
	get_dot_product_of_positions,
	str_length,
	str_index_of,
	str_last_index_of,
	str_get_char,
	str_to_num,
	str_compare,
	str_split,
	str_regex_get_matches,
	options_get_verbose_casualties,
	options_get_cheat_mode,
	options_get_realistic_headshots,
	fst,
	edit_mode_get_num_selected_prop_instances,
	edit_mode_get_selected_prop_instance,
	edit_mode_get_highlighted_prop_instance,
	edit_mode_get_mode,
	menu_create_new,
	overlay_get_val,
	overlay_get_scroll_pos,
	array_create,
	array_copy,
	array_load_file,
	array_get_val,
	array_pop,
	array_get_dim_size,
	array_get_dim_count,
	array_get_type_id,
	lua_get_top,
	lua_to_int,
	lua_get_type,
]

global_lhs_operations = [
	val_lshift,
	val_rshift,
	val_add,
	val_sub,
	val_mul,
	val_div,
	val_max,
	val_min,
	val_mod,
]

can_fail_operations = [
	ge,
	eq,
	gt,
	is_between,
	entering_town,
	map_free,
	encountered_party_is_attacker,
	conversation_screen_is_active,
	in_meta_mission,
	troop_is_hero,
	troop_is_wounded,
	key_is_down,
	key_clicked,
	game_key_is_down,
	game_key_clicked,
	hero_can_join,
	hero_can_join_as_prisoner,
	party_can_join,
	party_can_join_as_prisoner,
	troops_can_join,
	troops_can_join_as_prisoner,
	party_can_join_party,
	main_party_has_troop,
	party_is_in_town,
	party_is_in_any_town,
	party_is_active,
	player_has_item,
	troop_has_item_equipped,
	troop_is_mounted,
	troop_is_guarantee_ranged,
	troop_is_guarantee_horse,
	player_is_active,
	multiplayer_is_server,
	multiplayer_is_dedicated_server,
	game_in_multiplayer_mode,
	player_is_admin,
	player_is_busy_with_menus,
	player_item_slot_is_picked_up,
	check_quest_active,
	check_quest_finished,
	check_quest_succeeded,
	check_quest_failed,
	check_quest_concluded,
	is_trial_version,
	is_edit_mode_enabled,
	troop_slot_eq,
	party_slot_eq,
	faction_slot_eq,
	scene_slot_eq,
	party_template_slot_eq,
	agent_slot_eq,
	quest_slot_eq,
	item_slot_eq,
	player_slot_eq,
	team_slot_eq,
	scene_prop_slot_eq,
	troop_slot_ge,
	party_slot_ge,
	faction_slot_ge,
	scene_slot_ge,
	party_template_slot_ge,
	agent_slot_ge,
	quest_slot_ge,
	item_slot_ge,
	player_slot_ge,
	team_slot_ge,
	scene_prop_slot_ge,
	position_has_line_of_sight_to_position,
	position_is_behind_position,
	is_presentation_active,
	all_enemies_defeated,
	race_completed_by_player,
	num_active_teams_le,
	main_hero_fallen,
	teams_are_enemies,
	agent_is_alive,
	agent_is_wounded,
	agent_is_human,
	agent_is_ally,
	agent_is_non_player,
	agent_is_defender,
	agent_is_active,
	agent_is_routed,
	agent_is_in_special_mode,
	agent_is_in_parried_animation,
	class_is_listening_order,
	agent_check_offer_from_agent,
	entry_point_is_auto_generated,
	scene_prop_has_agent_on_it,
	agent_is_alarmed,
	agent_is_in_line_of_sight,
	scene_prop_get_instance,
	scene_item_get_instance,
	scene_allows_mounted_units,
	prop_instance_is_valid,
	cast_ray,
	prop_instance_intersects_with_prop_instance,
	agent_has_item_equipped,
	map_get_land_position_around_position,
	map_get_water_position_around_position,
	mission_tpl_are_all_agents_spawned,
	is_zoom_disabled,
	is_currently_night,
	store_random_party_of_template,
	str_is_empty,
	item_has_property,
	item_has_capability,
	item_has_modifier,
	item_has_faction,
	is_vanilla_warband,
	item_slot_gt,
	party_template_slot_gt,
	troop_slot_gt,
	faction_slot_gt,
	quest_slot_gt,
	scene_slot_gt,
	party_slot_gt,
	player_slot_gt,
	team_slot_gt,
	agent_slot_gt,
	scene_prop_slot_gt,
	order_flag_is_active,
	is_party_skill,
	profiler_is_recording,
	key_released,
	game_key_released,
	game_key_is_disabled,
	dict_is_empty,
	dict_has_key,
	agent_has_multihit,
	agent_is_trigger_disabled,
	agent_has_piercing,
	multiplayer_is_campaign,
	missile_is_valid,
	cast_ray_agents,
	troop_has_flag,
	party_has_flag,
	party_is_non_player,
	str_equals,
	str_contains,
	str_starts_with,
	str_ends_with,
	str_is_alpha,
	str_is_digit,
	str_is_whitespace,
	str_is_integer,
	str_regex_match,
	str_regex_search,
	feq,
	fgt,
	flt,
	fge,
	fle,
	edit_mode_in_edit_objects_mode,
	edit_mode_window_open,
	presentation_activate,
	array_eq,
	array_neq,
	array_gt,
	array_ge,
	array_lt,
	array_le,
	lua_call,
	lua_triggerCallback,
	lua_test,
]
