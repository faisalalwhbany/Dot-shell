hl.curve("softAcDecel", { type = "bezier", points = { {0.26, 0.26}, {0.15, 1} } })
hl.curve("stiffSpring", { type = "spring", mass = 1, stiffness = 500, dampening = 40 })
hl.curve("snappySpring", { type = "spring", mass = 1, stiffness = 260, dampening = 22 })
hl.curve("gentleSpring", { type = "spring", mass = 1, stiffness = 120, dampening = 20 })
hl.curve("bouncySpring", { type = "spring", mass = 1, stiffness = 300, dampening = 10 })
hl.curve("m3eFastSpatial", { type = "bezier", points = { {0.42, 1.67}, {0.21, 0.9} } })
hl.curve("m3eDefaultSpatial", { type = "bezier", points = { {0.38, 1.21}, {0.22, 1} } })
hl.curve("m3eSlowSpatial", { type = "bezier", points = { {0.39, 1.29}, {0.35, 0.98} } })
hl.curve("m3eFastEffects", { type = "bezier", points = { {0.31, 0.94}, {0.34, 1} } })
hl.curve("m3eDefaultEffects", { type = "bezier", points = { {0.34, 0.8}, {0.34, 1} } })
hl.curve("m3eSlowEffects", { type = "bezier", points = { {0.34, 0.88}, {0.34, 1} } })
hl.curve("easeOutQuint", { type = "bezier", points = { {0.23, 1}, {0.32, 1} } })
hl.config({decoration={rounding=24}})
hl.config({general={border_size=2}})
hl.config({general={gaps_in=3}})
hl.config({general={gaps_out=8}})
hl.config({general={resize_on_border=true}})
hl.config({general={extend_border_grab_area=15}})
hl.config({general={hover_icon_on_border=true}})
hl.config({general={allow_tearing=false}})
hl.config({general={no_focus_fallback=false}})
hl.config({decoration={rounding_power=4.3}})
hl.config({decoration={shadow={enabled=true}}})
hl.config({decoration={shadow={range=30}}})
hl.config({decoration={shadow={render_power=2}}})
hl.config({decoration={blur={enabled=true}}})
hl.config({decoration={blur={size=6}}})
hl.config({decoration={blur={passes=2}}})
hl.config({decoration={blur={new_optimizations=true}}})
hl.config({decoration={blur={contrast=0.8916}}})
hl.config({decoration={blur={brightness=0.8172}}})
hl.config({decoration={blur={vibrancy=0.1696}}})
hl.config({decoration={blur={vibrancy_darkness=0}}})
hl.config({decoration={blur={noise=0.0117}}})
hl.config({decoration={blur={xray=false}}})
hl.config({decoration={blur={ignore_opacity=true}}})
hl.config({decoration={blur={special=false}}})
hl.config({decoration={active_opacity=1.00}})
hl.config({decoration={inactive_opacity=0.90}})
hl.config({decoration={dim_inactive=false}})
hl.config({decoration={dim_strength=0.10}})
hl.config({animations={enabled=true}})
hl.config({general={layout="dwindle"}})
hl.config({dwindle={preserve_split=true}})
hl.config({dwindle={force_split=0}})
hl.config({dwindle={smart_split=false}})
hl.config({dwindle={smart_resizing=true}})
hl.config({dwindle={precise_mouse_move=false}})
hl.config({dwindle={split_width_multiplier=1}})
hl.config({dwindle={use_active_for_splits=true}})
hl.config({dwindle={default_split_ratio=1}})
hl.config({dwindle={split_bias=0}})
hl.config({master={mfact=0.55}})
hl.config({master={new_status="slave"}})
hl.config({master={allow_small_split=false}})
hl.config({master={new_on_active="none"}})
hl.config({master={drop_at_cursor=true}})
hl.config({master={always_keep_position=false}})
hl.config({master={focus_master_on_close=false}})
hl.config({master={slave_count_for_center_master=2}})
hl.config({master={center_master_fallback="left"}})
hl.config({scrolling={column_width=0.5}})
hl.config({scrolling={wrap_focus=false}})
hl.config({input={sensitivity=0.0}})
hl.config({input={natural_scroll=false}})
hl.config({input={follow_mouse=1}})
hl.config({input={touchpad={disable_while_typing=true}}})
hl.config({input={focus_on_close=1}})
hl.config({cursor={hide_on_key_press=false}})
hl.config({cursor={no_hardware_cursors=false}})

