@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"
call _find_godot.bat
if not defined GODOT_CONSOLE (
  echo Could not find the Godot 4.7.2 executables.
  echo Copy them into this folder or the folder above it, then run this again.
  pause
  exit /b 1
)
set "OUT=%~dp0test_results"
if exist "%OUT%" rmdir /s /q "%OUT%"
mkdir "%OUT%"
set /a PASSED=0
set /a FAILED=0

echo MiniVerse automated checks. Your real save data is never touched:
echo each test runs with its own throw-away user-data folder.
echo.
echo [1/4] Importing project resources (first run can take a minute)...
"%GODOT_CONSOLE%" --headless --path . --import > "%OUT%\import.log" 2>&1
findstr /C:"Parse Error" /C:"SCRIPT ERROR" /C:"Failed to load" "%OUT%\import.log" >nul && (
  echo   IMPORT PROBLEMS FOUND - see test_results\import.log
  set /a FAILED+=1
) || echo   import log clean

echo [2/4] Save, progression and reward tests...
call :run_test save_safety        save_safety_test.gd          phase_21_save_sandbox      ""
call :run_test progression        progression_test.gd          phase_33_10_sandbox        ""
call :run_test reward_integration reward_integration_test.gd   phase_33_11_sandbox        ""
call :run_test duplicate_result   duplicate_result_test.gd     phase_33_11_1_sandbox      ""
call :run_test forge_master       forge_master_test.gd         phase_34_forge_sandbox     ""
call :run_test level_data         level_data_test.gd           phase_22_data_sandbox      ""
call :run_test level_progression  level_progression_test.gd    phase_22_levels_sandbox    ""
call :run_test forge_levels       forge_levels_test.gd         phase_23_forge_sandbox     ""
call :run_test reaction_levels    reaction_levels_test.gd      phase_24_reaction_sandbox  ""
call :run_test merge_levels       merge_levels_test.gd         phase_25_merge_sandbox     ""
call :run_test stack_levels       stack_levels_test.gd         phase_26_stack_sandbox     ""
call :run_test sort_levels        sort_levels_test.gd          phase_27_sort_sandbox      ""
call :run_test snake_levels       snake_levels_test.gd         phase_28_snake_sandbox     ""
call :run_test dots_levels        dots_levels_test.gd          phase_29_dots_sandbox      ""
call :run_test hopper_levels      hopper_levels_test.gd        phase_30_hopper_sandbox    ""
call :run_test rhythm_levels     rhythm_levels_test.gd        phase_31_rhythm_sandbox    ""
call :run_test dodge_levels      dodge_levels_test.gd         phase_32_dodge_sandbox     ""
call :run_test slide_levels      slide_levels_test.gd         phase_33_slide_sandbox     ""
call :run_test fruit_levels      fruit_levels_test.gd         phase_34_fruit_sandbox     ""
call :run_test bubble_levels     bubble_levels_test.gd        phase_35_bubble_sandbox    ""
call :run_test runner_levels     runner_levels_test.gd        phase_36_runner_sandbox    ""
call :run_test gems_levels       gems_levels_test.gd          phase_37_gems_sandbox      ""
call :run_test home_screen       home_screen_test.gd          phase_39_home_sandbox      ""
call :run_test library_screen    library_screen_test.gd       phase_40_library_sandbox   ""
call :run_test shop_screen       shop_screen_test.gd          phase_41_shop_sandbox      ""
call :run_test profile_screen    profile_screen_test.gd       phase_42_profile_sandbox   ""
call :run_test settings_screen   settings_screen_test.gd      phase_43_settings_sandbox  ""
call :run_test earn_screen       earn_screen_test.gd         phase_44_earn_sandbox      ""
call :run_test frames_screen     frames_screen_test.gd       phase_45_frames_sandbox    ""
call :run_test profile_pages     profile_pages_test.gd       phase_46_profile_sandbox   ""
call :run_test results_screen   results_screen_test.gd     phase_47_results_sandbox   ""
call :run_test monetization     monetization_test.gd        phase_59_monetization_sandbox ""
call :run_test phase_59_2      phase_59_2_test.gd          phase_59_2_sandbox       ""
call :run_test phase_59_3      phase_59_3_test.gd          phase_59_3_sandbox       ""
call :run_test phase_59_4      phase_59_4_test.gd          phase_59_4_sandbox       ""
call :run_test phase_59_5      phase_59_5_test.gd          phase_59_5_sandbox       ""
call :run_test phase_59_6      phase_59_6_test.gd          phase_59_6_sandbox       ""
call :run_test phase_59_7      phase_59_7_test.gd          phase_59_7_sandbox       ""
call :run_test phase_59_8      phase_59_8_test.gd          phase_59_8_sandbox       ""
call :run_test phase_59_9      phase_59_9_test.gd          phase_59_9_sandbox       ""
call :run_test phase_60      phase_60_test.gd          phase_60_sandbox       ""
call :run_test phase_61      phase_61_test.gd          phase_61_sandbox       ""
call :run_test phase_61_1      phase_61_1_test.gd          phase_61_1_sandbox       ""
call :run_test phase_62      phase_62_test.gd          phase_62_sandbox       ""
call :run_test phase_63      phase_63_test.gd          phase_63_sandbox       ""
call :run_test phase_63_1      phase_63_1_test.gd          phase_63_1_sandbox       ""
call :run_test phase_64      phase_64_test.gd          phase_64_sandbox       ""
call :run_test phase_65      phase_65_test.gd          phase_65_sandbox       ""
call :run_test phase_65_1    phase_65_1_test.gd        phase_65_1_sandbox     ""
call :run_test phase_65_2    phase_65_2_test.gd        phase_65_2_sandbox     ""
call :run_test phase_66      phase_66_test.gd          phase_66_sandbox       ""
call :run_test phase_67      phase_67_test.gd          phase_67_sandbox       ""
call :run_test phase_68      phase_68_test.gd          phase_68_sandbox       ""
call :run_test phase_69      phase_69_test.gd          phase_69_sandbox       ""
call :run_test phase_70      phase_70_test.gd          phase_70_sandbox       ""
call :run_test phase_71      phase_71_test.gd          phase_71_sandbox       ""
call :run_test phase_72      phase_72_test.gd          phase_72_sandbox       ""
call :run_test phase_72_1    phase_72_1_test.gd        phase_72_1_sandbox     ""
call :run_test phase_72_2    phase_72_2_test.gd        phase_72_2_sandbox     ""
call :run_test phase_72_3    phase_72_3_test.gd        phase_72_3_sandbox     ""
call :run_test phase_73      phase_73_test.gd          phase_73_sandbox       ""
call :run_test phase_73_1    phase_73_1_test.gd        phase_73_1_sandbox     ""
call :run_test phase_73_2    phase_73_2_test.gd        phase_73_2_sandbox     ""
call :run_test phase_74      phase_74_test.gd          phase_74_sandbox       ""
call :run_test phase_74_1    phase_74_1_test.gd        phase_74_1_sandbox     ""
call :run_test phase_74_2    phase_74_2_test.gd        phase_74_2_sandbox     ""
call :run_test phase_75      phase_75_test.gd          phase_75_sandbox       ""
call :run_test phase_75_1    phase_75_1_test.gd        phase_75_1_sandbox     ""
call :run_test hud_screen       hud_screen_test.gd         phase_48_hud_sandbox       ""
call :run_test tutorial_screen tutorial_screen_test.gd    phase_52_tutorial_sandbox  ""
call :run_test pulse_game      newgame_test.gd           phase_49_pulse_sandbox   "--game=pulse"
call :run_test clock_game      newgame_test.gd           phase_49_clock_sandbox   "--game=clock"
call :run_test lights_game     newgame_test.gd           phase_49_lights_sandbox   "--game=lights"
call :run_test pipes_game      newgame_test.gd           phase_49_pipes_sandbox   "--game=pipes"
call :run_test slicer_game     newgame_test.gd           phase_50_slicer_sandbox   "--game=slicer"
call :run_test echo_game       newgame_test.gd           phase_50_echo_sandbox     "--game=echo"
call :run_test flood_game      newgame_test.gd           phase_50_flood_sandbox    "--game=flood"
call :run_test glide_game      newgame_test.gd           phase_50_glide_sandbox    "--game=glide"
call :run_test mender_game     newgame_test.gd           phase_51_mender_sandbox   "--game=mender"
call :run_test lift_game     newgame_test.gd           phase_51_lift_sandbox   "--game=lift"
call :run_test sorter_game     newgame_test.gd           phase_51_sorter_sandbox   "--game=sorter"
call :run_test flash_game     newgame_test.gd           phase_51_flash_sandbox   "--game=flash"
call :run_test swap_game     newgame_test.gd           phase_52_swap_sandbox   "--game=swap"
call :run_test mirror_game     newgame_test.gd           phase_52_mirror_sandbox   "--game=mirror"
call :run_test runes_game     newgame_test.gd           phase_52_runes_sandbox   "--game=runes"
call :run_test trail_game     newgame_test.gd           phase_52_trail_sandbox   "--game=trail"
call :run_test blocks_game    newgame_test.gd           phase_53_blocks_sandbox  "--game=blocks"
call :run_test orbit_game     newgame_test.gd           phase_53_orbit_sandbox   "--game=orbit"
call :run_test cove_game      newgame_test.gd           phase_53_cove_sandbox    "--game=cove"
call :run_test golf_game      newgame_test.gd           phase_53_golf_sandbox    "--game=golf"
call :run_test bricks_game    newgame_test.gd           phase_54_bricks_sandbox  "--game=bricks"
call :run_test sprites_game   newgame_test.gd           phase_54_sprites_sandbox "--game=sprites"
call :run_test rally_game     newgame_test.gd           phase_54_rally_sandbox   "--game=rally"
call :run_test guard_game     newgame_test.gd           phase_54_guard_sandbox   "--game=guard"
call :run_test maze_game     newgame_test.gd           phase_55_maze_sandbox     "--game=maze"
call :run_test herd_game     newgame_test.gd           phase_55_herd_sandbox     "--game=herd"
call :run_test lane_game     newgame_test.gd           phase_55_lane_sandbox     "--game=lane"
call :run_test bumper_game   newgame_test.gd           phase_55_bumper_sandbox   "--game=bumper"
call :run_test claw_game   newgame_test.gd           phase_56_claw_sandbox    "--game=claw"
call :run_test pyramid_game  newgame_test.gd           phase_57_pyramid_sandbox  "--game=pyramid"
call :run_test blend_game    newgame_test.gd           phase_57_blend_sandbox    "--game=blend"
call :run_test bridges_game  newgame_test.gd           phase_57_bridges_sandbox  "--game=bridges"
call :run_test dice_game     newgame_test.gd           phase_57_dice_sandbox     "--game=dice"
call :run_test newgames_main    newgames_main_test.gd      phase_49_main_sandbox      ""

