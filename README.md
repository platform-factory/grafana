# Grafana

[Grafana](https://grafana.com/oss/grafana/) shows the logs in Loki and the metrics in Mimir. It runs in the platform's shared environments as an ordinary service: its own repository, image, releases and permissions.

## Open it

Nobody can reach Grafana from outside the cluster, and no program inside can either. It has no accounts and no password. You reach it through the cluster, which already checks who you are:

```sh
kubectl -n observe port-forward deployment/grafana 3000:8080
```

Then open <http://localhost:3000>. Everyone who gets this far may edit dashboards. The data sources come from Git, one pair for each environment, so a chart always says whose data it shows.

A dashboard you make in the browser is kept on Grafana's disk only. To keep it for good, export it and add it to [config/json](config/json) by pull request.

## What is in this repository

| Path | What it is |
| --- | --- |
| [Dockerfile](Dockerfile) | The official image, at one exact version, with our settings added |
| [config/](config/) | Grafana's settings, its dashboards, and a folder of data sources for each environment |
| [k8s/](k8s/) | What each environment runs. One folder for each environment. |
| [resources/](resources/) | The disk it asks the platform for. The platform makes it only because its own [allowances](https://github.com/platform-factory/platform-config/tree/main/fleet#disks-and-buckets) say Grafana may have it. |
| [tests/](tests/) | `bash tests/check.sh` runs everything. It needs Docker, Helm and curl. |

Grafana's file in [platform-apps](https://github.com/platform-factory/platform-apps/blob/main/observe/grafana.yaml) registers it, like any other service.

## Release

A merge to `main` builds the image, scans it, tests it and uploads it. The run's summary shows its tag, such as `a1b2c3d4e5f6-20260101T090000Z`. Nothing runs it yet.

| Environment | How a release happens |
| --- | --- |
| [shared-nonprod](k8s/sharednp/grafana/) | Put the tag in `k8s/sharednp/grafana/values.yaml` by pull request. |
| [shared-prod](k8s/sharedprd/grafana/) | Once shared-nonprod runs well, copy its `tag:` line to `k8s/sharedprd/grafana/values.yaml` by pull request. |

To roll back, put the earlier tag back. Grafana runs as one copy, because its disk can only be used by one, so it is away for a short time during each release. Nothing is lost, because Grafana only shows data.

The scan stops a release for a serious finding. The ones we accept for now are in [platform-workflows](https://github.com/platform-factory/platform-workflows/blob/main/scan-exceptions/grafana.json), each with a reason. An entry for something not fixed yet ends within 30 days, so a release after that needs the list to be looked at again.

## A smaller image than the official one

The official image can read fifteen kinds of data source. We use two, for Loki and Mimir. The Dockerfile removes the rest and updates the system packages, so there is less to patch.

## Upgrade Grafana

1. Read the [release notes](https://github.com/grafana/grafana/releases).
2. In the [Dockerfile](Dockerfile), change the version and its sha256 together: `docker buildx imagetools inspect docker.io/grafana/grafana:VERSION`. Change the version in [workload.yaml](workload.yaml) too.
3. Open a pull request. After the merge, release the new image as described above.
