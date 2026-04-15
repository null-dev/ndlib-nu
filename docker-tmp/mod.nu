use ../str.nu quote

def image_complete [] { $IMAGES | get name }

const IMAGES: list<record<name: string>> = [
    { name: "debian" },
    { name: "alpine" },
    { name: "ubuntu" },
    { name: "arch" },
    { name: "fedora" },
    { name: "centos" },
]

# TODO Build systemd image
# open debian_systemd_Dockerfile | docker buildx build --build-arg 'SOURCE_IMAGE=ubuntu' -
# TODO Run systemd image
# docker run --rm --tty --pull never --runtime sysbox-runc 'sha256:ee7011b706268cfbde18e1b47d0c8aaa449dfb4202baebcba13b9ed5283073d1'

# Testing
export def main [
    image: string@image_complete
    --rm = true,
    --interactive (-i) = true,
    --tty (-t) = true,
    --pull = 'always',
    --in-wd,
    --systemd
    ...extra_docker_args: string
] {
    mut docker_args = ['run', '--pull', $pull]
    if $rm {
        $docker_args ++= ['--rm']
    }
    if $interactive {
        $docker_args ++= ['--interactive']
    }
    if $tty {
        $docker_args ++= ['--tty']
    }
    if $in_wd {
        $docker_args ++= ['--volume', '.:/workdir', '--workdir', '/workdir']
    }
    $docker_args ++= $extra_docker_args
    $docker_args ++= [$image]
    print $"Executing: docker ($docker_args | quote shell | str join ' ')"
    docker ...$docker_args
}

# See: https://developers.redhat.com/blog/2019/04/24/how-to-run-systemd-in-a-container
# and https://gist.github.com/alexcpn/549074da9f16119de506af6c5a60ce1e
