# Working on grafana

Read [README.md](README.md). Run `bash tests/check.sh`. Report any checks that could not run.

This repository holds our settings for Grafana, not Grafana itself. Its namespace is `observe`. Its entry in `platform-apps` is `observe/grafana.yaml`. What it may store and who may call it is decided in `platform-config`, not here. Release by pull request, shared-nonprod first. Keep credentials out of Git and leave the clusters and cloud accounts untouched.