echo [3/4] Launching every game at levels 1, 5 and 20...
for %%G in (fast merge stack memory whack sort snake dots hopper rhythm dodge slide fruit bubble runner gems forge pulse clock lights pipes slicer echo flood glide mender lift sorter flash swap mirror runes trail blocks orbit cove golf bricks sprites rally guard maze herd lane bumper claw pyramid blend bridges dice) do (
  for %%L in (1 5 20) do (
    call :run_test smoke_%%G_L%%L smoke_test.gd smoke_sandbox_%%G "--game=%%G --level=%%L"
  )
)

for %%L in (11 25 35 45 50) do (
  call :run_test smoke_memory_L%%L smoke_test.gd smoke_sandbox_memory "--game=memory --level=%%L"
  call :run_test smoke_forge_L%%L smoke_test.gd smoke_sandbox_forge "--game=forge --level=%%L"
  call :run_test smoke_fast_L%%L smoke_test.gd smoke_sandbox_fast "--game=fast --level=%%L"
  call :run_test smoke_whack_L%%L smoke_test.gd smoke_sandbox_whack "--game=whack --level=%%L"
  call :run_test smoke_merge_L%%L smoke_test.gd smoke_sandbox_merge "--game=merge --level=%%L"
  call :run_test smoke_stack_L%%L smoke_test.gd smoke_sandbox_stack "--game=stack --level=%%L"
  call :run_test smoke_sort_L%%L smoke_test.gd smoke_sandbox_sort "--game=sort --level=%%L"
  call :run_test smoke_snake_L%%L smoke_test.gd smoke_sandbox_snake "--game=snake --level=%%L"
  call :run_test smoke_dots_L%%L smoke_test.gd smoke_sandbox_dots "--game=dots --level=%%L"
  call :run_test smoke_hopper_L%%L smoke_test.gd smoke_sandbox_hopper "--game=hopper --level=%%L"
  call :run_test smoke_rhythm_L%%L smoke_test.gd smoke_sandbox_rhythm "--game=rhythm --level=%%L"
  call :run_test smoke_dodge_L%%L smoke_test.gd smoke_sandbox_dodge "--game=dodge --level=%%L"
  call :run_test smoke_slide_L%%L smoke_test.gd smoke_sandbox_slide "--game=slide --level=%%L"
  call :run_test smoke_fruit_L%%L smoke_test.gd smoke_sandbox_fruit "--game=fruit --level=%%L"
  call :run_test smoke_bubble_L%%L smoke_test.gd smoke_sandbox_bubble "--game=bubble --level=%%L"
  call :run_test smoke_runner_L%%L smoke_test.gd smoke_sandbox_runner "--game=runner --level=%%L"
  call :run_test smoke_gems_L%%L smoke_test.gd smoke_sandbox_gems "--game=gems --level=%%L"
  call :run_test smoke_pulse_L%%L smoke_test.gd smoke_sandbox_pulse "--game=pulse --level=%%L"
  call :run_test smoke_clock_L%%L smoke_test.gd smoke_sandbox_clock "--game=clock --level=%%L"
  call :run_test smoke_lights_L%%L smoke_test.gd smoke_sandbox_lights "--game=lights --level=%%L"
  call :run_test smoke_pipes_L%%L smoke_test.gd smoke_sandbox_pipes "--game=pipes --level=%%L"
  call :run_test smoke_slicer_L%%L smoke_test.gd smoke_sandbox_slicer "--game=slicer --level=%%L"
  call :run_test smoke_echo_L%%L smoke_test.gd smoke_sandbox_echo "--game=echo --level=%%L"
  call :run_test smoke_flood_L%%L smoke_test.gd smoke_sandbox_flood "--game=flood --level=%%L"
  call :run_test smoke_glide_L%%L smoke_test.gd smoke_sandbox_glide "--game=glide --level=%%L"
  call :run_test smoke_mender_L%%L smoke_test.gd smoke_sandbox_mender "--game=mender --level=%%L"
  call :run_test smoke_lift_L%%L smoke_test.gd smoke_sandbox_lift "--game=lift --level=%%L"
  call :run_test smoke_sorter_L%%L smoke_test.gd smoke_sandbox_sorter "--game=sorter --level=%%L"
  call :run_test smoke_flash_L%%L smoke_test.gd smoke_sandbox_flash "--game=flash --level=%%L"
  call :run_test smoke_swap_L%%L smoke_test.gd smoke_sandbox_swap "--game=swap --level=%%L"
  call :run_test smoke_mirror_L%%L smoke_test.gd smoke_sandbox_mirror "--game=mirror --level=%%L"
  call :run_test smoke_runes_L%%L smoke_test.gd smoke_sandbox_runes "--game=runes --level=%%L"
  call :run_test smoke_trail_L%%L smoke_test.gd smoke_sandbox_trail "--game=trail --level=%%L"
  call :run_test smoke_blocks_L%%L smoke_test.gd smoke_sandbox_blocks "--game=blocks --level=%%L"
  call :run_test smoke_orbit_L%%L smoke_test.gd smoke_sandbox_orbit "--game=orbit --level=%%L"
  call :run_test smoke_cove_L%%L smoke_test.gd smoke_sandbox_cove "--game=cove --level=%%L"
  call :run_test smoke_golf_L%%L smoke_test.gd smoke_sandbox_golf "--game=golf --level=%%L"
  call :run_test smoke_bricks_L%%L smoke_test.gd smoke_sandbox_bricks "--game=bricks --level=%%L"
  call :run_test smoke_sprites_L%%L smoke_test.gd smoke_sandbox_sprites "--game=sprites --level=%%L"
  call :run_test smoke_rally_L%%L smoke_test.gd smoke_sandbox_rally "--game=rally --level=%%L"
  call :run_test smoke_guard_L%%L smoke_test.gd smoke_sandbox_guard "--game=guard --level=%%L"
  call :run_test smoke_maze_L%%L smoke_test.gd smoke_sandbox_maze "--game=maze --level=%%L"
  call :run_test smoke_herd_L%%L smoke_test.gd smoke_sandbox_herd "--game=herd --level=%%L"
  call :run_test smoke_lane_L%%L smoke_test.gd smoke_sandbox_lane "--game=lane --level=%%L"
  call :run_test smoke_bumper_L%%L smoke_test.gd smoke_sandbox_bumper "--game=bumper --level=%%L"
  call :run_test smoke_claw_L%%L smoke_test.gd smoke_sandbox_claw "--game=claw --level=%%L"
  call :run_test smoke_pyramid_L%%L smoke_test.gd smoke_sandbox_pyramid "--game=pyramid --level=%%L"
  call :run_test smoke_blend_L%%L smoke_test.gd smoke_sandbox_blend "--game=blend --level=%%L"
  call :run_test smoke_bridges_L%%L smoke_test.gd smoke_sandbox_bridges "--game=bridges --level=%%L"
  call :run_test smoke_dice_L%%L smoke_test.gd smoke_sandbox_dice "--game=dice --level=%%L"
)

