# Interstellar for Nushell. Installed as ~/.local/share/nushell/vendor/autoload/interstellar.nu
def --wrapped tars [...args] { ^($env.HOME | path join ".local/share/interstellar/interstellar") ...$args }
$env.config.show_banner = false
$env.config.hooks.command_not_found = {|name| ^($env.HOME | path join ".local/share/interstellar/interstellar") react notfound $name; null }
if ($env.INTERSTELLAR_BANNER? | default "1") != "0" and (is-terminal --stdout) { tars banner }
