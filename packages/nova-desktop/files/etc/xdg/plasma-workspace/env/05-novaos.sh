# NovaOS-standaarden. Nummer 05 zodat ze vóór die van CachyOS (10) komen; je eigen instellingen winnen altijd.
case ":${XDG_CONFIG_DIRS:-/etc/xdg}:" in
    *:/usr/share/novaos/xdg:*) ;;
    *) export XDG_CONFIG_DIRS="${XDG_CONFIG_DIRS:-/etc/xdg}:/usr/share/novaos/xdg" ;;
esac
