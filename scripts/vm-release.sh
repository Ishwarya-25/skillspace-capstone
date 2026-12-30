#!/usr/bin/env bash
set -Eeuo pipefail

operation="${1:-deploy}"
release_version="${RELEASE_VERSION:?RELEASE_VERSION is required}"
build_id="${BUILD_ID:?BUILD_ID is required}"
storage_account="${STORAGE_ACCOUNT:?STORAGE_ACCOUNT is required}"
storage_container="${STORAGE_CONTAINER:?STORAGE_CONTAINER is required}"
identity_client_id="${VM_IDENTITY_CLIENT_ID:?VM_IDENTITY_CLIENT_ID is required}"
release_root=/var/www/skillspace/releases
release_dir="$release_root/$release_version/$build_id"
current_link=/var/www/skillspace/current
last_good_file=/var/www/skillspace/last-good

[[ "$release_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Invalid release version" >&2; exit 2; }
[[ "$build_id" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "Invalid build ID" >&2; exit 2; }

case "$operation" in
  deploy|rollback)
    work_dir="$(mktemp -d)"
    trap 'rm -rf "$work_dir"' EXIT
    az login --identity --client-id "$identity_client_id" --allow-no-subscriptions --output none
    downloaded=false
    for attempt in $(seq 1 12); do
      if az storage blob download --auth-mode login --account-name "$storage_account" --container-name "$storage_container" --name "$release_version/$build_id/skillspace.zip" --file "$work_dir/skillspace.zip" --output none \
        && az storage blob download --auth-mode login --account-name "$storage_account" --container-name "$storage_container" --name "$release_version/$build_id/skillspace.zip.sha256" --file "$work_dir/skillspace.zip.sha256" --output none; then
        downloaded=true
        break
      fi
      sleep 10
    done
    [[ "$downloaded" == true ]] || { echo "Artifact download failed after retries" >&2; exit 1; }
    (cd "$work_dir" && sha256sum --check skillspace.zip.sha256)

    if [[ -d "$release_dir" ]]; then
      [[ -f "$release_dir/.artifact-sha256" ]] || { echo "Existing release has no checksum marker" >&2; exit 1; }
      cmp -s "$release_dir/.artifact-sha256" "$work_dir/skillspace.zip.sha256" || { echo "Existing release checksum differs" >&2; exit 1; }
    else
      mkdir -p "$(dirname "$release_dir")"
      mkdir "$work_dir/unpacked"
      unzip -q "$work_dir/skillspace.zip" -d "$work_dir/unpacked"
      [[ -f "$work_dir/unpacked/index.html" && -f "$work_dir/unpacked/health.json" && -f "$work_dir/unpacked/version.json" ]] || { echo "Artifact is missing required site files" >&2; exit 1; }
      for asset in styles.css app.js workshops.js; do
        [[ -f "$work_dir/unpacked/$asset" ]] || { echo "Artifact is missing $asset" >&2; exit 1; }
      done
      actual_version="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$work_dir/unpacked/version.json")"
      actual_build="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["build"])' "$work_dir/unpacked/version.json")"
      [[ "$actual_version" == "$release_version" && "$actual_build" == "$build_id" ]] || { echo "Artifact release metadata does not match request" >&2; exit 1; }
      cp "$work_dir/skillspace.zip.sha256" "$work_dir/unpacked/.artifact-sha256"
      chown -R www-data:www-data "$work_dir/unpacked"
      mv "$work_dir/unpacked" "$release_dir"
    fi

    old_target="$(readlink -f "$current_link" || true)"
    if [[ -n "$old_target" && "$old_target" != "$release_dir" ]]; then
      printf '%s\n' "$old_target" > "$last_good_file"
    fi
    ln -s "$release_dir" /var/www/skillspace/current.next
    mv -Tf /var/www/skillspace/current.next "$current_link"

    assets_ok=true
    for path in / /styles.css /app.js /workshops.js; do
      if ! curl --fail --silent --show-error "http://127.0.0.1$path" --output /dev/null; then
        assets_ok=false
        break
      fi
    done
    if [[ "$assets_ok" != true ]] \
      || ! curl --fail --silent --show-error http://127.0.0.1/health.json > "$work_dir/health.json" \
      || ! curl --fail --silent --show-error http://127.0.0.1/version.json > "$work_dir/version.json" \
      || ! grep -q '"status"[[:space:]]*:[[:space:]]*"ok"' "$work_dir/health.json" \
      || ! grep -q "\"version\"[[:space:]]*:[[:space:]]*\"$release_version\"" "$work_dir/version.json" \
      || ! grep -q "\"build\"[[:space:]]*:[[:space:]]*\"$build_id\"" "$work_dir/version.json"; then
      if [[ -n "$old_target" && -d "$old_target" ]]; then
        ln -s "$old_target" /var/www/skillspace/current.rollback
        mv -Tf /var/www/skillspace/current.rollback "$current_link"
      fi
      echo "Live HTTP smoke check failed; prior release restored" >&2
      exit 1
    fi
    annotation_status=unavailable
    if [[ -f /root/skillspace-grafana-admin-password ]]; then
      grafana_password="$(< /root/skillspace-grafana-admin-password)"
      annotation_json="$(python3 -c 'import json,sys,time; print(json.dumps({"time": int(time.time() * 1000), "text": f"{sys.argv[1]} build {sys.argv[2]} ({sys.argv[3]})", "tags": ["skillspace", sys.argv[3]]}))' "$release_version" "$build_id" "$operation")"
      if curl --fail --silent --show-error --user "admin:$grafana_password" -H 'Content-Type: application/json' --data "$annotation_json" http://127.0.0.1:3000/api/annotations > /dev/null; then
        annotation_status=recorded
      fi
      unset grafana_password
    fi
    echo "SKILLSPACE_RESULT=success version=$release_version build=$build_id operation=$operation annotation=$annotation_status"
    ;;
  verify)
    systemctl is-active --quiet nginx
    curl --fail --silent --show-error http://127.0.0.1/ > /dev/null
    curl --fail --silent --show-error http://127.0.0.1/health.json
    curl --fail --silent --show-error http://127.0.0.1/version.json
    for path in /styles.css /app.js /workshops.js; do
      curl --fail --silent --show-error "http://127.0.0.1$path" --output /dev/null
    done
    echo "SKILLSPACE_RESULT=success version=$release_version build=$build_id operation=verify"
    ;;
  *)
    echo "Usage: skillspace-release {deploy|rollback|verify}" >&2
    exit 2
    ;;
esac