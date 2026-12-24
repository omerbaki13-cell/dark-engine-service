#!/usr/bin/env bash
# Dark-Mio-Engine kurucu. Kurulumdan sonra "dam" yazman yeterli.
set -e

cat >> "$BIN/mh" << 'EOF'
echo "Oyunu Güncellemek İçin (dam)"
echo "Oyunu Açmak İçin (gd)"
EOF

BIN="${PREFIX:-/usr}/bin"
for c in curl unzip; do
  command -v "$c" >/dev/null || { echo "Eksik paket: $c (apt install $c)"; exit 1; }
done

cat > "$BIN/dam" <<'EOF'
#!/usr/bin/env bash
# dam: oyunu kurar / günceller
set -eo pipefail
REPO="${REPO:-omerbaki13-cell/dark-engine-service}"
DIR="$HOME/Games/Dark-Mio-Engine"
mkdir -p "$DIR"

bul() { find "$DIR" -type f \( -name 'Mio-Engine*' -o -name 'DarkMio*' \) ! -name '*.*' | head -n1; }

kur() {
  local json url yeni eski tmp
  json=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest") \
    || { echo "Release alınamadı: $REPO"; return 1; }
  # linux+arm64 zip varsa onu, yoksa ilk zip'i al
  url=$(printf '%s' "$json" | grep -o '"browser_download_url": *"[^"]*\.zip"' | cut -d'"' -f4 || true)
  url=$( { printf '%s\n' "$url" | grep -i linux | grep -iE 'arm64|aarch64'; printf '%s\n' "$url"; } | head -n1 || true)
  [ -n "$url" ] || { echo "Release içinde zip yok."; return 1; }
  # Etiket aynı kalsa da (ör. arm64-latest) yeni dosyayı yakalar
  yeni=$(printf '%s' "$json" | grep -oE '"(tag_name|updated_at)": *"[^"]*"' | cut -d'"' -f4 | sort | tr '\n' ' ')
  eski=$(cat "$DIR/.surum" 2>/dev/null || true)
  if [ "$yeni" = "$eski" ] && [ -n "$(bul)" ]; then echo "Güncel."; return 0; fi

  echo "Yeni sürüm indiriliyor..."
  tmp=$(mktemp -d)
  curl -fL "$url" -o "$tmp/oyun.zip"
  unzip -oq "$tmp/oyun.zip" -d "$DIR"
  rm -rf "$tmp"

  echo "$yeni" > "$DIR/.surum"
}

kur
EOF

cat > "$BIN/GD" <<'EOF'
#!/usr/bin/env bash
# GD: oyunu başlatır (kurulu değilse önce kurar)
DIR="$HOME/Games/Dark-Mio-Engine"
bul() { find "$DIR" -type f \( -name 'Mio-Engine*' -o -name 'DarkMio*' \) ! -name '*.*' 2>/dev/null | head -n1; }
oyun=$(bul)
if [ -z "$oyun" ]; then dam || exit 1; oyun=$(bul); fi
[ -n "$oyun" ] || { echo "Oyun dosyası bulunamadı: $DIR"; exit 1; }
chmod +x "$oyun"
cd "$(dirname "$oyun")" && exec "$oyun" "$@"
EOF

chmod +x "$BIN/dam" "$BIN/GD"
"$BIN/dam"
echo "Güncellemek için: dam | Oynamak için: GD (XFCE gibi bir oturumda)"

