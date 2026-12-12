-- Window rules
hl.window_rule({ match = { class = "^(pavucontrol|org.pulseaudio.pavucontrol|blueman-manager|nm-connection-editor)$" }, float = true })
hl.window_rule({ match = { class = "^(org.kde.polkit-kde-authentication-agent-1)$" }, float = true })
hl.window_rule({ match = { title = "^(Open File|Save As|Select a File|Open Folder)(.*)$" }, float = true })
hl.window_rule({ match = { title = "^(Picture-in-Picture)$" }, float = true })
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })

-- Blur behind rei's translucent shell surfaces (bar, panels, popups), like end-4.
-- ignore_alpha keeps fully transparent margins unblurred.
hl.layer_rule({ match = { namespace = "^rei-.*" }, blur = true, blur_popups = true, ignore_alpha = 0.5 })
-- wlogout
hl.layer_rule({ match = { namespace = "logout_dialog" }, blur = true })
