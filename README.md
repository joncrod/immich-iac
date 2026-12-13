# Immich-IaC

An IaC deployed and managed Immich implementation backed by Tailscale

## Description

An easy-to-deploy Immich setup that leverages Infrastructure as Code to automatically provision and secure the application and supporting services.

I chose this project because there are interesting access considerations where share links need to be publicly accessible, but the administration and supporting services like Redis and PostgreSQL need to remain private. It's also a good excuse to get more experience using something like Terraform to create reproducible, easily generated environments. Whether or not the decision had anything to do with the fact that this is a very convenient excuse to actually get off my butt and get a fully functional Immich implementation going cannot be proven in court and I have been advised by my [legal counsel](https://immich.opah-hake.ts.net/api/assets/c4968e23-89b5-4aff-a824-44cf187aa4d9/thumbnail?size=preview&c=5hgGBYDg7jaoMpdrkkZ1hP7SxX%2BK&edited=true) not to answer any questions on the matter.

### Why this is useful

It is incredibly common to need to make some resources shareable outside of an organization while keeping the rest locked down. In those circumstances, opening up access for even minor things like a slide deck you want to share with a prospect can lead to inadvertently exposing something much more sensitive, such as your entire database of cat pictures. This project demonstrates Tailscale's ability to broker access to an application that is private by default while still providing a means to open strictly controlled public access to specific items. All of this was accomplished without having to modify inbound firewall rules, open ports, or create a whole other alternative access process like a separate VPN tunnel. Even the private access through Tailscale can be controlled via ACL policies, not just for users, but how the services themselves can communicate.

### What success looks like

- Immich is up and running
- Image sharing doesn’t require a Tailscale account
- Everything else exclusively accessible via my Tailnet
- Access controls that specifically allow only the relevant users on my Tailnet to manage Immich
- Deployed and managed with Terraform
- Install instructions comprehensive for deployment to fresh machine
- All wrapped up in a tidy GitHub repo
- Cat pictures

## Architecture overview

