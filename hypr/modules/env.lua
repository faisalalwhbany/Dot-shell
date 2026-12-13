-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
--hl.env("GTK_THEME", "Adwaita-dark")
hl.env("ADW_DISABLE_PORTAL", "1")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("QT_QPA_PLATFORMTHEME", "qt5ct")
hl.env("QQT_QPA_PLATFORMTHEME", "qt6ct")



hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")

--hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
