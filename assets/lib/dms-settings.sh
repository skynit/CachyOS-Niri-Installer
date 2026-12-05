# shellcheck shell=bash

dms_config_dir() {
    local config_home="${XDG_CONFIG_HOME:-$HOME/.config}" installed_version
    installed_version="$(dms version 2>/dev/null)" || installed_version=
    if [[ $installed_version =~ ^dms[[:space:]]+v([0-9]+)\. ]] &&
       ((BASH_REMATCH[1] >= 2)) &&
       [[ -d "$config_home/dms" || ! -d "$config_home/DankMaterialShell" ]]; then
        printf '%s\n' "$config_home/dms"
    else
        printf '%s\n' "$config_home/DankMaterialShell"
    fi
}

dms_merge_desktop_settings() {
    local project_dir="$1" settings_file="$2" version
    local defaults="$project_dir/assets/dms/desktop-settings.json"
    version="$(dms version 2>/dev/null)" || version=
    if [[ $version =~ ^dms[[:space:]]+v([0-9]+)\.([0-9]+)\. ]] &&
       ((BASH_REMATCH[1] > 2 || (BASH_REMATCH[1] == 2 && BASH_REMATCH[2] >= 1))); then
        jq -es --slurpfile settings "$settings_file" '
            ($settings[0] // {}) as $current
            | (.[0] | del(.niriOutputSettings)) as $defaults | .[1] as $dux
            | ($current * $defaults * $dux)
            | del(.cornerRadius, .lockScreenShowSystemIcons,
                  .lockScreenShowTime, .lockScreenShowDate, .lockScreenShowPasswordField,
                  .lockScreenShowMediaPlayer, .lockScreenNotificationMode)
            # DMS exposes these as editable appearance settings.
            | if ($current.matugenScheme | tostring | startswith("scheme-")) then
                .matugenScheme = $current.matugenScheme
              else . end
            | if ($current.radiusMode == "fixed" or $current.radiusMode == "scale") then
                .radiusMode = $current.radiusMode
              else . end
            | if ($current.fixedRadius | type) == "number" and $current.fixedRadius >= 0 then
                .fixedRadius = $current.fixedRadius
              else . end
            | if ($current.lockScreenWidgetInstances | type) == "array"
                 and ($current.lockScreenWidgetInstances | all(.[]; (.id | type) == "string" and (.widgetType | type) == "string"))
                 and ($current.lockScreenWidgetInstances | any(.[]; .widgetType == "lockAuth" and .enabled != false))
              then
                .lockScreenWidgetInstances = $current.lockScreenWidgetInstances
              else . end
        ' -- "$defaults" "$project_dir/assets/dms/dux-settings.json"
    else
        jq -es --slurpfile settings "$settings_file" '($settings[0] // {}) * .[0]' -- "$defaults"
    fi
}
