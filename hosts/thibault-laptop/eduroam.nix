# eduroam for Arteveldehogeschool students.
#
# Settings come from the eduroam CAT installer (profile "Eduroam (student)",
# https://cat.eduroam.org). Credentials stay out of the flake: run
# `eduroam-setup` (or open "eduroam setup" from the app grid) to enter your
# school e-mail and password. The profile is stored by NetworkManager in
# /etc/NetworkManager/system-connections (root-only); re-run the command to
# change your password.
{ pkgs, ... }:

let
  realm = "student.arteveldehs.be";
  caPath = "/etc/ssl/eduroam/arteveldehogeschool-ca.pem";

  eduroam-setup = pkgs.writeShellApplication {
    name = "eduroam-setup";
    runtimeInputs = with pkgs; [
      networkmanager
      zenity
    ];
    text = ''
      realm=${realm}
      # fixed so re-runs update the same profile instead of piling up copies
      uuid=bfa133e0-d437-4c9a-969f-fa283ce057ef

      # launched from a terminal → ask there; from the app grid → dialogs
      if [ -t 0 ]; then gui=false; else gui=true; fi

      info() { if $gui; then zenity --info --title=eduroam --text="$1"; else echo "$1"; fi; }
      fail() { if $gui; then zenity --error --title=eduroam --text="$1"; else echo "error: $1" >&2; fi; exit 1; }

      ask() {
        if $gui; then
          local out
          out=$(zenity --forms --title=eduroam \
            --text="Log in with your Artevelde student account" \
            --add-entry="E-mail (…@$realm)" \
            --add-password=Password \
            --separator=$'\n') || exit 0 # cancelled
          { IFS= read -r email; IFS= read -r password; } <<<"$out"
        else
          read -rp "E-mail (…@$realm): " email
          read -rsp "Password: " password
          echo
        fi
      }

      while true; do
        ask
        email=$(echo "$email" | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')
        if [[ ! $email =~ ^[^@]+@''${realm//./\\.}$ ]]; then
          msg="Use your full student e-mail, ending in @$realm."
        elif [ -z "$password" ]; then
          msg="The password can't be empty."
        else
          break
        fi
        if $gui; then zenity --warning --title=eduroam --text="$msg"; else echo "$msg" >&2; fi
      done

      props=(
        connection.id eduroam
        connection.autoconnect yes
        802-11-wireless.ssid eduroam
        802-11-wireless-security.key-mgmt wpa-eap
        802-1x.eap peap
        802-1x.phase2-auth mschapv2
        802-1x.identity "$email"
        802-1x.anonymous-identity "anonymous@$realm"
        802-1x.ca-cert ${caPath}
        # exact match, not domain-suffix-match: NM hands iwd a suffix as
        # "*.<suffix>", which would not match wifi1.arteveldehs.be itself
        802-1x.domain-match wifi1.arteveldehs.be
        802-1x.password "$password"
        802-1x.password-flags 0
      )

      # terminal: let nmcli ask for the admin password itself; desktop: the
      # session's polkit agent shows its own dialog
      nm=(nmcli)
      $gui || nm+=(--ask)

      # drop other eduroam profiles (e.g. a half-finished one from the wifi menu)
      while IFS=: read -r other type; do
        [ "$type" = 802-11-wireless ] && [ "$other" != "$uuid" ] || continue
        if [ "$(nmcli -g 802-11-wireless.ssid connection show uuid "$other")" = eduroam ]; then
          "''${nm[@]}" connection delete uuid "$other" >/dev/null || true
        fi
      done < <(nmcli -g UUID,TYPE connection show)

      if nmcli connection show uuid "$uuid" >/dev/null 2>&1; then
        "''${nm[@]}" connection modify uuid "$uuid" "''${props[@]}" \
          || fail "Couldn't update the eduroam profile."
      else
        "''${nm[@]}" connection add type wifi connection.uuid "$uuid" "''${props[@]}" >/dev/null \
          || fail "Couldn't save the eduroam profile."
      fi

      if nmcli -g SSID device wifi list --rescan auto 2>/dev/null | grep -qx eduroam; then
        if "''${nm[@]}" connection up uuid "$uuid" >/dev/null 2>&1; then
          info "Connected to eduroam."
        else
          fail "eduroam is saved, but connecting failed. Double-check your password and run eduroam setup again."
        fi
      else
        info "eduroam is set up. It will connect automatically when you're on campus."
      fi
    '';
  };

  desktopItem = pkgs.makeDesktopItem {
    name = "eduroam-setup";
    desktopName = "eduroam setup";
    comment = "Enter your school e-mail and password for eduroam wifi";
    exec = "eduroam-setup";
    icon = "network-wireless";
    categories = [
      "Network"
      "Settings"
    ];
    terminal = false;
  };
in
{
  environment.etc."ssl/eduroam/arteveldehogeschool-ca.pem".source = ./eduroam-ca.pem;

  environment.systemPackages = [
    eduroam-setup
    desktopItem
  ];
}
