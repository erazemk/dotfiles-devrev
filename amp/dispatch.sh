#!/usr/bin/env bash

set -euo pipefail
export PATH="/usr/local/bin:/opt/homebrew/bin:$PATH"

# "$ORB_IMAGE" is the Amp orb image.

container system start --enable-kernel-install >/dev/null
ids=$(container list --all --quiet)
exists() { grep -Fxq "$ORB_ID" <<<"$ids"; }

case "$ORB_OPERATION" in
    spawn)
        image="$ORB_IMAGE"
        container image inspect "${ORB_SNAPSHOT_ID-}" >/dev/null 2>&1 && image="$ORB_SNAPSHOT_ID"
        # Orb types configured on the provider in Amp; unset or unknown gets the default.
        case "${ORB_TYPE-}" in
            large) cpus=8 memory=16G ;;
            xlarge) cpus=$(sysctl -n hw.ncpu) memory=32G ;;
            *) cpus=4 memory=8G ;;
        esac
        if exists; then
            container start "$ORB_ID"
        else
            # A snapshot saves `sleep` as its entrypoint, so set it here too.
            container run --detach --init \
                --platform linux/arm64 --cpus "$cpus" --memory "$memory" --shm-size 1G \
                --name "$ORB_ID" --entrypoint sleep "$image" infinity
        fi
        # A bare --env NAME copies the value from the host.
        container exec --detach --env ORB_TOKEN --env AMP_URL \
            "$ORB_ID" amp orb bootstrap
        ;;
    pause)
        if exists; then
            container stop "$ORB_ID"
            if [ -n "${ORB_SNAPSHOT_ID-}" ]; then
                container commit "$ORB_ID" "$ORB_SNAPSHOT_ID"
                # Delete older snapshots so they don't fill the disk.
                for old in $(container image list --quiet | grep snap- | grep -v "$ORB_SNAPSHOT_ID"); do
                    container image delete "$old" || true
                done
            fi
        fi
        ;;
    delete)
        if exists; then
            container delete --force "$ORB_ID"
        fi
        ;;
    *)
        exit 1
        ;;
esac