hl.config({cursor={inactive_timeout=0}})
hl.config({xwayland={force_zero_scaling=false}})
hl.config({xwayland={use_nearest_neighbor=false}})
hl.config({group={insert_after_current=true}})
hl.config({group={focus_removed_window=true}})
hl.config({group={merge_groups_on_drag=true}})
hl.config({group={merge_groups_on_groupbar=true}})
hl.config({group={groupbar={enabled=true}}})
hl.config({group={groupbar={height=14}}})
hl.config({group={groupbar={font_size=8}}})
hl.config({group={groupbar={gradients=true}}})
hl.config({misc={vrr=0}})
hl.config({misc={focus_on_activate=true}})
hl.config({misc={on_focus_under_fullscreen=0}})
hl.config({misc={exit_window_retains_fullscreen=true}})
hl.config({misc={mouse_move_enables_dpms=true}})
hl.config({misc={key_press_enables_dpms=false}})
hl.config({misc={animate_manual_resizes=false}})
hl.config({misc={animate_mouse_windowdragging=true}})
hl.config({misc={middle_click_paste=true}})
hl.config({misc={close_special_on_empty=true}})
hl.config({misc={always_follow_on_dnd=true}})
--hl.config({misc={layers_hog_keyboard_focus=false}})
hl.config({misc={enable_swallow=false}})
hl.config({misc={swallow_regex=""}})
hl.config({misc={disable_hyprland_logo=false}})
hl.config({misc={disable_splash_rendering=false}})
hl.config({misc={disable_autoreload=false}})
hl.config({misc={enable_anr_dialog=true}})
hl.config({misc={render_unfocused_fps=15}})
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3.5, spring = "bouncySpring", style = "popin 80%" })
hl.config({misc={initial_workspace_tracking=0}})
hl.config({input={mouse_refocus=true}})
hl.config({input={float_switch_override_focus=1}})
hl.config({cursor={no_warps=true}})
hl.config({general={snap={enabled=false}}})
hl.config({general={["col.active_border"]="rgba(ffb4a5ff)"}})
hl.config({general={["col.inactive_border"]="rgba(a08d87ff)"}})


