# the word check (Windows' own recognizer, offline) for a folder of finished voices: voice_words.sh <words file> <check folder>
PY=/c/devtools/voicegen/venv/Scripts/python.exe
names=$(cut -f1 "$1"); f=(); for n in $names; do [ -f "$2/$n.wav" ] && f+=("$2/$n.wav"); done
$PY /c/devtools/voicegen/check/hear.py "$1" "${f[@]}"
