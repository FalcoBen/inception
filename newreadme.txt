INCEPTION README — "Project description" section source material
====================================================================
Selected from Fahd's own learning notes. Organized to match the four
required comparisons from the subject (Chapter VI):
  1. Virtual Machines vs Docker
  2. Secrets vs Environment Variables
  3. Docker Network vs Host Network
  4. Docker Volumes vs Bind Mounts

Each section: best source quote/paraphrase first, then a suggested
angle for turning it into your own 3-4 sentence write-up.


--------------------------------------------------------------------
0. WHY DOCKER / DIRECTORY STRUCTURE (intro material)
--------------------------------------------------------------------

Source:
"A running application needs a lot of things alongside it: a language
version (Node, Python, Java..), libraries, environment variables, OS
configuration. When you move an application from one machine to
another, those accompanying pieces usually differ, and an app that
runs fine on one machine breaks on another... Docker solves it by
packaging the application together with everything it needs into a
single unit called a container. The container already holds the
code, runtime, libraries, and configuration. so however it runs on
your machine, it runs the same way on the server. The environment
travels with the application; it doesn't depend on the host."

Directory structure angle (for "pertinence of the directory
structure" — you'll likely be asked to explain this live):
srcs/requirements/<service>/ isolates each service's Dockerfile,
config, and scripts into its own build context. One service's build
never accidentally pulls in another's files, and the folder structure
mirrors the actual container boundaries one-to-one — mariadb/,
nginx/, wordpress/, plus bonus/ for the additional services.


--------------------------------------------------------------------
1. VIRTUAL MACHINES vs DOCKER
--------------------------------------------------------------------

Source (strongest, use this as the backbone):
"A virtual machine emulates a whole computer: each VM runs its own
full operating system on top of the virtualization layer (a
Hypervisor). That makes a VM heavy (several GB) and slow to boot
(minutes). A container shares the host operating system's kernel and
only packages the application and its libraries. That makes a
container lightweight (megabytes), fast to start (seconds), and lets
one machine run far more containers than VMs."

Mechanism-level reason why (add this for depth):
A VM needs a Hypervisor to abstract physical hardware so a full guest
kernel can boot on top of it — CPU, RAM, disk, and network are all
virtualized and presented to that guest OS as if they were real.
A container never boots a second kernel at all: it asks the HOST
kernel to create isolated namespaces (PID, mount, network, UTS, IPC)
for a single process or process group, and cgroups to limit its
resource usage. No hypervisor, no guest OS, no second boot sequence —
just kernel-level isolation of an already-running kernel.

One-sentence summary to build from:
"A VM virtualizes hardware for an entire guest OS; a container
isolates a process using the host's own kernel via namespaces and
cgroups — no second kernel involved."


--------------------------------------------------------------------
2. SECRETS vs ENVIRONMENT VARIABLES
--------------------------------------------------------------------

Source — what .env actually is, mechanically:
"A .env file is simply a plain text file containing environment
variable definitions... There is nothing special about the file.
Linux doesn't know what a .env file is... A .env file does nothing by
itself... the kernel doesn't read .env, [the application] doesn't
automatically read .env, execve() only receives the environment it's
given, the file just sits there on disk. So who reads it? Some
program must read it. That program then creates environment
variables before starting another process." (Docker Compose is that
program in our case.)

Docker Compose's actual mechanism, from the same notes:
"docker compose up -> Docker Compose reads .env -> parses key=value
pairs -> starts the container -> execve(..., envp) -> the process's
environment now contains those variables."

Your own implementation, in your own words (this is the part actually
worth writing — describe what you built, not just the theory):
.env holds non-sensitive config: database names, usernames, the
domain name — values that don't need protecting. Secrets hold actual
credentials (passwords), and are mounted by Docker Compose as FILES
at /run/secrets/<name> inside the container, not as environment
variables. This distinction matters because plain environment
variables are visible to anyone who runs `docker inspect` or
`docker exec <container> env` on a running container — secrets are
not exposed that way. In practice: your entrypoint scripts read
secrets with `cat /run/secrets/db_password` rather than referencing
an env var directly, precisely to keep passwords out of the
container's inspectable metadata.


--------------------------------------------------------------------
3. DOCKER NETWORK vs HOST NETWORK
--------------------------------------------------------------------

Source — user-defined bridge network mechanism:
"When docker starts a container on the default bridge network, it
does something like: Container A's eth0 connects via a veth pair to
docker0 (a virtual switch); Container B's eth0 connects the same way.
Both containers are plugged into the same virtual switch... A
user-defined bridge works identically, just using a different Linux
bridge instead of docker0. The mechanism is identical — only which
bridge Docker connects the containers to differs."

Source — host networking, for contrast:
"docker run --network host ... Instead of creating a new Network
Namespace, Docker places the container's processes into the host's
EXISTING Network Namespace. As a result, the container shares the
host's network interfaces, IP addresses, routing table, and
localhost. The container still has its own PID, Mount, and UTS
namespaces unless you explicitly choose to share those as well."

Why the subject forbids `network: host` (tie the mechanism to the
actual requirement):
Host networking would defeat the entire point of isolating your
services from each other and from the host. If MariaDB used host
networking, its port 3306 would bind directly to the host's real
network stack — reachable the same way any host process's open port
would be, with none of the containment your custom "inception" bridge
network provides. The user-defined bridge network keeps every
service's ports private to the Docker network by default; only NGINX
explicitly publishes a port (443) to the host, which is exactly the
"NGINX is the only entrypoint" requirement in practice, enforced at
the networking layer.


--------------------------------------------------------------------
4. DOCKER VOLUMES vs BIND MOUNTS
--------------------------------------------------------------------

Source — the core philosophy (strongest quote, lead with this):
"Docker's philosophy is: 'if a container breaks, destroy it and
create a new one.' ... Containers do not own data. Containers own:
processes, temporary writable state, execution environment.
Persistent data belongs somewhere else."

Source — the practical distinction:
"Bind mounts -> source code, configuration files, development. Named
volumes -> databases, WordPress uploads, user-generated data,
anything that must persist independently of the container."

Source — why named volumes exist instead of just using bind mounts
everywhere:
"If a volume is just a directory on the host... why doesn't Docker
simply tell me to use host directories? Why invent named volumes?
Because Docker is the one managing it. If I use bind mounts, I'm the
one managing it — I have to track the path myself, make sure it
exists, handle permissions manually. Named volumes are managed BY
Docker: created, tracked, and listed via `docker volume ls` /
`docker volume inspect`, with their lifecycle tied to Docker's own
bookkeeping rather than a raw filesystem path you have to remember."

Your specific implementation detail — worth stating explicitly, since
it's the part most likely to get an evaluator's follow-up question:
This project's two mandatory volumes (mariadb_data, wordpress_data)
use `driver: local` with `driver_opts: { type: none, o: bind,
device: /home/<login>/data/... }`. This is still a genuine Docker-
managed NAMED volume — it appears in `docker volume ls`, has full
metadata via `docker volume inspect`, and its lifecycle is Docker's
to manage — it is NOT the bind-mount pattern the subject forbids
(writing a host path directly into a service's `volumes:` list with
no named-volume declaration at all). The `driver_opts` here just
tell Docker's own volume driver WHERE on the host to physically store
that named volume's data, instead of letting Docker choose its
default internal path under /var/lib/docker/volumes/. This satisfies
both subject requirements simultaneously: "must use Docker named
volumes" AND "must store data inside /home/login/data" — two
constraints that would otherwise be difficult to satisfy with a
single, more basic volume declaration.