Terraform manages some of the Tailscale settings (for the purposes of this project, I've delegated the relevant DNS preferences and Tailnet settings that this project assumes like MagicDNS and HTTPS support) and the full lifecycle of the Portainer / Docker setup.

Docker Compose / Docker Engine provide the blueprint that maps out how all the services should spin up, run, and communicate with each other, along with mapping any relevant variables to their environments. It is also providing the runtime environment for my services to help make sure they run consistently. In this implementation, Docker is configured to provide a private project network that the services use to reach each other without needing to expose any ports to the host's LAN / WAN. Docker also binds directories that have data which needs to stay persistent to locations within the host so that they survive operations like restarts or redeploys.

Portainer isn't a hard requirement for this setup, but it provides a nice, easily accessible management plane for my Docker setup.

Immich is stood up as a set of four services: the main app, machine learning, database, and cache.

Reaching Immich externally is split into two ingress methods: public and private. Both are managed and configured through Tailscale, each one spun up as its own container in the overall application stack and given separate hostnames. Neither requires any open inbound ports to the network that Immich is hosted on.

Private ingress is allowed over my Tailnet via Serve and strictly controls access to the full Immich application for authenticated devices and authorized users only. Further, within Immich, access to the management control pane is further restricted to admin users defined in the app itself. None of this is reachable from the public internet.

Public ingress is handled by Funnel, which only exposes strict, read-only paths that are related to image sharing. This allows Immich users to manage the app and their albums privately, while still giving them a means to generate shareable media links they can give to people who don't have Tailscale.

For some additional security, I have also configured my Tailscale ACL to allow an additional non-admin Immich user to access to my immich-private and -public tags. This lets me give them access to the Immich application through my Tailnet without exposing the rest of my services and infrastructure.

### Architecture diagram

```mermaid
flowchart LR
    TailnetUser["Authenticated Tailnet devices/users"]
    PublicUser["Public internet users"]

    subgraph Terraform["Terraform"]
        MainTF["main.tf"]
        PortainerResource["portainer_stack.immich"]
        TailscaleResources["Tailscale DNS preferences<br/>and Tailnet settings"]
    end

    subgraph TailscaleControl["Tailscale control plane / Tailnet"]
        MagicDNS["MagicDNS"]
        HTTPS["HTTPS support"]
        PrivateNode["Private node<br/>hostname: immich<br/>tag:immich-private"]
        PublicNode["Public node<br/>hostname: photos<br/>tag:immich-public"]
    end

    subgraph Host["Docker host"]
        Portainer["Portainer"]
        Docker["Docker Engine"]

        Portainer --> Docker

        subgraph Stack["Portainer stack: immich"]
            subgraph ComposeNetwork["Compose project network"]
                PrivateTS["ts-immich-private<br/>Tailscale Serve"]
                PublicTS["ts-immich-public<br/>Tailscale Funnel"]
                ImmichServer["immich-server<br/>internal port 2283<br/>not published to host"]
                ML["immich-machine-learning"]
                Redis["Redis/Valkey"]
                Database["PostgreSQL"]
            end

            Uploads[("Host bind path<br/>UPLOAD_LOCATION")]
            DatabaseData[("Host bind path<br/>DB_DATA_LOCATION")]
            MLCache[("Named volume<br/>model-cache")]
            PrivateState[("Named volume<br/>ts-private-data")]
            PublicState[("Named volume<br/>ts-public-data")]
            TSConfig[("Host path<br/>TS_CONFIG")]
        end
    end

    MainTF --> PortainerResource
    MainTF --> TailscaleResources

    PortainerResource -->|Portainer API<br/>Compose stack| Portainer
    TailscaleResources --> MagicDNS
    TailscaleResources --> HTTPS

    Docker -->|Runs| PrivateTS
    Docker -->|Runs| PublicTS
    Docker -->|Runs| ImmichServer
    Docker -->|Runs| ML
    Docker -->|Runs| Redis
    Docker -->|Runs| Database

    PrivateTS -.->|Auth key and tag| PrivateNode
    PublicTS -.->|Auth key and tag| PublicNode

    TailnetUser -->|Private Serve| PrivateNode
    PrivateNode --> PrivateTS
    PrivateTS -->|Internal Docker networking| ImmichServer

    PublicUser -->|Public Funnel| PublicNode
    PublicNode --> PublicTS
    PublicTS -->|Configured public share routes| ImmichServer

    ImmichServer --> ML
    ImmichServer --> Redis
    ImmichServer --> Database

    ImmichServer --> Uploads
    Database --> DatabaseData
    ML --> MLCache
    PrivateTS --> PrivateState
    PublicTS --> PublicState
    PrivateTS --> TSConfig
    PublicTS --> TSConfig
```

The deployment creates two Tailscale-connected service nodes:

- `immich`, which provides private Serve access to the full application.
- `photos`, which provides public Funnel access to the configured sharing paths.

Authenticated client devices on the Tailnet connect to the private node, while public users access only the Funnel endpoint.

### A little extra about the environment

Just a little miscellanea not covered by this project specifically.

The environment I built this on is an Ubuntu box I have running in my homelab. It has the Tailscale client running and is also set up as a subnet proxy so I can access other resources within my network through it remotely. For easy SSH access, I set up PAM with Border0.

I'm also running another application stack on that machine, though instead of Tailscale sidecars like I've done for this one, I used Services to give them MagicDNS hostnames for easier access.

## Installation

This guide assumes an Ubuntu 24.04 host with Docker and Portainer installed locally. The same general process should work on similar Linux distributions, although package-installation steps may differ.

### Prerequisites

You will need:

- An Ubuntu 24.04 host or similar Linux system
- Docker
- Portainer
- Terraform
- Git
- A Tailscale account
- A device with the Tailscale client installed and authenticated to the Tailnet
- Cat pictures

### 1. Install required software

Install Docker:

https://docs.docker.com/engine/install/ubuntu/

Install Portainer:

https://docs.portainer.io/start/install-ce/server/docker/linux

Install Terraform:

https://developer.hashicorp.com/terraform/tutorials/aws-get-started/install-cli

Install Git if it is not already available.

After installing Portainer:

1. Open the Portainer web interface.
2. Complete the initial Portainer setup.
3. Create a Portainer API key.
4. Confirm that the local Docker environment exists.
5. Record the Portainer environment ID.

The default configuration expects Portainer to be available at:

```text
https://127.0.0.1:9443
```

This assumes Terraform is running on the same machine as Portainer. If Terraform is running from another machine, set `portainer_url` to an address reachable from that machine.

### 2. Prepare Tailscale

Open the Tailscale tag management page:

https://console.tailscale.com/admin/acls/visual/tags

Create the following tags:

```text
tag:immich-private
tag:immich-public
```

Set the tag owner to either:

```text
autogroup:admin
```

or an administrator group of your choice.

Create two Tailscale authentication keys:

- One for the private Immich sidecar, using `tag:immich-private`
- One for the public Immich sidecar, using `tag:immich-public`

The two sidecars should use separate auth keys and separate tags.

Also retrieve your Tailnet ID from:

https://console.tailscale.com/admin/settings/general

### 3. Prepare the Docker host

Create the directories used by the Compose stack:

```bash
sudo mkdir -p \
  /opt/ts/config \
  /var/lib/immich/postgres \
  /mnt/media/immich/library
```

Copy the Tailscale Serve and Funnel configuration files into the Tailscale configuration directory:

```bash
sudo cp <dir>/config/* /opt/ts/config/
```

The directory should contain the configuration files referenced by the Compose stack, including:

```text
/opt/ts/config/immich-serve.json
/opt/ts/config/immich-funnel.json
```

The paths above must match the Terraform defaults:

| Terraform variable | Default |
| --- | --- |
| `ts_config` | `/opt/ts/config` |
| `immich_db` | `/var/lib/immich/postgres` |
| `immich_uploads` | `/mnt/media/immich/library` |

These paths must exist on the Docker host running Portainer. They do not need to exist on a separate machine running Terraform.

### 4. Clone and configure the project

Clone the repository:

```bash
git clone https://github.com/joncrod/immich-iac.git
cd ./immich-iac
```

Create a local Terraform variables file:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and populate the required values.

#### Required variables

```text
portainer_api_key
ts_immich_auth_key_private
ts_immich_auth_key_public
tailnet_id
immich_db_password
```

#### Optional variables with defaults

```text
portainer_url
portainer_env
portainer_id
tailnet_admin_group
immich_db
immich_uploads
immich_version
ts_config
```

The current defaults are:

| Variable | Default |
| --- | --- |
| `portainer_url` | `https://127.0.0.1:9443` |
| `portainer_env` | `local` |
| `portainer_id` | `3` |
| `tailnet_admin_group` | `autogroup:admin` |
| `immich_db` | `/var/lib/immich/postgres` |
| `immich_uploads` | `/mnt/media/immich/library` |
| `immich_version` | `v3` |
| `ts_config` | `/opt/ts/config` |

Confirm that `portainer_id` matches the Docker environment ID shown in Portainer.

Do not commit `terraform.tfvars` or any file containing API keys, Tailscale auth keys, or database passwords.

### 5. Deploy the stack

Initialize Terraform:

```bash
terraform init
```

Review the proposed changes:

```bash
terraform plan
```

Apply the configuration:

```bash
terraform apply
```

Enter `yes` when prompted.

Terraform will:

- Configure the declared Tailscale settings.
- Submit the Docker Compose file to Portainer.
- Pass the configured environment values to the Portainer stack.
- Create or update the Immich services.

### 6. Validate the deployment

After `terraform apply` completes:

1. Open your Portainer URL.
2. Confirm that the `immich` stack was created.
3. Wait for all containers to report a healthy status.
4. On a device with the Tailscale client active and authenticated, go to:

   ```text
   https://immich.<Tailnet DNS Name>/
   ```

5. Create the initial Immich administrator account.
6. Click your user icon in the upper-right corner.
7. Go to **Administration → Server Settings**.
8. Set Immich's external domain to the public Funnel hostname.
9. Go to **Photos** and upload a picture or video.
10. Open the media item.
11. Click the sharing icon and create a share link.
12. Open the share link in a new tab and verify that the media loads.
13. Disconnect the Tailscale client.
14. Confirm that the Immich dashboard is no longer accessible.
15. Load the shareable URL again and confirm that it is still accessible.

## Validation evidence

The `evidence/` directory contains screenshots demonstrating the deployment:

| File | Demonstrates |
| --- | --- |
| [Portainer stack](./evidence/portainer-stack.png) | The Immich stack running in Portainer |
| [Private access with Tailscale](./evidence/private-with_ts.png) | Private Immich access while connected to Tailscale |
| [Private access without Tailscale](./evidence/private-no_ts.png) | The private Immich endpoint being unavailable without Tailscale |
| [Public sharing without Tailscale](./evidence/public-no_ts.png) | A public Immich share link working without Tailscale |
| [Port 2283 inaccessible](./evidence/2283_inacessible.png) | Immich's application port not being directly accessible from the network |

## Thoughts

### What worked well

I had shied away from using Serve in my existing stack and just opted for Services, but I ended up really liking it. In the event of any of it goes down, I don't have to worry about running any additional commands to get those services back up and running, it's all just a function of the compose file. Very neat and tidy.

It also turns out that Immich has a setting to define an external hostname, so I didn't need to do some kind of workaround to change the shareable links it generates to use the hostname I'm using for public access. I was worried I might need to do some redirects or something so that I wouldn't have to just manually change the hostname in the URLs before sending them to someone.

After installing Docker, etc. on my test VM, it was really cool to watch the rest just fall into place when doing the Terraform apply. This kind of thing would have saved me a lot of hassle when I decided I wanted to move some services from my Synology NAS to my server.

### What was difficult

Lots of ins and outs with Terraform. I have an existing setup that I've been maintaining and started trying to keep it all in there since I'm also using Portainer for it. That put me down a monorepo rabbit hole and as tempting as it is to get all the details of that right, I could see it eating up a lot of precious time. Having to define some of the same variables a couple of different places makes that part of my brain that wants everything to be set up just right itch a little, but it's fine for the purposes of just getting something up that I can present.

The usual gremlins when doing a lot of stuff like this the first or second time. For instance, the typical kinds of things like forgetting I had locked a particular key down to a specific tag that I later changed or didn't define as reusable. There were snags when putting together additional layers than I've normally used. For instance, when I had to mess around with how I was handling variables in my Compose file because of how Portainer likes that to be done along with how those variables get passed to the Portainer stack by Terraform... Well, I had to do some untangling to figure out which pieces broke and why.

I also hadn't messed with Funnel or Serve to do more than just pop Funnel on top of a Home Assistant install, so actually digging into the configs took a lot of doc reading, especially for the kind of split configuration I was doing here.

### What I would do differently

After I get the assignment in, I plan on putting this together with my other stack in a monorepo to more efficiently manage some of the shared resources.

I'd also like to start managing my Tailscale ACLs through Terraform, but between this and the other project, I've found that there are a lot of things that have been just easier to let the UI help me set up like the SSH stuff. Once I feel like things are in a mostly stable place, I'll move it down to Terraform where I'd only need to make minor adjustments here and there.

Speaking of access control, I also turned off device approval to make it easier to spin stuff up and down and back up again as needed. In a production setting, I'd really like to maintain stricter control of which devices can get on my Tailnet.

Additionally, I used auth keys for my Tailscale sidecars, which was quick and easy but less than ideal. Long-term, I don't want to have to keep switching those out every 3 months, so I plan on switching them over to OAuth at some point.

For an actual production version of this, I'm not going to want to use my Tailnet hostname. I could see some of my family members wondering what the heck an "opah-hake" is. Instead, I'll just slap one of my domains on top of it.

As for what I would do differently about the project in general, I'd take a lot more time to go back over the writeup to edit it down as much as I could. It's kind of a lot for the sake of trying to be comprehensive, but I'm running up against the whole "If I had more time, I would have written a shorter letter" conundrum.

### AI disclosure

I took a very limited AI approach, particularly to make sure I’m getting my own hands dirty to understand how everything works.

There was a point where I ran into a weird issue where postgres wasn't authenticating properly. After trying a ton of different ways to phrase my search to find something particularly relevant, the Google AI overview had gleaned enough that it picked up on the fact that there were a few different things in the mix with my project. It suggested I take a look at how I was handling the environment variables in Compose, which I thought was weird because I just copied exactly what Immich gave me...

...except for the fact that I deleted the env_file blocks because I'm just putting the environment variable info in the Portainer stack resources in Terraform...

So, sure enough, that was it and everything worked after I fixed up the Compose file to actually do something with those variables in that end.

Later on, I was having a similar moment trying to find anywhere I could get the specific endpoints that Immich needs to make share links work so I could lock Funnel down to just those. I didn't really see anything that put it all together. So, this time I deliberately dropped into the Google AI Mode to just see what kind of list it could grab for me and it looked pretty plausible. I vetted it against Immich's documentation about those endpoints and it all seemed like it wasn't exposing too much. After trying it out, there was only one more endpoint it had missed, but it was pretty nice only having to surface just the one endpoint myself instead of doing a lot of guess and check work.

Later on, I took the architecture overview section I wrote up and dropped it into Aperture, using the GPT 5.6 Luna model. I only asked how I might make this kind of setup extremely automatable and it absolutely satisfied that curiosity, but it even went way, way deeper than I intended.

First off, I was very relieved that it didn't pick any of it apart. I spent a long time trying to piece all that out and try to word it right, but part of me felt like I may have gotten a few wires crossed, so it was really validating.

Second, it had some really good suggestions about the kind of repo layout I should use which was something I was planning on knocking around on after the project. It also suggested running Portainer privately for the project instead of just doing it the way I am, as another Compose service. Very cool.

Third, it did a pretty cool little Compose topology flowchart. I had mocked up a simple architecture diagram already, but after seeing what Aperture did, I gave it some more particulars about my setup to see what it came up with. It was rad as hell. I trashed mine and have shamelessly stolen what it generated.

Fourth, I liked writing this all up, but I really really don't want to do all the readme formatting. I'll see how pretty Aperture can make this (with a quick commit first, of course). There were also a small handful of typo / grammar fixes. It also had a way better suggestion for the installation section than what I had, which I've kept. I am much more comfortable leaving the rest - my thoughts on the project and my understanding of how it works - staying purely human-generated.

Oh, also, apparently I shouldn't have kept port 2283 exposed for Immich in the Compose file and Aperture sure clocked me on that.

After that, I ran the assignment info through Aperture to double check that I hit all the main points. It clocked the fact that I had mainly just written out what it would take to verify this by replicating, but that I should include some screenshots. It's a good call, so I'm going to include those. I was really happy with myself that besides that and a note that I had still said Immich was accessible over localhost on port 2283 (which it is not anymore), everything seemed to be buttoned up pretty well.

As a side note, it suggested an explicitly stated business-value section to cover the question of "why using Tailscale is compelling." Aperture provided some suggested text for that, but I purposefully ignored that bit because, again, the whole point of the exercise is to demonstrate that I can elucidate that myself.

## License

This project is licensed under the NUNYA License - do not ask to see where the LICENSE.md file is for details.
