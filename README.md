# Grafana

[Grafana](https://grafana.com/oss/grafana/) shows the logs in Loki and the metrics in Mimir. It runs in the platform's shared environments as an ordinary service: it has its own repository, image, releases, and permissions.

## Open Grafana

Grafana has no accounts and no password. Nobody can reach it from outside the cluster, and no program inside the cluster can reach it either. You reach it through the cluster, which already checks who you are.

To open Grafana, do the following:

1. Forward port `3000` on your computer to Grafana:

   ```bash
   kubectl -n observe port-forward deployment/grafana 3000:8080
   ```

2. In a browser, open [Grafana on local port `3000`](http://localhost:3000).

Everyone who gets this far can edit dashboards. The data sources come from Git, one pair for each environment, so a chart always says whose data it shows.

If you make a dashboard in the browser, Grafana keeps it only on its disk. To keep the dashboard for good, export it, and then open a pull request that adds it to [`config/json`](config/json).

## Repository contents

The following table describes the files and folders in this repository:

| Path | Description |
| --- | --- |
| [`Dockerfile`](Dockerfile) | The official image, at one exact version, with our settings added. |
| [`config/`](config/) | Grafana's settings, its dashboards, and a folder of data sources for each environment. |
| [`k8s/`](k8s/) | What each environment runs, with one folder for each environment. |
| [`resources/`](resources/) | The disk that Grafana asks the platform for. The platform makes it only because its own [allowances](https://github.com/platform-factory/platform-config/tree/main/fleet#disks-and-buckets) say Grafana may have it. |
| [`tests/`](tests/) | The checks. `bash tests/check.sh` runs all of them. It needs Docker, Helm, and curl. |

Grafana's file in [`platform-apps`](https://github.com/platform-factory/platform-apps/blob/main/observe/grafana.yaml) registers it, like any other service.

## Release an image

A merge to `main` builds the image, scans it, tests it, and uploads it. The run's summary shows the image's tag, such as `a1b2c3d4e5f6-20260101T090000Z`, and its digest, which is `sha256:` and 64 characters. No environment runs the image until you release it.

To release an image, do the following:

1. To release to [shared-nonprod](k8s/sharednp/grafana/), open a pull request that puts the tag and the digest in the `tag:` and `digest:` lines of `k8s/sharednp/grafana/values.yaml`.
2. After shared-nonprod runs well, release to [shared-prod](k8s/sharedprd/grafana/): open a pull request that copies the `tag:` and `digest:` lines from the shared-nonprod file to `k8s/sharedprd/grafana/values.yaml`.

The cluster pulls the image by its digest, so a different image behind the same tag can't start. The tag tells people which release is running. Nothing checks that the two lines name the same image, so always change them together.

To roll back, open a pull request that puts the earlier tag and digest back.

Only one copy of Grafana can use its disk, so Grafana runs as one copy. It's unavailable for a short time during each release. Nothing is lost, because Grafana only shows data.

The scan stops a release that has a serious finding. The [accepted findings for Grafana](https://github.com/platform-factory/platform-workflows/blob/main/scan-exceptions/grafana.json) are in `platform-workflows`, each with a reason. We accept them only for now. An entry for a finding that isn't fixed yet ends within 30 days, so a release after that needs another look at the list.

## A smaller image than the official one

The official image can read 15 kinds of data sources. We use two: one for Loki and one for Mimir. The `Dockerfile` removes the rest and updates the system packages, so there is less to patch.

## Upgrade Grafana

To move to another version of Grafana, do the following:

1. Read the [Grafana release notes](https://github.com/grafana/grafana/releases).
2. Get the SHA-256 digest of the version:

   ```bash
   docker buildx imagetools inspect docker.io/grafana/grafana:VERSION
   ```

   Replace `VERSION` with the version that you want.

3. In the `Dockerfile`, change the version and its SHA-256 digest together.
4. In the [`workload.yaml`](workload.yaml) file, change the version.
5. Open a pull request.
6. After the merge, release the new image. For the steps, see the [Release an image](#release-an-image) section of this page.
