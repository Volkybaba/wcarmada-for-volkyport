#!/bin/bash
# PORTMASTER: wingcommanderarmada.zip, Wing Commander Armada.sh
# Wing Commander Armada - PortMaster / DarkOS (RG353V) - v2

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

source $controlfolder/control.txt
[ -f "\( {controlfolder}/mod_ \){CFW_NAME}.txt" ] && source "\( {controlfolder}/mod_ \){CFW_NAME}.txt"
get_controls

GAMEDIR="/$directory/ports/armada"
cd "$GAMEDIR" || exit 1

# Log dosyasını EN BAŞTA oluştur
LOGFILE="$GAMEDIR/log.txt"
echo "=== Wing Commander Armada v2 - $(date) ===" > "$LOGFILE"
echo "GAMEDIR: $GAMEDIR" >> "$LOGFILE"
echo "PWD: $(pwd)" >> "$LOGFILE"
echo "CFW: $CFW_NAME" >> "$LOGFILE"
echo "directory: $directory" >> "$LOGFILE"

# İzinler
$ESUDO chmod 666 /dev/tty0 2>/dev/null
$ESUDO chmod 666 /dev/uinput 2>/dev/null
# MIDI synth: timidity kurulu degil, fluidsynth kullan (yoksa baslat)
if ! pgrep -x fluidsynth >/dev/null 2>&1; then
  fluidsynth -is -r 48000 -z 512 /usr/share/sounds/sf3/default-GM.sf3 >/dev/null 2>&1 &
  for i in 1 2 3 4 5 6 7 8 9 10; do
    aconnect -l 2>/dev/null | grep -q "FLUID Synth" && break
    sleep 0.5
  done
fi

# Emulator pakete dahil: armada/dosbox/dosbox + armada/lib/* (kurulum gerekmez).
# Paketteki yoksa sistemdekine duser.
EMU_BIN=""
if [ -x "$GAMEDIR/dosbox/dosbox" ]; then
  EMU_BIN="$GAMEDIR/dosbox/dosbox"
  export LD_LIBRARY_PATH="$GAMEDIR/lib:$LD_LIBRARY_PATH"
elif command -v dosbox >/dev/null 2>&1; then
  EMU_BIN="$(command -v dosbox)"
elif [ -x /usr/bin/dosbox ]; then
  EMU_BIN="/usr/bin/dosbox"
elif [ -x /usr/games/dosbox ]; then
  EMU_BIN="/usr/games/dosbox"
elif [ -x /usr/local/bin/dosbox ]; then
  EMU_BIN="/usr/local/bin/dosbox"
fi

if [ -z "$EMU_BIN" ]; then
  echo "HATA: Emulator bulunamadı!" | tee -a "$LOGFILE"
  echo "Lütfen su komutu calistir: sudo apt update && sudo apt install -y dosbox" | tee -a "$LOGFILE"
  sleep 4
  exit 1
fi

echo "Emulator bulundu: $EMU_BIN" >> "$LOGFILE"

# dosbox.conf var mı kontrol et
if [ ! -f "$GAMEDIR/dosbox.conf" ]; then
  echo "HATA: dosbox.conf bulunamadi!" | tee -a "$LOGFILE"
  sleep 3
  exit 1
fi

# gptokeyb baslat
$GPTOKEYB "dosbox" -c "$GAMEDIR/armada.gptk" &
echo "gptokeyb baslatildi" >> "$LOGFILE"

# Oyunu calistir
echo "Emulator baslatiliyor..." >> "$LOGFILE"
$EMU_BIN -conf "$GAMEDIR/dosbox.conf" -exit 2>&1 | tee -a "$LOGFILE"

# Temizlik
$ESUDO kill -9 $(pidof gptokeyb) 2>/dev/null
pkill -x fluidsynth 2>/dev/null
$ESUDO systemctl restart oga_events & >/dev/null 2>&1
printf "\033c" >> /dev/tty0

echo "=== Bitti - $(date) ===" >> "$LOGFILE"