hl.bind("SUPER + D", hl.dsp.exec_cmd("firefox")) -- id:bind::SUPER + D
hl.animation({ leaf = "shadowangle", enabled = false })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3.5, bezier = "easeOutQuint", style = "popin" })
hl.config({layers={layers_hog_keyboard_focus=true}})
hl.config({decoration={border_part_of_window=true}})
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 6.5, bezier = "m3eSlowSpatial", style = "slidevert" })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, repeating = true, description = "كتم الصوت" }) -- id:bind::XF86AudioMute
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true, description = "رفع سطوع الشاشة" }) -- id:bind::XF86MonBrightnessUp
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true, description = "المقطع السابق" }) -- id:bind::XF86AudioPrev
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true, description = "خفض الصوت" }) -- id:bind::XF86AudioLowerVolume
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "إيقاف مؤقت" }) -- id:bind::XF86AudioPause
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true, description = "خفض سطوع الشاشة" }) -- id:bind::XF86MonBrightnessDown
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true, repeating = true, description = "كتم المايكروفون" }) -- id:bind::XF86AudioMicMute
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true, description = "المقطع التالي" }) -- id:bind::XF86AudioNext
hl.bind("SUPER + 1", hl.dsp.focus({ workspace = 1 }), { description = "الانتقال لمساحة العمل 1" }) -- id:bind::SUPER + 1
hl.bind("SUPER + SHIFT + 3", hl.dsp.window.move({ workspace = 3 }), { description = "نقل النافذة لمساحة العمل 3" }) -- id:bind::SUPER + SHIFT + 3
hl.bind("SUPER + 3", hl.dsp.focus({ workspace = 3 }), { description = "الانتقال لمساحة العمل 3" }) -- id:bind::SUPER + 3
hl.bind("SUPER + SHIFT + 5", hl.dsp.window.move({ workspace = 5 }), { description = "نقل النافذة لمساحة العمل 5" }) -- id:bind::SUPER + SHIFT + 5
hl.bind("SUPER + 5", hl.dsp.focus({ workspace = 5 }), { description = "الانتقال لمساحة العمل 5" }) -- id:bind::SUPER + 5
hl.bind("SUPER + SHIFT + 1", hl.dsp.window.move({ workspace = 1 }), { description = "نقل النافذة لمساحة العمل 1" }) -- id:bind::SUPER + SHIFT + 1
hl.bind("SUPER + 6", hl.dsp.focus({ workspace = 6 }), { description = "الانتقال لمساحة العمل 6" }) -- id:bind::SUPER + 6
hl.bind("SUPER + SHIFT + 2", hl.dsp.window.move({ workspace = 2 }), { description = "نقل النافذة لمساحة العمل 2" }) -- id:bind::SUPER + SHIFT + 2
hl.bind("SUPER + SHIFT + 0", hl.dsp.window.move({ workspace = 10 }), { description = "نقل النافذة لمساحة العمل 10" }) -- id:bind::SUPER + SHIFT + 0
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "تشغيل / إيقاف" }) -- id:bind::XF86AudioPlay
hl.bind("SUPER + 0", hl.dsp.focus({ workspace = 10 }), { description = "الانتقال لمساحة العمل 10" }) -- id:bind::SUPER + 0
hl.bind("SUPER + SHIFT + 8", hl.dsp.window.move({ workspace = 8 }), { description = "نقل النافذة لمساحة العمل 8" }) -- id:bind::SUPER + SHIFT + 8
hl.bind("SUPER + 9", hl.dsp.focus({ workspace = 9 }), { description = "الانتقال لمساحة العمل 9" }) -- id:bind::SUPER + 9
hl.bind("SUPER + SHIFT + 7", hl.dsp.window.move({ workspace = 7 }), { description = "نقل النافذة لمساحة العمل 7" }) -- id:bind::SUPER + SHIFT + 7
hl.bind("SUPER + SHIFT + 9", hl.dsp.window.move({ workspace = 9 }), { description = "نقل النافذة لمساحة العمل 9" }) -- id:bind::SUPER + SHIFT + 9
hl.bind("SUPER + SHIFT + 4", hl.dsp.window.move({ workspace = 4 }), { description = "نقل النافذة لمساحة العمل 4" }) -- id:bind::SUPER + SHIFT + 4
hl.bind("SUPER + 7", hl.dsp.focus({ workspace = 7 }), { description = "الانتقال لمساحة العمل 7" }) -- id:bind::SUPER + 7
hl.bind("SUPER + 2", hl.dsp.focus({ workspace = 2 }), { description = "الانتقال لمساحة العمل 2" }) -- id:bind::SUPER + 2
hl.bind("SUPER + SHIFT + 6", hl.dsp.window.move({ workspace = 6 }), { description = "نقل النافذة لمساحة العمل 6" }) -- id:bind::SUPER + SHIFT + 6
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true, description = "رفع الصوت" }) -- id:bind::XF86AudioRaiseVolume
hl.bind("SUPER + 8", hl.dsp.focus({ workspace = 8 }), { description = "الانتقال لمساحة العمل 8" }) -- id:bind::SUPER + 8
hl.bind("SUPER + 4", hl.dsp.focus({ workspace = 4 }), { description = "الانتقال لمساحة العمل 4" }) -- id:bind::SUPER + 4
hl.config({group={groupbar={["col.active"]="rgba(51e413ff)"}}})
hl.config({group={groupbar={text_color="rgba(ffffffff)"}}})
hl.config({group={groupbar={["col.inactive"]="rgba(555555ff)"}}})
