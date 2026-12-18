#!/bin/bash
# Builds the agent. To be run inside the `hostedgraphite/hg-agent-build` docker image.

if [[ -z "$1" ]]; then
    echo "Usage: build.sh <version>"
    exit 1
fi

VERSION=$1

mkdir /root/.ssh
\cp -r /root/ssh_copy/* /root/.ssh

cd /hg-agent
virtualenv --python=/usr/bin/python3 /hg-agent.venv
source /hg-agent.venv/bin/activate
pip install pyinstaller==6.22.3  \
            setproctitle==1.3.7   \
            supervisor==4.3.0     \
            psutil==7.2.2         \
            pymongo==4.20.3       \
            'git+ssh://git@github.com/metricfire/python-multitail2.git@v3.0.0#egg=multitail2'\
            'git+ssh://git@github.com/hostedgraphite/hg-agent-periodic.git@v3.0.0#egg=hg_agent_periodic'\
            'git+ssh://git@github.com/hostedgraphite/Diamond.git@v6.0.0#egg=diamond'\
            'git+ssh://git@github.com/hostedgraphite/hg-agent-forwarder.git@v3.0.0#egg=hg_agent_forwarder'
# Workaround a PyInstaller issue with namespaced packages, cf. goo.gl/CnuoMo
touch /hg-agent.venv/lib/python3.12/site-packages/supervisor/__init__.py

pyinstaller -y data/hg-agent.spec

# Symlinks to the various binaries inside `hg-agent`
BINARIES="diamond periodic config diamond-config supervisorctl supervisord forwarder receiver"
rm -Rf dist/bin
mkdir -p dist/bin
for b in ${BINARIES} ; do
    ln -s /opt/hg-agent/package/binary dist/bin/$b
done

# Packaging scripts
for s in postinst prerm ; do
    cp scripts/$s dist/bin
done

# Copies of the diamond collectors selected for distribution
COLLECTORS="cpu diskspace diskusage files loadavg memory network sockstat vmstat mongodb"
rm -Rf dist/collectors
mkdir -p dist/collectors
for c in ${COLLECTORS} ; do
    cp -R ${VIRTUAL_ENV}/share/diamond/collectors/$c dist/collectors
done

# Copies of custom collectors
COLLECTORS="self"
for c in ${COLLECTORS} ; do
    cp -R collectors/$c dist/collectors
done

# Version data
echo ${VERSION} > dist/version