echo [4/4] Gameplay probes for every game at level 3...
for %%G in (fast merge stack memory whack sort snake dots hopper rhythm dodge slide fruit bubble runner gems forge pulse clock lights pipes slicer echo flood glide mender lift sorter flash swap mirror runes trail blocks orbit cove golf bricks sprites rally guard maze herd lane bumper claw pyramid blend bridges dice) do (
  call :run_test probe_%%G gameplay_test.gd probe_sandbox_%%G "--game=%%G --level=3"
)

echo.
echo ===== RESULT: !PASSED! passed, !FAILED! failed =====
echo Logs are in test_results\ . If anything failed, send me the failing .log file.
> "%OUT%\summary.txt" echo !PASSED! passed, !FAILED! failed
pause
exit /b !FAILED!

:run_test
rem %1 name  %2 script  %3 sandbox folder name  %4 extra args (quoted)
setlocal
set "NAME=%~1"
set "SCRIPT=%~2"
set "SANDBOX=%~3"
set "ARGS=%~4"
set "APPDATA=%TEMP%\miniverse_qa\%SANDBOX%\appdata"
if exist "%TEMP%\miniverse_qa\%SANDBOX%" rmdir /s /q "%TEMP%\miniverse_qa\%SANDBOX%"
mkdir "%APPDATA%" >nul 2>&1
if defined ARGS (
  "%GODOT_CONSOLE%" --headless --path . --script res://tests/%SCRIPT% -- %ARGS% > "%OUT%\%NAME%.log" 2>&1
) else (
  "%GODOT_CONSOLE%" --headless --path . --script res://tests/%SCRIPT% > "%OUT%\%NAME%.log" 2>&1
)
set "RC=!errorlevel!"
set "BAD=0"
if not "!RC!"=="0" set "BAD=1"
findstr /C:"QA_FAIL" /C:"SCRIPT ERROR" /C:"Parse Error" "%OUT%\%NAME%.log" >nul && set "BAD=1"
endlocal & set "LAST_BAD=%BAD%" & set "LAST_NAME=%NAME%"
if "%LAST_BAD%"=="1" (
  echo   FAIL  %LAST_NAME%
  set /a FAILED+=1
) else (
  echo   pass  %LAST_NAME%
  set /a PASSED+=1
)
exit /b 0
