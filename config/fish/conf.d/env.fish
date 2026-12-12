# 1. Android SDK (Using the Home directory setup we just made)
set -gx ANDROID_HOME $HOME/Android
fish_add_path $ANDROID_HOME/cmdline-tools/latest/bin
fish_add_path $ANDROID_HOME/platform-tools
fish_add_path $ANDROID_HOME/build-tools/36.0.0

# 2. Java / JDK (Crucial for Gradle builds)
set -gx JAVA_HOME /usr/lib/jvm/default
fish_add_path $JAVA_HOME/bin

# 3. Flutter (via FVM)
# This allows 'flutter' and 'dart' commands to work globally
fish_add_path $HOME/.pub-cache/bin
fish_add_path $HOME/fvm/default/bin

# 4. Bun Environment
set -gx BUN_INSTALL $HOME/.bun
fish_add_path $BUN_INSTALL/bin


# 5. XDG 
set -gx XDG_CURRENT_DESKTOP Hyprland
set -gx XDG_SESSION_TYPE wayland
set -gx XDG_SESSION_DESKTOP Hyprland
